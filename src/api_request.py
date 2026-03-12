import os
import time

import requests
from dotenv import load_dotenv

load_dotenv()

chave_api = os.getenv("API_METEOROLOGICA_KEY")

cidades = ["Joinville", "Blumenau", "Florianopolis"]

MAX_RETRIES_PER_CITY = int(os.getenv("API_MAX_RETRIES_PER_CITY", "2"))
SLEEP_BETWEEN_REQUESTS = float(os.getenv("API_SLEEP_BETWEEN_REQUESTS_SECONDS", "1.0"))
SLEEP_ON_429 = float(os.getenv("API_SLEEP_ON_429_SECONDS", "5.0"))


def obter_dados():
    print("Obtendo dados meteorológicos via API...")
    resultados = []

    for cidade in cidades:
        tentativas = 0

        while tentativas <= MAX_RETRIES_PER_CITY:
            try:
                api_url = f"http://api.weatherstack.com/current?access_key={chave_api}&query={cidade}"
                response = requests.get(api_url, timeout=10)

                if response.status_code == 200:
                    dados = response.json()
                    if "error" not in dados:
                        resultados.append(dados)
                        print(f"Dados obtidos com sucesso para {cidade}.")
                    else:
                        print(f"Resposta da API com erro lógico para {cidade}: {dados.get('error')}")
                    break

                if response.status_code == 429:
                    tentativas += 1
                    print(
                        f"Recebido HTTP 429 (rate limit) ao consultar {cidade} "
                        f"(tentativa {tentativas}/{MAX_RETRIES_PER_CITY}). Aguardando {SLEEP_ON_429}s..."
                    )
                    time.sleep(SLEEP_ON_429)
                    continue

                print(f"Erro HTTP {response.status_code} ao consultar {cidade}")
                break

            except requests.exceptions.RequestException as e:
                tentativas += 1
                print(f"Erro na requisição para {cidade} (tentativa {tentativas}/{MAX_RETRIES_PER_CITY}): {e}")
                time.sleep(SLEEP_ON_429)

        time.sleep(SLEEP_BETWEEN_REQUESTS)

    print(f"Dados da API recebidos com sucesso para {len(resultados)} cidades.")
    return resultados