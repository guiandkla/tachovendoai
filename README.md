## TachovendoAI 🌧️

Um pipeline completo de dados meteorológicos, utilizando boas práticas de engenharia de dados (ingestão, modelagem dimensional e orquestração).
---

### 📋 Visão Geral

**TachovendoAI** é um projeto de portfólio que demonstra a construção end-to-end de um pipeline de dados meteorológicos, desde a coleta em uma API externa até a disponibilização de modelo analítico pronto para BI.

<img width="1536" height="1024" alt="Arquitetura" src="https://github.com/user-attachments/assets/5f894fe1-8cf7-4c20-bb34-954e7853e641" />

#### 🎯 Objetivo

Demonstrar na prática como:

- **Ingerir** dados de uma API externa (Weatherstack)
- **Persistir** dados em uma camada `raw` de um data warehouse relacional
- **Modelar** um esquema dimensional com **fato** e **dimensões**
- **Orquestrar** todo o fluxo com Apache Airflow

---

### 🛠️ Stack Tecnológica

- **Python 3.12+** – Ingestão e carga no banco
- **PostgreSQL 15** – Data warehouse relacional
- **dbt (dbt-postgres)** – Modelagem e transformação de dados
- **Apache Airflow** – Orquestração de workflows
- **Docker & Docker Compose** – Infraestrutura reprodutível
- **Weatherstack API** – Fonte de dados meteorológicos

---

### 🏗️ Arquitetura

O projeto segue uma arquitetura de dados em camadas:

#### 1️⃣ Ingestão (Python)

- `src/api_request.py` – Consome dados da API Weatherstack para um conjunto de cidades (`Joinville`, `Blumenau`, `Florianopolis`)
- `src/insert_records.py` – Cria o schema/tabela `dev.raw_dados_meteorologicos` e insere os dados raw no PostgreSQL

#### 2️⃣ Armazenamento (PostgreSQL)

- Banco de dados `tachovendoai` rodando em container Docker (`docker-compose.yaml`)
- Schema `dev` com a tabela raw:
  - `dev.raw_dados_meteorologicos` – Dados brutos retornados pela Weatherstack (localização, condições atuais, metadados)

#### 3️⃣ Transformação (dbt)

O projeto dbt está em `dbt/tachovendoai` e organizado em:

- **Sources**
  - `models/sources/sources.yml` – Mapeia a tabela `dev.raw_dados_meteorologicos` como fonte `dev.raw_dados_meteorologicos`

- **Staging**
  - `models/staging/stg_weather_api__dados_clima.sql`
    - Deduplica medições por cidade e horário com `row_number()`
    - Ajusta `horario_de_inclusao` considerando `utc_offset`
  - `models/staging/stg_weather_api__dados_clima.yml`
    - Documenta colunas e aplica testes de qualidade (`not_null`, `unique`, etc.)

- **Marts (Dimensional)**
  - `models/marts/dim_cidade.sql` / `dim_cidade.yml`
    - Dimensão de cidades (nome, região, país, latitude/longitude, timezone)
    - Utiliza chave surrogate `sk_cidade` (via `dbt_utils.generate_surrogate_key`)
  - `models/marts/dim_tempo.sql` / `dim_tempo.yml`
    - Dimensão de tempo granular (data/hora, dia, mês, ano, dia da semana, nome do dia, `utc_offset`)
    - Chave surrogate `sk_tempo`
  - `models/marts/dim_condicao_climatica.sql` / `dim_condicao_climatica.yml`
    - Dimensão de condição climática (código, descrição, categoria agregada, condição simplificada)
    - Chave surrogate `sk_condicao`
  - `models/marts/fato_medicoes_climaticas.sql` / `fato_medicoes_climaticas.yml`
    - Tabela fato com as medições climáticas
    - Faz `join` das dimensões de cidade, tempo e condição climática
    - Métricas: temperatura, sensação térmica, vento, pressão, precipitação, umidade, nuvens, índice UV, visibilidade

- **Analytics**
  - `models/analytics/temperatura_media_por_cidade.sql` / `temperatura_media_por_cidade.yml`
    - Tabela analítica com **agregações por cidade, ano, mês e categoria de clima**
    - Métricas: temperatura média, sensação térmica média, umidade média, precipitação média, total de medições

#### 4️⃣ Orquestração (Airflow)

- DAG: `airflow/dags/orchestrator.py` (`orquestrador_api_dbt_meteorologico`)
  - **Task 1 – PythonOperator**: executa `insert_records.main` (ingestão + carga raw)
  - **Task 2 – DockerOperator**: executa `dbt run` em um container `ghcr.io/dbt-labs/dbt-postgres:latest` na mesma rede Docker
    - Monta o diretório de projeto dbt (`/home/guiandkla/Projetos/tachovendoai/dbt` → `/usr/app`)
    - Monta o diretório de profiles (`docker/profiles` → `/root/.dbt`)
    - Propaga `POSTGRES_PASSWORD` para o container do dbt

