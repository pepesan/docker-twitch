#!/bin/bash
# Validación de extremo a extremo: entorno desde cero, una ejecución del DAG, recuentos por capa,
# segunda ejecución de la misma fecha (no debe duplicar nada) y destrucción.
set -e
cd "$(dirname "$0")"
FECHA=2026-04-01

fallo() { echo "E2E FALLO: $1" >&2; ./22_destroy.sh >/dev/null 2>&1 || true; exit 1; }

./22_destroy.sh >/dev/null 2>&1 || true
./00_init.sh
./01_launch.sh

./12_ejecutar_dag.sh "$FECHA" || fallo "la ejecución del DAG no terminó en success"
R1=$(./20_ver_lake.sh "$FECHA")
echo "$R1"
# El seed reparte 240 filas entre 2026-04-01 y 2026-04-02: 120 por fecha
echo "$R1" | grep -q "origen=120 bronze=120 silver=120" || fallo "recuentos distintos tras la primera ejecución"
echo "$R1" | grep -q "importe_silver=\(.*\) importe_gold=" || fallo "no se leen importes"

# Vistas por capa: cada script debe leer su tabla con datos para la fecha
./14_ver_bronze.sh "$FECHA" >/dev/null || fallo "no se puede leer bronze"
./17_ver_silver.sh "$FECHA" >/dev/null || fallo "no se puede leer silver"
./19_ver_gold.sh "$FECHA" >/dev/null || fallo "no se puede leer gold"

./12_ejecutar_dag.sh "$FECHA" || fallo "la segunda ejecución del DAG falló"
R2=$(./20_ver_lake.sh "$FECHA")
echo "$R2"
# Se compara solo la línea RESUMEN: el listado de S3 cambia entre ejecuciones (nombres y fechas de ficheros)
[ "$(echo "$R1" | grep RESUMEN)" = "$(echo "$R2" | grep RESUMEN)" ] || fallo "la segunda ejecución cambió los recuentos (duplicados)"

./22_destroy.sh
echo "E2E OK"
