#!/bin/bash
# Construye la imagen de Spark (perfil jobs) que usan los pasos 06 a 13.
# Si ya la construyó ./00b_construir_imagen.sh, Compose reutiliza la caché y termina enseguida.
set -e
cd "$(dirname "$0")"

echo "==> Construyendo la imagen de Spark"
docker compose -p hibrida_63 --profile jobs build spark

echo "Imagen de Spark lista. Siguiente paso: ./06_generar_batch.sh"