#### 5️⃣ Infraestrutura (Docker)

- `docker/docker-compose.yaml`
  - Serviço **db** (PostgreSQL)
  - Serviço **airflow** (webserver + scheduler em modo standalone)
  - Serviço **dbt** (container dbt dedicado para execuções avulsas)
- `docker/.env.example` – Exemplo de variáveis de ambiente
- `docker/profiles/profiles.yml` – Profile dbt `tachovendoai` apontando para o Postgres

---

### 📁 Estrutura do Projeto

```text
tachovendoai/
├── src/
│   ├── api_request.py           # Consulta API Weatherstack
│   └── insert_records.py        # Cria tabela raw e insere dados no PostgreSQL
├── airflow/
│   └── dags/
│       └── orchestrator.py      # DAG de orquestração (ingestão + dbt)
├── dbt/
│   └── tachovendoai/
│       ├── dbt_project.yml
│       ├── packages.yml
│       ├── models/
│       │   ├── sources/
│       │   │   └── sources.yml
│       │   ├── staging/
│       │   │   ├── stg_weather_api__dados_clima.sql
│       │   │   └── stg_weather_api__dados_clima.yml
│       │   ├── marts/
│       │   │   ├── dim_cidade.sql
│       │   │   ├── dim_cidade.yml
│       │   │   ├── dim_tempo.sql
│       │   │   ├── dim_tempo.yml
│       │   │   ├── dim_condicao_climatica.sql
│       │   │   ├── dim_condicao_climatica.yml
│       │   │   ├── fato_medicoes_climaticas.sql
│       │   │   └── fato_medicoes_climaticas.yml
│       │   └── analytics/
│       │       ├── temperatura_media_por_cidade.sql
│       │       └── temperatura_media_por_cidade.yml
│       └── README.md
├── docker/
│   ├── docker-compose.yaml
│   ├── .env
│   ├── .env.example
│   └── profiles/
│       └── profiles.yml
├── postgres/
│   ├── data/                    # Dados persistentes do Postgres
│   └── airflow_init.sql         # Script inicial para permissões/usuários do Airflow
└── README.md
```

---

### 🚀 Como Executar

#### Pré-requisitos

- Docker e Docker Compose instalados
- Chave de API da Weatherstack

#### Passo 1: Clone o Repositório

```bash
git clone https://github.com/<seu-usuario>/tachovendoai.git
cd tachovendoai/docker
```

#### Passo 2: Configure as Variáveis de Ambiente

```bash
cp .env.example .env
```

Edite o arquivo `.env` e preencha:

```bash
API_METEOROLOGICA_KEY=sua_chave_aqui
POSTGRES_PASSWORD=sua_senha_aqui
```

#### Passo 3: Inicie os Containers

```bash
docker-compose up -d
```

Isso iniciará:

- 🗄️ **PostgreSQL** – Porta 5000 (externa) / 5432 (interna)
- 🔄 **Airflow** – `http://localhost:8000`
- ⚙️ **dbt** – Container para execuções de transformação

#### Passo 4: Acesse o Airflow

1. Abra `http://localhost:8000` no navegador  
2. Configure o usuário inicial (se necessário) ou localize a senha admin no log  
3. Localize a DAG `orquestrador_api_dbt_meteorologico`  
4. Execute manualmente ou aguarde o agendamento

#### Passo 5: (Opcional) Execute a Ingestão Manualmente

Para testar apenas a ingestão sem o Airflow:

```bash
cd ..
python src/insert_records.py
```

---

### 📊 Modelos dbt (Resumo)

- **`stg_weather_api__dados_clima`**
  - Lê dados da source `dev.raw_dados_meteorologicos`
  - Deduplica registros por cidade/horário
  - Calcula `horario_de_inclusao` ajustado pelo `utc_offset`

- **Dimensões**
  - **`dim_cidade`** – Localidades monitoradas (cidade, região, país, latitude/longitude, timezone)
  - **`dim_tempo`** – Tempo detalhado (data/hora, dia, mês, ano, dia da semana, nome do dia)
  - **`dim_condicao_climatica`** – Classificações de clima (código, descrição, categoria, condição simplificada)

- **Fato**
  - **`fato_medicoes_climaticas`** – Medições climáticas com chaves surrogate para as três dimensões e métricas numéricas

- **Analytics**
  - **`temperatura_media_por_cidade`** – Agregações por cidade, ano, mês e categoria de clima, com métricas médias e contagem de medições

---

### 📬 Contato

**Guilherme Andrei Klabunde**

🔗 [LinkedIn](https://www.linkedin.com/in/guiandkla)  
📧 [guilhermeandreiklabunde@gmail.com](mailto:guilhermeandreiklabunde@gmail.com)

---

*Este é um projeto de portfólio desenvolvido para demonstrar habilidades em engenharia de dados.*
