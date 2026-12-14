#!/bin/bash
# Evalúa el RAG: 12 hechos del manual y 4 preguntas fuera de temario. Guarda la salida en evidencias/.
set -e
cd "$(dirname "$0")"
python3 scripts/rag_manual.py --texto volumes/manual/plain.txt | tee evidencias/evaluacion.log
