with facts as (

    select * from {{ ref('fct_flight_performance') }}

),

aggregated as (

    select
        flight_year,
        flight_month,
        route_key,
        origin_airport_code,
        dest_airport_code,
        count(*) as total_flights,
        avg(arr_delay_minutes) as avg_arr_delay_minutes,
        avg(case when not is_delayed_arrival then 1 else 0 end) as on_time_arrival_rate,
        avg(case when primary_delay_cause = 'weather' then 1 else 0 end) as weather_delay_share,
        avg(case when primary_delay_cause = 'carrier' then 1 else 0 end) as carrier_delay_share,
        avg(case when primary_delay_cause = 'nas' then 1 else 0 end) as nas_delay_share

    from facts
    group by 1, 2, 3, 4, 5

)

select * from aggregated