{{ config(
   materialized='table',
   unique_key='sk_condicao'
)}}

with stg as (
    select distinct
        codigo_clima,
        descricao_meteorologica
    from {{ ref('stg_weather_api__dados_clima') }}
    where codigo_clima is not null
),

classificacao as (
    select
        *,
        case 
            -- Códigos de tempo limpo
            when codigo_clima = 113 then 'Limpo'
            
            -- Códigos de nublado
            when codigo_clima in (116, 119, 122) then 'Nublado'
            
            -- Códigos de chuva
            when codigo_clima in (176, 263, 266, 281, 284, 293, 296, 299, 302, 305, 308, 
                                   311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 
                                   353, 356, 359, 362, 365, 368, 371, 374, 377) then 'Chuva'
            
            -- Códigos de neve
            when codigo_clima in (179, 182, 185, 227, 230, 368, 371, 374, 377, 392, 395) then 'Neve'
            
            -- Códigos de neblina/nevoeiro
            when codigo_clima in (143, 248, 260) then 'Neblina'
            
            -- Códigos de tempestade
            when codigo_clima in (200, 386, 389, 392, 395) then 'Tempestade'
            
            else 'Não informada'
        end as categoria_clima,
        
        case 
            -- Condição boa (limpo ou parcialmente nublado)
            when codigo_clima in (113, 116) then 'Bom'
            
            -- Condição nublada
            when codigo_clima in (119, 122) then 'Nublado'
            
            -- Condição chuvosa (todos os tipos de chuva)
            when codigo_clima in (176, 263, 266, 281, 284, 293, 296, 299, 302, 305, 308, 
                                   311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 
                                   353, 356, 359, 362, 365, 368, 371, 374, 377) then 'Chuvoso'
            
            -- Condição de neve
            when codigo_clima in (179, 182, 185, 227, 230, 368, 371, 374, 377, 392, 395) then 'Neve'
            
            -- Condição de tempestade
            when codigo_clima in (200, 386, 389, 392, 395) then 'Tempestade'
            
            -- Condição de neblina
            when codigo_clima in (143, 248, 260) then 'Neblina'
            
            else 'Não informada'
        end as condicao_simplificada
        
    from stg
)

select
    {{ dbt_utils.generate_surrogate_key(['codigo_clima', 'descricao_meteorologica']) }} as sk_condicao,
    codigo_clima,
    descricao_meteorologica,
    categoria_clima,
    condicao_simplificada,
    current_timestamp as data_carregamento
from classificacao