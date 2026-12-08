"""Testa se o Python consegue conversar com o Postgres.

Uso: python ingestion/teste_conexao.py
"""
from db import conectar

with conectar() as conn:
    with conn.cursor() as cur:
        cur.execute("SELECT version();")
        resultado = cur.fetchone()

print(f"Conectado! {resultado[0]}")
