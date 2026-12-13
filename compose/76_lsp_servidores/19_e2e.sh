#!/bin/bash
# Prueba de extremo a extremo del ejemplo 76, desde cero para los contenedores:
#   destruye contenedores -> comprueba la imagen local -> prueba los tres servidores LSP -> destruye.
# La imagen se construye con ./17_construir_imagen.sh y se sube con ./18_subir_imagen.sh.
# Registra todo en evidencias/. Uso: ./19_e2e.sh
set -uo pipefail
cd "$(dirname "$0")"
EVID=$PWD/evidencias
mkdir -p "$EVID"
LOG=${E2E_LOG:-$EVID/e2e-$(date +%Y%m%d-%H%M%S).log}
exec > >(tee "$LOG") 2>&1

FAILED=()
DESC=""
paso() { DESC=$1; shift; echo; echo "=== $DESC ($(date +%H:%M:%S)) ==="; if ! "$@"; then echo "!!! FALLO en: $DESC"; FAILED+=("$DESC"); fi; }

paso "Destruir contenedores previos" ./20_destroy.sh
paso "Comprobar la imagen local" bash -c "docker image inspect -f {{.Id}} pepesan/lsp-servidores:0.1 >/dev/null"
paso "Probar pyright, typescript-language-server y jdtls" ./02_probar_lsp.sh todos
paso "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 76 OK"; else echo "E2E 76 CON FALLOS: ${FAILED[*]}"; exit 1; fi
