#!/bin/bash
# Validación de extremo a extremo del ejemplo 63: entorno desde cero, todos los scripts de uso (01 a 14),
# comprobaciones de cada capa (lago, catálogo Iceberg, streaming, DW y consolas web) y segunda carga de eventos.
# Los pasos 00b y 00c (construir y subir la imagen de Spark) y 15 (logs en vivo) no forman parte de la validación.
#
# Uso:
#   ./19_e2e.sh             valida y destruye el entorno al final
#   ./19_e2e.sh --mantener  valida y deja el entorno levantado para revisarlo a mano (destruir luego con ./20_destroy.sh)
set -e
cd "$(dirname "$0")"

MANTENER=0
[ "${1:-}" = "--mantener" ] && MANTENER=1

fin_entorno() {
  if [ "$MANTENER" = "1" ]; then
    echo "Entorno dejado levantado. Destruir cuando termines: ./20_destroy.sh"
  else
    ./20_destroy.sh
  fi
}
fallo() {
  echo "E2E FALLO: $1" >&2
  if [ "$MANTENER" = "1" ]; then echo "Entorno dejado levantado para diagnosticar." >&2; exit 1; fi
  ./20_destroy.sh >/dev/null 2>&1 || true
  exit 1
}
dw() { docker compose -p hibrida_63 exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "$1"; }

./20_destroy.sh >/dev/null 2>&1 || true
./00_init.sh
./01_launch.sh || fallo "01_launch.sh ha fallado"

# Servicios permanentes en marcha
SERVICIOS=$(docker compose -p hibrida_63 ps --status running --services)
for s in garage garage-ui nessie kafka kafka-ui dw_postgres; do
  echo "$SERVICIOS" | grep -qx "$s" || fallo "el servicio $s no está en marcha"
done
echo "Servicios en marcha: garage, garage-ui, nessie, kafka, kafka-ui, dw_postgres"

# Lago: bucket de la plataforma y catálogo Nessie
docker compose -p hibrida_63 exec -T garage /garage -c /etc/garage.toml bucket list | grep -q "lakehouse" \
  || fallo "no existe el bucket lakehouse en Garage"
curl -sf "http://localhost:19120/iceberg/v1/config?warehouse=lab" >/dev/null || fallo "Nessie no responde en localhost:19120"

# Streaming: el topic pagos_web existe
docker compose -p hibrida_63 exec -T kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server kafka:29092 --list \
  | grep -qx "pagos_web" || fallo "no existe el topic pagos_web"

# Primera carga: 200 pagos de ventanilla y 200 web, 210 filas en gold
PAGOS=$(dw "SELECT sum(pagos) || '|' || sum(importe_total) FROM dw.fact_recaudacion_diaria")
[ "$PAGOS" = "400|86420.00" ] || fallo "carga inicial del DW: se esperaban 400 pagos y 86420.00, hay $PAGOS"
FILAS=$(dw "SELECT count(*) FROM dw.fact_recaudacion_diaria")
[ "$FILAS" = "210" ] || fallo "gold: se esperaban 210 filas en el DW, hay $FILAS"
echo "DW tras la primera carga: 400 pagos, 86420.00 €, 210 filas"

./02_levantar_servicios.sh >/dev/null   # idempotente: comprueba que siguen en marcha

# Consultas y snapshots del lago
./11_consultas.sh >/dev/null || fallo "las consultas sobre el DW han fallado"
./13_historial_snapshots.sh | grep -q "=== lh.gold.recaudacion_diaria" || fallo "el historial de snapshots no lista la tabla gold"

# Segunda llegada de eventos: 50 nuevos, el MERGE de bronze no duplica y el DW se recalcula
./12_simular_eventos_nuevos.sh || fallo "la simulación de eventos nuevos ha fallado"
PAGOS2=$(dw "SELECT sum(pagos) || '|' || sum(importe_total) FROM dw.fact_recaudacion_diaria")
[ "$PAGOS2" = "450|98100.00" ] || fallo "tras los eventos nuevos se esperaban 450 pagos y 98100.00, hay $PAGOS2"
echo "DW tras los 50 eventos nuevos: 450 pagos, 98100.00 €"

# Consolas web
for url in http://localhost:8090/ http://localhost:8093/; do
  curl -sf -o /dev/null "$url" || fallo "la consola $url no responde"
done
echo "Consolas web: Garage UI (8090) y Kafka UI (8093) responden"

./14_ps.sh >/dev/null

echo
echo "E2E OK: entorno, scripts 01 a 14 y comprobaciones de lago, catálogo, streaming, DW y consolas."
fin_entorno
