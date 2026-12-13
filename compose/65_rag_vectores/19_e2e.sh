#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 65, desde cero, en el mismo orden que los scripts:
#   20 destruye -> 00 prepara -> 01 arranca -> 03 modelos -> 04 embedding -> 05 sintéticos -> 06 ingesta
#   -> 07 consultas -> 08 solución -> 09 cambio de política -> 20 destruye.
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

puntos_qdrant() {
  curl -sf http://localhost:6333/collections/documentos | sed -n 's/.*"points_count":\([0-9]*\).*/\1/p'
}
chunks_pgvector() {
  docker compose -p rag_vectores exec -T pgvector psql -U rag -d rag -tAc "SELECT COUNT(*) FROM chunks;" | tr -d '[:space:]'
}
qdrant_con_puntos() { [ "$(puntos_qdrant)" -gt 0 ] 2>/dev/null; }
pgvector_con_chunks() { [ "$(chunks_pgvector)" -gt 0 ] 2>/dev/null; }
modelos_instalados() {
  curl -sf http://localhost:11435/api/tags | grep -q nomic-embed-text && curl -sf http://localhost:11435/api/tags | grep -q 'gemma4:e4b'
}

step "Destruir entorno previo (20_destroy.sh)" ./20_destroy.sh
step "Preparar directorios y documentos (00_init.sh)" ./00_init.sh
step "Arrancar Ollama, pgvector y Qdrant (01_arrancar.sh)" ./01_arrancar.sh
step "Descargar modelos si faltan (03_modelos.sh)" ./03_modelos.sh
check "API de Ollama responde en localhost:11435" curl -sf -o /dev/null http://localhost:11435/api/tags
check "Modelos nomic-embed-text y gemma4:e4b instalados" modelos_instalados
check "Qdrant responde y el panel está disponible en localhost:6333/dashboard" curl -sf -o /dev/null http://localhost:6333/dashboard
step "Embedding de un texto (04_embedding.sh)" ./04_embedding.sh "Política de devoluciones"
step "Generar documentos sintéticos con gemma4:e4b (05_generar_sinteticos.sh)" ./05_generar_sinteticos.sh
step "Ingesta en pgvector y Qdrant (06_ingesta.sh)" ./06_ingesta.sh
check "Qdrant: la colección documentos tiene puntos ($(puntos_qdrant 2>/dev/null || echo ?) puntos)" qdrant_con_puntos
check "pgvector: la tabla chunks tiene filas ($(chunks_pgvector 2>/dev/null || echo ?) filas)" pgvector_con_chunks
step "Demostración de preguntas sobre ambos backends (07_consultas.sh)" ./07_consultas.sh
step "Solución del ejercicio práctico (08_solucion.sh): 1 fuente con TOP_K=1 y 3 con TOP_K=3" ./08_solucion.sh
CAMBIO="$EVID/cambio-politica.log"
step "Cambio de la política y reingesta (09_simular_actualizacion.sh)" bash -c "./09_simular_actualizacion.sh > '$CAMBIO' 2>&1"
cat "$CAMBIO"
check "Tras el cambio, la respuesta de pgvector menciona 45 días" bash -c "awk '/Después del cambio/{f=1} f' '$CAMBIO' | grep -q '45 días'"

step "Destruir el ejemplo (20_destroy.sh)" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 65 OK"; else echo "E2E 65 CON FALLOS: ${FAILED[*]}"; exit 1; fi
