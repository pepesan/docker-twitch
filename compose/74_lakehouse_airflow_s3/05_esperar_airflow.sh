#!/bin/bash
# Espera a que la API de Airflow responda (hasta 4,5 minutos). No cambia nada.
# Requiere ./04_arrancar_stack.sh.
set -e
cd "$(dirname "$0")"

echo -n "Esperando a Airflow (API)"
for i in $(seq 1 90); do
  if curl -fsS http://localhost:8088/api/v2/monitor/health >/dev/null 2>&1; then
    echo " ... listo"
    echo "Airflow responde. Siguiente paso: ./06_mostrar_servicios.sh"
    exit 0
  fi
  echo -n "."
  sleep 3
done
echo " ... Airflow no responde tras 4,5 minutos. Revise ./08_logs.sh airflow-webserver" >&2
exit 1
