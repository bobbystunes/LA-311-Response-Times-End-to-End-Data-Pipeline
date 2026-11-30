-- Row-level view used for analysis and for Power BI.
-- Excludes: requests with no district, still-open requests, and the two request types whose
-- "closed" time is effectively the same instant they were created (92% and 89% zero-duration).
-- Power BI computes MEDIAN itself from these rows, because medians cannot be averaged.

CREATE OR REPLACE VIEW clean.response_times AS
SELECT
    srnumber,
    created_at,
    closed_at,
    request_type,
    council_district,
    hours_to_close
FROM clean.requests
WHERE council_district IS NOT NULL
  AND request_type NOT IN ('Homeless Encampment', 'Report Water Waste')
  AND hours_to_close IS NOT NULL;

-- Check: expect 334,284 rows.
SELECT count(*) FROM clean.response_times;
