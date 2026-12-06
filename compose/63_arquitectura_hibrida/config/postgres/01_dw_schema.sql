-- DW del ejemplo: una tabla de hechos con la recaudación diaria por distrito y canal.
-- Se carga completa en cada ejecución de 08_cargar_dw.sh.
CREATE SCHEMA IF NOT EXISTS dw;

CREATE TABLE dw.fact_recaudacion_diaria (
  fecha         DATE          NOT NULL,
  distrito        TEXT          NOT NULL,
  canal         TEXT          NOT NULL,
  pagos       INTEGER       NOT NULL,
  importe_total NUMERIC(12,2) NOT NULL,
  PRIMARY KEY (fecha, distrito, canal)
);
