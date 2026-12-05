#!/bin/bash
# Arranca el runtime, descarga el modelo si falta y ejecuta una prueba de generación
set -e
cd "$(dirname "$0")"

./00_init.sh
source config/modelo.env

docker compose -p runtime_ollama up -d --wait ollama

echo "==> Descargando el modelo $MODELO (la primera vez tarda)"
docker compose -p runtime_ollama exec -T ollama ollama pull "$MODELO"

./05_consultas.sh

echo
echo "API de Ollama: http://localhost:11434"
echo "Consultas: ./05_consultas.sh"
