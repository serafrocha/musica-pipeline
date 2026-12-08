"""Conexão com o Postgres do projeto, lendo as credenciais do .env."""
import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv

# pasta raiz do projeto (a que tem o .env e o docker-compose.yml)
RAIZ = Path(__file__).resolve().parent.parent

load_dotenv(RAIZ / ".env")


def conectar():
    """Abre uma conexão com o banco do docker compose (porta 5433)."""
    return psycopg.connect(
        host="localhost",
        port=5433,
        user=os.getenv("POSTGRES_USER"),
        password=os.getenv("POSTGRES_PASSWORD"),
        dbname=os.getenv("POSTGRES_DB"),
    )
