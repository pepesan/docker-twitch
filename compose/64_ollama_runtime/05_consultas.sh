#!/bin/bash
# Demostración del runtime: lista modelos, genera texto y mide el tiempo de respuesta
set -e
cd "$(dirname "$0")"
source config/modelo.env
python3 scripts/demo_runtime.py "$MODELO"
