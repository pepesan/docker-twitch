-- Dominio URBANISMO (MySQL). Datos ficticios y deterministas.
SET NAMES utf8mb4;
USE urbanismo;

CREATE TABLE expedientes (
  expediente_id   INT PRIMARY KEY,
  contribuyente_id INT NOT NULL,
  tipo_licencia   VARCHAR(40) NOT NULL,
  fecha_solicitud DATE NOT NULL,
  fecha_resolucion DATE NULL,
  estado          VARCHAR(20) NOT NULL
);

SET SESSION cte_max_recursion_depth = 10000;

-- Un expediente por liquidación de licencia (expedientes 1-250). Cada 9º expediente (desde el 4º)
-- sigue en tramitación; el criterio no depende del distrito.
INSERT INTO expedientes (expediente_id, contribuyente_id, tipo_licencia, fecha_solicitud, fecha_resolucion, estado)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 250
)
SELECT i,
       ((i * 7) % 30) + 1,
       ELT((i % 3) + 1, 'Licencia de obra menor', 'Licencia de actividad', 'Licencia de vado'),
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2) DAY),
       CASE WHEN i % 9 = 4 THEN NULL
            ELSE DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2 + 1 + (i % 6)) DAY) END,
       CASE WHEN i % 9 = 4 THEN 'en_tramitacion' ELSE 'resuelto' END
FROM n;

-- PRODUCTO DE DATOS publicado por el dominio
CREATE VIEW dp_expedientes AS
SELECT expediente_id, contribuyente_id, tipo_licencia, fecha_solicitud, fecha_resolucion, estado
FROM expedientes;
