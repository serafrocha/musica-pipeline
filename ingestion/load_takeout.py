"""Carrega o histórico do YouTube Music (Google Takeout) na camada raw.

Uso: python ingestion/load_takeout.py data/raw/watch-history.json

Pode rodar quantas vezes quiser: o que já está no banco é ignorado,
então um export novo do Takeout só acrescenta as reproduções novas.
"""
import hashlib
import json
import sys
from datetime import datetime
from pathlib import Path

from psycopg.types.json import Jsonb

from db import RAIZ, conectar

SQL_TABELA = RAIZ / "sql" / "01_raw.sql"

INSERT = """
    INSERT INTO raw.youtube_music_history
        (entry_key, played_at, title, title_url, channel_name, channel_url, payload, source_file)
    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
    ON CONFLICT (entry_key) DO NOTHING
"""


def ler_historico(caminho):
    """Lê o watch-history.json e devolve a lista de registros."""
    with open(caminho, encoding="utf-8") as arquivo:
        return json.load(arquivo)


def so_youtube_music(registros):
    """Fica só com o que foi tocado no YouTube Music (o resto é YouTube normal)."""
    return [r for r in registros if r.get("header") == "YouTube Music"]


def gerar_chave(registro):
    """Identificador estável de uma reprodução: o mesmo play sempre gera a mesma chave."""
    texto = f"{registro['time']}|{registro.get('titleUrl', '')}|{registro['title']}"
    return hashlib.md5(texto.encode("utf-8")).hexdigest()


def para_linha(registro, nome_arquivo):
    """Transforma um registro do JSON na tupla que vai para o INSERT."""
    canal = (registro.get("subtitles") or [{}])[0]  # 43 registros vêm sem artista
    tocado_em = datetime.fromisoformat(registro["time"].replace("Z", "+00:00"))
    return (
        gerar_chave(registro),
        tocado_em,
        registro["title"],
        registro.get("titleUrl"),
        canal.get("name"),
        canal.get("url"),
        Jsonb(registro),
        nome_arquivo,
    )


def contar(cur):
    cur.execute("SELECT count(*) FROM raw.youtube_music_history")
    return cur.fetchone()[0]


def main():
    if len(sys.argv) != 2:
        print("Uso: python ingestion/load_takeout.py <caminho do watch-history.json>")
        sys.exit(1)

    caminho = Path(sys.argv[1])
    registros = ler_historico(caminho)
    musica = so_youtube_music(registros)
    linhas = [para_linha(r, caminho.name) for r in musica]
    print(f"{len(registros)} registros no arquivo, {len(musica)} do YouTube Music.")

    with conectar() as conn:
        with conn.cursor() as cur:
            cur.execute(SQL_TABELA.read_text(encoding="utf-8"))  # cria a tabela se ainda não existir
            antes = contar(cur)
            cur.executemany(INSERT, linhas)
            depois = contar(cur)

    print(f"Inseridas {depois - antes} reproduções novas ({len(linhas) - (depois - antes)} já estavam no banco).")
    print(f"Total na camada raw: {depois}.")


if __name__ == "__main__":
    main()
