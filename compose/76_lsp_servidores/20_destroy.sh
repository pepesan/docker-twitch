#!/bin/bash
# Elimina los contenedores del ejemplo. Conserva la imagen local pepesan/lsp-servidores:0.1.
set -e
cd "$(dirname "$0")"
docker compose down --remove-orphans
echo "Contenedores del ejemplo 76 eliminados. La imagen local se conserva."
