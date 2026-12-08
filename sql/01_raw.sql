-- camada raw: o histórico do youtube music como veio do google takeout
-- uma linha por reprodução, sem limpeza nenhuma (o "Watched " e o " - Topic" continuam lá)
CREATE TABLE IF NOT EXISTS raw.youtube_music_history (
    entry_key    TEXT PRIMARY KEY,       -- md5 de time + link + título: evita duplicar ao recarregar
    played_at    TIMESTAMPTZ NOT NULL,   -- campo "time" do takeout (vem em UTC)
    title        TEXT NOT NULL,          -- campo "title", ex: "Watched Between the Bars"
    title_url    TEXT,                   -- link do vídeo, de onde sai o video_id
    channel_name TEXT,                   -- subtitles[0].name, ex: "Elliott Smith - Topic"
    channel_url  TEXT,                   -- subtitles[0].url
    payload      JSONB NOT NULL,         -- o registro original inteiro, para nunca perder nada
    source_file  TEXT NOT NULL,          -- de qual arquivo veio
    loaded_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
