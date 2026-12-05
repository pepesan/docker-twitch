-- Consultas sobre el lakehouse Iceberg. Ejecutar con ../05_consultas.sh

-- Ventas mensuales por región (capa gold)
SELECT mes, region, canal, pedidos, importe_total
FROM lh.gold.ventas_mensuales
ORDER BY mes, region, canal
LIMIT 20;

-- Historial de operaciones sobre la tabla silver (cada escritura es una instantánea)
SELECT committed_at, snapshot_id, operation
FROM lh.silver.pedidos.snapshots
ORDER BY committed_at;

-- Ficheros físicos que componen la tabla silver
SELECT file_path, record_count, file_size_in_bytes
FROM lh.silver.pedidos.files;

-- Esquema actual (canal aparece tras la evolución de esquema)
DESCRIBE TABLE lh.silver.pedidos;
