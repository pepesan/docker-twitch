-- Esquema transaccional (OLTP) de origen y datos de ejemplo.
-- Los datos son ficticios y se generan de forma determinista, así que
-- siempre salen los mismos resultados.
-- El fichero está en UTF-8: hay que declararlo, o los acentos se guardan doblemente codificados.
SET NAMES utf8mb4;
USE ventas;

CREATE TABLE regiones (
  region_id TINYINT UNSIGNED PRIMARY KEY,
  nombre    VARCHAR(40) NOT NULL
);

CREATE TABLE clientes (
  cliente_id INT PRIMARY KEY,
  nombre     VARCHAR(80) NOT NULL,
  region_id  TINYINT UNSIGNED NOT NULL,
  FOREIGN KEY (region_id) REFERENCES regiones (region_id)
);

CREATE TABLE categorias (
  categoria_id TINYINT UNSIGNED PRIMARY KEY,
  nombre       VARCHAR(40) NOT NULL
);

CREATE TABLE productos (
  producto_id  INT PRIMARY KEY,
  nombre       VARCHAR(80) NOT NULL,
  categoria_id TINYINT UNSIGNED NOT NULL,
  precio       DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (categoria_id) REFERENCES categorias (categoria_id)
);

CREATE TABLE pedidos (
  pedido_id  INT PRIMARY KEY AUTO_INCREMENT,
  cliente_id INT NOT NULL,
  fecha      DATE NOT NULL,
  FOREIGN KEY (cliente_id) REFERENCES clientes (cliente_id)
);

CREATE TABLE lineas_pedido (
  linea_id        INT PRIMARY KEY AUTO_INCREMENT,
  pedido_id       INT NOT NULL,
  producto_id     INT NOT NULL,
  cantidad        INT NOT NULL,
  precio_unitario DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (pedido_id) REFERENCES pedidos (pedido_id),
  FOREIGN KEY (producto_id) REFERENCES productos (producto_id)
);

INSERT INTO regiones (region_id, nombre) VALUES
  (1, 'Norte'), (2, 'Sur'), (3, 'Este'), (4, 'Oeste'), (5, 'Centro');

INSERT INTO categorias (categoria_id, nombre) VALUES
  (1, 'Electrónica'), (2, 'Hogar'), (3, 'Oficina'), (4, 'Deporte');

INSERT INTO productos (producto_id, nombre, categoria_id, precio) VALUES
  (1,  'Portátil 14',       1, 899.00),
  (2,  'Auriculares BT',    1,  79.90),
  (3,  'Monitor 27',        1, 249.00),
  (4,  'Cafetera',          2,  59.50),
  (5,  'Lámpara LED',       2,  24.90),
  (6,  'Silla ergonómica',  3, 319.00),
  (7,  'Teclado mecánico',  3,  89.00),
  (8,  'Ratón inalámbrico', 3,  29.90),
  (9,  'Bicicleta urbana',  4, 540.00),
  (10, 'Esterilla yoga',    4,  27.00),
  (11, 'Botella térmica',   4,  18.50),
  (12, 'Altavoz portátil',  1,  65.00);

-- 30 clientes repartidos entre las 5 regiones
SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO clientes (cliente_id, nombre, region_id)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 30
)
SELECT i, CONCAT('Cliente ', LPAD(i, 2, '0')), (i MOD 5) + 1 FROM n;

-- 300 pedidos repartidos a lo largo de 2025 y 2026
INSERT INTO pedidos (cliente_id, fecha)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 300
)
SELECT ((i * 7) MOD 30) + 1,
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) MOD 540) DAY)
FROM n;

-- 3 líneas por pedido (900 líneas en total)
INSERT INTO lineas_pedido (pedido_id, producto_id, cantidad, precio_unitario)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 900
)
SELECT ((i - 1) DIV 3) + 1,
       ((i * 5) MOD 12) + 1,
       (i MOD 4) + 1,
       p.precio
FROM n
JOIN productos p ON p.producto_id = ((i * 5) MOD 12) + 1;
