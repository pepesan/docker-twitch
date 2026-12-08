#!/bin/bash
# Solución del ejercicio práctico 1 (presentación M3, A3): velocidad de generación con la API HTTP.
# Pide una respuesta sin streaming, limitada a 40 tokens, y calcula tokens por segundo con eval_count y eval_duration.
set -e
cd "$(dirname "$0")"
source config/modelo.env
curl -sf http://localhost:11434/api/generate \
  -d "{\"model\":\"$MODELO\",\"prompt\":\"Di en una frase qué es un runtime de modelos.\",\"stream\":false,\"options\":{\"num_predict\":40}}" \
  | python3 -c '
import json, sys
d = json.load(sys.stdin)
tokens = d["eval_count"]
segundos = d["eval_duration"] / 1e9
print("tokens:", tokens)
print("segundos:", round(segundos, 3))
print("tokens_por_segundo:", round(tokens / segundos, 1))
# Comprobación: la respuesta no supera el límite y la generación ha tardado algo
assert 0 < tokens <= 40, "el número de tokens no está entre 1 y 40"
assert segundos > 0, "la duración de generación es cero"
'
