"""
Extract: pull MyLA311 service requests from the LA open data API
and save them, unchanged, to a CSV in data/raw/.

Usage (from anywhere):
    python src/extract.py
"""

import csv
import os

import requests

URL = "https://data.lacity.org/resource/h73f-gn57.json"
START = "2025-01-01T00:00:00"   # included
END = "2025-04-01T00:00:00"     # NOT included
PAGE_SIZE = 10000

# Same columns, same order as raw.myla311_requests, minus `location`
# (latitude and longitude already carry it).
COLUMNS = [
    "srnumber", "createddate", "updateddate", "actiontaken", "owner",
    "requesttype", "status", "requestsource", "createdbyuserorganization",
    "mobileos", "anonymous", "assignto", "servicedate", "closeddate",
    "addressverified", "approximateaddress", "address", "housenumber",
    "direction", "streetname", "suffix", "zipcode", "latitude", "longitude",
    "tbmpage", "tbmcolumn", "tbmrow", "apc", "cd", "cdmember", "nc",
    "ncname", "policeprecinct",
]

# This file lives in src/, so the project root is one folder up.
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "data", "raw", "myla311_2025_q1.csv")


def fetch_page(offset):
    """Ask the API for one page of rows, starting `offset` rows in."""
    params = {
        "$where": f"createddate >= '{START}' AND createddate < '{END}'",
        "$order": "srnumber",       # stable sort, so pages never overlap
        "$limit": PAGE_SIZE,
        "$offset": offset,
    }
    response = requests.get(URL, params=params, timeout=(10, 600))  # 10s connect, 10m read
    response.raise_for_status()     # stop loudly on a 4xx/5xx error
    return response.json()


def main():
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)

    total = 0
    offset = 0
    with open(OUT_PATH, "w", newline="", encoding="utf-8") as f:
        # extrasaction="ignore" drops any field not in COLUMNS (e.g. location)
        writer = csv.DictWriter(f, fieldnames=COLUMNS, extrasaction="ignore")
        writer.writeheader()

        while True:
            rows = fetch_page(offset)
            if not rows:            # an empty page means we're past the end
                break
            writer.writerows(rows)
            total += len(rows)
            print(f"offset {offset}: got {len(rows)} rows (total {total})")
            offset += PAGE_SIZE

    print(f"Done. {total} rows written to {OUT_PATH}")


if __name__ == "__main__":
    main()