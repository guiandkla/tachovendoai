{{ config(
   materialized='table'
)}}

select
    dim_cidade.nome_cidade,
    dim_cidade.pais,
    dim_tempo.ano,
    dim_tempo.mes,
    dim_condicao.categoria_clima,
    round(avg(fato.temperatura), 1) as temperatura_media,
    round(avg(fato.sensacao_termica), 1) as sensacao_termica_media,
    round(avg(fato.umidade), 0) as umidade_media,
    round(avg(fato.precipitacao), 2) as precipitacao_media,
    count(distinct fato.sk_medicao) as total_medicoes

from {{ ref('fato_medicoes_climaticas') }} fato
join {{ ref('dim_cidade') }} dim_cidade on fato.sk_cidade = dim_cidade.sk_cidade
join {{ ref('dim_tempo') }} dim_tempo on fato.sk_tempo = dim_tempo.sk_tempo
join {{ ref('dim_condicao_climatica') }} dim_condicao on fato.sk_condicao = dim_condicao.sk_condicao

group by 1, 2, 3, 4, 5
order by 1, 3, 4