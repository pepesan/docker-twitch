-- Esquema en estrella del almacén de datos (DW).
-- La carga la hace scripts/etl_dw.py; aquí solo se crea la estructura.

CREATE TABLE dim_fecha (
  fecha_id   INTEGER PRIMARY KEY,           -- AAAAMMDD
  fecha      DATE NOT NULL UNIQUE,
  anio       SMALLINT NOT NULL,
  trimestre  SMALLINT NOT NULL,
  mes        SMALLINT NOT NULL,
  nombre_mes TEXT NOT NULL
);

CREATE TABLE dim_cliente (
  cliente_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  cliente_id INTEGER NOT NULL UNIQUE,       -- clave de negocio del OLTP
  nombre     TEXT NOT NULL,
  region     TEXT NOT NULL
);

CREATE TABLE dim_producto (
  producto_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  producto_id INTEGER NOT NULL UNIQUE,      -- clave de negocio del OLTP
  nombre      TEXT NOT NULL,
  categoria   TEXT NOT NULL
);

-- Tabla de hechos: una fila por línea de pedido
CREATE TABLE fact_ventas (
  fecha_id   INTEGER NOT NULL REFERENCES dim_fecha (fecha_id),
  cliente_sk INTEGER NOT NULL REFERENCES dim_cliente (cliente_sk),
  producto_sk INTEGER NOT NULL REFERENCES dim_producto (producto_sk),
  cantidad   INTEGER NOT NULL,
  importe    NUMERIC(12,2) NOT NULL
);

CREATE INDEX ix_fact_fecha ON fact_ventas (fecha_id);
CREATE INDEX ix_fact_cliente ON fact_ventas (cliente_sk);
CREATE INDEX ix_fact_producto ON fact_ventas (producto_sk);
