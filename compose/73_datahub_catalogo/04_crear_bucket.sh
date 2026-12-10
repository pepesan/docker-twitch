#!/bin/bash
# Crea el bucket plataforma (si no existe) y concede a la clave plataforma lectura y escritura sobre él.
# Requiere la clave creada (./03_crear_claves.sh) y Garage levantado.
set -e
cd "$(dirname "$0")"

G="docker compose -p datahub_catalogo --env-file volumes/datahub.env exec -T garage /garage -c /etc/garage.toml"
if $G bucket list | grep -q plataforma; then
  echo "El bucket plataforma ya existe."
else
  $G bucket create plataforma
fi
$G bucket allow plataforma --key plataforma --read --write --owner
echo "Bucket plataforma listo. Siguiente paso: ./05_validar_contratos.sh"
