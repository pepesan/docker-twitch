#!/bin/bash
# Validación de extremo a extremo del ejemplo 63: entorno desde cero, todos los scripts de uso (00 a 12),
# comprobaciones de cada capa (lago, catálogo Iceberg, streaming, DW y consolas web) y segunda carga de eventos.
# Los pasos 14 y 15 (construir y subir la imagen de Spark) y 13 (logs en vivo) no forman parte de la validación. El paso 18 sí, para no depender de Docker Hub.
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
./01_levantar_servicios.sh || fallo "01_levantar_servicios.sh ha fallado"
./02_preparar_garage.sh || fallo "02_preparar_garage.sh ha fallado"
./03_esperar_nessie.sh || fallo "03_esperar_nessie.sh ha fallado"
./18_construir_spark.sh || fallo "18_construir_spark.sh ha fallado"
./04_generar_batch.sh || fallo "04_generar_batch.sh ha fallado"
./05_productor_kafka.sh 0 200 || fallo "05_productor_kafka.sh ha fallado"
./06_consumir_kafka.sh || fallo "06_consumir_kafka.sh ha fallado"

# Landing versionado: las tres tablas lh.landing aparecen en el catálogo Nessie
ENTRADAS=$(curl -sf "http://localhost:19120/api/v2/trees/main/entries") || fallo "Nessie no responde al listar la rama main"
for t in contribuyentes pagos_ventanilla eventos_web; do
  echo "$ENTRADAS" | grep -q "\"$t\"" || fallo "Nessie no lista lh.landing.$t"
done
echo "Landing en Nessie: lh.landing.contribuyentes, pagos_ventanilla y eventos_web"
./07_lakehouse_hibrido.sh || fallo "07_lakehouse_hibrido.sh ha fallado"
./08_cargar_dw.sh || fallo "08_cargar_dw.sh ha fallado"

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

./01_levantar_servicios.sh >/dev/null   # idempotente: comprueba que siguen en marcha

# Consultas y snapshots del lago
./09_consultas.sh >/dev/null || fallo "las consultas sobre el DW han fallado"
./11_historial_snapshots.sh | grep -q "=== lh.gold.recaudacion_diaria" || fallo "el historial de snapshots no lista la tabla gold"

# Segunda llegada de eventos: 50 nuevos, el MERGE de bronze no duplica y el DW se recalcula
./10_simular_eventos_nuevos.sh || fallo "la simulación de eventos nuevos ha fallado"
PAGOS2=$(dw "SELECT sum(pagos) || '|' || sum(importe_total) FROM dw.fact_recaudacion_diaria")
[ "$PAGOS2" = "450|98100.00" ] || fallo "tras los eventos nuevos se esperaban 450 pagos y 98100.00, hay $PAGOS2"
echo "DW tras los 50 eventos nuevos: 450 pagos, 98100.00 €"

# Consolas web
for url in http://localhost:8091/ http://localhost:8093/; do
  curl -sf -o /dev/null "$url" || fallo "la consola $url no responde"
done
echo "Consolas web: Garage UI (8091) y Redpanda Console (8093) responden"

./12_ps.sh >/dev/null

echo
echo "E2E OK: entorno, scripts 00 a 12 y comprobaciones de lago, catálogo, streaming, DW y consolas."
fin_entorno
