-- Dominio TRIBUTOS (PostgreSQL). Datos ficticios y deterministas.
CREATE TABLE contribuyentes (
  contribuyente_id INT PRIMARY KEY,
  nombre           TEXT NOT NULL,
  distrito         TEXT NOT NULL
);

INSERT INTO contribuyentes
SELECT g,
       'Contribuyente ' || lpad(g::text, 2, '0'),
       (ARRAY['Norte','Sur','Este','Oeste','Centro'])[1 + (g % 5)]
FROM generate_series(1, 30) AS g;

CREATE TABLE liquidaciones (
  liquidacion_id   INT PRIMARY KEY,
  contribuyente_id INT NOT NULL REFERENCES contribuyentes (contribuyente_id),
  fecha            DATE NOT NULL,
  importe          NUMERIC(10,2) NOT NULL
);

INSERT INTO liquidaciones
SELECT g,
       1 + ((g * 7) % 30),
       DATE '2025-01-06' + ((g * 13) % 540),
       ROUND((50 + (g * 37) % 900)::numeric, 2)
FROM generate_series(1, 300) AS g;

-- PRODUCTO DE DATOS publicado por el dominio: solo lo que el contrato declara
CREATE VIEW dp_liquidaciones AS
SELECT l.liquidacion_id, l.contribuyente_id, c.distrito, l.fecha, l.importe
FROM liquidaciones l
JOIN contribuyentes c USING (contribuyente_id);
