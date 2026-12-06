-- Esquema en estrella del almacén de datos (DW) del ayuntamiento.
-- La carga la hace scripts/etl_dw.py; aquí solo se crea la estructura.

CREATE TABLE dim_fecha (
  fecha_id   INTEGER PRIMARY KEY,           -- AAAAMMDD
  fecha      DATE NOT NULL UNIQUE,
  anio       SMALLINT NOT NULL,
  trimestre  SMALLINT NOT NULL,
  mes        SMALLINT NOT NULL,
  nombre_mes TEXT NOT NULL
);

CREATE TABLE dim_contribuyente (
  contribuyente_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  contribuyente_id INTEGER NOT NULL UNIQUE,  -- clave de negocio del OLTP
  nombre           TEXT NOT NULL,
  distrito         TEXT NOT NULL
);

CREATE TABLE dim_tributo (
  tributo_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tributo_id INTEGER NOT NULL UNIQUE,        -- clave de negocio del OLTP
  nombre     TEXT NOT NULL,
  tipo       TEXT NOT NULL
);

-- Tabla de hechos: una fila por línea de liquidación
CREATE TABLE fact_liquidaciones (
  fecha_id         INTEGER NOT NULL REFERENCES dim_fecha (fecha_id),
  contribuyente_sk INTEGER NOT NULL REFERENCES dim_contribuyente (contribuyente_sk),
  tributo_sk       INTEGER NOT NULL REFERENCES dim_tributo (tributo_sk),
  recibos          INTEGER NOT NULL,
  importe          NUMERIC(12,2) NOT NULL
);

CREATE INDEX ix_liq_fecha ON fact_liquidaciones (fecha_id);
CREATE INDEX ix_liq_contribuyente ON fact_liquidaciones (contribuyente_sk);
CREATE INDEX ix_liq_tributo ON fact_liquidaciones (tributo_sk);
