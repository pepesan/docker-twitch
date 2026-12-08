#!/bin/bash
# Levanta el origen PostgreSQL y el catálogo DataHub (MySQL, OpenSearch, Kafka, upgrade, GMS y frontend),
# espera a que GMS responda e ingiere los metadatos del origen.
set -e
cd "$(dirname "$0")"

./00_init.sh

docker compose -p datahub_catalogo --env-file volumes/datahub.env up -d

echo "==> Esperando a DataHub GMS (puede tardar varios minutos la primera vez)"
for i in $(seq 1 120); do
  if curl -sf -o /dev/null http://localhost:8085/health; then break; fi
  sleep 5
done
curl -sf -o /dev/null http://localhost:8085/health || { echo "GMS no responde"; exit 1; }

echo "==> Ingesta de metadatos del origen PostgreSQL"
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --build ingesta

echo
echo "DataHub (interfaz web): http://localhost:9002   usuario datahub / contraseña datahub (lab)"
echo "DataHub GMS (API):      http://localhost:8085"
echo "Origen PostgreSQL:      localhost:5476, base tributos, usuario tributos"
echo "Consultas: ./05_consultas.sh"
