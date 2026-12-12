#!/bin/bash
# Validación de extremo a extremo: entorno desde cero, malla de datos, ingesta de los tres orígenes, ETL de Airflow,
# gobernanza, linaje, comprobaciones de datasets, esquema y linaje, segunda ingesta (sin duplicados) y destrucción.
#
# Uso:
#   ./19_e2e.sh             valida y destruye el entorno al final
#   ./19_e2e.sh --mantener  valida y deja el entorno levantado para revisarlo a mano (destruir luego con ./20_destroy.sh)
set -e
cd "$(dirname "$0")"

MANTENER=0
[ "${1:-}" = "--mantener" ] && MANTENER=1

fin_entorno() {
  if [ "$MANTENER" = "1" ]; then
    echo "Entorno dejado levantado. Destruir cuando termines: ./20_destroy.sh"
  else
    ./20_destroy.sh
  fi
}
fallo() {
  echo "E2E FALLO: $1" >&2
  if [ "$MANTENER" = "1" ]; then echo "Entorno dejado levantado para diagnosticar." >&2; exit 1; fi
  ./20_destroy.sh >/dev/null 2>&1 || true
  exit 1
}

./20_destroy.sh >/dev/null 2>&1 || true
./00_init.sh
./01_launch.sh
./02_crear_nodo.sh
./03_crear_claves.sh
./04_crear_bucket.sh
./05_validar_contratos.sh
./06_producto_consumo.sh
./08_ingestar_catalogo.sh
D1=$(curl -s -X POST http://localhost:8085/api/graphql -H 'Content-Type: application/json' \
  -d '{"query":"{ listDomains(input:{start:0,count:20}) { domains { properties { name } } } }"}')
for dominio in Tributos Urbanismo "Plataforma de datos"; do
  echo "$D1" | grep -q "\"$dominio\"" || fallo "falta el dominio $dominio tras ./08_ingestar_catalogo.sh"
done
./09_ejecutar_etl.sh || fallo "el ETL de Airflow no ha terminado correctamente"
./10_gobernar_catalogo.sh
./11_emitir_linaje.sh

# DataHub indexa de forma asíncrona (Kafka y OpenSearch): la búsqueda puede tardar unos segundos
for i in $(seq 1 60); do
  C1=$(./12_consultar_catalogo.sh)
  if echo "$C1" | grep -qE "^Datasets en DataHub: [1-9]"; then break; fi
  sleep 5
done
echo "$C1"
echo "$C1" | grep -qE "^Datasets en DataHub: [1-9]" || fallo "DataHub no lista datasets tras la ingesta (5 minutos de espera)"
echo "$C1" | grep -q "liquidaciones" || fallo "no aparece la tabla liquidaciones (PostgreSQL)"
echo "$C1" | grep -q "expedientes" || fallo "no aparece la tabla expedientes (MySQL)"
echo "$C1" | grep -q "resolucion_por_distrito.csv" || fallo "no aparece el CSV del producto de consumo (S3)"
echo "$C1" | grep -q "resumen_liquidaciones" || fallo "no aparece la tabla resumen_liquidaciones del ETL de Airflow"

M1=$(./13_ver_metadatos.sh liquidaciones)
echo "$M1"
echo "$M1" | grep -q "liquidacion_id" || fallo "el esquema de liquidaciones no tiene columnas"

# El linaje se indexa de forma asíncrona (como el catálogo): se reintenta hasta 5 minutos
for i in $(seq 1 60); do
  L1=$(./14_ver_linaje.sh)
  if echo "$L1" | grep -q "resolucion_por_distrito.csv"; then break; fi
  sleep 5
done
echo "$L1"
echo "$L1" | grep -q "resolucion_por_distrito.csv" || fallo "el linaje no llega al producto de consumo (5 minutos de espera)"

# Linaje del ETL: cada tabla depende directamente de la anterior (el upstream de un dataset es solo su salto inmediato)
upstream_de() {
  curl -s -X POST http://localhost:8085/api/graphql -H 'Content-Type: application/json' \
    -d "{\"query\":\"{ dataset(urn:\\\"urn:li:dataset:(urn:li:dataPlatform:postgres,tributos.public.$1,PROD)\\\") { lineage(input:{direction:UPSTREAM,start:0,count:20}) { relationships { entity { urn } } } } }\"}"
}
upstream_de resumen_liquidaciones | grep -q "tributos.public.liquidaciones_por_contribuyente" || fallo "el linaje del ETL no llega de resumen_liquidaciones a liquidaciones_por_contribuyente"
upstream_de liquidaciones_por_contribuyente | grep -q "tributos.public.liquidaciones_extraccion" || fallo "el linaje del ETL no llega de liquidaciones_por_contribuyente a liquidaciones_extraccion"
upstream_de liquidaciones_extraccion | grep -q "tributos.public.liquidaciones," || fallo "el linaje del ETL no llega de liquidaciones_extraccion a liquidaciones"
echo "Linaje del ETL: resumen_liquidaciones <- liquidaciones_por_contribuyente <- liquidaciones_extraccion <- liquidaciones"

./08_ingestar_catalogo.sh || fallo "la segunda ingesta falló"
C2=$(./12_consultar_catalogo.sh)
echo "$C2"
[ "$(echo "$C1" | grep '^Datasets en DataHub')" = "$(echo "$C2" | grep '^Datasets en DataHub')" ] \
  || fallo "la segunda ingesta cambió el número de datasets (duplicados)"

fin_entorno
echo "E2E OK"
