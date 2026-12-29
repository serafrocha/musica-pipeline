# Cola do musica-pipeline

Conceitos que eu já aprendi, para reler em 2 minutos depois de uma pausa.
Comandos do dia a dia (ligar o Docker, entrar no psql, git) ficam no `COMANDOS.md`.

---

## Python

### Tipos de coleção
| Tipo | Cara | Pra quê |
|---|---|---|
| lista | `["a", "b"]` | tem ordem, aceita repetidos, `.append()` coloca no fim |
| tupla | `("a", "b")` | igual lista, mas não muda depois de criada |
| set | `{"a", "b"}` | sem ordem, sem repetidos, `.add()`, `"a" in s` é instantâneo |
| dicionário | `{"a": 1}` | pares chave: valor, `d["a"]` ou `d.get("a", padrão)` |

- `{}` vazio é **dicionário**. Set vazio é `set()`.
- Tupla de um item só precisa da vírgula: `("Elliott Smith",)`.
- Cada linha que volta do banco é uma tupla, um valor por coluna do SELECT.

### Comprehension (criar uma coleção a partir de outra)
```python
# jeito longo                          # comprehension (mesma coisa)
dobrados = []                          dobrados = [n * 2 for n in numeros]
for n in numeros:
    dobrados.append(n * 2)
```
Lê como frase: "me dá `n * 2` para cada `n` em `numeros`".
`[ ]` cria lista, `{ }` cria set. O nome depois do `for` é o mesmo usado na esquerda.

### Loops
- `continue`: pula **esta** volta e vai pra próxima.
- `break`: sai do loop **inteiro**.
- Os dois agem no loop mais próximo deles e trabalham junto com um `if`.
- `for tentativa in range(5):` roda no máximo 5 vezes (0 a 4).

### Retry (tentar de novo com limite)
Tenta até N vezes, `break` quando der certo, espera mais a cada falha
(`time.sleep(5 * (tentativa + 1))`), e depois do loop confere se deu certo.

### Outras
- f-string: `f"Salvo: {nome}"`
- `with ... as x:` abre e fecha sozinho (conexão, cursor, arquivo).
- MAIÚSCULAS = constante (não muda). minúsculas = variável.
- `funcao` aponta pra função. `funcao()` chama a função.

---

## Python + banco (psycopg)

```python
with conectar() as conn:              # abre a conexão
    with conn.cursor() as cur:        # o cursor é a "bandeja"
        cur.execute(CONSULTA)         # manda o SQL
        linhas = cur.fetchall()       # pega todas as linhas (lista de tuplas)
        cur.execute(INSERT, (a, b))   # valores entram nos %s, na ordem
        conn.commit()                 # confirma de verdade (sem isso, nada fica salvo)
```
- O Python não entende SQL: o SQL vai dentro de uma **string**, e a string vai pelo `execute`.
- O cursor só guarda o resultado do **último** `execute`. Faça o `fetchall` logo depois.
- `fetchone()` pega uma linha só.
- O que vem depois da vírgula no `execute` não é outra consulta, são os valores dos `%s`.
- JSON do Python pro Postgres: `Jsonb(dicionario)`.

---

## API e HTTP

| Família | Quer dizer | Exemplos |
|---|---|---|
| 2xx | deu certo | 200 OK |
| 4xx | **eu** errei | 400 pedido mal feito, 404 não existe |
| 5xx | **o servidor** falhou | 500 erro interno, 503 ocupado |

- Vale tentar de novo num 503 (passa sozinho). Num 400, vai falhar sempre.
- O status diz **que** falhou. O corpo (`resposta.text`) diz **por quê**.
- `resposta.json()` transforma o corpo num dicionário Python.
- MusicBrainz: no máximo 1 requisição por segundo e `User-Agent` obrigatório.

---

## SQL

### Base
- `COUNT(*)` conta linhas. `COUNT(coluna)` ignora NULL (importa no LEFT JOIN).
- `WHERE` filtra linhas. `HAVING` filtra grupos depois do `GROUP BY`.
- No Postgres, um apelido do SELECT não pode ser usado no `HAVING` nem dentro do `OVER`: repita a expressão.
- Apelido (`AS nome`) vai sempre no final da coluna, fora dos parênteses.
- Vírgula separa colunas. Não pode sobrar vírgula antes do `FROM`
  (erro típico: `syntax error at or near "FROM"`, olhe a linha de cima).
