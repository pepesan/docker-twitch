#!/bin/bash
# Para el laboratorio y borra los volúmenes con datos (origen, Garage, metadatos de Airflow y logs).
# Conserva .env y el fichero de credenciales de Garage hasta que se borran con este mismo script.
set -e
cd "$(dirname "$0")"

# Sin .env (clon limpio o destrucción repetida), compose no puede interpolar los secretos de Airflow.
# Para parar y borrar no se usan sus valores, así que se dan valores de relleno solo a esta llamada.
export AIRFLOW_INTERNAL_API_SECRET_KEY="${AIRFLOW_INTERNAL_API_SECRET_KEY:-destruccion}"
export AIRFLOW_JWT_SECRET="${AIRFLOW_JWT_SECRET:-destruccion}"

docker compose down -v --remove-orphans
if [ -d volumes ]; then
  docker run --rm -v "$PWD/volumes:/datos" alpine:3.21 sh -c 'rm -rf /datos/* /datos/.[!.]* 2>/dev/null || true'
fi
rm -f .env
echo "Laboratorio destruido."
