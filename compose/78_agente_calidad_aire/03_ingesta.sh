#!/bin/bash
# Carga el DW (hojas 1.1 y 2.3 del libro de Eustat) y la metodología del ICA (hoja Detalle) en pgvector, con embeddings.
# Recarga completa. Requiere ./02_modelos.sh y el libro en volumes/fuentes/ (lo deja ./00_init.sh).
set -e
cd "$(dirname "$0")"
docker compose --profile jobs run --rm agente python scripts/ingesta.py
echo "Siguiente paso: ./04_demo_preguntas.sh"
