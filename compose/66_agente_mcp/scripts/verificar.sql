-- Respuestas de referencia calculadas directamente en SQL, para comprobar las del agente.
SELECT COUNT(*) AS tablas_en_dw FROM information_schema.tables WHERE table_schema = 'dw';

SELECT SUM(f.importe_total) AS importe_total_norte
FROM dw.fact_ventas f JOIN dw.dim_region r USING (region_id)
WHERE r.region = 'Norte';

SELECT c.canal, SUM(f.pedidos) AS pedidos_totales
FROM dw.fact_ventas f JOIN dw.dim_canal c USING (canal_id)
GROUP BY c.canal
ORDER BY pedidos_totales DESC;

-- Las mismas cifras a través de la vista de capa semántica
SELECT importe_total AS importe_total_norte_vista FROM dw.v_ventas_region WHERE region = 'Norte';
