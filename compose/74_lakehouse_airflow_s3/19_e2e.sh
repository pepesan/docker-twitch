#!/bin/bash
# Validación de extremo a extremo: entorno desde cero, una ejecución del DAG, recuentos por capa,
# segunda ejecución de la misma fecha (no debe duplicar nada) y destrucción.
set -e
cd "$(dirname "$0")"
FECHA=2026-04-01

fallo() { echo "E2E FALLO: $1" >&2; ./20_destroy.sh >/dev/null 2>&1 || true; exit 1; }

./20_destroy.sh >/dev/null 2>&1 || true
./01_construir_imagenes.sh
./02_arrancar_garage.sh
./03_crear_lago.sh
./04_arrancar_stack.sh
./05_esperar_airflow.sh

./10_ejecutar_dag.sh "$FECHA" || fallo "la ejecución del DAG no terminó en success"
R1=$(./15_ver_lake.sh "$FECHA")
echo "$R1"
# El seed reparte 240 filas entre 2026-04-01 y 2026-04-02: 120 por fecha
echo "$R1" | grep -q "origen=120 bronze=120 silver=120" || fallo "recuentos distintos tras la primera ejecución"
echo "$R1" | grep -q "importe_silver=\(.*\) importe_gold=" || fallo "no se leen importes"

./10_ejecutar_dag.sh "$FECHA" || fallo "la segunda ejecución del DAG falló"
R2=$(./15_ver_lake.sh "$FECHA")
echo "$R2"
# Se compara solo la línea RESUMEN: el listado de S3 cambia entre ejecuciones (nombres y fechas de ficheros)
[ "$(echo "$R1" | grep RESUMEN)" = "$(echo "$R2" | grep RESUMEN)" ] || fallo "la segunda ejecución cambió los recuentos (duplicados)"

./20_destroy.sh
echo "E2E OK"
