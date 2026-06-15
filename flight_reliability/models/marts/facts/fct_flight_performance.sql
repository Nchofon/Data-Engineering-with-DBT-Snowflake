{{
    config(
        materialized='incremental',
        unique_key='flight_event_id',
        incremental_strategy='merge'
    )
}}

-- with events as (

--     select * from {{ ref('int_flight_events') }}

-- ),

with events as (

    select * from {{ ref('int_flight_events') }}

    {% if is_incremental() %}
        where flight_date > (select coalesce(max(flight_date), '1900-01-01') from {{ this }})
    {% endif %}

),


dates as (

    select * from {{ ref('dim_date') }}

),

airlines as (

    select * from {{ ref('dim_airline') }}

),

airports as (

    select * from {{ ref('dim_airport') }}

),

final as (

    select
        events.flight_event_id,
        dates.date_key,
        airlines.airline_key,
        origin_airports.airport_key as origin_airport_key,
        dest_airports.airport_key as dest_airport_key,
        events.flight_date,
        events.flight_year,
        events.flight_month,
        events.reporting_airline,
        events.flight_number,
        events.tail_number,
        events.origin_airport_code,
        events.dest_airport_code,
        events.route_key,
        events.scheduled_dep_time,
        events.actual_dep_time,
        events.scheduled_arr_time,
        events.actual_arr_time,
        events.dep_delay_minutes,
        events.arr_delay_minutes,
        events.total_dep_delay_minutes,
        events.total_arr_delay_minutes,
        events.total_reported_delay_minutes,
        events.carrier_delay_minutes,
        events.weather_delay_minutes,
        events.nas_delay_minutes,
        events.late_aircraft_delay_minutes,
        events.distance_miles,
        events.air_time_minutes,
        events.is_delayed_departure,
        events.is_delayed_arrival,
        events.primary_delay_cause,
        events.source_file,
        events.loaded_at

    from events
    inner join dates
        on events.flight_date = dates.date_day
    inner join airlines
        on events.reporting_airline = airlines.reporting_airline
    inner join airports as origin_airports
        on events.origin_airport_code = origin_airports.airport_code
    inner join airports as dest_airports
        on events.dest_airport_code = dest_airports.airport_code

)

select * from final