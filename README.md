# Flight Reliability Analytics Pipeline

A portfolio analytics engineering project that transforms **U.S. Bureau of Transportation Statistics (BTS) On-Time Performance** data into governed reliability metrics using **Python ELT**, **Snowflake**, and **dbt** with medallion architecture.

Built to demonstrate warehouse modeling, tested transformations, operational performance analytics, and scalable incremental pipelines.

## Problem

Airlines and logistics operators need reliable, route-level performance metrics to understand delays, root causes, and operational bottlenecks. This project mirrors the same analytical patterns used for **delivery performance** — on-time rates, delay distributions, and reliability by route and operator — applied to U.S. domestic flight data.

## Architecture

```mermaid
flowchart LR
  subgraph ingest [Python ingest]
    BTS[BTS PREZIP CSVs]
    Py[ingest_bts.py]
  end

  subgraph bronze [Bronze RAW]
    Raw[RAW.BTS_FLIGHT_PERFORMANCE]
  end

  subgraph silver [Silver dbt]
    Stg[stg_bts__flights]
    StgAir[stg_bts__airlines]
    StgApt[stg_bts__airports]
    Int[int_flight_events]
  end

  subgraph gold_layer [Gold dbt]
    Dims[dim_date / dim_airline / dim_airport]
    Fact[fct_flight_performance]
    Marts[analytics marts]
  end

  BTS --> Py --> Raw --> Stg --> Int --> Fact
  Stg --> StgAir
  Stg --> StgApt
  Dims --> Fact --> Marts
```

| Layer | Snowflake schema | Contents |
|-------|------------------|----------|
| Bronze | `RAW` | Raw BTS CSV loads via Python `COPY INTO` |
| Silver | `SILVER` | Staging + intermediate dbt models |
| Gold | `GOLD` | Dimensions, facts, analytics marts |

`setup_snowflake.sql` creates `RAW`, `SILVER`, and `GOLD`. The `generate_schema_name` macro maps `+schema: silver` and `+schema: gold` in `dbt_project.yml` directly to those schemas (profile `schema: dev` is only a fallback for models without a custom schema).

## Tech stack

