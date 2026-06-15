with airports as (

    select * from {{ ref('stg_bts__airports') }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['airport_code']) }} as airport_key,
        airport_code,
        city_name

    from airports

)

select * from final