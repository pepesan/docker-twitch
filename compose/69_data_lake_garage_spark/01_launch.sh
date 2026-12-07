#!/bin/bash
# Prepara los directorios y arranca Garage y Spark (master y worker). Espera a que Garage responda.
set -e
cd "$(dirname "$0")"

./00_init.sh
docker compose up -d --build garage garage-ui spark-master spark-worker

echo -n "Esperando a Garage"
for i in $(seq 1 30); do
  if docker compose exec -T garage /garage -c /etc/garage.toml status >/dev/null 2>&1; then
    echo " ... listo"
    exit 0
  fi
  echo -n "."
  sleep 2
done
echo
echo "Garage no responde tras 60 s. Revisa ./03_logs.sh" >&2
exit 1
