#!/bin/bash
# Validación de extremo a extremo: entorno desde cero, ingesta, comprobación de datasets y esquema,
# segunda ingesta (no debe duplicar nada) y destrucción.
set -e
cd "$(dirname "$0")"

fallo() { echo "E2E FALLO: $1" >&2; ./20_destroy.sh >/dev/null 2>&1 || true; exit 1; }

./20_destroy.sh >/dev/null 2>&1 || true
./01_launch.sh

# DataHub indexa de forma asíncrona (Kafka y OpenSearch): la búsqueda puede tardar unos segundos en ver los datasets
for i in $(seq 1 60); do
  C1=$(./05_consultas.sh)
  if echo "$C1" | grep -qE "^Datasets en DataHub: [1-9]"; then break; fi
  sleep 5
done
echo "$C1"
echo "$C1" | grep -qE "^Datasets en DataHub: [1-9]" || fallo "DataHub no lista datasets tras la primera ingesta (5 minutos de espera)"
echo "$C1" | grep -q "tributos.liquidaciones\|liquidaciones" || fallo "no aparece la tabla liquidaciones"

M1=$(./06_ver_metadatos.sh liquidaciones)
echo "$M1"
echo "$M1" | grep -q "liquidacion_id" || fallo "el esquema de liquidaciones no tiene columnas"

./04_ingesta.sh || fallo "la segunda ingesta falló"
C2=$(./05_consultas.sh)
echo "$C2"
[ "$(echo "$C1" | grep '^Datasets en DataHub')" = "$(echo "$C2" | grep '^Datasets en DataHub')" ] \
  || fallo "la segunda ingesta cambió el número de datasets (duplicados)"

./20_destroy.sh
echo "E2E OK"
