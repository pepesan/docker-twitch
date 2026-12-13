-- DW de calidad del aire (laboratorio). Datos oficiales de Eustat, edición 2024, cargados por 03_ingesta.sh.
-- Licencia de los datos: CC BY 4.0 (Gobierno Vasco).
CREATE SCHEMA dw;

-- Zonas geográficas del ICA (8 zonas)
CREATE TABLE dw.zona (
  zona_id SMALLINT PRIMARY KEY,
  zona    TEXT NOT NULL
);

-- Indicador de sostenibilidad anual por zona: % de días con calidad buena o muy buena
CREATE TABLE dw.calidad_anual (
  zona            TEXT NOT NULL,
  anio            SMALLINT NOT NULL,
  estaciones      SMALLINT NOT NULL,
  pct_dias_buenos NUMERIC(5,2) NOT NULL,
  PRIMARY KEY (zona, anio)
);

-- ICA diario por zona: categoría de cada día
CREATE TABLE dw.ica_diario (
  fecha     DATE NOT NULL,
  zona      TEXT NOT NULL,
  categoria TEXT NOT NULL,
  PRIMARY KEY (fecha, zona)
);

-- Capa semántica: vistas agregadas, las preferidas por el agente
CREATE VIEW dw.v_calidad_anual AS
SELECT zona, anio, estaciones, pct_dias_buenos FROM dw.calidad_anual;

-- Categorías en minúsculas (buena, muy buena, mejorable, mala) para que el agente no dependa de mayúsculas
CREATE VIEW dw.v_dias_categoria AS
SELECT zona, EXTRACT(YEAR FROM fecha)::SMALLINT AS anio, LOWER(categoria) AS categoria, COUNT(*) AS dias
FROM dw.ica_diario
GROUP BY zona, EXTRACT(YEAR FROM fecha), LOWER(categoria);

-- Rol de solo lectura para el servidor MCP: solo las vistas, nunca las tablas base
CREATE ROLE lectura LOGIN PASSWORD 'lectura';
GRANT USAGE ON SCHEMA dw TO lectura;
GRANT SELECT ON dw.v_calidad_anual, dw.v_dias_categoria TO lectura;
ALTER ROLE lectura SET search_path = dw;
