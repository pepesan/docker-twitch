#!/bin/bash
# Prueba de extremo a extremo del ejemplo 76, desde cero para los contenedores:
#   destruye -> prepara (00_init) -> comprueba la imagen y los binarios -> prueba los servidores LSP
#   -> destruye. La imagen se descarga de Docker Hub en 00_init; construirla (17) y subirla (18) es opcional.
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
paso "Preparar el ejemplo" ./00_init.sh
paso "Comprobar la imagen local" bash -c "docker image inspect -f {{.Id}} pepesan/lsp-servidores:0.2 >/dev/null"
paso "Comprobar los binarios de omp y de los servidores" docker compose run --rm -T lsp sh -c 'omp --version && command -v pyright-langserver typescript-language-server jdtls'
paso "Probar pyright, typescript-language-server y jdtls" ./02_probar_lsp.sh todos
paso "Destruir el ejemplo" ./20_destroy.sh

echo
if [ ${#FAILED[@]} -eq 0 ]; then echo "E2E 76 OK"; else echo "E2E 76 CON FALLOS: ${FAILED[*]}"; exit 1; fi
