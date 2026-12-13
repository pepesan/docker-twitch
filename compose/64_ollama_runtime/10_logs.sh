#!/bin/bash
# Logs del runtime (Ctrl+C para salir)
set -e
cd "$(dirname "$0")"
docker compose logs -f "$@"
