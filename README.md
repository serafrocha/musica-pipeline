# musica-pipeline

Pipeline de dados com o meu próprio histórico do YouTube Music: ingestão do Google Takeout, enriquecimento com a API do MusicBrainz e um modelo dimensional (esquema estrela) no PostgreSQL para responder perguntas sobre o que eu ouço.

Fiz este projeto para estudar engenharia de dados, usando Python, SQL, Docker e Git.

## Perguntas que o projeto responde

- Quais artistas e músicas eu mais ouço, de todos os tempos e por ano?
- Em que horário e em que dia da semana eu mais ouço música?
- De que década são os artistas que eu ouço?
- Quais gêneros dominam o meu histórico?

## Stack

- **Python 3** (requests, psycopg 3, python-dotenv): ingestão e chamadas à API
- **PostgreSQL 16** em **Docker Compose**: banco do pipeline
- **SQL**: views de staging e tabelas dos marts
- **MusicBrainz API**: dados de artistas (país, tipo, ano de início, tags de gênero)

## Arquitetura

```mermaid
flowchart LR
    T[Google Takeout<br/>watch-history.json] -->|load_takeout.py| R1[(raw.youtube_music_history)]
    R1 --> S1[staging.youtube_music_plays]
    S1 -->|buscar_artistas.py| API[MusicBrainz API]
    API --> R2[(raw.musicbrainz_artist_search)]
    R2 --> S2[staging.musicbrainz_artistas]
    R2 --> S3[staging.musicbrainz_tags]
    S1 --> M[marts: esquema estrela]
    S2 --> M
    S3 --> M
```

O dado passa por três camadas, cada uma num schema do Postgres:

| Camada | O que guarda | Formato |
|---|---|---|
| `raw` | o dado como chegou: cada reprodução do Takeout e a resposta crua da API em JSONB | tabelas |
| `staging` | limpeza e organização: títulos, artistas, fuso horário, escolha do artista certo no MusicBrainz, tags | views |
| `marts` | o modelo para análise: uma tabela fato e as dimensões | tabelas |

## Modelo dimensional

```mermaid
erDiagram
    fato_reproducao }o--|| dim_artista : artista_id
    fato_reproducao }o--|| dim_musica : musica_id
    fato_reproducao }o--|| dim_tempo : data
    dim_artista ||--o{ artista_genero : artista_id

    fato_reproducao {
        text play_id
        timestamp tocado_em
        date data
        int hora
        bigint artista_id
        bigint musica_id
        bool canal_oficial
    }
    dim_artista {
        bigint artista_id
        text artista
        text mbid
        text pais
        text tipo
        int ano_inicio
    }
    dim_musica {
        bigint musica_id
        text musica
        text artista
    }
    dim_tempo {
        date data
        int ano
        int mes
        int dia_semana
        bool fim_de_semana
    }
    artista_genero {
        bigint artista_id
        text genero
        int votos
    }
```

- **Grão da fato:** uma linha por reprodução (28.027 linhas, o mesmo número da raw).
- **artista_genero** é uma tabela ponte: as tags do MusicBrainz são do artista, e um artista tem vários gêneros.

## Decisões de limpeza e qualidade

- **Carga idempotente.** Cada reprodução ganha uma chave (`md5` de horário + link + título) e entra com `ON CONFLICT DO NOTHING`. Rodar de novo, ou carregar um Takeout novo, só acrescenta o que falta.
- **Remaster e mix viram a mesma música.** "Run of the Mill (2020 Mix)" e "Run of the Mill (2014 Remaster)" são a mesma gravação com outro tratamento de áudio, então se juntam (75 + 27 = 102 plays). Takes, versões acústicas e demos são outras gravações e continuam separados.
- **Escolha do artista certo.** A busca no MusicBrainz devolve vários candidatos (existem três "Elliott Smith"). A view de staging escolhe com `ROW_NUMBER`: primeiro o candidato com nome idêntico ao buscado, depois o maior score. Isso corrigiu casos em que o MusicBrainz dava nota maior a outro artista, como "Beck" (o ator alemão Rufus Beck aparecia antes do músico).
- **Busca resiliente.** O script da API tenta de novo até 5 vezes quando recebe 503 (servidor ocupado), com espera crescente, e pula os artistas já buscados. Se for interrompido, recomeça de onde parou.
- **Membro desconhecido.** Os poucos plays sem canal entram na `dim_artista` como "(desconhecido)", para nenhuma reprodução sumir da fato.
- **Ano de início com tipo.** Para pessoas, o MusicBrainz guarda o nascimento; para bandas, a fundação. A coluna `tipo` permite separar as duas coisas nas análises.

## Números

| | |
|---|---|
| Reproduções | 28.027 |
| Período | ago/2023 a dez/2026 |
| Artistas distintos | 2.871 |
| Músicas distintas (após a limpeza) | 8.015 |
| Dias com reprodução | 705 |
| Artistas buscados no MusicBrainz | 440 (os que têm 5 plays ou mais, cerca de 90% das reproduções de canais oficiais) |

## Resultados

As consultas estão em [`sql/07_analises.sql`](sql/07_analises.sql).

### Artistas mais ouvidos

| # | Artista | Plays |
|---|---|---|
| 1 | Elliott Smith | 3.445 |
| 2 | The Beatles | 2.117 |
| 3 | Built To Spill | 2.039 |
| 4 | George Harrison | 1.927 |
| 5 | Paul McCartney | 834 |
| 6 | Heatmiser | 670 |
| 7 | John Lennon | 456 |
| 8 | The Kinks | 428 |
| 9 | Quicksand | 414 |
| 10 | Radiohead | 288 |

