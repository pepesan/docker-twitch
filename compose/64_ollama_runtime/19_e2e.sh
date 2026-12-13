#!/usr/bin/env bash
# Prueba de extremo a extremo del ejemplo 64, desde cero:
#   destruye -> prepara -> arranca (Ollama y Open WebUI) -> descarga el modelo -> comprueba la API y una generación
#   -> comprueba que Open WebUI ve el modelo -> destruye.
# Registra todo en evidencias/ (las contraseñas se redactan). Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(sed -u -E 's/(admin-laboratorio)/<redactado>/g' | tee "$LOG") 2>&1

FAILED=()
DESC=""
step() { DESC=$1; echo; echo "=== $1 ($(date +%H:%M:%S)) ==="; shift; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then echo "[ok] $d"; else echo "[FALLO] $d"; FAILED+=("$d"); fi; }

source config/modelo.env
TOKEN=""
login_webui() {
  TOKEN=$(curl -sf -X POST http://localhost:3010/api/v1/auths/signin \
    -H 'Content-Type: application/json' \
    -d '{"email":"admin@example.com","password":"admin-laboratorio"}' | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
  [ -n "$TOKEN" ]
}

step "Destruir entorno previo" ./20_destroy.sh
step "Preparar el ejemplo (00_init.sh)" ./00_init.sh
step "Arrancar Ollama y Open WebUI (01_arrancar.sh)" ./01_arrancar.sh
step "Descargar el modelo si falta (03_modelos.sh)" ./03_modelos.sh
check "API de Ollama responde en localhost:11434" curl -sf -o /dev/null http://localhost:11434/api/tags
check "Modelo $MODELO instalado en Ollama" bash -c "curl -sf http://localhost:11434/api/tags | grep -q '\"$MODELO\"'"
check "Generación con el modelo (05_consultas.sh termina bien)" ./05_consultas.sh
check "Solución del ejercicio práctico 1 (07_solucion.sh): tokens y velocidad" ./07_solucion.sh
check "Open WebUI responde en localhost:3010/health" curl -sf -o /dev/null http://localhost:3010/health
check "Open WebUI: el administrador puede iniciar sesión" login_webui
modelo_en_webui() {
  login_webui && curl -sf -H "Authorization: Bearer $TOKEN" http://localhost:3010/api/models | grep -q "\"$MODELO\""
}
check "Open WebUI: el modelo $MODELO aparece en su lista" modelo_en_webui

step "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 64 OK"; else echo "E2E 64 CON FALLOS: ${FAILED[*]}"; exit 1; fi
