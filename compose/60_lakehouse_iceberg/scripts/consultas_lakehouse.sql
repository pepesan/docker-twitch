-- Consultas sobre el lakehouse Iceberg. Ejecutar con ../05_consultas.sh

-- Recaudación mensual por distrito y canal de pago (capa gold)
SELECT mes, distrito, canal_pago, liquidaciones, importe_total
FROM lh.gold.recaudacion_mensual
ORDER BY mes, distrito, canal_pago
LIMIT 20;

-- Historial de operaciones sobre la tabla silver (cada escritura es una instantánea)
SELECT committed_at, snapshot_id, operation
FROM lh.silver.liquidaciones.snapshots
ORDER BY committed_at;

-- Ficheros físicos que componen la tabla silver
SELECT file_path, record_count, file_size_in_bytes
FROM lh.silver.liquidaciones.files;

-- Esquema actual (canal_pago aparece tras la evolución de esquema)
DESCRIBE TABLE lh.silver.liquidaciones;
