#!/bin/bash
# Para el stack y borra la configuración local (volumes/ y .env).
cd "$(dirname "$0")"
docker compose down -v
rm -rf volumes .env
