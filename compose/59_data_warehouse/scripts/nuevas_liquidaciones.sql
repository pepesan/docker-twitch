-- Simula actividad nueva en el OLTP: 30 liquidaciones con 3 líneas cada una.
-- Lo ejecuta ../06_simular_nuevas_liquidaciones.sh; después hay que recargar el DW
-- con ../04_cargar_dw.sh para verlas en el análisis.
USE ayuntamiento;

SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO liquidaciones (contribuyente_id, fecha)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 30
)
SELECT ((i * 11) MOD 30) + 1,
       DATE_ADD('2026-07-01', INTERVAL i DAY)
FROM n;

INSERT INTO lineas_liquidacion (liquidacion_id, tributo_id, recibos, cuota_unitaria)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 90
)
SELECT li.liquidacion_id,
       ((n.i * 7) MOD 12) + 1,
       (n.i MOD 3) + 1,
       t.cuota
FROM n
JOIN liquidaciones li ON li.liquidacion_id = (SELECT MAX(liquidacion_id) FROM liquidaciones) - 30 + ((n.i - 1) DIV 3) + 1
JOIN tributos t ON t.tributo_id = ((n.i * 7) MOD 12) + 1;

SELECT COUNT(*) AS liquidaciones_totales FROM liquidaciones;
SELECT COUNT(*) AS lineas_totales FROM lineas_liquidacion;
