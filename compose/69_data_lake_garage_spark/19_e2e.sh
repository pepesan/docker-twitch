#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 69, desde cero:
#   destruye -> arranca Garage, Garage UI y Spark -> configura el lago -> procesa con Spark
#   -> comprueba resultados e interfaces -> destruye.
# Registra todo en ./e2e.log. Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"
# Evidencias: cada ejecución deja su log en evidencias/ (sin identificadores de clave: se redactan)
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(sed -u -E 's/GK[0-9a-f]{20,}/GK<redactado>/g' | tee "$LOG") 2>&1

FAILED=()
step() { echo; echo "=== $1 ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }

step "Destruir restos anteriores" ./20_destroy.sh
step "Arrancar Garage, Garage UI y Spark" ./01_launch.sh
step "Configurar nodo, clave y bucket" ./04_crear_lago.sh
step "Subir ventas al lago" ./05_subir_ventas.sh
step "Procesar con Spark" ./06_procesar_spark.sh
check "Garage UI responde" curl -sf -o /dev/null http://localhost:8090/
check "Spark master responde" curl -sf -o /dev/null http://localhost:8080/
check "Spark worker responde" curl -sf -o /dev/null http://localhost:8081/
check "Resumen escrito en el bucket" sh -c './aws.sh s3 ls s3://data-lake/resumen/ventas_por_categoria/ | grep -q _SUCCESS'
check "Dos categorías en el resumen" sh -c './07_ver_resumen.sh 2>/dev/null | grep -q "Electrónica.*7.*11.*2111.49"'
step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 69 OK"; else echo "E2E 69 CON FALLOS: ${FAILED[*]}"; exit 1; fi
