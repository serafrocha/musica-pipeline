CREATE OR REPLACE VIEW staging.youtube_music_plays AS
SELECT
    entry_key AS play_id,
    played_at AT TIME ZONE 'America/Sao_Paulo' as tocado_em,
    REGEXP_REPLACE(title, '^Watched ', '') AS musica,
    REGEXP_REPLACE(channel_name, ' - Topic$', '') AS artista,
    split_part(title_url, 'v=', 2) as video_id,
    channel_name LIKE '% - Topic' AS canal_oficial
FROM raw.youtube_music_history;
