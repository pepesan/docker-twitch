-- DW del ejemplo: una tabla de hechos con las ventas diarias por región y canal.
-- Se carga completa en cada ejecución de 08_cargar_dw.sh.
CREATE SCHEMA IF NOT EXISTS dw;

CREATE TABLE dw.fact_ventas_diarias (
  fecha         DATE          NOT NULL,
  region        TEXT          NOT NULL,
  canal         TEXT          NOT NULL,
  pedidos       INTEGER       NOT NULL,
  importe_total NUMERIC(12,2) NOT NULL,
  PRIMARY KEY (fecha, region, canal)
);
