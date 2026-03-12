{{ config(
   materialized='table',
   unique_key='sk_tempo'
)}}

with stg as (
    select distinct
        hora_local,
        localtime_epoch,
        utc_offset
    from {{ ref('stg_weather_api__dados_clima') }}
    where hora_local is not null
)

select
    {{ dbt_utils.generate_surrogate_key(['hora_local']) }} as sk_tempo,
    hora_local as data_completa,
    localtime_epoch,
    extract(hour from hora_local) as hora,
    extract(day from hora_local) as dia,
    extract(month from hora_local) as mes,
    extract(year from hora_local) as ano,
    extract(dow from hora_local) as dia_semana,
    case extract(dow from hora_local)
        when 0 then 'Domingo'
        when 1 then 'Segunda'
        when 2 then 'Terça'
        when 3 then 'Quarta'
        when 4 then 'Quinta'
        when 5 then 'Sexta'
        when 6 then 'Sábado'
    end as nome_dia_semana,
    utc_offset
from stg