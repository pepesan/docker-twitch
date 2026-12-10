#!/bin/bash
# Levanta Garage y Garage UI, y espera a que Garage responda. Solo arranca los contenedores:
# el nodo, las claves y el bucket los crean ./02_crear_nodo.sh, ./03_crear_claves.sh y ./04_crear_bucket.sh.
# Requiere ./00a_configuracion_garage.sh (la configuración de Garage debe existir como fichero).
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/garage.toml ]; then
  echo "Falta volumes/garage/garage.toml. Ejecute antes ./00a_configuracion_garage.sh" >&2
  exit 1
fi

docker compose -p lakehouse_hudi up -d garage garage-ui

echo -n "Esperando a Garage"
for i in $(seq 1 30); do
  if docker compose -p lakehouse_hudi exec -T garage /garage -c /etc/garage.toml status >/dev/null 2>&1; then
    echo " ... listo"
    echo "Garage levantado. Garage UI: http://localhost:8093. Siguiente paso: ./02_crear_nodo.sh"
    exit 0
  fi
  echo -n "."
  sleep 2
done
echo " ... Garage no responde tras 60 segundos" >&2
exit 1
