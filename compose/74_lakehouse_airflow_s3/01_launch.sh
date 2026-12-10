#!/bin/bash
# Levanta el ejemplo completo encadenando un script por paso: Garage, lago, stack, espera a Airflow y servicios.
# Requiere ./00a y ./00b (secretos y configuración de Garage). Las imágenes propias (Airflow y Spark) se construyen con ./00c_construir_imagen.sh;
# si no están en local, Compose las descarga de Docker Hub.
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/garage.toml ]; then
  echo "Falta volumes/garage/garage.toml. Ejecute antes ./00_preparar_directorios.sh, ./00a_generar_secretos_airflow.sh y ./00b_configuracion_garage.sh" >&2
  exit 1
fi

for IMAGEN in pepesan/lakehouse-airflow-s3:3.4.0 pepesan/lakehouse-spark-s3:4.1.4; do
  if ! docker image inspect "$IMAGEN" >/dev/null 2>&1; then
    echo "Aviso: no está en local $IMAGEN. Compose la descargará de Docker Hub (o ejecute ./00c_construir_imagen.sh)."
  fi
done

./02_arrancar_garage.sh
./03_crear_nodo.sh
./04_crear_claves.sh
./05_crear_bucket.sh
./06_arrancar_stack.sh
./07_esperar_airflow.sh
./08_mostrar_servicios.sh
