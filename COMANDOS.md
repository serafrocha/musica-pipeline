# Comandos do dia a dia

Conceitos (Python, SQL, JSON, HTTP) ficam no `COLA.md`.

## Começar a trabalhar
```bash
cd ~/musica-pipeline
docker compose up -d                 # liga o Postgres do projeto (porta 5433)
source .venv/bin/activate.fish       # ativa o Python do projeto (no bash: source .venv/bin/activate)
python ingestion/teste_conexao.py    # confere se está tudo de pé
```
Se der "Connection refused", o Postgres ainda está ligando: espere uns segundos e rode de novo.

## Entrar no banco
```bash
docker exec -it musica-pg psql -U musica -d musica
```
Uma consulta rápida sem entrar: `docker exec -it musica-pg psql -U musica -d musica -c "SELECT ...;"`

Dentro do psql: `\dn` lista os schemas, `\dt raw.*` lista as tabelas da raw, `\dv staging.*` as views da staging, `\q` sai.

No SQLTools/DBeaver: host `localhost`, porta `5433`, banco e usuário `musica`, senha do `.env`.

## Rodar o pipeline
```bash
python ingestion/load_takeout.py data/raw/watch-history.json      # carrega o Takeout na raw
docker exec -i musica-pg psql -U musica -d musica < sql/02_staging.sql   # recria a staging
docker exec -i musica-pg psql -U musica -d musica < sql/03_raw_musicbrainz.sql   # cria a tabela raw do MusicBrainz
python ingestion/buscar_artistas.py                                     # busca os artistas na API (pula quem já foi buscado)
docker exec -i musica-pg psql -U musica -d musica < sql/04_staging_musicbrainz.sql   # recria a view do melhor candidato
```

## Salvar no GitHub
```bash
git status      # confira: nada de data/ nem .env
git add <arquivos>
git commit -m "mensagem curta"
git push
```

## Terminar
```bash
docker compose stop     # desliga o Postgres (os dados ficam guardados)
deactivate              # sai do Python do projeto
```
