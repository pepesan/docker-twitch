#!/bin/bash
# Uso: ./10_logs.sh [servicio]   (por defecto, el scheduler de Airflow)
cd "$(dirname "$0")"
docker compose logs --tail=200 -f "${1:-airflow-scheduler}"
