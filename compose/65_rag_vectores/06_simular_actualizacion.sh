#!/bin/bash
# Cambia la política de devoluciones (de 30 a 45 días) en la copia de trabajo, reingesta
# y repite la pregunta: la respuesta cambia sin reentrenar ningún modelo.
set -e
cd "$(dirname "$0")"
PREGUNTA="¿Cuánto tiempo tengo para devolver un producto?"

echo "==> Antes del cambio:"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py consulta "$PREGUNTA" pgvector

cp config/actualizacion/politica_devoluciones_v2.md ./volumes/documentos/politica_devoluciones.md
./04_ingesta.sh

echo "==> Después del cambio:"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py consulta "$PREGUNTA" pgvector
