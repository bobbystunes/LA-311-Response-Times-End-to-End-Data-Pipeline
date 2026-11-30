-- Raw landing layer: data exactly as extracted, every column TEXT so a load can never fail on a bad value.
-- Column order matches COLUMNS in src/extract.py (33 columns; the API's `location` field is dropped
-- because latitude and longitude already carry it).

CREATE SCHEMA IF NOT EXISTS raw;

CREATE TABLE IF NOT EXISTS raw.myla311_requests (
    srnumber                  TEXT,
    createddate               TEXT,
    updateddate               TEXT,
    actiontaken               TEXT,
    owner                     TEXT,
    requesttype               TEXT,
    status                    TEXT,
    requestsource             TEXT,
    createdbyuserorganization TEXT,
    mobileos                  TEXT,
    anonymous                 TEXT,
    assignto                  TEXT,
    servicedate               TEXT,
    closeddate                TEXT,
    addressverified           TEXT,
    approximateaddress        TEXT,
    address                   TEXT,
    housenumber               TEXT,
    direction                 TEXT,
    streetname                TEXT,
    suffix                    TEXT,
    zipcode                   TEXT,
    latitude                  TEXT,
    longitude                 TEXT,
    tbmpage                   TEXT,
    tbmcolumn                 TEXT,
    tbmrow                    TEXT,
    apc                       TEXT,
    cd                        TEXT,
    cdmember                  TEXT,
    nc                        TEXT,
    ncname                    TEXT,
    policeprecinct            TEXT
);
