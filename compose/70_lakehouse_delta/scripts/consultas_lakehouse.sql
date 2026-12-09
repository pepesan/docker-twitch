-- Consultas sobre el lakehouse Delta Lake (tablas por ruta). Ejecutar con ../05_consultas.sh

-- Recaudación mensual por distrito y canal de pago (capa gold)
SELECT mes, distrito, canal_pago, liquidaciones, importe_total
FROM delta.`s3a://lakehouse/warehouse/gold/recaudacion_mensual`
ORDER BY mes, distrito, canal_pago
LIMIT 20;

-- Historial de operaciones sobre la tabla silver (cada commit es una versión)
DESCRIBE HISTORY delta.`s3a://lakehouse/warehouse/silver/liquidaciones`;

-- Detalle físico de la tabla silver (número de ficheros y tamaño)
DESCRIBE DETAIL delta.`s3a://lakehouse/warehouse/silver/liquidaciones`;

-- Esquema actual (canal_pago aparece tras la evolución de esquema)
DESCRIBE TABLE delta.`s3a://lakehouse/warehouse/silver/liquidaciones`;
