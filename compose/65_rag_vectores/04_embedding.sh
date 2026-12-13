#!/bin/bash
# Pide a Ollama el embedding de un texto y muestra su dimensión y sus primeros valores.
# Requiere el runtime arrancado (./01_arrancar.sh y ./03_modelos.sh) y el modelo nomic-embed-text descargado.
# Uso: ./08_embedding.sh "texto"
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 \"texto\""; exit 1; }
EMBED_MODEL=${EMBED_MODEL:-nomic-embed-text}
curl -sf http://localhost:11435/api/embed \
  -d "$(python3 -c 'import json,sys; print(json.dumps({"model": sys.argv[2], "input": [sys.argv[1]]}))' "$1" "$EMBED_MODEL")" \
  | python3 -c '
import json, sys
v = json.load(sys.stdin)["embeddings"][0]
print("modelo: " + sys.argv[1])
print("dimensiones: %d" % len(v))
print("primeros valores: " + ", ".join("%.4f" % x for x in v[:4]))
' "$EMBED_MODEL"
