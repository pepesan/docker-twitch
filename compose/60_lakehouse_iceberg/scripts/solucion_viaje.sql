-- Solución del ejercicio de viaje en el tiempo (tablas Iceberg por nombre de catálogo).
-- Ejecutar con ./12_solucion.sh, que pasa la variable primera (snapshot_id de la primera instantánea).
-- Cada consulta devuelve una línea con su etiqueta y su recuento.

-- Filas de la versión actual de silver.liquidaciones
SELECT CONCAT('Filas actuales: ', COUNT(*)) FROM lh.silver.liquidaciones;

-- Filas de la primera versión: la instantánea indicada en la variable primera
SELECT CONCAT('Filas en la primera versión: ', COUNT(*)) FROM lh.silver.liquidaciones VERSION AS OF ${primera};
