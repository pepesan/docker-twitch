#!/bin/bash
# Prueba de extremo a extremo del ejemplo 78, desde cero, en el orden de los scripts:
#   20 destruye -> 00 prepara (descarga y verifica el libro) -> 01 arranca -> 02 modelos -> 03 carga
#   -> 04 demo -> 06 auditoría -> 20 destruye.
# Comprueba: la carga de 8 zonas, 88 registros anuales y 2928 días; la respuesta sobre la metodología y las dos
# cifras del DW; que la auditoría registra las llamadas; y que el rol agente_docs no lee la tabla chunks.
# Registra todo en evidencias/.
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(tee "$LOG") 2>&1

FAILED=()
DESC=""
paso() { DESC=$1; echo; echo "=== $DESC ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }
psql_dw() { docker compose exec -T dw_postgres psql -U dw -d dw_aire -tAc "$1" | tr -d '[:space:]'; }

SALIDA=$EVID/demo-$(date +%Y%m%d-%H%M%S).out
paso "Destruir entorno previo (20_destroy.sh)" ./20_destroy.sh
paso "Preparar el ejemplo y el libro (00_init.sh)" ./00_init.sh
paso "Arrancar Ollama, DW y pgvector (01_arrancar.sh)" ./01_arrancar.sh
paso "Modelos nomic-embed-text y gemma4:e4b (02_modelos.sh)" ./02_modelos.sh
paso "Carga del DW y de la metodología (03_ingesta.sh)" ./03_ingesta.sh
check "El DW tiene 8 zonas, 88 registros anuales y 2928 días de 2024" bash -c "[ \"\$(docker compose exec -T dw_postgres psql -U dw -d dw_aire -tAc \"SELECT (SELECT COUNT(*) FROM dw.zona)||'-'||(SELECT COUNT(*) FROM dw.calidad_anual)||'-'||(SELECT COUNT(*) FROM dw.ica_diario)\" | tr -d '[:space:]')\" = 8-88-2928 ]"
check "La cifra anual de Kostaldea en 2024 coincide con la diaria (99,73 %)" bash -c "[ \"\$(docker compose exec -T dw_postgres psql -U dw -d dw_aire -tAc \"SELECT pct_dias_buenos FROM dw.calidad_anual WHERE zona='Kostaldea' AND anio=2024\" | tr -d '[:space:]')\" = 99.73 ]"
paso "Demostración de tres preguntas (04_demo_preguntas.sh)" bash -c "./04_demo_preguntas.sh > '$SALIDA' 2>&1"
cat "$SALIDA"
check "Pregunta de metodología: nombra las categorías del ICA (documento)" bash -c "grep -q 'Muy' '$SALIDA' && grep -q 'Mala' '$SALIDA'"
check "Pregunta de Kostaldea: responde con 99,73 % (vista del DW)" bash -c "grep -qE '99[.,]73' '$SALIDA'"
check "Pregunta de Donostialdea: responde con 4 días de calidad mala (vista del DW)" bash -c "grep -A40 'Donostialdea' '$SALIDA' | grep -qE 'Respuesta: .*\b4\b'"
check "Auditoría: hay registros de buscar_documentos y consultar" bash -c "docker compose exec -T docs_pgvector psql -U rag -d docs -tAc \"SELECT COUNT(*) FROM auditoria WHERE herramienta IN ('buscar_documentos','consultar')\" | tr -d '[:space:]' | grep -qE '^[1-9]'"
check "El rol agente_docs no puede leer la tabla chunks" bash -c "! PGPASSWORD=agente_docs docker compose exec -T -e PGPASSWORD=agente_docs docs_pgvector psql -U agente_docs -d docs -tAc 'SELECT COUNT(*) FROM chunks' 2>/dev/null | grep -qE '^[0-9]+'"
paso "Registro de auditoría (06_auditoria.sh)" ./06_auditoria.sh
paso "Destruir el ejemplo (20_destroy.sh)" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 78 OK"; else echo "E2E 78 CON FALLOS: ${FAILED[*]}"; exit 1; fi
