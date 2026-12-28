import time
import requests
from psycopg.types.json import Jsonb
from db import conectar

URL = "https://musicbrainz.org/ws/2/artist/"
CABECALHO = {"User-Agent": "musica-pipeline/0.1 (https://github.com/serafrocha/musica-pipeline)"}

CONSULTA_ARTISTAS = """
    SELECT 
        artista
    FROM staging.youtube_music_plays
    WHERE canal_oficial
    GROUP BY artista 
    HAVING COUNT(musica) >= 5
    ORDER BY COUNT(musica) DESC
"""

CONSULTA_JA_BUSCADOS = """
    SELECT
        artista_busca
    FROM raw.musicbrainz_artist_search
"""

INSERT = """
    INSERT INTO raw.musicbrainz_artist_search
        (artista_busca, resposta)
    VALUES (%s, %s)
    ON CONFLICT (artista_busca) DO NOTHING
"""

with conectar() as conn:
    with conn.cursor() as cur:
        cur.execute(CONSULTA_ARTISTAS)
        artistas = cur.fetchall()

        cur.execute(CONSULTA_JA_BUSCADOS)
        artista_check = {linha[0] for linha in cur.fetchall()}
           
        for (nome,) in artistas:
            params = {
                "query": f'artist:"{nome}"', "fmt": "json", "limit": 3
            }

            if nome in artista_check:
                continue
            
            for tentativa in range(5):               
                resposta = requests.get(URL, params=params, headers=CABECALHO)

                if resposta.status_code == 200:
                    cur.execute(INSERT, (nome, Jsonb(resposta.json())))
                    conn.commit()
                    print(f"O artista {nome} foi salvo.")
                    break
                else:
                    print(f"A busca do artista '{nome}' falhou: {resposta.status_code}. Tentativa {tentativa + 1}/5.")
                    print(resposta.text[:200])
                    time.sleep(5 * (tentativa + 1))   
            time.sleep(1.1)  
            if resposta.status_code != 200:
                print(f"Desisti de {nome} após 5 tentativas.")               