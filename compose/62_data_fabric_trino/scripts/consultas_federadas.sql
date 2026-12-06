-- Consulta federada: liquidaciones de tributos (PostgreSQL) cruzadas con expedientes de urbanismo (MySQL).
-- Los datos no se copian a ninguna parte: Trino consulta cada fuente en su propio motor.
-- El subselect toma un distrito por contribuyente para no contar dos veces los expedientes.
SELECT c.distrito,
       COUNT(*)                                                         AS expedientes_resueltos,
       ROUND(AVG(date_diff('day', e.fecha_solicitud, e.fecha_resolucion)), 2) AS dias_medios_resolucion
FROM urbanismo.urbanismo.dp_expedientes e
JOIN (SELECT DISTINCT contribuyente_id, distrito
      FROM tributos.public.dp_liquidaciones) c ON c.contribuyente_id = e.contribuyente_id
WHERE e.fecha_resolucion IS NOT NULL
GROUP BY c.distrito
ORDER BY c.distrito;
