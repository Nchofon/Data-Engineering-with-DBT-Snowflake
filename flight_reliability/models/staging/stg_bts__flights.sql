with source as (

    select * from {{ source('bts', 'bts_flight_performance') }}

),

renamed as (

    select
        try_to_number(YEAR) as flight_year,
        try_to_number(MONTH) as flight_month,
        coalesce(
            try_to_date(FLIGHTDATE, 'YYYYMMDD'),
            try_to_date(FLIGHTDATE, 'YYYY-MM-DD')
        ) as flight_date,
        upper(trim(IATA_CODE_MARKETING_AIRLINE)) as reporting_airline,
        upper(trim(IATA_CODE_MARKETING_AIRLINE)) as iata_code_reporting_airline,
        upper(trim(FLIGHT_NUMBER_MARKETING_AIRLINE)) as flight_number,
        upper(trim(TAIL_NUMBER)) as tail_number,
        upper(trim(ORIGIN)) as origin_airport_code,
        upper(trim(DEST)) as dest_airport_code,
        trim(ORIGINCITYNAME) as origin_city_name,
        trim(DESTCITYNAME) as dest_city_name,
        trim(CRSDEPTIME) as scheduled_dep_time,
        trim(DEPTIME) as actual_dep_time,
        try_to_number(DEPDELAY) as dep_delay,
        try_to_number(DEPDELAYMINUTES) as dep_delay_minutes,
        trim(CRSARRTIME) as scheduled_arr_time,
        trim(ARRTIME) as actual_arr_time,
        try_to_number(ARRDELAY) as arr_delay,
        try_to_number(ARRDELAYMINUTES) as arr_delay_minutes,
        try_to_number(CANCELLED) as is_cancelled_raw,
        try_to_number(DIVERTED) as is_diverted_raw,
        try_to_number(CARRIERDELAY) as carrier_delay_minutes,
        try_to_number(WEATHERDELAY) as weather_delay_minutes,
        try_to_number(NASDELAY) as nas_delay_minutes,
        try_to_number(LATEAIRCRAFTDELAY) as late_aircraft_delay_minutes,
        try_to_number(DISTANCE) as distance_miles,
        try_to_number(AIRTIME) as air_time_minutes,
        source_file,
        loaded_at

    from source

),

filtered as (

    select *
    from renamed
    where flight_date is not null
      and reporting_airline is not null
      and origin_airport_code is not null
      and dest_airport_code is not null
      and coalesce(is_cancelled_raw, 0) = 0
      and coalesce(is_diverted_raw, 0) = 0
      and flight_date between '{{ var("flight_start_date") }}' and '{{ var("flight_end_date") }}'

)

select * from filtered