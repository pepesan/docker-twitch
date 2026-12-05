-- Simula actividad nueva en el OLTP: 30 pedidos con 3 líneas cada uno.
-- Lo ejecuta ../06_simular_nuevos_pedidos.sh; después hay que recargar el DW
-- con ../04_cargar_dw.sh para verlos en el análisis.
USE ventas;

SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO pedidos (cliente_id, fecha)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 30
)
SELECT ((i * 11) MOD 30) + 1,
       DATE_ADD('2026-07-01', INTERVAL i DAY)
FROM n;

INSERT INTO lineas_pedido (pedido_id, producto_id, cantidad, precio_unitario)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 90
)
SELECT pe.pedido_id,
       ((n.i * 7) MOD 12) + 1,
       (n.i MOD 3) + 1,
       p.precio
FROM n
JOIN pedidos pe ON pe.pedido_id = (SELECT MAX(pedido_id) FROM pedidos) - 30 + ((n.i - 1) DIV 3) + 1
JOIN productos p ON p.producto_id = ((n.i * 7) MOD 12) + 1;

SELECT COUNT(*) AS pedidos_totales FROM pedidos;
SELECT COUNT(*) AS lineas_totales FROM lineas_pedido;
