with date_spine as (

    {{
        dbt_utils.date_spine(
            datepart="day",
            start_date="cast('" ~ var('flight_start_date') ~ "' as date)",
            end_date="cast('" ~ var('flight_end_date') ~ "' as date)"
        )
    }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['date_day']) }} as date_key,
        date_day,
        year(date_day) as calendar_year,
        month(date_day) as calendar_month,
        day(date_day) as day_of_month,
        dayofweek(date_day) as day_of_week,
        dayname(date_day) as day_name,
        monthname(date_day) as month_name,
        quarter(date_day) as calendar_quarter

    from date_spine

)

select * from final