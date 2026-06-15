-- Guard against load anomalies (too few or too many flights per month)
select
    flight_year,
    flight_month,
    count(*) as flight_count

from {{ ref('fct_flight_performance') }}
group by 1, 2
having count(*) < 10000
    or count(*) > 1000000