-- Ejercicio 62: por tipo de licencia, cuántos contribuyentes distintos la han solicitado y
-- el importe total liquidado por ellos en tributos. Cada contribuyente cuenta una vez por tipo
-- (un contribuyente puede tener varios expedientes del mismo tipo y no debe contarse dos veces).
SELECT e.tipo_licencia,
       COUNT(DISTINCT e.contribuyente_id) AS contribuyentes,
       SUM(l.importe)                     AS importe_liquidado
FROM (SELECT DISTINCT tipo_licencia, contribuyente_id
      FROM urbanismo.urbanismo.dp_expedientes) e
LEFT JOIN tributos.public.dp_liquidaciones l ON l.contribuyente_id = e.contribuyente_id
GROUP BY e.tipo_licencia
ORDER BY e.tipo_licencia;
