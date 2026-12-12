#!/bin/bash
# Lanza una ejecución manual del DAG para una fecha (por defecto 2026-04-01) y espera a que termine.
# Uso: ./12_ejecutar_dag.sh [AAAA-MM-DD] [desde] [hasta]
#   desde / hasta: bronze, validar_bronze, silver o gold. Solo se ejecutan las tareas del rango; las demás
#   salen omitidas. Sin desde ni hasta se ejecuta el DAG completo.
set -e
cd "$(dirname "$0")"

FECHA=${1:-2026-04-01}
DESDE=${2:-}
HASTA=${3:-}
RUN="manual_$(date +%s)"
CONF="{\"fecha\": \"$FECHA\""
[ -n "$DESDE" ] && CONF="$CONF, \"desde\": \"$DESDE\""
[ -n "$HASTA" ] && CONF="$CONF, \"hasta\": \"$HASTA\""
CONF="$CONF}"
# Airflow 3 crea los DAG pausados: se despausan antes de lanzar la ejecución
docker compose exec -T airflow-scheduler airflow dags unpause liquidaciones_s3 >/dev/null
docker compose exec -T airflow-scheduler airflow dags trigger liquidaciones_s3 -r "$RUN" -c "$CONF"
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
