-- Origin airports with lowest on-time departure rates
select
    origin_airport_code,
    flight_year,
    flight_month,
    departing_flights,
    round(on_time_departure_rate * 100, 2) as on_time_dep_pct,
    round(avg_dep_delay_minutes, 1) as avg_dep_delay_min
from {{ ref('mart_airport_operations') }}
where departing_flights >= 500
order by on_time_departure_rate asc
limit 10
