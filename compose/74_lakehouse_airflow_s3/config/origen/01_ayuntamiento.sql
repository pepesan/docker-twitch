-- Origen PostgreSQL del ayuntamiento (datos ficticios y deterministas). Dos días de liquidaciones.
CREATE TABLE liquidaciones (
  liquidacion_id   INT PRIMARY KEY,
  contribuyente_id INT NOT NULL,
  distrito         TEXT NOT NULL,
  tributo          TEXT NOT NULL,
  fecha            DATE NOT NULL,
  importe          NUMERIC(10,2) NOT NULL
);

INSERT INTO liquidaciones
SELECT g,
       1 + (g * 7) % 30,
       (ARRAY['Norte','Sur','Este','Oeste','Centro'])[1 + (g % 5)],
       (ARRAY['IBI','IAE','ICIO','Tasa de basuras'])[1 + (g % 4)],
       DATE '2026-04-01' + ((g - 1) % 2),
       ROUND((20 + (g * 37) % 880)::numeric, 2)
FROM generate_series(1, 240) AS g;
