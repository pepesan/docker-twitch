#!/bin/bash
# Lanza tres peticiones seguidas para ver cómo el runtime atiende varias consultas
set -e
cd "$(dirname "$0")"
source config/modelo.env
for i in 1 2 3; do
  python3 scripts/demo_runtime.py "$MODELO" "Describe en una frase qué es un data lake (petición $i)." --sin-lista
done
