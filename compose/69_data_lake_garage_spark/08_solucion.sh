#!/bin/bash
# Solución del ejercicio de la unidad 2: preparar el lago, subir las ventas, procesarlas con Spark
# y comprobar el resultado en Garage UI (http://localhost:8090) y Spark UI (http://localhost:8080).
set -e
cd "$(dirname "$0")"

./04_crear_lago.sh
./05_subir_ventas.sh
./06_procesar_spark.sh
./07_ver_resumen.sh
echo "Comprueba el resultado en http://localhost:8090 (bucket data-lake) y en http://localhost:8080 (aplicaciones)."
