#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 65, desde cero:
#   destruye -> arranca (Ollama, pgvector, Qdrant, modelo de embeddings, ingesta) ->
#   comprueba ambos backends y la demostración -> cambia la política y comprueba la respuesta -> destruye.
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
  docker compose -p rag_vectores exec -T pgvector psql -U rag -d rag -tAc "SELECT COUNT(*) FROM chunks;"
}
qdrant_con_puntos() { [ "$(puntos_qdrant)" -gt 0 ] 2>/dev/null; }
pgvector_con_chunks() { [ "$(chunks_pgvector | tr -d '[:space:]')" -gt 0 ] 2>/dev/null; }

step "Destruir entorno previo" ./20_destroy.sh
step "Arrancar el ejemplo (ingesta incluida)" ./01_launch.sh
check "API de Ollama responde en localhost:11435" curl -sf -o /dev/null http://localhost:11435/api/tags
check "Modelo de embeddings nomic-embed-text instalado" bash -c "curl -sf http://localhost:11435/api/tags | grep -q nomic-embed-text"
check "Qdrant responde y el panel está disponible en localhost:6333/dashboard" curl -sf -o /dev/null http://localhost:6333/dashboard
check "Qdrant: la colección documentos tiene puntos ($(puntos_qdrant 2>/dev/null || echo ?) puntos)" qdrant_con_puntos
check "pgvector: la tabla chunks tiene filas ($(chunks_pgvector 2>/dev/null | tr -d '[:space:]' || echo ?) filas)" pgvector_con_chunks
check "Demostración de preguntas sobre ambos backends (05_consultas.sh)" ./05_consultas.sh
check "Solución del ejercicio práctico (07_solucion.sh): 1 fuente con TOP_K=1 y 3 con TOP_K=3" ./07_solucion.sh
CAMBIO="$EVID/cambio-politica.log"
step "Actualización de la política y reingesta (06_simular_actualizacion.sh)" bash -c "./06_simular_actualizacion.sh > '$CAMBIO' 2>&1"
cat "$CAMBIO"
check "Tras el cambio, la respuesta de pgvector menciona 45 días" bash -c "awk '/Después del cambio/{f=1} f' '$CAMBIO' | grep -q '45 días'"

step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 65 OK"; else echo "E2E 65 CON FALLOS: ${FAILED[*]}"; exit 1; fi
