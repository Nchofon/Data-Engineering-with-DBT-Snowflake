-- Fail if fact rows reference airports missing from dim_airport
select
    facts.flight_event_id,
    facts.origin_airport_code,
    facts.dest_airport_code

from {{ ref('fct_flight_performance') }} as facts
left join {{ ref('dim_airport') }} as origin_airports
    on facts.origin_airport_code = origin_airports.airport_code
left join {{ ref('dim_airport') }} as dest_airports
    on facts.dest_airport_code = dest_airports.airport_code
where origin_airports.airport_key is null
   or dest_airports.airport_key is null