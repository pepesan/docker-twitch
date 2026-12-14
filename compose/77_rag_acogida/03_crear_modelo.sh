#!/bin/bash
# Crea el modelo acogida-gemma4 desde scripts/config/modelo.json (no lo publica en ningún registro).
set -e
cd "$(dirname "$0")"
M=scripts/config/modelo.json
NOMBRE=$(jq -r .nombre "$M"); BASE=$(jq -r .base "$M"); CONT=$(jq -r .contenedor "$M")

curl -sSfL "$(jq -r .licencia.texto_url "$M")" -o volumes/LICENSE-2.0.txt
{
  echo "FROM $BASE"
  echo
  echo "SYSTEM \"\"\"$(jq -r .system "$M")\"\"\""
  echo
  jq -r '.parametros | to_entries[] | "PARAMETER \(.key) \(.value)"' "$M"
  echo
  echo "LICENSE \"\"\"$(jq -r .licencia.aviso "$M")"
  echo
  cat volumes/LICENSE-2.0.txt
  echo '"""'
} > volumes/Modelfile

docker cp volumes/Modelfile "$CONT":/tmp/Modelfile
docker exec "$CONT" ollama create "$NOMBRE" -f /tmp/Modelfile
docker exec "$CONT" ollama list | grep "$NOMBRE"
echo "Siguiente paso: ./04_consultar.sh \"¿Dónde se encuentra el comedor?\" o ./05_evaluar.sh"
