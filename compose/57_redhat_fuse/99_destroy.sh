#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
read -r -p 'Se eliminarán los contenedores y toda la instalación runtime de Fuse. Escribe SI: ' answer
[[ $answer == SI ]] || { echo 'Cancelado.'; exit 0; }
if [[ -f .env ]]; then docker compose down --volumes --remove-orphans; fi
rm -rf -- runtime .env
