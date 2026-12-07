#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 59, desde cero:
#   destruye -> inicializa -> levanta (con ETL) -> comprueba servicios, carga y consultas -> destruye.
# Todo se registra en ./e2e.log (síguelo con: tail -f e2e.log).
# ATENCIÓN: borra los contenedores, volúmenes y ./volumes del ejemplo.
# Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"

# Evidencias: cada ejecución deja su log en evidencias/ (sin identificadores de clave: se redactan)
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(sed -u -E 's/GK[0-9a-f]{20,}/GK<redactado>/g' | tee "$LOG") 2>&1

FAILED=()
START=$(date +%s)

step() { # descripción, comando...
  local desc=$1; shift
  echo
  echo "=== $desc ($(date +%H:%M:%S)) ==="
  if ! "$@"; then
    echo "!!! FALLO en: $desc"
    FAILED+=("$desc")
  fi
}

check() { # descripción, comando de comprobación (sale 0 si cumple)
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then
    echo "[ok] $desc"
  else
    echo "[FALLO] $desc"
    FAILED+=("$desc")
  fi
}

PSQL() { docker compose -p data_warehouse exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "$1"; }

# 1. Estado de partida limpio
step "Destruir entorno previo" ./20_destroy.sh
step "Inicializar volúmenes" ./00_init.sh
step "Levantar y cargar el DW" ./01_launch.sh

# 2. Servicios sanos
check "MySQL (OLTP) sano" bash -c '[ "$(docker inspect -f "{{.State.Health.Status}}" dw_oltp_mysql)" = healthy ]'
check "PostgreSQL (DW) sano" bash -c '[ "$(docker inspect -f "{{.State.Health.Status}}" dw_postgres)" = healthy ]'
check "Adminer responde en localhost:8086" docker run --rm --network data_warehouse_default alpine:3.21 wget -q -O /dev/null http://adminer:8080/

# 3. Carga del DW: conteos esperados (salida real del ETL)
check "dim_fecha = 300" bash -c '[ "$(docker compose -p data_warehouse exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "SELECT COUNT(*) FROM dim_fecha")" = 300 ]'
check "dim_contribuyente = 30" bash -c '[ "$(docker compose -p data_warehouse exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "SELECT COUNT(*) FROM dim_contribuyente")" = 30 ]'
check "dim_tributo = 12" bash -c '[ "$(docker compose -p data_warehouse exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "SELECT COUNT(*) FROM dim_tributo")" = 12 ]'
check "fact_liquidaciones = 900" bash -c '[ "$(docker compose -p data_warehouse exec -T dw_postgres psql -U dw -d dw_ayuntamiento -tA -c "SELECT COUNT(*) FROM fact_liquidaciones")" = 900 ]'

# 4. Consultas: la analítica y la solución del ejercicio 1
step "Consultas analíticas (05)" ./05_consultas.sh
check "Solución ejercicio 1: 4 filas" bash -c '[ "$(./10_solucion.sh | grep -c "^ *\(Tasas\|Impuestos\|Licencias\|Sanciones\) ")" = 4 ]'
check "Solución ejercicio 1: Tasas = 22127.30" bash -c './10_solucion.sh | grep -q "Tasas *| *22127.30"'

# 5. Simulación de liquidaciones nuevas (06) y comprobación de que el DW crece
ANTES=$(PSQL "SELECT COUNT(*) FROM fact_liquidaciones" 2>/dev/null)
step "Simular liquidaciones nuevas (06)" ./06_simular_nuevas_liquidaciones.sh
DESPUES=$(PSQL "SELECT COUNT(*) FROM fact_liquidaciones" 2>/dev/null)
check "La simulación añade filas al DW (antes=$ANTES, después=$DESPUES)" bash -c "[ -n '$ANTES' ] && [ '$DESPUES' -gt '$ANTES' ]"

# 6. Destruir al final
step "Destruir entorno" ./20_destroy.sh

echo
echo "=== Resumen (${SECONDS}s, $(( $(date +%s) - START ))s) ==="
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "E2E OK: el ejemplo 59 funciona de extremo a extremo."
  exit 0
else
  echo "E2E CON FALLOS:"
  printf '  - %s\n' "${FAILED[@]}"
  exit 1
fi
