#!/bin/bash
# Arranca omp dentro de un contenedor, con el proyecto del lenguaje elegido como directorio de trabajo.
# Uso: ./21_omp.sh python|ts|java
# Los servidores LSP van en la imagen (pyright, typescript-language-server, jdtls) y el modelo en el servicio ollama.
set -e
cd "$(dirname "$0")"
case "${1:-}" in
  python|ts|java) ;;
  *) echo "Uso: $0 python|ts|java" >&2; exit 1 ;;
esac
./00_init.sh
docker compose --profile omp run --rm "omp-$1"
