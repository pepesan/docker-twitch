-- Consulta federada: pedidos de ventas (PostgreSQL) cruzados con envíos de logística (MySQL).
-- Los datos no se copian a ninguna parte: Trino consulta cada fuente en su propio motor.
SELECT p.region,
       COUNT(*)                                        AS envios_entregados,
       ROUND(AVG(date_diff('day', e.fecha_envio, e.fecha_entrega)), 2) AS dias_medios_entrega
FROM ventas.public.dp_pedidos p
JOIN logistica.logistica.dp_envios e ON e.pedido_id = p.pedido_id
WHERE e.fecha_entrega IS NOT NULL
GROUP BY p.region
ORDER BY p.region;
