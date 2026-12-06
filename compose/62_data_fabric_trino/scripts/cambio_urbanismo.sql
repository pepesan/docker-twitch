-- Nueva actividad en el dominio URBANISMO: 30 expedientes de licencia nuevos.
SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO expedientes (expediente_id, contribuyente_id, tipo_licencia, fecha_solicitud, fecha_resolucion, estado)
WITH RECURSIVE n AS (
  SELECT 251 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 280
)
SELECT i,
       ((i * 7) % 30) + 1,
       ELT((i % 3) + 1, 'Licencia de obra menor', 'Licencia de actividad', 'Licencia de vado'),
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2) DAY),
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2 + 3) DAY),
       'resuelto'
FROM n;

SELECT COUNT(*) AS expedientes_totales FROM expedientes;
