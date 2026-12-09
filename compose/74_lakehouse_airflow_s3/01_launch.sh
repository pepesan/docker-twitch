#!/bin/bash
# Prepara volumes, levanta Garage, crea el lago y después el resto (origen, Spark y Airflow).
# Airflow necesita s3.env montado, por eso el lago se crea antes.
set -e
cd "$(dirname "$0")"

./00_init.sh
docker compose build
docker compose up -d garage garage-ui
echo "==> Esperando a Garage"
for i in $(seq 1 60); do
  if docker compose exec -T garage /garage -c /etc/garage.toml status >/dev/null 2>&1; then break; fi
  sleep 2
done
./lago_crear.sh

docker compose up -d
echo "==> Esperando a Airflow (API)"
for i in $(seq 1 90); do
  if curl -fsS http://localhost:8088/api/v2/monitor/health >/dev/null 2>&1; then
    echo "Airflow responde."
    break
  fi
  sleep 3
done

echo
echo "Servicios:"
echo "  Airflow (UI)       http://localhost:8088   usuario: airflow  (contraseña: ./04_show_user_password.sh)"
echo "  Spark master       http://localhost:8095"
echo "  Spark worker       http://localhost:8096"
echo "  Garage UI          http://localhost:8094   (sin login, solo localhost)"
echo "  Garage S3 API      http://localhost:3930   (bucket lakehouse)"
echo "  Origen PostgreSQL  localhost:5445         usuario origen / contraseña origen, base ayuntamiento"
