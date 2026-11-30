"""
Load: copy the extracted CSV into raw.myla311_requests using COPY.
Password comes from the PGPASSWORD environment variable, never from this file.
"""

import csv
import os

import psycopg2

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CSV_PATH = os.path.join(ROOT, "data", "raw", "myla311_2025_q1.csv")

TABLE = "raw.myla311_requests"


def main():
    # Read the header row so the column list always matches the file.
    with open(CSV_PATH, newline="", encoding="utf-8") as f:
        columns = next(csv.reader(f))

    conn = psycopg2.connect(
        host="localhost",
        port=5432,
        dbname="la311",
        user="postgres",
        password=os.environ["PGPASSWORD"],
    )

    with conn, conn.cursor() as cur:
        cur.execute(f"TRUNCATE {TABLE}")

        copy_sql = f"COPY {TABLE} ({', '.join(columns)}) FROM STDIN WITH (FORMAT csv, HEADER true)"
        with open(CSV_PATH, encoding="utf-8") as f:
            cur.copy_expert(copy_sql, f)

        cur.execute(f"SELECT count(*) FROM {TABLE}")
        print(f"Loaded {cur.fetchone()[0]} rows into {TABLE}")

    conn.close()


if __name__ == "__main__":
    main()