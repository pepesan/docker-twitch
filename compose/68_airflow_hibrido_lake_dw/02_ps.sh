#!/bin/bash
# Estado de los servicios y de las ejecuciones del DAG.
cd "$(dirname "$0")"
docker compose ps
echo
docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_hibrida_dw 2>/dev/null || true
