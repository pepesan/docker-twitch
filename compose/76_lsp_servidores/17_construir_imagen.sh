#!/bin/bash
# Construye en local la imagen con los servidores LSP (pyright, typescript-language-server, jdtls) y sus runtimes.
# Nombre: pepesan/lsp-servidores:0.1 (el mismo que usa compose.yaml).
set -e
cd "$(dirname "$0")"
docker compose build lsp
echo "Imagen lista: pepesan/lsp-servidores:0.1"
