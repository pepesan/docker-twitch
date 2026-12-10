#!/bin/bash
# Levanta los dos dominios (PostgreSQL de tributos y MySQL de urbanismo) y espera a que estén sanos.
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh up -d --wait tributos_postgres urbanismo_mysql
