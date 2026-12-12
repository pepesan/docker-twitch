#!/bin/bash
# Lee el topic pagos_web, vuelca los eventos a ./volumes/landing/eventos/pagos_web.jsonl
# y los publica como lh.landing.eventos_web en Iceberg (versionado en Nessie).
# Es el paso de ingesta por micro-lotes: 07_lakehouse_hibrido.sh los lleva a bronze.
set -e
cd "$(dirname "$0")"
mkdir -p volumes/landing/eventos

docker compose -p hibrida_63 exec -T kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka:29092 --topic pagos_web \
  --from-beginning --timeout-ms 15000 > volumes/landing/eventos/pagos_web.jsonl

echo "Eventos volcados: $(wc -l < volumes/landing/eventos/pagos_web.jsonl)"

docker compose -p hibrida_63 --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/publicar_landing.py eventos
