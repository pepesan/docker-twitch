-- Dominio LOGÍSTICA (MySQL). Datos ficticios y deterministas.
SET NAMES utf8mb4;
USE logistica;

CREATE TABLE envios (
  envio_id     INT PRIMARY KEY,
  pedido_id    INT NOT NULL,
  fecha_envio  DATE NOT NULL,
  fecha_entrega DATE NULL,
  estado       VARCHAR(20) NOT NULL
);

SET SESSION cte_max_recursion_depth = 10000;

-- Un envío por pedido (pedidos 1-250). Cada 9º envío (desde el 4º) sigue en tránsito; el criterio no depende de la región.
INSERT INTO envios (envio_id, pedido_id, fecha_envio, fecha_entrega, estado)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 250
)
SELECT i,
       i,
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2) DAY),
       CASE WHEN i % 9 = 4 THEN NULL
            ELSE DATE_ADD('2025-01-06', INTERVAL ((i * 13) % 540 + 2 + 1 + (i % 6)) DAY) END,
       CASE WHEN i % 9 = 4 THEN 'en_transito' ELSE 'entregado' END
FROM n;

-- PRODUCTO DE DATOS publicado por el dominio
CREATE VIEW dp_envios AS
SELECT envio_id, pedido_id, fecha_envio, fecha_entrega, estado
FROM envios;
