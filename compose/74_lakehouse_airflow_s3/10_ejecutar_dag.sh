#!/bin/bash
# Lanza una ejecución manual del DAG para una fecha (por defecto 2026-04-01) y espera a que termine.
# Uso: ./10_ejecutar_dag.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"

FECHA=${1:-2026-04-01}
RUN="manual_$(date +%s)"
# Airflow 3 crea los DAG pausados: se despausan antes de lanzar la ejecución
docker compose exec -T airflow-scheduler airflow dags unpause liquidaciones_s3 >/dev/null
docker compose exec -T airflow-scheduler airflow dags trigger liquidaciones_s3 -r "$RUN" -c "{\"fecha\": \"$FECHA\"}"
echo "==> Esperando a que termine la ejecución $RUN (fecha $FECHA)"
ESTADO=""
for i in $(seq 1 200); do
  ESTADO=$(docker compose exec -T airflow-scheduler airflow dags list-runs liquidaciones_s3 -o plain 2>/dev/null | grep "$RUN" | grep -oE 'success|failed|running|queued' | head -1 || true)
  case "$ESTADO" in
    success|failed) break ;;
  esac
  sleep 3
done
echo "Estado final de $RUN: ${ESTADO:-desconocido}"
docker compose exec -T airflow-scheduler airflow tasks states-for-dag-run liquidaciones_s3 "$RUN" -o plain || true
[ "$ESTADO" = "success" ]
