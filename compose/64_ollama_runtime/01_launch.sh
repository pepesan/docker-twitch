#!/bin/bash
# Prepara el almacenamiento, descarga el modelo, arranca el runtime y ejecuta una prueba de generación
set -e
cd "$(dirname "$0")"

./00_init.sh
./00_descargar_modelo.sh

docker compose -p runtime_ollama up -d --wait ollama open-webui

./05_consultas.sh

echo
echo "API de Ollama: http://localhost:11434"
echo "Open WebUI:    http://localhost:3010 (admin@example.com / admin-laboratorio)"
echo "Consultas: ./05_consultas.sh"
