import os
import psycopg2
from dotenv import load_dotenv
from api_request import obter_dados

load_dotenv()

def conexao_db():
    print("Conectando no banco de dados PostgreSQL...")
    conn = psycopg2.connect(
        host="db",
        port=5432,
        dbname="tachovendoai",
        user="postgres",
        password=os.getenv("POSTGRES_PASSWORD"),
    )
    return conn


def criar_tabela(conn):
    print("Criando nova tabela...")

    with conn.cursor() as cursor:
        cursor.execute("""
            CREATE SCHEMA IF NOT EXISTS dev;

            CREATE TABLE IF NOT EXISTS dev.raw_dados_meteorologicos(
                id SERIAL PRIMARY KEY,
                -- Location
                cidade TEXT,
                regiao TEXT,
                pais TEXT,
                latitude NUMERIC(9,6),
                longitude NUMERIC(9,6),
                timezone_id TEXT,
                hora_local TIMESTAMP,
                localtime_epoch BIGINT,
                utc_offset TEXT,
                
                -- Current weather
                observation_time TEXT,
                temperatura NUMERIC,
                sensacao_termica NUMERIC,
                codigo_clima INTEGER,
                descricao_meteorologica TEXT,
                icones_clima TEXT[],
                velocidade_do_vento NUMERIC,
                direcao_vento TEXT,
                grau_vento INTEGER,
                pressao_atmosferica INTEGER,
                precipitacao NUMERIC,
                umidade INTEGER,
                cobertura_nuvens INTEGER,
                indice_uv INTEGER,
                visibilidade NUMERIC,
                
                -- Metadados
                data_de_inclusao TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        """)

    conn.commit()
    print("Tabela criada!")


def inserir_dados(conn, dados_cidade):
    """
    Insere dados de UMA cidade na tabela
    """
    print(f"Inserindo dados para: {dados_cidade['location']['name']}...")

    location = dados_cidade['location']
    current = dados_cidade['current']

    with conn.cursor() as cursor:
        cursor.execute("""
            INSERT INTO dev.raw_dados_meteorologicos (
                cidade, regiao, pais, latitude, longitude, timezone_id,
                hora_local, localtime_epoch, utc_offset, observation_time,
                temperatura, sensacao_termica, codigo_clima, descricao_meteorologica,
                icones_clima, velocidade_do_vento, direcao_vento, grau_vento,
                pressao_atmosferica, precipitacao, umidade, cobertura_nuvens,
                indice_uv, visibilidade
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """, (
            location['name'],
            location['region'],
            location['country'],
            location['lat'],
            location['lon'],
            location.get('timezone_id'),
            location['localtime'],
            location['localtime_epoch'],
            location['utc_offset'],
            current.get('observation_time'),
            current['temperature'],
            current.get('feelslike'),
            current['weather_code'],
            current['weather_descriptions'][0],
            current.get('weather_icons'),
            current.get('wind_speed'),
            current.get('wind_dir'),
            current.get('wind_degree'),
            current.get('pressure'),
            current.get('precip'),
            current.get('humidity'),
            current.get('cloudcover'),
            current.get('uv_index'),
            current.get('visibility'),
        ))

    conn.commit()
    print(f"Dados inseridos: {location['name']}")


def main():
    conn = None
    try:
        # 1. Obtém a LISTA de dados (uma cidade por item)
        lista_dados = obter_dados()
        print(f"Total de cidades retornadas: {len(lista_dados)}")
        
        if not lista_dados:
            print("Nenhum dado para inserir.")
            return
        
        # 2. Conecta ao banco
        conn = conexao_db()
        
        # 3. Cria tabela (se não existir)
        criar_tabela(conn)
        
        # 4. Para CADA cidade na lista, insere os dados
        print("\nIniciando inserção dos dados...")
        for dados_cidade in lista_dados:
            inserir_dados(conn, dados_cidade)
        
        print(f"\nProcesso concluído! {len(lista_dados)} cidades inseridas.")
        
    except Exception as e:
        print(f"Ocorreu um erro durante a execução: {e}")
        import traceback
        traceback.print_exc()
    finally:
        if conn:
            conn.close()
            print("Conexão com PostgreSQL encerrada.")


if __name__ == "__main__":
    main()