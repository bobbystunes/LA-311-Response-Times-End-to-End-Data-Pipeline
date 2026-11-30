-- Analysis queries behind the README findings.

-- 1. Where do the same-second closes come from?
SELECT
    request_type,
    count(*)                                   AS requests,
    count(*) FILTER (WHERE hours_to_close = 0) AS zero_duration,
    round(100.0 * count(*) FILTER (WHERE hours_to_close = 0) / count(*), 1) AS pct_zero
FROM clean.requests
GROUP BY request_type
ORDER BY zero_duration DESC;

-- 2. Median hours to close by council district, all request types.
SELECT
    council_district,
    count(*) AS requests,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close) AS median_hours
FROM clean.response_times
GROUP BY council_district
ORDER BY median_hours;

-- 3. The same comparison inside one request type (Bulky Items).
SELECT
    council_district,
    count(*) AS requests,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close) AS median_hours
FROM clean.response_times
WHERE request_type = 'Bulky Items'
GROUP BY council_district
ORDER BY median_hours;

-- 4. Request mix by district.
SELECT
    council_district,
    count(*) AS requests,
    round(100.0 * count(*) FILTER (WHERE request_type = 'Bulky Items')             / count(*), 1) AS pct_bulky,
    round(100.0 * count(*) FILTER (WHERE request_type = 'Graffiti Removal')        / count(*), 1) AS pct_graffiti,
    round(100.0 * count(*) FILTER (WHERE request_type = 'Illegal Dumping Pickup')  / count(*), 1) AS pct_dumping
FROM clean.response_times
GROUP BY council_district
ORDER BY council_district;

-- 5. Medians for the three biggest types, side by side.
SELECT
    council_district,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close)
        FILTER (WHERE request_type = 'Bulky Items')            AS bulky,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close)
        FILTER (WHERE request_type = 'Graffiti Removal')       AS graffiti,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close)
        FILTER (WHERE request_type = 'Illegal Dumping Pickup') AS dumping
FROM clean.response_times
GROUP BY council_district
ORDER BY council_district;

-- 6. Graffiti: share closed within an hour, and the median for the rest.
SELECT
    council_district,
    count(*) AS graffiti_requests,
    round(100.0 * count(*) FILTER (WHERE hours_to_close < 1) / count(*), 1) AS pct_under_1h,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hours_to_close)
        FILTER (WHERE hours_to_close >= 1) AS median_if_1h_plus
FROM clean.response_times
WHERE request_type = 'Graffiti Removal'
GROUP BY council_district
ORDER BY council_district;

-- 7. What distinguishes the quick graffiti closes? (finding: requestsource = 'Driver Self Report')
SELECT
    (c.hours_to_close < 1) AS under_1h,
    r.requestsource,
    r.actiontaken,
    r.owner,
    count(*) AS n
FROM clean.requests c
JOIN raw.myla311_requests r USING (srnumber)
WHERE c.request_type = 'Graffiti Removal'
  AND c.hours_to_close IS NOT NULL
GROUP BY 1, 2, 3, 4
ORDER BY n DESC
LIMIT 20;
