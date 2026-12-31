-- Análises sobre os marts (esquema estrela).
-- Rodar depois do 06_marts.sql:
--   docker exec -i musica-pg psql -U musica -d musica < sql/07_analises.sql

-- A. Top 10 artistas de todos os tempos
SELECT a.artista, COUNT(*) AS plays
FROM marts.fato_reproducao f
JOIN marts.dim_artista a ON a.artista_id = f.artista_id
WHERE a.artista <> '(desconhecido)'
GROUP BY a.artista
ORDER BY plays DESC
LIMIT 10;

-- B. Top 10 músicas (já com remaster/mix agrupados)
SELECT m.musica, m.artista, COUNT(*) AS plays
FROM marts.fato_reproducao f
JOIN marts.dim_musica m ON m.musica_id = f.musica_id
GROUP BY m.musica, m.artista
ORDER BY plays DESC
LIMIT 10;

-- C. Plays por ano (e o artista mais ouvido de cada ano)
WITH por_artista_ano AS (
    SELECT t.ano, a.artista, COUNT(*) AS plays,
           ROW_NUMBER() OVER (PARTITION BY t.ano ORDER BY COUNT(*) DESC) AS posicao
    FROM marts.fato_reproducao f
    JOIN marts.dim_tempo t ON t.data = f.data
    JOIN marts.dim_artista a ON a.artista_id = f.artista_id
    WHERE a.artista <> '(desconhecido)'
    GROUP BY t.ano, a.artista
)
SELECT ano,
       SUM(plays) AS plays_no_ano,
       MAX(artista) FILTER (WHERE posicao = 1) AS artista_do_ano,
       MAX(plays)   FILTER (WHERE posicao = 1) AS plays_do_artista
FROM por_artista_ano
GROUP BY ano
ORDER BY ano;

-- D. Que horas do dia eu mais ouço
SELECT hora, COUNT(*) AS plays
FROM marts.fato_reproducao
GROUP BY hora
ORDER BY hora;

-- E. Dia da semana: total e média por dia em que houve plays
SELECT t.dia_semana,
       CASE t.dia_semana
           WHEN 0 THEN 'domingo' WHEN 1 THEN 'segunda' WHEN 2 THEN 'terça'
           WHEN 3 THEN 'quarta'  WHEN 4 THEN 'quinta'  WHEN 5 THEN 'sexta'
           WHEN 6 THEN 'sábado'
       END AS dia,
       COUNT(*) AS plays,
       ROUND(COUNT(*)::numeric / COUNT(DISTINCT f.data), 1) AS media_por_dia
FROM marts.fato_reproducao f
JOIN marts.dim_tempo t ON t.data = f.data
GROUP BY t.dia_semana
ORDER BY t.dia_semana;

-- F. Década de origem dos artistas (pessoa = nascimento, banda = fundação)
SELECT (a.ano_inicio / 10) * 10 AS decada,
       COUNT(*) FILTER (WHERE a.tipo = 'Person') AS plays_pessoas,
       COUNT(*) FILTER (WHERE a.tipo = 'Group')  AS plays_bandas,
       COUNT(*) AS plays
FROM marts.fato_reproducao f
JOIN marts.dim_artista a ON a.artista_id = f.artista_id
WHERE a.ano_inicio IS NOT NULL
GROUP BY decada
ORDER BY decada;

-- G. Gêneros mais ouvidos, usando só a tag mais votada de cada artista
--    (assim cada play conta em um gênero só)
WITH genero_principal AS (
    SELECT artista_id, genero,
           ROW_NUMBER() OVER (PARTITION BY artista_id ORDER BY votos DESC, genero) AS posicao
    FROM marts.artista_genero
)
SELECT g.genero, COUNT(*) AS plays
FROM marts.fato_reproducao f
JOIN genero_principal g ON g.artista_id = f.artista_id AND g.posicao = 1
GROUP BY g.genero
ORDER BY plays DESC
LIMIT 15;

-- H. Cobertura do enriquecimento: quantos plays têm artista no MusicBrainz
SELECT COUNT(*) AS plays,
       COUNT(a.mbid) AS plays_com_musicbrainz,
       ROUND(100.0 * COUNT(a.mbid) / COUNT(*), 1) AS pct
FROM marts.fato_reproducao f
JOIN marts.dim_artista a ON a.artista_id = f.artista_id;
