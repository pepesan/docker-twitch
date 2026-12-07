#!/bin/bash
# Solución del ejercicio de la unidad 2: subir las ventas al lago, procesarlas con Spark
# y comprobar el resultado en Garage UI (http://localhost:8090) y Spark UI (http://localhost:8080).
set -e
cd "$(dirname "$0")"

./05_subir_ventas.sh
./06_procesar_spark.sh
./07_ver_resumen.sh
echo "Comprueba el resultado en http://localhost:8090 (bucket data-lake) y en http://localhost:8080 (aplicaciones)."
