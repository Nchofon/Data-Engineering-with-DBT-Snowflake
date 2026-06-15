with facts as (

    select * from {{ ref('fct_flight_performance') }}

),

aggregated as (

    select
        flight_year,
        flight_month,
        reporting_airline,
        count(*) as total_flights,
        avg(dep_delay_minutes) as avg_dep_delay_minutes,
        avg(arr_delay_minutes) as avg_arr_delay_minutes,
        avg(case when not is_delayed_departure then 1 else 0 end) as on_time_departure_rate,
        avg(case when not is_delayed_arrival then 1 else 0 end) as on_time_arrival_rate,
        avg(case when is_delayed_departure then 1 else 0 end) as delayed_departure_rate,
        avg(case when is_delayed_arrival then 1 else 0 end) as delayed_arrival_rate

    from facts
    group by 1, 2, 3

)

select * from aggregated
