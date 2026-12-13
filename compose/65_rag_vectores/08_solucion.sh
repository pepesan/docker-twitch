#!/bin/bash
# Solución del ejercicio práctico de la presentación M3 (A9): cuántos fragmentos llegan al modelo
# con TOP_K=1 y con TOP_K=3. Debe devolver 1 fuente con TOP_K=1 y 3 fuentes con TOP_K=3.
# Requiere ./06_ingesta.sh.
set -e
cd "$(dirname "$0")"
PREGUNTA="¿Cuánto tiempo tengo para devolver un producto?"
for K in 1 3; do
  echo "== TOP_K=$K"
  SALIDA=$(docker compose -p rag_vectores --profile jobs run --rm -T -e TOP_K=$K rag python scripts/rag.py consulta "$PREGUNTA" pgvector)
  echo "$SALIDA"
  N=$(echo "$SALIDA" | grep -c "similitud")
  echo "fuentes que llegan al modelo: $N"
  [ "$N" -eq "$K" ] || { echo "se esperaban $K fuentes y llegaron $N"; exit 1; }
done
