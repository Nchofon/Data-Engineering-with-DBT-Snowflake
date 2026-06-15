select
    reporting_airline,
    flight_year,
    flight_month,
    delayed_departure_rate,
    delayed_arrival_rate

from {{ ref('mart_carrier_reliability') }}
where delayed_departure_rate < 0
   or delayed_departure_rate > 1
   or delayed_arrival_rate < 0
   or delayed_arrival_rate > 1