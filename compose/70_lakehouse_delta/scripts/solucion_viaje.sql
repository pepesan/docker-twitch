-- Solución del ejercicio de viaje en el tiempo (tablas Delta por ruta).
-- Ejecutar con ./12_solucion.sh. Cada consulta devuelve una línea con su etiqueta y su recuento.

-- Filas de la versión actual de silver.liquidaciones
SELECT CONCAT('Filas actuales: ', COUNT(*))
FROM delta.`s3a://lakehouse/warehouse/silver/liquidaciones`;

-- Filas de la versión 0 (carga inicial del día 1)
SELECT CONCAT('Filas en la primera versión: ', COUNT(*))
FROM delta.`s3a://lakehouse/warehouse/silver/liquidaciones` VERSION AS OF 0;
