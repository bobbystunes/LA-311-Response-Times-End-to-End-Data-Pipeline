-- Clean layer: real types plus a computed duration.
-- Blank CSV fields were loaded as NULL, so the casts below are safe and NULLs stay NULL.

CREATE SCHEMA IF NOT EXISTS clean;

DROP TABLE IF EXISTS clean.requests CASCADE;

CREATE TABLE clean.requests AS
SELECT
    srnumber,
    createddate::timestamp   AS created_at,
    closeddate::timestamp    AS closed_at,
    servicedate::date        AS service_date,
    requesttype              AS request_type,
    cd::int                  AS council_district,
    EXTRACT(EPOCH FROM (closeddate::timestamp - createddate::timestamp)) / 3600.0 AS hours_to_close
FROM raw.myla311_requests;

-- Checks: expect 369,819 rows, 0 negative durations.
SELECT count(*) FROM clean.requests;

SELECT
    count(*) FILTER (WHERE hours_to_close IS NULL) AS still_open,
    count(*) FILTER (WHERE hours_to_close = 0)     AS zero_duration,
    count(*) FILTER (WHERE hours_to_close < 0)     AS negative
FROM clean.requests;
