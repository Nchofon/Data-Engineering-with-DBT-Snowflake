# flight_reliability (dbt project)

Snowflake transformations for the [Flight Reliability Analytics Pipeline](../README.md).

## Quick start

```bash
# from repo root — load credentials first (see main README)
cd flight_reliability
dbt deps
dbt build
```

Full setup, architecture, and portfolio context: **[../README.md](../README.md)**.

## Layout

| Folder | Layer | Models |
|--------|-------|--------|
| `models/staging/` | Silver | `stg_bts__flights`, `stg_bts__airlines`, `stg_bts__airports` |
| `models/intermediate/` | Silver | `int_flight_events` |
| `models/marts/dimensions/` | Gold | `dim_date`, `dim_airline`, `dim_airport` |
| `models/marts/facts/` | Gold | `fct_flight_performance` (incremental) |
| `models/marts/analytics/` | Gold | carrier, route, and airport reliability marts |
| `tests/` | — | Custom singular data quality tests |
| `analyses/` | — | Sample insight queries |

Built objects land in `SILVER` (staging/intermediate) and `GOLD` (marts).

Use **dbt Core 1.x** from the repo `.venv` for `dbt build` and `dbt docs generate` (dbt Fusion 2.0 does not support `docs generate`).
