#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 67, desde cero:
#   destruye -> inicializa -> levanta Airflow -> ejecuta el DAG a mano y de nuevo (idempotencia)
#   -> comprueba el lake -> destruye.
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

estado_ultima_manual() { # imprime el estado de la última ejecución manual
  docker compose exec -T airflow-scheduler airflow dags list-runs ingesta_diaria_lake -o plain 2>/dev/null \
    | awk '$2 ~ /^manual/ {print $3; exit}'
}

filas_raw() { # filas de datos de la partición de hoy (sin cabecera)
  docker run --rm -v "$PWD/volumes/lake:/lake:ro" alpine:3.21 sh -c "tail -n +2 /lake/raw/fecha=$FECHA/ventas.csv | wc -l" | tr -d ' '
}

step "Destruir entorno previo" ./20_destroy.sh
step "Inicializar volúmenes" ./00_init.sh
step "Levantar Airflow" ./01_launch.sh

# Servicios sanos
check "PostgreSQL de metadatos sano" bash -c '[ "$(docker inspect -f "{{.State.Health.Status}}" lake_airflow_postgres)" = healthy ]'
check "UI de Airflow responde en localhost:8080" docker run --rm --network 67_airflow_pipeline_lake_default alpine:3.21 wget -q -O /dev/null http://airflow-api-server:8080/
check "DAG ingesta_diaria_lake registrado" bash -c 'docker compose exec -T airflow-scheduler airflow dags list 2>/dev/null | grep -q ingesta_diaria_lake'

# Primera ejecución manual
step "Ejecutar el DAG a mano" ./05_ejecutar_dag.sh
check "Ejecución manual terminada con éxito" test "$(estado_ultima_manual)" = success
check "Lake: zona de llegada con el fichero de hoy" test -f "volumes/lake/landing/ventas_$FECHA.csv"
check "Lake: partición raw con 50 filas" test "$(filas_raw)" = 50

# Segunda ejecución: misma fecha, mismo resultado (idempotencia)
step "Ejecutar el DAG otra vez" ./05_ejecutar_dag.sh
check "Segunda ejecución terminada con éxito" test "$(estado_ultima_manual)" = success
check "Repetir no duplica filas: sigue habiendo 50" test "$(filas_raw)" = 50

step "Árbol del lake" ./06_ver_lake.sh
step "Destruir entorno" ./20_destroy.sh

echo
echo "=== Resumen (${SECONDS}s, $(( $(date +%s) - START ))s) ==="
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "E2E OK: el ejemplo 67 funciona de extremo a extremo."
  exit 0
else
  echo "E2E CON FALLOS:"
  printf '  - %s\n' "${FAILED[@]}"
  exit 1
fi