| Component | Tool |
|-----------|------|
| Warehouse | Snowflake |
| Transform | dbt Core 1.x + `dbt-snowflake` + `dbt_utils` (use project `.venv`; Fusion 2.0 does not support `dbt docs generate`) |
| Ingest | Python (`snowflake-connector-python`) |
| Source data | [BTS Marketing Carrier On-Time Performance](https://transtats.bts.gov/PREZIP/) |

## Branch tour

Each branch is an incremental milestone you can reference in interviews:

| Branch | Deliverable | Skill demonstrated |
|--------|-------------|-------------------|
| `01_project-scaffold` | dbt project + Snowflake profile | Project setup |
| `02_bronze-ingestion` | `ingest_bts.py` + `sources.yml` | Python ELT |
| `03_silver-staging` | Staging models + schema tests | dbt staging patterns |
| `04_silver-intermediate` | `int_flight_events` | Business logic layering |
| `05_gold-dimensions` | `dim_date`, `dim_airline`, `dim_airport` | Dimensional modeling |
| `06_gold-facts` | `fct_flight_performance` | Star schema fact design |
| `07_incremental-models` | Incremental merge on fact table | Scalable ELT |
| `08_data-quality` | Expanded tests + custom singular tests | Data quality governance |
| `09_gold-analytics-marts` | Carrier/route/airport KPI marts | Operational analytics |
| `10_portfolio-polish` | README, docs, sample analyses | Portfolio presentation |

## Setup

### Prerequisites

- Python 3.10+
- Snowflake trial or dev account
- Git

### 1. Clone and install

```bash
git clone https://github.com/Nchofon/Data-Engineering-with-DBT.git
cd Data-Engineering-with-DBT

python -m venv .venv
source .venv/Scripts/activate          # Git Bash on Windows
pip install -r requirements.txt
```

### 2. Configure credentials

```bash
cp .env.example .env                   # fill in Snowflake values
mkdir -p ~/.dbt
cp profiles.yml.example ~/.dbt/profiles.yml
```

On PowerShell:

```powershell
Copy-Item .env.example .env
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.dbt"
Copy-Item profiles.yml.example "$env:USERPROFILE\.dbt\profiles.yml"
```

Load env vars each terminal session (Git Bash):

```bash
set -a && source .env && set +a
```

On PowerShell:

```powershell
Get-Content .env | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]+)=(.*)$') { Set-Item -Path "env:$($matches[1].Trim())" -Value $matches[2].Trim() }
}
```

### 3. Create Snowflake objects

Run once in Snowflake Worksheets:

```sql
-- scripts/setup_snowflake.sql
CREATE DATABASE IF NOT EXISTS FLIGHT_RELIABILITY;
CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.RAW;
CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.SILVER;
CREATE SCHEMA IF NOT EXISTS FLIGHT_RELIABILITY.GOLD;
CREATE WAREHOUSE IF NOT EXISTS DBT_WH
    WITH WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;
```

### 4. Load bronze data

From the **repo root**:

```bash
python scripts/ingest_bts.py --year 2023 --months 1 2
```

Load all 12 months:

```bash
python scripts/ingest_bts.py --year 2023 --months 1 2 3 4 5 6 7 8 9 10 11 12
```

### 5. Run dbt

From the **dbt project directory**:

```bash
cd flight_reliability
dbt deps
dbt debug
dbt build
```

Incremental demo (after loading a new month):

```bash
cd ..                                    # back to repo root for ingest
python scripts/ingest_bts.py --year 2023 --months 3
cd flight_reliability
dbt build --select fct_flight_performance+
```

### 6. View documentation

Still inside `flight_reliability/` (use **dbt Core from the project venv**, not a global Fusion install):

```bash
source ../.venv/Scripts/activate   # Git Bash on Windows
dbt --version                      # should show Core 1.11.x, not 2.0.0-alpha
dbt docs generate
dbt docs serve --port 8888
```

Open **http://localhost:8888** to explore the lineage graph. If the port is busy on Windows, try `--port 8581`.

## Project structure

```
Data-Engineering-with-DBT/
├── flight_reliability/          # dbt project
│   ├── models/
│   │   ├── staging/            # silver: cleanup from raw
│   │   ├── intermediate/       # silver: business logic
│   │   └── marts/
│   │       ├── dimensions/     # gold
│   │       ├── facts/          # gold
│   │       └── analytics/      # gold KPIs
│   ├── tests/                  # custom data quality tests
│   └── analyses/               # ad-hoc sample queries
├── scripts/
│   ├── ingest_bts.py           # bronze loader
│   └── setup_snowflake.sql
├── profiles.yml.example
├── .env.example
├── requirements.txt
└── README.md
```

## Models overview

| Model | Layer | Grain | Purpose |
|-------|-------|-------|---------|
| `stg_bts__flights` | Silver | Flight | Typed, filtered staging from raw BTS |
| `stg_bts__airlines` | Silver | Airline | Distinct carrier codes |
| `stg_bts__airports` | Silver | Airport | Distinct airport codes |
| `int_flight_events` | Silver | Flight | Delay flags, route keys, primary delay cause |
| `dim_date` | Gold | Day | Calendar dimension |
| `dim_airline` | Gold | Airline | Airline dimension |
| `dim_airport` | Gold | Airport | Airport dimension |
| `fct_flight_performance` | Gold | Flight | Star schema fact (incremental) |
| `mart_carrier_reliability` | Gold | Airline × month | On-time and delay KPIs by carrier |
| `mart_route_reliability` | Gold | Route × month | Route reliability and delay cause shares |
| `mart_airport_operations` | Gold | Airport × month | Departure performance by origin |

## Sample insights

Run these in Snowflake Worksheets against the analytics marts in `FLIGHT_RELIABILITY.GOLD`. The same queries live in `flight_reliability/analyses/` and compile with `dbt compile`.

**Top routes by on-time arrival rate** (minimum 1,000 flights per month):

```sql
USE DATABASE FLIGHT_RELIABILITY;
USE SCHEMA GOLD;

SELECT
    route_key,
    flight_year,
    flight_month,
    total_flights,
    ROUND(on_time_arrival_rate * 100, 2) AS on_time_arrival_pct,
    ROUND(weather_delay_share * 100, 2) AS weather_delay_pct
FROM mart_route_reliability
WHERE total_flights >= 1000
ORDER BY on_time_arrival_rate DESC
LIMIT 10;
```

**Airlines with highest departure delay rates:**

```sql
SELECT
    reporting_airline,
    flight_year,
    flight_month,
    total_flights,
    ROUND(delayed_departure_rate * 100, 2) AS delayed_dep_pct,
    ROUND(avg_dep_delay_minutes, 1) AS avg_dep_delay_min
FROM mart_carrier_reliability
ORDER BY delayed_departure_rate DESC
LIMIT 10;
```

**Airports with worst on-time departure performance:**

```sql
SELECT
    origin_airport_code,
    flight_year,
    flight_month,
    departing_flights,
    ROUND(on_time_departure_rate * 100, 2) AS on_time_dep_pct,
    ROUND(avg_dep_delay_minutes, 1) AS avg_dep_delay_min
FROM mart_airport_operations
WHERE departing_flights >= 500
ORDER BY on_time_departure_rate ASC
LIMIT 10;
```

## Data quality

| Test type | Examples |
|-----------|----------|
| Schema tests | `not_null`, `unique`, `relationships`, `accepted_values` |
| Expression tests | Delay minutes >= 0, rates between 0 and 1 |
| Custom singular tests | Orphan airports, monthly volume guards, mart rate bounds |

Run all tests:

```bash
cd flight_reliability && dbt test
```

## Skills demonstrated

| Skill area | How this project demonstrates it |
|------------|----------------------------------|
| Snowflake / warehouse modeling | RAW → SILVER → GOLD medallion + star schema |
| dbt + tested transformations | 11 models with 50+ schema and custom tests |
| Python ELT | Idempotent BTS download + position-mapped `COPY INTO` |
| Operational performance analytics | On-time rates, delay causes, route reliability |
| Data quality monitoring | Relationships, volume guards, rate bound tests |
| Scalable pipelines | Incremental `fct_flight_performance` with monthly loads |

## Future work

- GitHub Actions CI running `dbt build` on pull requests
- Expand to full 12-month 2023 history
- Workflow orchestration wrapping ingest + dbt
- Data observability and anomaly monitoring

## Related certification. 

[Data Engineering with DBT]([https://github.com/LinkedInLearning/data-engineering-with-data-build-tool-dbt-4458303](https://www.linkedin.com/learning/certificates/7849dee9c0bd8bcb4ce4a625eff304d9598dca700ce26214ba54984b9473c2a7?u=42257553)).