- `COUNT(*) FILTER (WHERE ...)` conta só parte do grupo, dentro do SELECT.

### CTE (tabela intermediária com nome)
```sql
WITH nome_da_cte AS (
    SELECT ...
)
SELECT ... FROM nome_da_cte WHERE ...;   -- a CTE sozinha não roda, precisa da consulta de fora
```

### Funções de janela
```sql
ROW_NUMBER() OVER (PARTITION BY grupo ORDER BY valor DESC) AS posicao
```
- É **uma coluna** do SELECT, calculada olhando as linhas vizinhas.
- `PARTITION BY`: a contagem recomeça em cada grupo.
- `ORDER BY ... DESC`: o maior ganha o 1 (sem `DESC`, o menor ganha).
- "O melhor de cada grupo" = CTE com `ROW_NUMBER` + `WHERE posicao = 1` fora.
  Garante exatamente uma linha por grupo.
- `ROW_NUMBER` nunca empata. `RANK` empata (1, 1, 3).
- `LAG(coluna)` pega o valor da linha anterior.

### Texto e datas
- `REGEXP_REPLACE(col, '^Watched ', '')`: `^` = começo do texto, `$` = fim.
- `SPLIT_PART(col, 'v=', 2)`: corta no separador e pega o pedaço 2.
- `col LIKE '% - Topic'`: `%` = qualquer coisa.
- `col AT TIME ZONE 'America/Sao_Paulo'`: converte o fuso.
- `DATE_TRUNC('month', data)`, `EXTRACT(YEAR FROM data)`, `TO_CHAR(data, 'YYYY-MM')`.

### Converter tipo (cast)
```sql
'100'::int
(candidato ->> 'score')::int     -- parênteses: primeiro a seta, depois converte
```
Texto ordena como palavra ("100" vem antes de "58"). Número ordena como número.

### JSON no Postgres
| Ferramenta | Faz o quê |
|---|---|
| `col -> 'chave'` | entra na chave e **continua JSON** |
| `col ->> 'chave'` | entra na chave e **vira texto** |
| `jsonb_array_elements(lista)` | explode uma lista em uma linha por item |
| `jsonb_pretty(col)` | mostra o JSON formatado, só pra ler |

```sql
SELECT t.algo, item ->> 'name'
FROM tabela t, jsonb_array_elements(t.coluna -> 'lista') AS item;
```
- Um `FROM` com duas fontes: a segunda explode a lista que está dentro da primeira.
- O nome do `AS` é o mesmo que vai antes de cada `->>` (igual `for item in lista` no Python).
- Desça com `->` e use `->>` no último passo.

---

## Criar coisas sem quebrar (idempotência)
Todo arquivo do projeto pode rodar de novo sem dar erro nem duplicar:
- `CREATE SCHEMA IF NOT EXISTS` / `CREATE TABLE IF NOT EXISTS`
- `INSERT ... ON CONFLICT (chave) DO NOTHING`
- `CREATE OR REPLACE VIEW` só acrescenta colunas no final. Pra renomear ou
  mudar a ordem, coloque antes: `DROP VIEW IF EXISTS schema.nome;`
- Script com "pular quem já foi feito" (set + `continue`) recomeça de onde parou.

---

## Docker e Linux
- Erro `failed to add the host <=> sandbox pair interfaces: operation not supported`
  ao subir o container = kernel atualizado sem reiniciar. Reinicie o PC.
- O `./sql` montado no `docker-entrypoint-initdb.d` só roda na **primeira** criação do banco.
  Arquivos novos: rode na mão com `docker exec -i musica-pg psql -U musica -d musica < sql/arquivo.sql`.
- A senha do `.env` só vale na primeira criação. Pra trocar depois: `ALTER USER musica PASSWORD '...';`
- No psql, resultado grande abre num paginador: `q` sai.

---

## O caminho do dado neste projeto
1. **raw**: dado cru, do jeito que chegou (Takeout e respostas da API em JSONB).
2. **staging**: views que limpam e organizam (títulos, artistas, fuso, melhor candidato do MusicBrainz).
3. **marts** (próximo): tabela fato de reproduções + dimensões para as análises.
