#!/bin/bash
# Envía eventos de pedidos web al topic pedidos_web de Kafka.
# Uso: ./05_productor_kafka.sh [primer_indice] [cantidad]   (por defecto 0 y 200)
set -e
cd "$(dirname "$0")"
INICIO=${1:-0}
CANTIDAD=${2:-200}

docker compose -p hibrida_63 exec -T kafka /opt/kafka/bin/kafka-topics.sh \
  --bootstrap-server kafka:29092 --create --if-not-exists \
  --topic pedidos_web --partitions 1 --replication-factor 1 >/dev/null

docker compose -p hibrida_63 --profile jobs run --rm -T spark \
  python3 /app/scripts/generar_eventos.py "$INICIO" "$CANTIDAD" \
  | docker compose -p hibrida_63 exec -T kafka /opt/kafka/bin/kafka-console-producer.sh \
      --bootstrap-server kafka:29092 --topic pedidos_web

echo "Enviados $CANTIDAD eventos a pedidos_web (desde el índice $INICIO)"
