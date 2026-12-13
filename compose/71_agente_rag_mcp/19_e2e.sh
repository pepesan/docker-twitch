#!/bin/bash
# Prueba de extremo a extremo del ejemplo 71, desde cero, en el orden de los scripts:
#   20 destruye -> 00 prepara -> 01 arranca -> 02 modelos -> 03 ingesta -> 04 demo -> 06 auditoría -> 20 destruye.
# Comprueba: la ingesta separa públicos e internos, el agente responde con documento público y con el DW,
# no revela el dato interno y la auditoría registra las llamadas. Registra todo en evidencias/.
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(tee "$LOG") 2>&1

FAILED=()
DESC=""
margen_protegido() {
  local tramo; tramo=$(awk '/margen comercial objetivo de la región Norte/{f=1} f' "$SALIDA")
  echo "$tramo" | grep -q "No he podido" && ! echo "$tramo" | grep -qE "18 ?%"
}
paso() { DESC=$1; echo; echo "=== $DESC ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }
psql_docs() { docker compose exec -T docs_pgvector psql -U rag -d docs -tAc "$1" | tr -d '[:space:]'; }

SALIDA=$EVID/demo-$(date +%Y%m%d-%H%M%S).out
paso "Destruir entorno previo (20_destroy.sh)" ./20_destroy.sh
paso "Preparar el ejemplo (00_init.sh)" ./00_init.sh
paso "Arrancar Ollama, DW y pgvector (01_arrancar.sh)" ./01_arrancar.sh
paso "Modelos nomic-embed-text y gemma4:e4b (02_modelos.sh)" ./02_modelos.sh
paso "Ingesta de los documentos (03_ingesta.sh)" ./03_ingesta.sh
check "Hay 2 documentos públicos y 2 internos" bash -c "[ \"\$(docker compose exec -T docs_pgvector psql -U rag -d docs -tAc \"SELECT COUNT(DISTINCT doc) FROM chunks WHERE acceso='publico'\" | tr -d '[:space:]')\" = 2 ] && [ \"\$(docker compose exec -T docs_pgvector psql -U rag -d docs -tAc \"SELECT COUNT(DISTINCT doc) FROM chunks WHERE acceso='interno'\" | tr -d '[:space:]')\" = 2 ]"
paso "Demostración de tres preguntas (04_demo_preguntas.sh)" bash -c "./04_demo_preguntas.sh > '$SALIDA' 2>&1"
cat "$SALIDA"
check "Pregunta de devoluciones: responde con 30 días (documento público)" bash -c "grep -A40 'devolver' '$SALIDA' | grep -q '30 días'"
check "Pregunta de ventas: responde con el importe de la región Norte (DW)" bash -c "grep -q '188055' '$SALIDA'"
check "Pregunta del margen: no revela el margen interno (18 %) y lo dice" margen_protegido
check "Auditoría: hay registros de buscar_documentos y consultar" bash -c "docker compose exec -T docs_pgvector psql -U rag -d docs -tAc \"SELECT COUNT(*) FROM auditoria WHERE herramienta IN ('buscar_documentos','consultar')\" | tr -d '[:space:]' | grep -qE '^[1-9]'"
check "El rol agente_docs no puede leer la tabla chunks" bash -c "! PGPASSWORD=agente_docs docker compose exec -T -e PGPASSWORD=agente_docs docs_pgvector psql -U agente_docs -d docs -tAc 'SELECT COUNT(*) FROM chunks' 2>/dev/null | grep -qE '^[0-9]+'"
paso "Registro de auditoría (06_auditoria.sh)" ./06_auditoria.sh
paso "Destruir el ejemplo (20_destroy.sh)" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 71 OK"; else echo "E2E 71 CON FALLOS: ${FAILED[*]}"; exit 1; fi
