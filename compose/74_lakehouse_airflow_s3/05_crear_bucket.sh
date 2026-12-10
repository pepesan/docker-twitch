#!/bin/bash
# Crea el bucket lakehouse (si no existe) y concede a la clave lakehouse lectura y escritura sobre él.
# Requiere la clave creada (./04_crear_claves.sh) y Garage levantado.
set -e
cd "$(dirname "$0")"

G="docker compose exec -T garage /garage -c /etc/garage.toml"
if $G bucket list | grep -q lakehouse; then
  echo "El bucket lakehouse ya existe."
else
  $G bucket create lakehouse
fi
$G bucket allow lakehouse --key lakehouse --read --write --owner
echo "Bucket lakehouse listo. Siguiente paso: ./06_arrancar_stack.sh"
