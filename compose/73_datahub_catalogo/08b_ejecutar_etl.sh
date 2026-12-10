#!/bin/bash
# Ejecuta el ETL de Airflow (dags/resumen_liquidaciones.py) sobre la base tributos: extrae, transforma y carga el
# resumen de liquidaciones. Espera a que el run termine. Al acabar, DataHub tiene el linaje completo del ETL.
# Requiere el compose en marcha (./01_launch.sh) y la ingesta (./08_ingestar_catalogo.sh).
set -e
cd "$(dirname "$0")"

DAG=resumen_liquidaciones
docker exec dc_airflow airflow dags unpause "$DAG" >/dev/null
docker exec dc_airflow airflow dags trigger "$DAG" >/dev/null
echo "==> Run lanzado: $DAG"

for i in $(seq 1 60); do
  estado=$(docker exec dc_airflow airflow dags list-runs "$DAG" 2>/dev/null \
    | grep -m1 'manual__' | awk -F'|' '{gsub(/ /, "", $3); print $3}')
  case "$estado" in
    success) echo "ETL completado (extraer, transformar, cargar y registrar_linaje)."
             echo "Siguiente paso: ./08c_gobernar_catalogo.sh"; exit 0 ;;
    failed)  echo "El run del ETL ha fallado; revisa ./14_logs.sh" >&2; exit 1 ;;
  esac
  sleep 5
done
echo "El ETL no ha terminado en 5 minutos (último estado: ${estado:-desconocido})" >&2
exit 1
