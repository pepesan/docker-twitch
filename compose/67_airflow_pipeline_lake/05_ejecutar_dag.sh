#!/bin/bash
# Lanza una ejecución manual del DAG y espera a que termine.
set -e
cd "$(dirname "$0")"

docker compose exec -T airflow-scheduler airflow dags trigger ingesta_diaria_lake
echo "==> Esperando a que termine la ejecución"
for i in $(seq 1 60); do
  estado=$(docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_diaria_lake -o plain 2>/dev/null | awk '$2 ~ /^manual/ {print $3; exit}')
  case "$estado" in
    success|failed) break ;;
  esac
  sleep 3
done
docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_diaria_lake
