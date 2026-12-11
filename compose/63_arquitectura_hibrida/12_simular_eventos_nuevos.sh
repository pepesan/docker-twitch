#!/bin/bash
# Llegan eventos web nuevos (por defecto, los índices 250 a 299). El MERGE de bronze añade
# solo los que no existen; silver, gold y el DW se recalculan.
# Uso: ./12_simular_eventos_nuevos.sh [primer_indice]
set -e
cd "$(dirname "$0")"
INICIO=${1:-250}
./07_productor_kafka.sh "$INICIO" 50
./08_consumir_kafka.sh
./09_lakehouse_hibrido.sh
./10_cargar_dw.sh
./11_consultas.sh
