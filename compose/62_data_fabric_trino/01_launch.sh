#!/bin/bash
# Levanta las fuentes y Trino, espera a que Trino esté listo y lanza una consulta federada
set -e
cd "$(dirname "$0")"

./00_init.sh

docker compose -p data_fabric up -d --wait tributos_postgres urbanismo_mysql
docker compose -p data_fabric up -d trino

echo "==> Esperando a que Trino acepte consultas..."
for i in $(seq 1 60); do
  if docker run --rm --network data_fabric_default alpine:3.21 wget -qO- http://trino:8080/v1/info | grep -q '"starting":false'; then
    echo "    [ok] Trino listo"
    break
  fi
  sleep 3
  if [ "$i" -eq 60 ]; then
    echo "ERROR: Trino no está listo tras 3 minutos" >&2
    exit 1
  fi
done

./05_consultas.sh

echo
echo "Interfaz web de Trino: http://localhost:8088"
echo "Tributos (PostgreSQL):    localhost:5438  usuario tributos / tributos"
echo "Urbanismo (MySQL):      localhost:3318  usuario etl / etl"
echo "Consultas: ./04_catalogos.sh  ./05_consultas.sh  ./06_simular_cambio_dominio.sh"
