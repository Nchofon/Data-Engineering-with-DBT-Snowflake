import argparse
import os
from pathlib import Path
from urllib.request import urlopen
import zipfile

from dotenv import load_dotenv
import snowflake.connector

ROOT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT_DIR / "data" / "raw"
DATASET_PREFIX = "On_Time_Marketing_Carrier_On_Time_Performance_Beginning_January_2018"
STAGE_NAME = "BTS_STAGE"
TABLE_NAME = "BTS_FLIGHT_PERFORMANCE"
COLUMNS = [
    "Year", "Month", "FlightDate",
    "IATA_Code_Marketing_Airline",
    "Origin", "Dest",
    "CRSDepTime", "DepTime", "DepDelay", "DepDelayMinutes",
    "CRSArrTime", "ArrTime", "ArrDelay", "ArrDelayMinutes",
    "Cancelled", "Diverted",
    "CarrierDelay", "WeatherDelay", "NASDelay", "LateAircraftDelay",
    "Distance", "AirTime",
    "Flight_Number_Marketing_Airline", "Tail_Number",
    "OriginCityName", "DestCityName",
]

# 1-indexed positions in the BTS Marketing Carrier CSV export
CSV_POSITIONS = {
    "Year": 1,
    "Month": 3,
    "FlightDate": 6,
    "IATA_Code_Marketing_Airline": 10,
    "Origin": 24,
    "Dest": 33,
    "CRSDepTime": 39,
    "DepTime": 40,
    "DepDelay": 41,
    "DepDelayMinutes": 42,
    "CRSArrTime": 50,
    "ArrTime": 51,
    "ArrDelay": 52,
    "ArrDelayMinutes": 53,
    "Cancelled": 57,
    "Diverted": 59,
    "CarrierDelay": 66,
    "WeatherDelay": 67,
    "NASDelay": 68,
    "LateAircraftDelay": 70,
    "Distance": 64,
    "AirTime": 62,
    "Flight_Number_Marketing_Airline": 11,
    "Tail_Number": 19,
    "OriginCityName": 25,
    "DestCityName": 34,
}


def get_connection():
    load_dotenv(ROOT_DIR / ".env")
    required = ["SNOWFLAKE_ACCOUNT", "SNOWFLAKE_USER", "SNOWFLAKE_PASSWORD"]
    missing = [key for key in required if not os.getenv(key)]
    if missing:
        raise RuntimeError(f"Missing env vars: {', '.join(missing)}")
    return snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        password=os.environ["SNOWFLAKE_PASSWORD"],
        role=os.getenv("SNOWFLAKE_ROLE", "ACCOUNTADMIN"),
        warehouse=os.getenv("SNOWFLAKE_WAREHOUSE", "DBT_WH"),
        database=os.getenv("SNOWFLAKE_DATABASE", "FLIGHT_RELIABILITY"),
        schema="RAW",
    )

def download_month(year: int, month: int) -> Path:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    zip_path = DATA_DIR / f"bts_otp_{year}_{month:02d}.zip"
    if zip_path.exists():
        print(f"Already downloaded: {zip_path.name}")
        return zip_path
    url = (
        "https://transtats.bts.gov/PREZIP/"
        f"{DATASET_PREFIX}_{year}_{month}.zip"
    )
    print(f"Downloading {url}")
    with urlopen(url, timeout=120) as response:
        zip_path.write_bytes(response.read())
    return zip_path

def extract_csv(zip_path: Path) -> Path:
    csv_path = zip_path.with_suffix(".csv")
    if csv_path.exists():
        print(f"Already extracted: {csv_path.name}")
        return csv_path
    with zipfile.ZipFile(zip_path) as archive:
        csv_files = [name for name in archive.namelist() if name.lower().endswith(".csv")]
        if not csv_files:
            raise RuntimeError(f"No CSV found in {zip_path}")
        with archive.open(csv_files[0]) as source, open(csv_path, "wb") as target:
            target.write(source.read())
    return csv_path

