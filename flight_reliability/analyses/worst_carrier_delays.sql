-- Airlines with highest departure delay rates
select
    reporting_airline,
    flight_year,
    flight_month,
    total_flights,
    round(delayed_departure_rate * 100, 2) as delayed_dep_pct,
    round(avg_dep_delay_minutes, 1) as avg_dep_delay_min
from {{ ref('mart_carrier_reliability') }}
order by delayed_departure_rate desc
limit 10
