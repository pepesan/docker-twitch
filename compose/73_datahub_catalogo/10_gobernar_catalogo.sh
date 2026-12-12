#!/bin/bash
# Aplica la gobernanza del catálogo (scripts/gobierno.py): usuarios de laboratorio, dominios con su propietario,
# descripciones, etiquetas y términos del glosario de bases de datos, esquemas, bucket, datasets y del ETL.
# Es idempotente. Requiere la ingesta (./08_ingestar_catalogo.sh) y el ETL (./09_ejecutar_etl.sh).
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps \
  --entrypoint python ingesta -W ignore /app/scripts/gobierno.py
echo "Gobernanza aplicada. Siguiente paso: ./11_emitir_linaje.sh"
