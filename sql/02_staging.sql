CREATE OR REPLACE VIEW staging.youtube_music_plays AS
SELECT
    entry_key AS play_id,
    played_at AT TIME ZONE 'America/Sao_Paulo' as tocado_em,
    REGEXP_REPLACE(title, '^Watched ', '') AS musica,
    REGEXP_REPLACE(channel_name, ' - Topic$', '') AS artista,
    split_part(title_url, 'v=', 2) as video_id,
    channel_name LIKE '% - Topic' AS canal_oficial,
    -- tira o último parêntese com remaster/mix (mesma gravação, outro áudio);
    -- takes, versões acústicas e demos continuam separados
    REGEXP_REPLACE(
        REGEXP_REPLACE(title, '^Watched ', ''),
        '\s*\([^)]*(remaster|mix)[^)]*\)$', '', 'i'
    ) AS musica_limpa
FROM raw.youtube_music_history;