def setup_objects(cursor):
    cursor.execute("CREATE DATABASE IF NOT EXISTS FLIGHT_RELIABILITY")
    cursor.execute("CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.RAW")
    cursor.execute("CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.SILVER")
    cursor.execute("CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.GOLD")
    cursor.execute(
        """
        CREATE WAREHOUSE IF NOT EXISTS DBT_WH
            WITH WAREHOUSE_SIZE = 'XSMALL'
            AUTO_SUSPEND = 60
            AUTO_RESUME = TRUE
            INITIALLY_SUSPENDED = TRUE
        """
    )
    cursor.execute("USE DATABASE FLIGHT_RELIABILITY")
    cursor.execute("USE SCHEMA RAW")
    cursor.execute(f"CREATE STAGE IF NOT EXISTS {STAGE_NAME}")

    column_defs = ", ".join(f"{col} VARCHAR" for col in COLUMNS)
    cursor.execute(
        f"""
        CREATE TABLE IF NOT EXISTS {TABLE_NAME} (
            {column_defs},
            loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
            source_file VARCHAR
        )
        """
    )
    cursor.execute(
        """
        CREATE TABLE IF NOT EXISTS BTS_LOAD_LOG (
            source_file VARCHAR PRIMARY KEY,
            year NUMBER,
            month NUMBER,
            rows_loaded NUMBER,
            loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
        )
        """
    )

def month_already_loaded(cursor, source_file: str) -> bool:
    cursor.execute(
        "SELECT 1 FROM BTS_LOAD_LOG WHERE source_file = %s",
        (source_file,),
    )
    return cursor.fetchone() is not None

def load_csv(cursor, csv_path: Path, year: int, month: int):
    source_file = csv_path.name

    if month_already_loaded(cursor, source_file):
        print(f"Skipping {source_file} — already in BTS_LOAD_LOG")
        return

    stage_path = f"@{STAGE_NAME}/{source_file}"

    # Upload local CSV to Snowflake stage
    file_url = csv_path.resolve().as_posix()
    cursor.execute(
        f"PUT 'file://{file_url}' {stage_path} AUTO_COMPRESS=TRUE OVERWRITE=TRUE"
    )

    column_list = ", ".join(COLUMNS)
    select_exprs = [f"${CSV_POSITIONS[col]}" for col in COLUMNS]
    select_exprs.append(f"'{source_file}'")

    cursor.execute(
        f"""
        COPY INTO {TABLE_NAME} ({column_list}, source_file)
        FROM (
            SELECT
                {", ".join(select_exprs)}
            FROM {stage_path}
        )
        FILE_FORMAT = (
            TYPE = CSV
            FIELD_OPTIONALLY_ENCLOSED_BY = '"'
            SKIP_HEADER = 1
            NULL_IF = ('', 'NA', 'NULL')
        )
        ON_ERROR = 'ABORT_STATEMENT'
        """
    )

    cursor.execute(
        f"SELECT COUNT(*) FROM {TABLE_NAME} WHERE source_file = %s",
        (source_file,),
    )
    rows_loaded = cursor.fetchone()[0]
    if rows_loaded == 0:
        cursor.execute(f"SELECT COUNT(*) FROM {TABLE_NAME}")
        rows_loaded = cursor.fetchone()[0]

    cursor.execute(
        """
        INSERT INTO BTS_LOAD_LOG (source_file, year, month, rows_loaded)
        VALUES (%s, %s, %s, %s)
        """,
        (source_file, year, month, rows_loaded),
    )

    print(f"Loaded {rows_loaded:,} rows from {source_file}")

def ingest(year: int, months: list[int]):
    conn = get_connection()
    try:
        cursor = conn.cursor()
        setup_objects(cursor)

        for month in months:
            zip_path = download_month(year, month)
            csv_path = extract_csv(zip_path)
            load_csv(cursor, csv_path, year, month)

        conn.commit()
    finally:
        conn.close()


def parse_args():
    parser = argparse.ArgumentParser(description="Load BTS OTP data into Snowflake RAW.")
    parser.add_argument("--year", type=int, default=2023)
    parser.add_argument("--months", type=int, nargs="+", default=[1])
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()
    ingest(args.year, args.months)