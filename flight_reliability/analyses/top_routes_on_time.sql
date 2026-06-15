-- Top routes by on-time arrival rate (min 1,000 flights per month)
select
    route_key,
    flight_year,
    flight_month,
    total_flights,
    round(on_time_arrival_rate * 100, 2) as on_time_arrival_pct
from {{ ref('mart_route_reliability') }}
where total_flights >= 1000
order by on_time_arrival_rate desc
limit 10
