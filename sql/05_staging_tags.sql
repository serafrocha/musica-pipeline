SELECT
    candidato ->> 'id' AS mbid,
    a.artista_busca,
    tags ->> 'name' AS genero,
    (tags ->> 'count')::int AS votos
FROM
    raw.musicbrainz_artist_search m,
    jsonb_array_elements(m.resposta -> 'artists') AS candidato,
    jsonb_array_elements(candidato -> 'tags') AS tags
JOIN staging.musicbrainz_artistas AS a
    ON candidato ->> 'id' = a.mbid
WHERE (tags ->> 'count')::int >= 1;
