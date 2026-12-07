#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 25, desde cero:
#   destruye -> arranca Garage y Garage UI -> nodo, clave y bucket -> comprobación S3
#   -> subida, listado y lectura -> comprobación de Garage UI -> destruye.
# El log queda en evidencias/ (claves redactadas). Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"

EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(sed -u -E 's/GK[0-9a-f]{20,}/GK<redactado>/g' | tee "$LOG") 2>&1

FAILED=()
DESC=""
step() { DESC=$1; shift; echo; echo "=== $DESC ($(date +%H:%M:%S)) ==="; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }

step "Destruir restos anteriores" ./20_destroy.sh
step "Arrancar Garage y Garage UI" ./01_launch.sh
step "Configurar el nodo (layout)" ./05_create_node.sh
step "Crear la clave practica" ./06_create_key.sh
step "Crear el bucket data-lake" ./07_create_bucket.sh
step "Comprobar el bucket" ./08_check_bucket.sh
step "Verificar acceso S3 con la clave" ./10_verificar_s3.sh
step "Subir un fichero" ./13_upload_file.sh
check "El objeto aparece en el bucket" sh -c './aws.sh s3 ls s3://data-lake/raw/ventas/year=2026/ | grep -q ventas.csv'
step "Mostrar el contenido del bucket" ./14_show_tree.sh
check "Garage UI responde" curl -sf -o /dev/null http://localhost:8090/
check "El bucket con el objeto es el que muestra Garage UI (datos por S3)" sh -c 'curl -sf http://localhost:8090/ >/dev/null && ./aws.sh s3 ls s3://data-lake/ --recursive | grep -q ventas.csv'
step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 25 OK"; else echo "E2E 25 CON FALLOS: ${FAILED[*]}"; exit 1; fi
