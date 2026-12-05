#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
read -r -p 'Se eliminarán los contenedores y la caché de Camel. Escribe SI: ' answer
[[ $answer == SI ]] || { echo 'Cancelado.'; exit 0; }
docker compose down --volumes --remove-orphans
