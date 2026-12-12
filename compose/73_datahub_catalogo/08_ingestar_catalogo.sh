#!/bin/bash
# Crea los tres dominios (tributos, urbanismo, plataforma) e ingiere los metadatos de los tres orígenes en DataHub:
# PostgreSQL (tributos), MySQL (urbanismo) y el bucket plataforma de Garage (S3). Es idempotente: DataHub actualiza
# las entidades, no las duplica.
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

# Crea los dominios antes de la ingesta: las recetas los asignan a cada dataset (simple_add_domain).
# Se emiten con el SDK de Python (el subcomando «datahub domain» no existe en la CLI 1.9.0).
echo "==> Dominios"
PY_DOMINIOS=$(cat <<'EOF'
from datahub.emitter.mcp import MetadataChangeProposalWrapper
from datahub.emitter.rest_emitter import DatahubRestEmitter
from datahub.metadata.schema_classes import DomainPropertiesClass

DOMINIOS = [
    ("tributos", "Tributos", "Liquidaciones, contribuyentes y el producto dp_liquidaciones. Responsable: Ana."),
    ("urbanismo", "Urbanismo", "Expedientes de licencias y el producto dp_expedientes. Responsable: Luis."),
    ("plataforma", "Plataforma de datos", "Producto de consumo por distrito en el bucket plataforma. Responsable: Eva."),
]
emisor = DatahubRestEmitter(gms_server="http://datahub-gms:8080")
for id_dominio, nombre, descripcion in DOMINIOS:
    emisor.emit(MetadataChangeProposalWrapper(
        entityUrn=f"urn:li:domain:{id_dominio}",
        aspect=DomainPropertiesClass(name=nombre, description=descripcion)))
    print(f"[ok] dominio {id_dominio}: {nombre}")
EOF
)
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps \
  --entrypoint python ingesta -c "$PY_DOMINIOS"

for receta in postgres_tributos.yml mysql_urbanismo.yml s3_plataforma.yml; do
  echo "==> Ingesta: $receta"
  docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps \
    ingesta datahub ingest -c "/app/config/$receta"
done
echo "Ingesta completa. Siguiente paso: ./11_emitir_linaje.sh"