Somando os Beatles com as carreiras solo de George, Paul e John, são 5.334 plays, mais que qualquer artista sozinho.

### Músicas mais ouvidas

| # | Música | Artista | Plays |
|---|---|---|---|
| 1 | The Weather | Built To Spill | 119 |
| 2 | Son Of Sam | Elliott Smith | 107 |
| 3 | Run of the Mill | George Harrison | 102 |
| 4 | Can't Make A Sound | Elliott Smith | 102 |
| 5 | L.A. | Elliott Smith | 98 |

"Run of the Mill" só chega ao 3º lugar por causa da limpeza dos títulos: separadas, a versão "2020 Mix" (75) e a "2014 Remaster" (27) ficariam fora do top 5.

### Por ano

| Ano | Plays | Artista do ano |
|---|---|---|
| 2023 (desde agosto) | 2.078 | Elliott Smith |
| 2024 | 135 | Elliott Smith |
| 2025 | 12.289 | Elliott Smith |
| 2026 | 13.482 | Built To Spill |

Em 2024 quase não há dados porque nesse ano eu usava outro serviço de streaming, cujo histórico não entra aqui.

### Quando eu ouço

- **Horário:** o pico é no começo da tarde (14h, com 3.193 plays, e 13h, com 2.415). Há um segundo pico entre meia-noite e 2h, e o mínimo fica entre 4h e 5h.
- **Dia da semana:** dias úteis têm de 40 a 50 plays por dia, com a terça no topo (50,4). No fim de semana cai para 32,2 (sábado) e 26,7 (domingo).

### Década de origem dos artistas

Pessoas contam pelo ano de nascimento; bandas, pelo ano de fundação.

| Década | Plays de pessoas | Plays de bandas | Total |
|---|---|---|---|
| 1940 | 4.968 | 0 | 4.968 |
| 1960 | 3.921 | 3.280 | 7.220 |
| 1970 | 320 | 1.055 | 1.375 |
| 1980 | 62 | 2.028 | 2.090 |
| 1990 | 38 | 5.650 | 5.709 |

Os anos 1940 são quase todos de John, Paul e George, nascidos entre 1940 e 1943. Os anos 1960 juntam os Beatles (banda) e Elliott Smith (nascido em 1969). Os anos 1990 são as bandas de indie e post-hardcore, como Built To Spill, Heatmiser e Quicksand.

### Gêneros

Contando só a tag mais votada de cada artista, para cada play valer em um gênero só:

| Gênero | Plays |
|---|---|
| rock | 5.576 |
| indie folk | 3.502 |
| indie rock | 2.964 |
| alternative rock | 1.975 |
| pop | 1.113 |
| post-hardcore | 759 |
| progressive rock | 528 |

### Cobertura do enriquecimento

82,6% das reproduções (23.152 de 28.027) têm o artista identificado no MusicBrainz. O restante é de artistas com menos de 5 plays, que não foram buscados, ou que o MusicBrainz não encontrou.

## Como rodar

Pré-requisitos: Docker, Python 3 e um export do Google Takeout com o histórico do YouTube.

```bash
# 1. configurar
cp .env.exemplo .env                 # e preencher usuário, senha e banco
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 2. subir o Postgres (os schemas são criados na primeira subida)
docker compose up -d

# 3. raw
python ingestion/load_takeout.py data/raw/watch-history.json
docker exec -i musica-pg psql -U musica -d musica < sql/03_raw_musicbrainz.sql

# 4. staging e enriquecimento
docker exec -i musica-pg psql -U musica -d musica < sql/02_staging.sql
python ingestion/buscar_artistas.py
docker exec -i musica-pg psql -U musica -d musica < sql/04_staging_musicbrainz.sql
docker exec -i musica-pg psql -U musica -d musica < sql/05_staging_tags.sql

# 5. marts e análises
docker exec -i musica-pg psql -U musica -d musica < sql/06_marts.sql
docker exec -i musica-pg psql -U musica -d musica < sql/07_analises.sql
```

Os arquivos SQL rodam em ordem numérica, porque cada um depende dos anteriores. Todos podem rodar de novo sem quebrar.

## Estrutura

```
ingestion/
  db.py                 conexão com o Postgres (lê o .env)
  load_takeout.py       Takeout -> raw
  buscar_artistas.py    MusicBrainz -> raw, com retry
sql/
  00_schemas.sql        raw, staging, marts
  01_raw.sql            tabela do histórico
  02_staging.sql        view das reproduções limpas
  03_raw_musicbrainz.sql
  04_staging_musicbrainz.sql
  05_staging_tags.sql
  06_marts.sql          esquema estrela
  07_analises.sql       consultas de análise
docker-compose.yml
```

## Privacidade

O histórico é um dado pessoal. A pasta `data/` e o `.env` estão no `.gitignore` e nunca vão para o repositório. Aqui ficam só o código e resultados agregados.

## Próximos passos

- Padronizar a caixa dos nomes de artista ("THE KINKS" e "The Kinks" viriam do mesmo artista).
- Normalizar as tags (por exemplo, "singer/songwriter" e "singer-songwriter" são a mesma) e filtrar as que não são gênero.
- `dim_tempo` com todos os dias do calendário, incluindo os dias sem reprodução.
- Ano de lançamento de cada música (busca de gravações no MusicBrainz).
- dbt com testes automáticos, agendamento e um dashboard.

## Créditos

Dados de artistas do [MusicBrainz](https://musicbrainz.org/) (CC0). Histórico exportado pelo Google Takeout.
