with flights as (

    select * from {{ ref('stg_bts__flights') }}

),

origins as (

    select distinct
        origin_airport_code as airport_code,
        origin_city_name as city_name

    from flights

),

destinations as (

    select distinct
        dest_airport_code as airport_code,
        dest_city_name as city_name

    from flights

),

unioned as (

    select * from origins
    union
    select * from destinations

),

deduped as (

    select
        airport_code,
        max(city_name) as city_name

    from unioned
    group by 1

)

select * from deduped