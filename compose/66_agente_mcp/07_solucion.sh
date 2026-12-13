#!/bin/bash
# Solución del ejercicio práctico de la presentación M3 (A7): el agente debe consultar el DW con una herramienta
# y su respuesta debe coincidir con la consulta SQL de referencia (importe total de la región Norte).
# Uso: ./07_solucion.sh
set -e
cd "$(dirname "$0")"
PREGUNTA="¿Qué importe total de ventas tuvo la región Norte?"
SALIDA=$(./05_pregunta.sh "$PREGUNTA")
echo "$SALIDA"

# 1) El agente ha usado una herramienta MCP (una línea "-> nombre_herramienta {argumentos}")
echo "$SALIDA" | grep -q -- "-> " || { echo "el agente no llamó a ninguna herramienta"; exit 1; }
# 2) La respuesta menciona la cifra de referencia calculada en SQL
RESPUESTA=$(echo "$SALIDA" | sed -n 's/^Respuesta: //p')
echo "$RESPUESTA" | grep -Eq "188[.,]?055" || { echo "la respuesta no contiene 188.055: $RESPUESTA"; exit 1; }
# 3) La referencia SQL da la misma cifra
./06_verificar_sql.sh | grep -Eq "188055" || { echo "la consulta SQL de referencia no da 188055"; exit 1; }
echo "[ok] respuesta del agente y consulta SQL coinciden: 188.055"
