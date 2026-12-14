#!/bin/bash
# Responde una pregunta sobre el Manual de Acogida con el RAG. Uso: ./04_consultar.sh "pregunta"
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 \"pregunta\"" >&2; exit 1; }
python3 scripts/rag_manual.py --texto volumes/manual/plain.txt --pregunta "$1"
