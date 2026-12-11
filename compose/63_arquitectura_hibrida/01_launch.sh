#!/bin/bash
# Arranque completo en orden: prepara ./volumes, levanta servicios, prepara Garage, espera a Nessie,
# construye Spark y ejecuta el flujo de datos (lotes, streaming, lakehouse y DW).
# Cada paso está en su propio script; para ejecutarlos uno a uno, sigue el orden de la lista.
set -e
cd "$(dirname "$0")"

./00_init.sh
./02_levantar_servicios.sh
./03_preparar_garage.sh
./04_esperar_nessie.sh
./05_construir_spark.sh

./06_generar_batch.sh
./07_productor_kafka.sh 0 200
./08_consumir_kafka.sh
./09_lakehouse_hibrido.sh
./10_cargar_dw.sh
./11_consultas.sh

echo
echo "Arquitectura híbrida lista. Consultas: ./11_consultas.sh"
