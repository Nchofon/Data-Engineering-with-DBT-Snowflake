with flights as (

    select * from {{ ref('stg_bts__flights') }}

),

enriched as (

    select
        {{ dbt_utils.generate_surrogate_key([
            'flight_date',
            'reporting_airline',
            'flight_number',
            'origin_airport_code',
            'dest_airport_code',
            'scheduled_dep_time'
        ]) }} as flight_event_id,
        flight_year,
        flight_month,
        flight_date,
        reporting_airline,
        iata_code_reporting_airline,
        flight_number,
        tail_number,
        origin_airport_code,
        dest_airport_code,
        origin_city_name,
        dest_city_name,
        scheduled_dep_time,
        actual_dep_time,
        dep_delay,
        dep_delay_minutes,
        scheduled_arr_time,
        actual_arr_time,
        arr_delay,
        arr_delay_minutes,
        carrier_delay_minutes,
        weather_delay_minutes,
        nas_delay_minutes,
        late_aircraft_delay_minutes,
        distance_miles,
        air_time_minutes,
        origin_airport_code || '-' || dest_airport_code as route_key,
        coalesce(dep_delay_minutes, 0) > 15 as is_delayed_departure,
        coalesce(arr_delay_minutes, 0) > 15 as is_delayed_arrival,
        coalesce(dep_delay_minutes, 0) as total_dep_delay_minutes,
        coalesce(arr_delay_minutes, 0) as total_arr_delay_minutes,
        coalesce(carrier_delay_minutes, 0)
            + coalesce(weather_delay_minutes, 0)
            + coalesce(nas_delay_minutes, 0)
            + coalesce(late_aircraft_delay_minutes, 0) as total_reported_delay_minutes,
        case
            when coalesce(weather_delay_minutes, 0) >= coalesce(carrier_delay_minutes, 0)
                 and coalesce(weather_delay_minutes, 0) >= coalesce(nas_delay_minutes, 0)
                 and coalesce(weather_delay_minutes, 0) >= coalesce(late_aircraft_delay_minutes, 0)
                then 'weather'
            when coalesce(nas_delay_minutes, 0) >= coalesce(carrier_delay_minutes, 0)
                 and coalesce(nas_delay_minutes, 0) >= coalesce(late_aircraft_delay_minutes, 0)
                then 'nas'
            when coalesce(late_aircraft_delay_minutes, 0) >= coalesce(carrier_delay_minutes, 0)
                then 'late_aircraft'
            when coalesce(carrier_delay_minutes, 0) > 0
                then 'carrier'
            else 'none'
        end as primary_delay_cause,
        source_file,
        loaded_at

    from flights

)

select * from enriched