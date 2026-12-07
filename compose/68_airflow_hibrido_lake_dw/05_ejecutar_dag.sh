#!/bin/bash
# Lanza una ejecución manual del DAG y espera a que termine.
set -e
cd "$(dirname "$0")"

docker compose exec -T airflow-scheduler airflow dags trigger ingesta_hibrida_dw
echo "==> Esperando a que termine la ejecución"
for i in $(seq 1 90); do
  estado=$(docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_hibrida_dw -o plain 2>/dev/null | awk '$2 ~ /^manual/ {print $3; exit}')
  case "$estado" in
    success|failed) break ;;
  esac
  sleep 3
done
docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_hibrida_dw
