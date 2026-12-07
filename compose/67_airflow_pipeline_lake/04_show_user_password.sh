#!/bin/bash
# Muestra la contraseña del usuario de la UI. Airflow la genera al arrancar la API.
cd "$(dirname "$0")"
docker compose exec -T airflow-api-server cat /opt/airflow/simple_auth_manager_passwords.json.generated
echo
