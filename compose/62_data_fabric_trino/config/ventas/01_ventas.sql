-- Dominio VENTAS (PostgreSQL). Datos ficticios y deterministas.
CREATE TABLE clientes (
  cliente_id INT PRIMARY KEY,
  nombre     TEXT NOT NULL,
  region     TEXT NOT NULL
);

INSERT INTO clientes
SELECT g,
       'Cliente ' || lpad(g::text, 2, '0'),
       (ARRAY['Norte','Sur','Este','Oeste','Centro'])[1 + (g % 5)]
FROM generate_series(1, 30) AS g;

CREATE TABLE pedidos (
  pedido_id  INT PRIMARY KEY,
  cliente_id INT NOT NULL REFERENCES clientes (cliente_id),
  fecha      DATE NOT NULL,
  importe    NUMERIC(10,2) NOT NULL
);

INSERT INTO pedidos
SELECT g,
       1 + ((g * 7) % 30),
       DATE '2025-01-06' + ((g * 13) % 540),
       ROUND((50 + (g * 37) % 900)::numeric, 2)
FROM generate_series(1, 300) AS g;

-- PRODUCTO DE DATOS publicado por el dominio: solo lo que el contrato declara
CREATE VIEW dp_pedidos AS
SELECT p.pedido_id, p.cliente_id, c.region, p.fecha, p.importe
FROM pedidos p
JOIN clientes c USING (cliente_id);
