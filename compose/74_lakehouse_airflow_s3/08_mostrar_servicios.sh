#!/bin/bash
# Muestra las URL y las credenciales de laboratorio de los servicios accesibles desde el host. No cambia nada.
set -e
cd "$(dirname "$0")"

# Contraseña generada por Airflow para la UI (solo laboratorio). Si aún no está disponible, se indica el script 11.
PASS_AIRFLOW=$(docker compose exec -T airflow-api-server python3 -c "import json; print(json.load(open('/opt/airflow/simple_auth_manager_passwords.json.generated'))['airflow'])" 2>/dev/null || true)
PASS_AIRFLOW=${PASS_AIRFLOW:-"ver ./11_show_user_password.sh"}

echo "Servicios:"
echo "  Airflow (UI)       http://localhost:8088   usuario: airflow  (contraseña: $PASS_AIRFLOW)"
echo "  Spark master       http://localhost:8095"
echo "  Spark worker       http://localhost:8096"
echo "  Garage UI          http://localhost:8094   (sin login, solo localhost)"
echo "  Garage S3 API      http://localhost:3930   (bucket lakehouse)"
echo "  Origen PostgreSQL  localhost:5445         usuario origen / contraseña origen, base ayuntamiento"
