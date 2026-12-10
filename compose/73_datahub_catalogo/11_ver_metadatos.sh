#!/bin/bash
# Muestra el esquema de una tabla o de un CSV tal como lo guarda DataHub (columnas y tipos).
# Busca por texto libre y se queda con el dataset cuyo nombre es exactamente la tabla.
# Uso: ./11_ver_metadatos.sh liquidaciones
set -e
cd "$(dirname "$0")"
TABLA="${1:-liquidaciones}"
curl -sf http://localhost:8085/api/graphql \
  -H 'Content-Type: application/json' \
  -d "{\"query\":\"{ search(input:{type:DATASET, query:\\\"${TABLA}\\\", start:0, count:20}) { searchResults { entity { urn ... on Dataset { name schemaMetadata { fields { fieldPath nativeDataType } } } } } } }\"}" \
  | python3 -c '
import json, sys
tabla = sys.argv[1]
for r in json.load(sys.stdin)["data"]["search"]["searchResults"]:
    e = r["entity"]
    if e.get("name") != tabla:
        continue
    print(e["name"])
    for f in (e.get("schemaMetadata") or {}).get("fields", []):
        print("   ", f["fieldPath"], f["nativeDataType"])
' "$TABLA"
