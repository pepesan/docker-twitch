#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 72, desde cero:
#   destruye -> arranca el lakehouse (master, worker, datos y capas bronze/silver/gold)
#   -> ejecuta la solución (07) -> comprueba resultados e interfaz -> destruye.
# Registra todo en evidencias/. Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(sed -u -E 's/GK[0-9a-f]{20,}/GK<redactado>/g' | tee "$LOG") 2>&1

FAILED=()
step() { echo; echo "=== $1 ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }

SALIDA=$(mktemp)
GOLD=$(mktemp)
REG=$(mktemp)
trap 'rm -f "$SALIDA" "$GOLD" "$REG"' EXIT

step "Destruir restos anteriores" ./20_destroy.sh
step "Preparar directorios" ./00_preparar_directorios.sh
step "Generar la configuración de Garage" ./00a_configuracion_garage.sh
step "Arrancar Garage y su UI" ./01_arrancar_garage.sh
step "Asignar el rol del nodo" ./02_crear_nodo.sh
step "Crear las claves de acceso" ./03_crear_claves.sh
step "Crear el bucket lakehouse" ./04_crear_bucket.sh
step "Arrancar el cluster Spark (master y worker)" ./05_arrancar_spark.sh
step "Generar los ficheros de origen" ./06_generar_datos.sh
step "Capa bronze (tarea Spark)" ./07_cargar_bronze.sh
step "Ver la capa bronze" ./08_ver_bronze.sh
step "Capa silver (tarea Spark)" ./09_cargar_silver.sh
step "Ver la capa silver" ./10_ver_silver.sh
step "Capa gold (tarea Spark)" ./11_cargar_gold.sh
step "Ver la capa gold" ./12_ver_gold.sh
check "Spark master responde" curl -sf -o /dev/null http://localhost:8080/
check "Spark worker responde" curl -sf -o /dev/null http://localhost:8081/
step "Solución del ejercicio (viaje en el tiempo)" sh -c "./14_solucion.sh | tee '$SALIDA'"
check "Filas actuales de silver.liquidaciones" grep -q "Filas actuales: 320" "$SALIDA"
check "Filas de la primera versión" grep -q "Filas en la primera versión: 300" "$SALIDA"
step "Consultas sobre gold e historial" sh -c "./13_consultas.sh 2>&1 | tee '$GOLD'"
check "Gold: 130 filas de recaudación mensual (mes, distrito y canal)" grep -q "Filas en gold.recaudacion_mensual: 130" "$GOLD"
check "Historial: carga inicial y upsert registradas (2 commits)" sh -c "[ \$(grep -cE '\\.commit$' '$GOLD') -ge 2 ]"
step "Timeline y ficheros del último commit" sh -c "./15_registro_hudi.sh | tee '$REG'"
check "Timeline con commits completados" grep -q "\.commit" "$REG"
check "Commit con ficheros escritos (parquet)" grep -q "parquet" "$REG"
step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 72 OK"; else echo "E2E 72 CON FALLOS: ${FAILED[*]}"; exit 1; fi
