#!/bin/bash
# Logs del scheduler (o del servicio que se pase como argumento).
cd "$(dirname "$0")"
docker compose logs --tail=100 -f "${1:-airflow-scheduler}"
