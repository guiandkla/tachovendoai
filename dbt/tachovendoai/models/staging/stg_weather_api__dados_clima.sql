{{ config(
   materialized='table',
   unique_key='id'
)}}

with source as (
   select *
   from {{ source('dev', 'raw_dados_meteorologicos') }}
),

deduplicar as (
    select
        *,
        row_number() over(
            partition by cidade, hora_local 
            order by data_de_inclusao desc
        ) as nl
    from source
)

select
    id,
    -- Dimensão Cidade
    cidade,
    regiao,
    pais,
    latitude,
    longitude,
    timezone_id,
    
    -- Dimensão Tempo
    hora_local,
    localtime_epoch,
    utc_offset,
    
    -- Dimensão Condição Climática
    codigo_clima,
    descricao_meteorologica,
    
    -- Medidas (Fato)
    temperatura,
    sensacao_termica,
    velocidade_do_vento,
    direcao_vento,
    grau_vento,
    pressao_atmosferica,
    precipitacao,
    umidade,
    cobertura_nuvens,
    indice_uv,
    visibilidade,
    
    -- Metadados
    data_de_inclusao,
    (data_de_inclusao + (utc_offset || ' hours')::interval) as horario_de_inclusao

from deduplicar
where nl = 1