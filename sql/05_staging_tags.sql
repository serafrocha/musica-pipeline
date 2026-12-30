DROP VIEW IF EXISTS staging.musicbrainz_tags;
CREATE OR REPLACE VIEW staging.musicbrainz_tags AS
SELECT
    candidato ->> 'id' AS mbid,
    a.artista_busca,
    tags ->> 'name' AS genero,
    (tags ->> 'count')::int AS votos
FROM
    raw.musicbrainz_artist_search m,
    jsonb_array_elements(m.resposta -> 'artists') AS candidato,
    jsonb_array_elements(candidato -> 'tags') AS tags,
    staging.musicbrainz_artistas a
WHERE
    candidato ->> 'id' = a.mbid
    AND m.artista_busca = a.artista_busca
    AND (tags ->> 'count')::int >= 1;
