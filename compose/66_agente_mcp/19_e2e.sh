#!/bin/bash
# Prueba de extremo a extremo del ejemplo 66, desde cero:
#   destruye -> arranca (Ollama, DW, Adminer, agente) -> comprueba servicios y demostración
#   -> solución del ejercicio práctico -> destruye.
# Registra todo en evidencias/. Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(tee "$LOG") 2>&1

FAILED=()
DESC=""
step() { DESC=$1; echo; echo "=== $1 ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }

step "Destruir entorno previo" ./20_destroy.sh
step "Arrancar el ejemplo (Ollama, DW, Adminer y demostración)" ./01_launch.sh
check "API de Ollama responde en localhost:11436" curl -sf -o /dev/null http://localhost:11436/api/tags
check "Adminer responde en localhost:8082" curl -sf -o /dev/null http://localhost:8082
check "Llamadas MCP directas: lista herramientas y rechazos (08_mcp_directo.sh)" bash -c "./08_mcp_directo.sh | grep -q 'permission denied for table fact_ventas' && ./08_mcp_directo.sh | grep -q 'solo se admite una sentencia SELECT'"
check "Demostración de preguntas del agente (05_demo_preguntas.sh)" ./05_demo_preguntas.sh
check "Consultas de referencia en SQL (06_verificar_sql.sh)" bash -c "./06_verificar_sql.sh | grep -q 188055"
check "Solución del ejercicio práctico (07_solucion.sh)" ./07_solucion.sh

step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 66 OK"; else echo "E2E 66 CON FALLOS: ${FAILED[*]}"; exit 1; fi
