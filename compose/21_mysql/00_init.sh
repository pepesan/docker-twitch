#!/bin/bash

set -e

# Crear carpetas si no existen
mkdir -p data

# Permisos recomendados para MySQL (UID 999 en la imagen oficial).
# Se aplican desde un contenedor: el host solo necesita Docker.
docker run --rm -v "$PWD/data:/datos" alpine:3.21 sh -c 'chown -R 999:999 /datos && chmod 750 /datos'

echo "✔ Carpetas creadas y permisos configurados correctamente"

