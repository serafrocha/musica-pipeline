CREATE TABLE IF NOT EXISTS raw.musicbrainz_artist_search (
    artista_busca TEXT PRIMARY KEY,
    resposta JSONB NOT NULL,
    buscado_em TIMESTAMPTZ NOT NULL DEFAULT now()
);