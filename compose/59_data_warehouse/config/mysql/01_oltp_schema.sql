-- Esquema transaccional (OLTP) del ayuntamiento: gestión de liquidaciones tributarias.
-- Los datos son ficticios y se generan de forma determinista, así que
-- siempre salen los mismos resultados.
-- El fichero está en UTF-8: hay que declararlo, o los acentos se guardan doblemente codificados.
SET NAMES utf8mb4;
USE ayuntamiento;

CREATE TABLE distritos (
  distrito_id TINYINT UNSIGNED PRIMARY KEY,
  nombre      VARCHAR(40) NOT NULL
);

CREATE TABLE contribuyentes (
  contribuyente_id INT PRIMARY KEY,
  nombre           VARCHAR(80) NOT NULL,
  distrito_id      TINYINT UNSIGNED NOT NULL,
  FOREIGN KEY (distrito_id) REFERENCES distritos (distrito_id)
);

CREATE TABLE tipos_tributo (
  tipo_id TINYINT UNSIGNED PRIMARY KEY,
  nombre  VARCHAR(40) NOT NULL
);

CREATE TABLE tributos (
  tributo_id INT PRIMARY KEY,
  nombre     VARCHAR(80) NOT NULL,
  tipo_id    TINYINT UNSIGNED NOT NULL,
  cuota      DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (tipo_id) REFERENCES tipos_tributo (tipo_id)
);

CREATE TABLE liquidaciones (
  liquidacion_id INT PRIMARY KEY AUTO_INCREMENT,
  contribuyente_id INT NOT NULL,
  fecha            DATE NOT NULL,
  FOREIGN KEY (contribuyente_id) REFERENCES contribuyentes (contribuyente_id)
);

CREATE TABLE lineas_liquidacion (
  linea_id        INT PRIMARY KEY AUTO_INCREMENT,
  liquidacion_id  INT NOT NULL,
  tributo_id      INT NOT NULL,
  recibos         INT NOT NULL,
  cuota_unitaria  DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (liquidacion_id) REFERENCES liquidaciones (liquidacion_id),
  FOREIGN KEY (tributo_id) REFERENCES tributos (tributo_id)
);

INSERT INTO distritos (distrito_id, nombre) VALUES
  (1, 'Centro'), (2, 'Norte'), (3, 'Sur'), (4, 'Este'), (5, 'Oeste');

INSERT INTO tipos_tributo (tipo_id, nombre) VALUES
  (1, 'Impuestos'), (2, 'Tasas'), (3, 'Licencias'), (4, 'Sanciones');

INSERT INTO tributos (tributo_id, nombre, tipo_id, cuota) VALUES
  (1,  'IBI urbano',            1, 412.50),
  (2,  'IAE',                   1, 180.00),
  (3,  'Impuesto de vehículos', 1,  96.40),
  (4,  'Tasa de basuras',       2, 118.00),
  (5,  'Tasa de agua',          2,  64.30),
  (6,  'Tasa de alcantarillado', 2, 27.90),
  (7,  'Tasa de terrazas',      2, 310.00),
  (8,  'Tasa de mercado',       2,  45.00),
  (9,  'Licencia de obra menor', 3, 85.00),
  (10, 'Licencia de actividad', 3, 240.00),
  (11, 'Licencia de vado',      3,  63.00),
  (12, 'Multa de tráfico',      4,  90.00);

-- 30 contribuyentes repartidos entre los 5 distritos
SET SESSION cte_max_recursion_depth = 10000;

INSERT INTO contribuyentes (contribuyente_id, nombre, distrito_id)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 30
)
SELECT i, CONCAT('Contribuyente ', LPAD(i, 2, '0')), (i MOD 5) + 1 FROM n;

-- 300 liquidaciones repartidas a lo largo de 2025 y 2026
INSERT INTO liquidaciones (contribuyente_id, fecha)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 300
)
SELECT ((i * 7) MOD 30) + 1,
       DATE_ADD('2025-01-06', INTERVAL ((i * 13) MOD 540) DAY)
FROM n;

-- 3 líneas por liquidación (900 líneas en total); recibos entre 1 y 4
INSERT INTO lineas_liquidacion (liquidacion_id, tributo_id, recibos, cuota_unitaria)
WITH RECURSIVE n AS (
  SELECT 1 AS i
  UNION ALL
  SELECT i + 1 FROM n WHERE i < 900
)
SELECT ((i - 1) DIV 3) + 1,
       ((i * 5) MOD 12) + 1,
       (i MOD 4) + 1,
       t.cuota
FROM n
JOIN tributos t ON t.tributo_id = ((i * 5) MOD 12) + 1;
