#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 68, desde cero:
#   destruye -> inicializa -> levanta Airflow y el DW -> ejecuta el DAG a mano y de nuevo
#   -> comprueba el lake, el DW, el control de calidad y la capa gold -> destruye.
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
FECHA=$(date -u +%Y-%m-%d)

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

estado_ultima_manual() { # estado de la última ejecución manual
  docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_hibrida_dw -o plain 2>/dev/null \
    | awk '$2 ~ /^manual/ {print $3; exit}'
}

sql() { # consulta escalar sobre el DW
  docker compose exec -T dw_postgres psql -U dw -d dw -tA -c "$1" | tr -d ' '
}

step "Destruir entorno previo" ./20_destroy.sh
step "Inicializar volúmenes" ./00_init.sh
step "Levantar Airflow y el DW" ./01_launch.sh

# Servicios sanos
check "PostgreSQL de metadatos sano" bash -c '[ "$(docker inspect -f "{{.State.Health.Status}}" hibrido_airflow_postgres)" = healthy ]'
check "DW PostgreSQL sano" bash -c '[ "$(docker inspect -f "{{.State.Health.Status}}" hibrido_dw_postgres)" = healthy ]'
check "UI de Airflow responde" docker run --rm --network 68_airflow_hibrido_lake_dw_default alpine:3.21 wget -q -O /dev/null http://airflow-api-server:8080/
check "DAG ingesta_hibrida_dw registrado" bash -c 'docker compose exec -T airflow-scheduler airflow dags list 2>/dev/null | grep -q ingesta_hibrida_dw'
check "Conexión dw_postgres visible para Airflow" bash -c "docker compose exec -T airflow-scheduler airflow connections get dw_postgres >/dev/null 2>&1"

# Primera ejecución manual
step "Ejecutar el DAG a mano" ./05_ejecutar_dag.sh
check "Ejecución manual terminada con éxito" test "$(estado_ultima_manual)" = success
check "Lake: partición raw de hoy" test -f "volumes/lake/raw/fecha=$FECHA/ventas.csv"
check "DW: 50 filas de hoy en ventas" test "$(sql "SELECT COUNT(*) FROM ventas WHERE fecha = '$FECHA'")" = 50
check "Control de calidad registrado" test "$(sql "SELECT filas_origen = filas_dw FROM control_cargas WHERE fecha = '$FECHA'")" = t
check "Capa gold: liquidaciones de hoy suman 50" test "$(sql "SELECT SUM(liquidaciones) FROM resumen_distrito WHERE fecha = '$FECHA'")" = 50

# Segunda ejecución: misma fecha, mismo resultado (idempotencia)
step "Ejecutar el DAG otra vez" ./05_ejecutar_dag.sh
check "Segunda ejecución terminada con éxito" test "$(estado_ultima_manual)" = success
check "Repetir no duplica filas en el DW: sigue habiendo 50" test "$(sql "SELECT COUNT(*) FROM ventas WHERE fecha = '$FECHA'")" = 50
check "Repetir no duplica la capa gold: sigue sumando 50" test "$(sql "SELECT SUM(liquidaciones) FROM resumen_distrito WHERE fecha = '$FECHA'")" = 50

step "Consultas del DW" ./06_consultar_dw.sh
step "Árbol del lake" ./07_ver_lake.sh
step "Destruir entorno" ./20_destroy.sh

echo
echo "=== Resumen (${SECONDS}s, $(( $(date +%s) - START ))s) ==="
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "E2E OK: el ejemplo 68 funciona de extremo a extremo."
  exit 0
else
  echo "E2E CON FALLOS:"
  printf '  - %s\n' "${FAILED[@]}"
  exit 1
fi
