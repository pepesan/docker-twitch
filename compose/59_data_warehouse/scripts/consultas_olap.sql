-- Consultas analíticas típicas sobre el esquema en estrella del ayuntamiento.
-- Ejecutar con ../05_consultas.sh

\echo '== 1. Importe liquidado por año, trimestre y distrito'
SELECT d.anio, d.trimestre, c.distrito,
       SUM(f.importe) AS importe_total,
       SUM(f.recibos) AS recibos
FROM fact_liquidaciones f
JOIN dim_fecha d          ON d.fecha_id = f.fecha_id
JOIN dim_contribuyente c  ON c.contribuyente_sk = f.contribuyente_sk
GROUP BY d.anio, d.trimestre, c.distrito
ORDER BY d.anio, d.trimestre, importe_total DESC;

\echo ''
\echo '== 2. Top 5 tributos por importe liquidado'
SELECT t.nombre, t.tipo,
       SUM(f.importe) AS importe_total,
       SUM(f.recibos) AS recibos
FROM fact_liquidaciones f
JOIN dim_tributo t ON t.tributo_sk = f.tributo_sk
GROUP BY t.nombre, t.tipo
ORDER BY importe_total DESC
LIMIT 5;

\echo ''
\echo '== 3. Evolución mensual por tipo de tributo'
SELECT d.anio, d.mes, d.nombre_mes, t.tipo,
       SUM(f.importe) AS importe_total
FROM fact_liquidaciones f
JOIN dim_fecha d   ON d.fecha_id = f.fecha_id
JOIN dim_tributo t ON t.tributo_sk = f.tributo_sk
GROUP BY d.anio, d.mes, d.nombre_mes, t.tipo
ORDER BY d.anio, d.mes, t.tipo;

\echo ''
\echo '== 4. Contribuyentes con mayor importe liquidado'
SELECT c.nombre, c.distrito,
       SUM(f.importe) AS importe_total
FROM fact_liquidaciones f
JOIN dim_contribuyente c ON c.contribuyente_sk = f.contribuyente_sk
GROUP BY c.nombre, c.distrito
ORDER BY importe_total DESC, c.nombre
LIMIT 5;
