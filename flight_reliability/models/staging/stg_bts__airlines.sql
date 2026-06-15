with flights as (

    select * from {{ ref('stg_bts__flights') }}

),

airlines as (

    select distinct
        reporting_airline,
        iata_code_reporting_airline

    from flights

)

select * from airlines
