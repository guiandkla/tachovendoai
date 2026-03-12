{{ config(
   materialized='table',
   unique_key='sk_medicao'
)}}

with stg as (
    select *
    from {{ ref('stg_weather_api__dados_clima') }}
),

joins as (
    select
        stg.id,
        stg.cidade,
        stg.hora_local,
        stg.codigo_clima,
        
        -- Chaves surrogate
        dim_cidade.sk_cidade,
        dim_tempo.sk_tempo,
        dim_condicao.sk_condicao,
        
        -- Medidas
        stg.temperatura,
        stg.sensacao_termica,
        stg.velocidade_do_vento,
        stg.direcao_vento,
        stg.grau_vento,
        stg.pressao_atmosferica,
        stg.precipitacao,
        stg.umidade,
        stg.cobertura_nuvens,
        stg.indice_uv,
        stg.visibilidade
        
    from stg
    left join {{ ref('dim_cidade') }} dim_cidade
        on stg.cidade = dim_cidade.nome_cidade
        and stg.regiao = dim_cidade.regiao
        and stg.pais = dim_cidade.pais
    left join {{ ref('dim_tempo') }} dim_tempo
        on stg.hora_local = dim_tempo.data_completa
    left join {{ ref('dim_condicao_climatica') }} dim_condicao
        on stg.codigo_clima = dim_condicao.codigo_clima
        and stg.descricao_meteorologica = dim_condicao.descricao_meteorologica
)

select
    {{ dbt_utils.generate_surrogate_key(['id', 'hora_local']) }} as sk_medicao,
    sk_cidade,
    sk_tempo,
    sk_condicao,
    temperatura,
    sensacao_termica,
    velocidade_do_vento,
    grau_vento,
    pressao_atmosferica,
    precipitacao,
    umidade,
    cobertura_nuvens,
    indice_uv,
    visibilidade,
    current_timestamp as data_carregamento
from joins