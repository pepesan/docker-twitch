#!/bin/bash
# Muestra el registro de auditoría: cada llamada del agente a una herramienta, con sus argumentos y su resumen.
# Se consulta con el rol rag (propietario); el agente no puede leer esta tabla.
# Requiere ./01_arrancar.sh.
set -e
cd "$(dirname "$0")"
docker compose exec -T docs_pgvector psql -U rag -d docs -c \
  "SELECT id, momento, herramienta, argumentos, resumen FROM auditoria ORDER BY id;"
