#!/bin/bash
# Muestra el árbol de ficheros del warehouse (metadatos y datos Parquet de cada tabla)
set -e
cd "$(dirname "$0")"
find ./volumes/warehouse -maxdepth 4 | sort
