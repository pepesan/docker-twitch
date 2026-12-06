#!/bin/bash
# Solución del ejercicio práctico 1: importe y recibos por tipo de tributo, solo 2025 y trimestre 1.
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse exec -T dw_postgres \
  psql -U dw -d dw_ayuntamiento -v ON_ERROR_STOP=1 <<'SQL'
SELECT t.tipo,
       SUM(f.importe) AS importe_total,
       SUM(f.recibos) AS recibos
FROM fact_liquidaciones f
JOIN dim_fecha d   ON d.fecha_id = f.fecha_id
JOIN dim_tributo t ON t.tributo_sk = f.tributo_sk
WHERE d.anio = 2025 AND d.trimestre = 1
GROUP BY t.tipo
ORDER BY importe_total DESC;
SQL
