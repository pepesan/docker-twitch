-- Consultas analíticas sobre el DW (capa de servicio). Ejecutar con 09_consultas.sh

-- Importe total por canal
SELECT canal, SUM(pagos) AS pagos, SUM(importe_total) AS importe_total
FROM dw.fact_recaudacion_diaria
GROUP BY canal
ORDER BY canal;

-- Importe por región y canal
SELECT distrito, canal, SUM(importe_total) AS importe_total
FROM dw.fact_recaudacion_diaria
GROUP BY distrito, canal
ORDER BY distrito, canal;

-- Evolución mensual
SELECT date_trunc('month', fecha)::date AS mes, SUM(importe_total) AS importe_total
FROM dw.fact_recaudacion_diaria
GROUP BY 1
ORDER BY 1;
