{{ config(
   materialized='table',
   unique_key='sk_cidade'
)}}

with stg as (
    select distinct
        cidade,
        regiao,
        pais,
        latitude,
        longitude,
        timezone_id
    from {{ ref('stg_weather_api__dados_clima') }}
    where cidade is not null
)

select
    {{ dbt_utils.generate_surrogate_key(['cidade', 'pais', 'regiao']) }} as sk_cidade,
    cidade as nome_cidade,
    regiao,
    pais,
    latitude,
    longitude,
    timezone_id,
    current_timestamp as data_carregamento
from stg