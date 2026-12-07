-- Esquema del almacén (DW). Se carga la primera vez que se crea el volumen de dw_postgres.
CREATE TABLE IF NOT EXISTS ventas (
  fecha      date          NOT NULL,
  id         integer       NOT NULL,
  distrito   text          NOT NULL,
  tributo    text          NOT NULL,
  importe    numeric(10,2) NOT NULL,
  PRIMARY KEY (fecha, id)
);

-- Capa gold: agregado diario por distrito, recalculado en cada carga.
CREATE TABLE IF NOT EXISTS resumen_distrito (
  fecha          date          NOT NULL,
  distrito       text          NOT NULL,
  liquidaciones  integer       NOT NULL,
  recaudado      numeric(12,2) NOT NULL,
  PRIMARY KEY (fecha, distrito)
);

-- Control de calidad: filas del fichero de origen frente a filas cargadas en el DW.
CREATE TABLE IF NOT EXISTS control_cargas (
  fecha         date        PRIMARY KEY,
  filas_origen  integer     NOT NULL,
  filas_dw      integer     NOT NULL,
  cargado_en    timestamptz NOT NULL DEFAULT now()
);
