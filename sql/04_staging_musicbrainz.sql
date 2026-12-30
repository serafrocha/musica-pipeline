DROP VIEW IF EXISTS staging.musicbrainz_artistas CASCADE;
CREATE OR REPLACE VIEW staging.musicbrainz_artistas AS
WITH candidatos_ranqueados AS (
    SELECT 
    candidato ->> 'id' as mbid, 
    artista_busca, 
    candidato ->> 'name' as nome, 
    (candidato ->> 'score')::int  as score, 
    candidato ->> 'type' AS tipo,
    candidato ->> 'country' as pais,
    LEFT(candidato -> 'life-span' ->> 'begin', 4)::int as ano_inicio,
    -- desempate: nome idêntico ao buscado vem antes do score (ex.: Beck, não Rufus Beck)
    ROW_NUMBER() OVER (
        PARTITION BY artista_busca
        ORDER BY (LOWER(candidato ->> 'name') = LOWER(artista_busca)) DESC,
                 (candidato ->> 'score')::int DESC
    ) AS posicao
    FROM raw.musicbrainz_artist_search m, jsonb_array_elements(m.resposta -> 'artists') AS candidato
)

SELECT mbid, artista_busca, nome, score, tipo, pais, ano_inicio from candidatos_ranqueados
WHERE posicao = 1;
