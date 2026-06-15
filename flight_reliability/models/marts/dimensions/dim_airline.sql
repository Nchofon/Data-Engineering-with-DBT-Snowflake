with airlines as (

    select * from {{ ref('stg_bts__airlines') }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['reporting_airline']) }} as airline_key,
        reporting_airline,
        iata_code_reporting_airline

    from airlines

)

select * from final