-- Consultas analíticas típicas sobre el esquema en estrella.
-- Ejecutar con ../05_consultas.sh

\echo '== 1. Ventas por año, trimestre y región'
SELECT d.anio, d.trimestre, c.region,
       SUM(f.importe) AS importe_total,
       SUM(f.cantidad) AS unidades
FROM fact_ventas f
JOIN dim_fecha d    ON d.fecha_id = f.fecha_id
JOIN dim_cliente c  ON c.cliente_sk = f.cliente_sk
GROUP BY d.anio, d.trimestre, c.region
ORDER BY d.anio, d.trimestre, importe_total DESC;

\echo ''
\echo '== 2. Top 5 productos por importe'
SELECT p.nombre, p.categoria,
       SUM(f.importe) AS importe_total,
       SUM(f.cantidad) AS unidades
FROM fact_ventas f
JOIN dim_producto p ON p.producto_sk = f.producto_sk
GROUP BY p.nombre, p.categoria
ORDER BY importe_total DESC
LIMIT 5;

\echo ''
\echo '== 3. Evolución mensual por categoría'
SELECT d.anio, d.mes, d.nombre_mes, p.categoria,
       SUM(f.importe) AS importe_total
FROM fact_ventas f
JOIN dim_fecha d    ON d.fecha_id = f.fecha_id
JOIN dim_producto p ON p.producto_sk = f.producto_sk
GROUP BY d.anio, d.mes, d.nombre_mes, p.categoria
ORDER BY d.anio, d.mes, p.categoria;

\echo ''
\echo '== 4. Clientes con más gasto'
SELECT c.nombre, c.region,
       SUM(f.importe) AS importe_total
FROM fact_ventas f
JOIN dim_cliente c ON c.cliente_sk = f.cliente_sk
GROUP BY c.nombre, c.region
ORDER BY importe_total DESC
LIMIT 5;
