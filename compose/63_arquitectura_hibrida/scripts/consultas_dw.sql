-- Consultas analíticas sobre el DW (capa de servicio). Ejecutar con 09_consultas.sh

-- Importe total por canal
SELECT canal, SUM(pedidos) AS pedidos, SUM(importe_total) AS importe_total
FROM dw.fact_ventas_diarias
GROUP BY canal
ORDER BY canal;

-- Importe por región y canal
SELECT region, canal, SUM(importe_total) AS importe_total
FROM dw.fact_ventas_diarias
GROUP BY region, canal
ORDER BY region, canal;

-- Evolución mensual
SELECT date_trunc('month', fecha)::date AS mes, SUM(importe_total) AS importe_total
FROM dw.fact_ventas_diarias
GROUP BY 1
ORDER BY 1;
