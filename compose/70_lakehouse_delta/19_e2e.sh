#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 70, desde cero:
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
OPT=$(mktemp)
trap 'rm -f "$SALIDA" "$GOLD" "$REG" "$OPT"' EXIT

step "Destruir restos anteriores" ./20_destroy.sh
step "Preparar la configuración" ./00_init.sh
step "Arrancar Garage" ./01_arrancar_garage.sh
step "Crear el lago (bucket y claves)" ./02_crear_lago.sh
step "Arrancar Spark (master y worker)" ./03_arrancar_spark.sh
step "Generar los ficheros de origen" ./04_generar_datos.sh
step "Capa bronze (tarea Spark)" ./05_cargar_bronze.sh
step "Ver la capa bronze" ./06_ver_bronze.sh
step "Capa silver (tarea Spark)" ./07_cargar_silver.sh
step "Ver la capa silver" ./08_ver_silver.sh
step "Capa gold (tarea Spark)" ./09_cargar_gold.sh
step "Ver la capa gold" ./10_ver_gold.sh
check "Spark master responde" curl -sf -o /dev/null http://localhost:8090/
check "Spark worker responde" curl -sf -o /dev/null http://localhost:8091/
step "Solución del ejercicio (viaje en el tiempo)" sh -c "./12_solucion.sh | tee '$SALIDA'"
check "Filas actuales de silver.liquidaciones" grep -q "Filas actuales: 320" "$SALIDA"
check "Filas de la primera versión" grep -q "Filas en la primera versión: 300" "$SALIDA"
step "Consultas sobre gold e historial" sh -c "./11_consultas.sh 2>&1 | tee '$GOLD'"
check "Gold: 20 filas de recaudación mensual" sh -c "[ \$(grep -c '^2025-' '$GOLD') -eq 20 ]"
check "Historial con MERGE (operación registrada)" grep -q "MERGE" "$GOLD"
step "Registro de transacciones: acciones de la última versión" sh -c "./13_registro_delta.sh | tee '$REG'"
check "Registro con ficheros que entran (add)" grep -q "^add" "$REG"
check "Registro con ficheros que salen (remove)" grep -q "^remove" "$REG"
step "Compactación con OPTIMIZE" sh -c "./14_optimizar.sh | tee '$OPT'"
check "OPTIMIZE reduce el número de ficheros activos" sh -c "awk -F': ' '/antes/{a=\$2} /después/{d=\$2} END{exit !(d+0 < a+0)}' '$OPT'"
step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 70 OK"; else echo "E2E 70 CON FALLOS: ${FAILED[*]}"; exit 1; fi
