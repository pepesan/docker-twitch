#!/bin/bash
# Ingiere los metadatos de los tres orígenes en DataHub: PostgreSQL (tributos), MySQL (urbanismo) y el bucket
# plataforma de Garage (S3). Es idempotente: DataHub actualiza las entidades, no las duplica.
# El bucket solo tiene el producto de consumo después de ./06_producto_consumo.sh, y requiere ./03_crear_claves.sh.
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/s3.env ]; then
  echo "Falta volumes/garage/s3.env: ejecuta antes ./03_crear_claves.sh" >&2
  exit 1
fi
set -a
. volumes/garage/s3.env
set +a

for receta in postgres_tributos.yml mysql_urbanismo.yml s3_plataforma.yml; do
  echo "==> Ingesta: $receta"
  docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm \
    ingesta datahub ingest -c "/app/config/$receta"
done
echo "Ingesta completa. Siguiente paso: ./09_emitir_linaje.sh"
