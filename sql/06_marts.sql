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
    ON a.artista = mb.artista_busca 