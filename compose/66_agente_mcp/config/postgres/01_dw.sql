-- DW de ejemplo con datos deterministas (90 días × 5 regiones × 3 canales).
CREATE SCHEMA dw;

CREATE TABLE dw.dim_region (
  region_id SMALLINT PRIMARY KEY,
  region    TEXT NOT NULL
);

CREATE TABLE dw.dim_canal (
  canal_id SMALLINT PRIMARY KEY,
  canal    TEXT NOT NULL
);

CREATE TABLE dw.fact_ventas (
  fecha         DATE NOT NULL,
  region_id     SMALLINT NOT NULL REFERENCES dw.dim_region (region_id),
  canal_id      SMALLINT NOT NULL REFERENCES dw.dim_canal (canal_id),
  pedidos       INTEGER NOT NULL,
  importe_total NUMERIC(12,2) NOT NULL,
  PRIMARY KEY (fecha, region_id, canal_id)
);

INSERT INTO dw.dim_region VALUES (1, 'Norte'), (2, 'Sur'), (3, 'Este'), (4, 'Oeste'), (5, 'Centro');
INSERT INTO dw.dim_canal VALUES (1, 'tienda'), (2, 'web'), (3, 'telefono');

-- El canal web (id 2) tiene más pedidos: así la pregunta por el canal líder tiene una respuesta única.
WITH base AS (
  SELECT (DATE '2026-01-01' + d.n) AS fecha,
         r.region_id,
         c.canal_id,
         1 + ((d.n * 7 + r.region_id * 3 + c.canal_id * 5) % 9)
           + CASE c.canal_id WHEN 2 THEN 4 ELSE 0 END AS pedidos,
         20 + ((d.n * 11 + r.region_id * 13 + c.canal_id * 17) % 180) AS precio_medio
  FROM generate_series(0, 89) AS d(n)
  CROSS JOIN generate_series(1, 5) AS r(region_id)
  CROSS JOIN generate_series(1, 3) AS c(canal_id)
)
INSERT INTO dw.fact_ventas (fecha, region_id, canal_id, pedidos, importe_total)
SELECT fecha, region_id, canal_id, pedidos, pedidos * precio_medio FROM base;

-- Capa semántica: vistas con los totales ya agregados por región y por canal.
-- Un agente con un modelo pequeño acierta más con una vista que con joins y agregados.
CREATE VIEW dw.v_ventas_region AS
SELECT r.region, SUM(f.pedidos) AS pedidos, SUM(f.importe_total) AS importe_total
FROM dw.fact_ventas f JOIN dw.dim_region r USING (region_id)
GROUP BY r.region;

CREATE VIEW dw.v_ventas_canal AS
SELECT c.canal, SUM(f.pedidos) AS pedidos, SUM(f.importe_total) AS importe_total
FROM dw.fact_ventas f JOIN dw.dim_canal c USING (canal_id)
GROUP BY c.canal;

-- Rol de solo lectura para el servidor MCP (principio de mínimo privilegio)
CREATE ROLE lectura LOGIN PASSWORD 'lectura';
GRANT USAGE ON SCHEMA dw TO lectura;
-- El agente solo ve la capa semántica (vistas), no las tablas base
GRANT SELECT ON dw.v_ventas_region, dw.v_ventas_canal TO lectura;
-- Las consultas del agente pueden usar nombres sin esquema
ALTER ROLE lectura SET search_path = dw;
