CREATE USER airflow WITH PASSWORD 'airflow';
GRANT ALL PRIVILEGES ON DATABASE tachovendoai TO airflow;

CREATE SCHEMA IF NOT EXISTS dev;

CREATE TABLE IF NOT EXISTS dev.raw_dados_meteorologicos(
    id SERIAL PRIMARY KEY,
    cidade TEXT,
    temperatura FLOAT,
    descricao_meteorologica TEXT,
    velocidade_do_vento FLOAT,
    time TIMESTAMP,
    data_de_inclusao TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    utc_offset TEXT
);