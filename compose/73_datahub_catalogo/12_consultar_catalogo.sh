#!/bin/bash
# Lista los datasets que DataHub conoce (consulta GraphQL a GMS), por plataforma, y cuenta cuántos hay.
set -e
cd "$(dirname "$0")"
curl -sf http://localhost:8085/api/graphql \
  -H 'Content-Type: application/json' \
  -d '{"query":"{ search(input:{type:DATASET, query:\"*\", start:0, count:50}) { total searchResults { entity { urn ... on Dataset { name platform { name } } } } } }"}' \
  | python3 -c '
import json, sys
d = json.load(sys.stdin)["data"]["search"]
print("Datasets en DataHub:", d["total"])
for r in d["searchResults"]:
    e = r["entity"]
    print(" -", e["platform"]["name"], e["name"])
'
