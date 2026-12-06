#!/bin/bash
# Lee el topic pagos_web y vuelca los eventos a ./volumes/landing/eventos/pagos_web.jsonl.
# Es el paso de ingesta por micro-lotes: Spark procesa ese fichero en 07_lakehouse_hibrido.sh.
set -e
cd "$(dirname "$0")"
mkdir -p volumes/landing/eventos

docker compose -p hibrida_63 exec -T kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server kafka:29092 --topic pagos_web \
  --from-beginning --timeout-ms 15000 > volumes/landing/eventos/pagos_web.jsonl

echo "Eventos volcados: $(wc -l < volumes/landing/eventos/pagos_web.jsonl)"
