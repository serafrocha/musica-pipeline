DROP VIEW IF EXISTS staging.musicbrainz_artistas;
CREATE OR REPLACE VIEW staging.musicbrainz_artistas AS
WITH candidatos_ranqueados AS (
    SELECT 
    candidato ->> 'id' as mbid, 
    artista_busca, 
    candidato ->> 'name' as nome, 
    (candidato ->> 'score')::int  as score, 
    candidato ->> 'country' as pais, 
    ROW_NUMBER() OVER (PARTITION BY artista_busca ORDER BY (candidato ->> 'score')::int DESC) AS posicao
    FROM raw.musicbrainz_artist_search m, jsonb_array_elements(m.resposta -> 'artists') AS candidato
)

SELECT mbid, artista_busca, nome, score, pais from candidatos_ranqueados
WHERE posicao = 1