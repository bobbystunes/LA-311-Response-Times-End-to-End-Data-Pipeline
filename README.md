# LA 311 Response Times: An End-to-End Data Pipeline

A small, complete data pipeline that pulls Los Angeles 311 service requests from the city's open data API, loads them into PostgreSQL, cleans and analyzes them with SQL, and reports on them in Power BI.

**Question:** do response times differ by council district?

**Short answer (Jan to Mar 2025):** it depends on how you slice it, and the headline comparison is misleading. The overall median time to close ranges from about 27 hours (District 14) to about 54 hours (District 1), but most of that gap comes from request mix and from how some requests get closed, not from how fast crews work. Within a single request type (Bulky Items), 13 of 15 districts fall within a narrow 45 to 51 hour band. Two districts stand out (District 9 fast, District 11 slow), and Graffiti Removal in District 1 is a clear outlier worth follow-up. See [Findings](#findings) and [Limitations](#limitations).

## Pipeline

```
LA open data API  ->  Python extract  ->  CSV  ->  Postgres raw table  ->  SQL clean table  ->  SQL view  ->  Power BI
 (Socrata, JSON)      src/extract.py            src/load_raw.py (COPY)    clean.requests      clean.response_times
```

| Stage | What it does | Tool |
| --- | --- | --- |
| Extract | Pages through the API (10,000 rows per request) and writes every row to a CSV | Python, `requests` |
| Load | `TRUNCATE`s and bulk-loads the CSV into `raw.myla311_requests` with `COPY` | Python, `psycopg2`, PostgreSQL |
| Transform | Casts text to timestamps and integers, computes `hours_to_close` | SQL |
| Analyze | Median hours to close by council district and request type | SQL |
| Visualize | Bar chart of median hours by district, using a DAX `MEDIAN` measure | Power BI Desktop |

## Data

- **Source:** MyLA311 Service Request Data 2025, City of Los Angeles open data portal, dataset `h73f-gn57` (data.lacity.org).
- **Scope:** requests created from 2025-01-01 up to but not including 2025-04-01.
- **Size:** 369,819 requests, which matches the count the API itself reports.

## Repository layout

```
la311-pipeline/
  src/
    extract.py          # API -> CSV
    load_raw.py         # CSV -> raw.myla311_requests
  sql/
    00_raw_schema.sql   # raw landing table (all TEXT)
    01_clean.sql        # clean.requests
    02_views.sql        # clean.response_times
    03_analysis.sql     # the analysis queries behind the findings
  data/raw/             # extracted CSV (not committed)
  dashboard/            # Power BI file or screenshot
  README.md
```

## How to run

Requirements: Python 3.9+, PostgreSQL (developed on 18), `pip install requests psycopg2-binary`.

1. **Create the database** `la311`, then run `sql/00_raw_schema.sql`.
2. **Extract:**
   ```
   python src/extract.py
   ```
   Writes `data/raw/myla311_2025_q1.csv`. Expect about 37 pages and several minutes.
3. **Load.** The password is read from an environment variable and is never stored in the code.
   ```
   # PowerShell
   $env:PGPASSWORD = "your-password"
   python src/load_raw.py
   ```
   Expected last line: `Loaded 369819 rows into raw.myla311_requests`. The load starts with `TRUNCATE`, so it is safe to re-run.
4. **Transform:** run `sql/01_clean.sql`, then `sql/02_views.sql`.
5. **Analyze:** run the queries in `sql/03_analysis.sql`.
6. **Dashboard:** in Power BI Desktop, Get data, PostgreSQL, server `localhost:5432`, database `la311`, then load the view `clean.response_times`. Add the measure `Median Hours = MEDIAN(<table>[hours_to_close])`. Power BI may prefix the table name with the schema, so use the exact name shown in the Data pane.

## Data-quality findings

| Issue found | Evidence | What I did |
| --- | --- | --- |
| Same-second closes | 22,491 requests (6.1%) closed in the same second they were created | 22,172 are Homeless Encampment (92.4% of that type) and 319 are Report Water Waste (89.4%). The other ten types have none. Excluded those two types from the response-time measure |
| Near-instant graffiti closes | About 30,700 Graffiti Removal requests (about 36% of that type in the view) closed within an hour | About 95% of them have `requestsource = 'Driver Self Report'`. My reading is that these are staff logging work they already did, not residents waiting for service. **Not yet excluded**, see [Next steps](#next-steps) |
| Still-open requests | 11,100 requests (3.0%) have no closed date | Excluded, since they have no duration |
| Missing council district | 335 requests | Excluded from the district comparison |
| Missing service date | 57,755 requests (about 16%) | Not used in the metric. `servicedate` is date-only (always midnight) |
| Negative durations | 0 requests closed before they were created | None needed |
| `location` column | The API returns it, but latitude and longitude already carry it | Dropped, so the table has 33 columns |

Raw data is stored as `TEXT` on purpose, so a bad value can never make a load fail. Type conversion happens in the clean layer. Blank CSV fields load as real `NULL`s, not empty strings, because `COPY` in CSV mode reads an unquoted empty field as `NULL`.

## Findings

All figures below use `clean.response_times`: requests that are closed, have a council district, and are not Homeless Encampment or Report Water Waste (334,284 requests).

### 1. The overall district ranking is misleading

Median hours from created to closed, all request types combined:

| District | Requests | Median hours |
| --- | --- | --- |
| 14 | 27,953 | 26.81 |
| 15 | 21,866 | 27.26 |
| 9 | 18,257 | 31.18 |
| 7 | 20,903 | 38.73 |
| 8 | 26,141 | 39.70 |
| 6 | 21,736 | 40.93 |
| 2 | 22,690 | 43.23 |
| 3 | 17,208 | 43.81 |
| 13 | 29,246 | 45.71 |
| 12 | 21,047 | 46.27 |
| 4 | 20,920 | 47.98 |
| 5 | 17,777 | 48.00 |
| 10 | 24,768 | 49.26 |
| 11 | 19,206 | 52.11 |
| 1 | 24,566 | 53.61 |

This looks like a 2x gap, but it mostly disappears inside a single request type.

### 2. Within Bulky Items (the largest type, about 45% of requests), districts are close

| District | Requests | Median hours |
| --- | --- | --- |
| 9 | 7,644 | 38.63 |
| 6 | 10,639 | 45.37 |
| 8 | 12,849 | 45.56 |
| 1 | 8,436 | 45.84 |
| 13 | 12,478 | 46.35 |
| 15 | 10,709 | 46.71 |
| 3 | 10,445 | 47.36 |
| 2 | 12,970 | 47.64 |
| 14 | 9,911 | 47.91 |
| 12 | 12,395 | 48.37 |
| 10 | 12,183 | 49.13 |
| 4 | 13,055 | 50.13 |
| 5 | 9,980 | 50.88 |
| 7 | 11,076 | 51.29 |
| 11 | 11,109 | 66.60 |

Thirteen districts sit between 45.4 and 51.3 hours, a spread of about 13%. District 9 is faster than the rest, and District 11 is far slower. District 11 is also the slowest in Illegal Dumping Pickup (69 hours), so it is consistently slow across two types. District 1, last overall, ranks 4th here, and District 14, first overall, ranks 9th.

### 3. Graffiti Removal drives the overall ranking, and it closes in two clusters

| District | Graffiti requests | Closed within 1 hour | Median hours for the rest |
| --- | --- | --- | --- |
| 1 | 12,175 | 15.3% | 139.9 |
| 2 | 4,435 | 24.7% | 39.2 |
| 3 | 2,069 | 25.6% | 24.6 |
| 4 | 2,394 | 24.0% | 45.1 |
| 5 | 3,381 | 56.8% | 80.2 |
| 6 | 5,070 | 11.7% | 24.0 |
| 7 | 4,592 | 59.9% | 21.8 |
| 8 | 4,542 | 51.3% | 48.4 |
| 9 | 4,908 | 31.5% | 48.3 |
| 10 | 6,754 | 8.5% | 55.6 |
| 11 | 3,633 | 57.9% | 70.4 |
| 12 | 2,309 | 12.4% | 26.3 |
| 13 | 10,648 | 42.2% | 107.1 |
| 14 | 12,699 | 50.4% | 63.7 |
| 15 | 5,344 | 67.8% | 18.2 |

The share closed within an hour ranges from 8.5% to 67.8% by district. That share, not service speed, is why Districts 14 and 15 looked so fast overall. Even among requests that take an hour or longer, District 1 (about 140 hours) and District 13 (about 107 hours) are far slower than the rest, which makes District 1 graffiti the clearest candidate for a real service difference in this data.

The Power BI median matched the SQL result.

## Limitations

- **Differences, not causes.** This shows districts differ in median close time. It does not show why. Crew routes, geography and request mix could all contribute.
- **Quick graffiti closes are still in the numbers.** About 95% of them come from a `Driver Self Report` source. I have not yet removed them from the measure, so the graffiti and overall tables above include them. Interpreting that source as staff-logged work is my reading of the label and is not verified.
- **Request mix.** Bulky Items is about 45% of all requests, so district comparisons that ignore request type are partly comparisons of what each district asks for.
- **Closed requests only.** The 3% still open are excluded, and they are probably the slow ones, so true waits are likely somewhat higher.
- **No demographics yet.** The dataset has no race or income data, so nothing here speaks to equity. See [Next steps](#next-steps).
- **One quarter.** January to March 2025 only, so there is no seasonal view.
- **"Closed" is not "resolved".** The closed date records when the request was closed in the system, not necessarily when the problem was fixed.

## Next steps

- Exclude `Driver Self Report` requests and recompute the district medians. Check whether Homeless Encampment and Report Water Waste requests share the same source, which would give one cleaner rule than excluding by request type.
- Add request-source mix by district (app, phone, self-service) as a measure of how residents reach 311.
- Join census-tract demographics (ACS median income and race/ethnicity) using each request's latitude and longitude, and test whether response times differ by neighborhood within request type. The 311 data only records problems that someone reported, so any such result should be read as an association, not a cause.
- Switch Power BI to DirectQuery for a live dashboard and check whether `MEDIAN` still works there.
- Widen the date range, and add ranking and trend queries with CTEs and window functions.
