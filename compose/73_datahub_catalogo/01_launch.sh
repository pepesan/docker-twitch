#!/bin/bash
# Levanta solo los contenedores: los dos dominios, Adminer, Garage, Garage UI y el catálogo DataHub
# (MySQL de metadatos, OpenSearch, Kafka, upgrade, GMS y frontend). No configura nada: el nodo, la clave,
# el bucket y la ingesta son los scripts 02 a 08. Espera a que los dominios y DataHub GMS estén sanos.
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/datahub.env ] || [ ! -f volumes/garage/garage.toml ] || [ ! -d ./volumes/tributos ] || [ ! -d ./volumes/urbanismo ]; then
  echo "Faltan los directorios, los secretos o la configuración de Garage. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi

docker compose -p datahub_catalogo --env-file volumes/datahub.env up -d --wait tributos_postgres urbanismo_mysql
docker compose -p datahub_catalogo --env-file volumes/datahub.env up -d

echo "==> Esperando a DataHub GMS (puede tardar varios minutos la primera vez)"
for i in $(seq 1 120); do
  if curl -sf -o /dev/null http://localhost:8085/health; then break; fi
  sleep 5
done
curl -sf -o /dev/null http://localhost:8085/health || { echo "GMS no responde"; exit 1; }

echo
echo "Dominios:"
echo "  tributos (PostgreSQL):  localhost:5437  base tributos, usuario tributos"
echo "  urbanismo (MySQL):      localhost:3317  base urbanismo, usuario etl"
echo "Adminer:                  http://localhost:8087"
echo "Garage UI:                http://localhost:8090"
echo "DataHub (interfaz web):   http://localhost:9002   usuario datahub / contraseña datahub (lab)"
echo "DataHub GMS (API):        http://localhost:8085"
echo "Siguiente paso: ./02_crear_nodo.sh"
