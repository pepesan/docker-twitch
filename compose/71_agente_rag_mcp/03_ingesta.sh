#!/bin/bash
# Trocea los documentos de config/documentos (cada uno con su acceso: publico o interno), calcula sus embeddings
# y los guarda en pgvector con su nivel de acceso. Recarga completa. Requiere ./02_modelos.sh.
set -e
cd "$(dirname "$0")"
docker compose --profile jobs run --rm agente python scripts/ingesta.py
