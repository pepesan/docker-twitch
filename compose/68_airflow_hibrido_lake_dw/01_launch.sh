#!/bin/bash
# Levanta Airflow y el DW, espera a que la API responda y activa el DAG diario.
set -e
cd "$(dirname "$0")"

./00_init.sh
docker compose up -d

echo "==> Esperando a la API de Airflow"
for i in $(seq 1 60); do
  if docker run --rm --network 68_airflow_hibrido_lake_dw_default alpine:3.21 wget -q -O /dev/null http://airflow-api-server:8080/api/v2/monitor/health; then
    break
  fi
  sleep 3
done

echo "==> Activando el DAG ingesta_hibrida_dw (programado a diario)"
docker compose exec -T airflow-scheduler airflow dags unpause ingesta_hibrida_dw

echo
echo "UI de Airflow: http://localhost:8080  (usuario airflow; contraseña: ./04_show_user_password.sh)"
echo "DW PostgreSQL: localhost:5444 (usuario dw, contraseña dw, base dw). Consultas: ./06_consultar_dw.sh"
