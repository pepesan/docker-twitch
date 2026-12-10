#!/bin/bash
# Crea el bucket lakehouse (si no existe) y concede permisos: practica lee y escribe; lector solo lee.
# Requiere las claves (./03_crear_claves.sh) y Garage levantado.
set -e
cd "$(dirname "$0")"

G="docker compose -p lakehouse_hudi exec -T garage /garage -c /etc/garage.toml"
if $G bucket list | grep -q lakehouse; then
  echo "El bucket lakehouse ya existe."
else
  $G bucket create lakehouse
fi
$G bucket allow lakehouse --key practica --read --write --owner
$G bucket allow lakehouse --key lector --read
echo "Bucket lakehouse listo (practica: lectura y escritura; lector: solo lectura). Siguiente paso: ./05_arrancar_spark.sh"
