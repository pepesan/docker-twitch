#!/bin/bash
# Muestra las URL y las credenciales de laboratorio de los servicios accesibles desde el host. No cambia nada.
set -e
cd "$(dirname "$0")"

echo "Servicios:"
echo "  Airflow (UI)       http://localhost:8088   usuario: airflow  (contraseña: ./09_show_user_password.sh)"
echo "  Spark master       http://localhost:8095"
echo "  Spark worker       http://localhost:8096"
echo "  Garage UI          http://localhost:8094   (sin login, solo localhost)"
echo "  Garage S3 API      http://localhost:3930   (bucket lakehouse)"
echo "  Origen PostgreSQL  localhost:5445         usuario origen / contraseña origen, base ayuntamiento"
