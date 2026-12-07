#!/usr/bin/env bash
set -e

# Parar si estaba corriendo
docker compose down


# Borrar directorios
docker run --rm -v "$PWD:/trabajo" alpine:3.21 rm -rf /trabajo/data

echo "✔ Directorios y contenedores borrados."

