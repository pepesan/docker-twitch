#!/bin/bash
# Construye la imagen de Spark (perfil jobs) que usan los pasos 04, 05, 07, 08 y 11. Es opcional: si no existe en local, Compose la descarga de Docker Hub.
# Si ya la construyó ./14_construir_imagen.sh, Compose reutiliza la caché y termina enseguida.
set -e
cd "$(dirname "$0")"

echo "==> Construyendo la imagen de Spark"
docker compose -p hibrida_63 --profile jobs build spark

echo "Imagen de Spark lista. Siguiente paso: ./04_generar_batch.sh"
