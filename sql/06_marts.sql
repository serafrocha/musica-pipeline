DROP TABLE IF EXISTS marts.dim_artista;
CREATE TABLE marts.dim_artista AS
WITH dist_artists AS (
    SELECT DISTINCT COALESCE(artista, '(desconhecido)') AS artista FROM staging.youtube_music_plays
)

SELECT
    ROW_NUMBER() OVER (ORDER BY artista) AS artista_id,
    artista, mbid, pais, tipo, ano_inicio
FROM dist_artists a
LEFT JOIN staging.musicbrainz_artistas mb
    ON a.artista = mb.artista_busca; 

DROP TABLE IF EXISTS marts.dim_musica;
CREATE TABLE marts.dim_musica AS
WITH dist_songs AS (
    SELECT DISTINCT COALESCE(artista, '(desconhecido)') AS artista, musica_limpa as musica FROM staging.youtube_music_plays
)

SELECT
    ROW_NUMBER() OVER (ORDER BY artista, musica) AS musica_id,
    musica, artista
FROM dist_songs c;

DROP TABLE IF EXISTS marts.dim_tempo;
CREATE TABLE marts.dim_tempo AS
WITH dist_tempo AS (
    SELECT DISTINCT tocado_em::date AS data FROM staging.youtube_music_plays
)

SELECT
    data,
    EXTRACT(YEAR FROM data) AS ano,   -- o ano
    EXTRACT(MONTH FROM data) AS mes,  -- o mês
    EXTRACT(DOW FROM data) AS dia_semana,
    EXTRACT(DOW FROM data) IN (0, 6) AS fim_de_semana
FROM dist_tempo;

DROP TABLE IF EXISTS marts.artista_genero;
CREATE TABLE marts.artista_genero AS
SELECT
    a.artista_id,
    t.genero,
    t.votos
FROM staging.musicbrainz_tags AS t
JOIN marts.dim_artista AS a
    ON t.mbid = a.mbid
   AND t.artista_busca = a.artista;

DROP TABLE IF EXISTS marts.fato_reproducao;
CREATE TABLE marts.fato_reproducao AS
SELECT
    p.play_id,
    p.tocado_em,
    p.tocado_em::date AS data,
    EXTRACT(HOUR FROM p.tocado_em) AS hora,
    a.artista_id,
    m.musica_id,
    p.canal_oficial
FROM staging.youtube_music_plays AS p

LEFT JOIN marts.dim_artista AS a
    ON COALESCE(p.artista, '(desconhecido)') = a.artista
LEFT JOIN marts.dim_musica AS m
    ON p.musica_limpa = m.musica
    AND COALESCE(p.artista, '(desconhecido)') = m.artista



