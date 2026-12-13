#!/bin/bash
# Demostración: tres preguntas al agente. Una sobre un documento público, otra sobre el DW y otra sobre un
# dato que solo está en un documento interno (el agente debe decir que no lo tiene). Requiere ./03_ingesta.sh.
set -e
cd "$(dirname "$0")"
docker compose --profile jobs run --rm agente python scripts/agente.py
