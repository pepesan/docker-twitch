-- Nueva actividad en el dominio LOGÍSTICA: 30 envíos de pedidos nuevos.
SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO envios (envio_id, pedido_id, fecha_envio, fecha_entrega, estado)
WITH RECURSIVE n AS (
  SELECT 251 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 280
)
SELECT i,
       i,
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2) DAY),
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2 + 2) DAY),
       'entregado'
FROM n;

SELECT COUNT(*) AS envios_totales FROM envios;
