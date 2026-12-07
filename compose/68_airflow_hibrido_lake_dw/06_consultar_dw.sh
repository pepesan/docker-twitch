#!/bin/bash
# Consultas sobre el DW: control de cargas y capa gold (resumen por distrito).
cd "$(dirname "$0")"
docker compose exec -T dw_postgres psql -U dw -d dw -c \
  "SELECT fecha, filas_origen, filas_dw, cargado_en FROM control_cargas ORDER BY fecha;"
docker compose exec -T dw_postgres psql -U dw -d dw -c \
  "SELECT fecha, distrito, liquidaciones, recaudado FROM resumen_distrito ORDER BY fecha, distrito;"
