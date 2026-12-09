import requests

URL = "https://musicbrainz.org/ws/2/artist/"
CABECALHO = {"User-Agent": "musica-pipeline/0.1 (https://github.com/serafrocha/musica-pipeline)"}
parametros = {"query": 'artist:"Elliott Smith"', "fmt": "json", "limit": 3}

resposta = requests.get(URL, params=parametros, headers=CABECALHO)
dados = resposta.json()

for artist in dados.get("artists", []):
    print(f"Name: {artist.get('name')} | Score: {artist.get('score')} | Country: {artist.get('country', 'N/A')}")
