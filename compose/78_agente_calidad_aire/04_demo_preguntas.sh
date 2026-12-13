#!/bin/bash
# Demostración: tres preguntas al agente. Una sobre la metodología del ICA (documento), otra sobre el porcentaje
# anual de una zona (vista del DW) y otra sobre los días de una categoría en 2024 (vista del DW).
# Requiere ./03_ingesta.sh.
set -e
cd "$(dirname "$0")"
docker compose --profile jobs run --rm agente python scripts/agente.py
