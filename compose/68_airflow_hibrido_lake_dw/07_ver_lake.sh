#!/bin/bash
# Árbol del lake: la zona de llegada y las particiones de raw.
cd "$(dirname "$0")"
docker run --rm -v "$PWD/volumes/lake:/lake:ro" alpine:3.21 sh -c 'find /lake -type f | sort | sed "s|^/lake/||"'
