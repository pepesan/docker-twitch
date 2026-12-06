"""Carga completa de la capa gold (CSV exportado por Spark) en el DW PostgreSQL.

Vacía la tabla de hechos y la recarga dentro de una sola transacción:
si algo falla, el DW queda como estaba.
"""
import csv
import os
from pathlib import Path

import psycopg

LANDING = Path(os.environ.get("LANDING_DIR", "/landing"))


def main():
    fichero = LANDING / "export" / "recaudacion_diaria.csv"
    with open(fichero, encoding="utf-8") as f:
        filas = list(csv.DictReader(f))

    conexion = psycopg.connect(
        host=os.environ["DW_HOST"], port=os.environ["DW_PORT"],
        dbname=os.environ["DW_DB"], user=os.environ["DW_USER"],
        password=os.environ["DW_PASSWORD"],
    )
    with conexion:
        with conexion.cursor() as cur:
            cur.execute("TRUNCATE dw.fact_recaudacion_diaria")
            cur.executemany(
                "INSERT INTO dw.fact_recaudacion_diaria "
                "(fecha, distrito, canal, pagos, importe_total) VALUES (%s, %s, %s, %s, %s)",
                [(r["fecha"], r["distrito"], r["canal"], int(r["pagos"]), r["importe_total"])
                 for r in filas],
            )
            cur.execute("SELECT COUNT(*) FROM dw.fact_recaudacion_diaria")
            total = cur.fetchone()[0]
    conexion.close()
    print(f"DW cargado: {total} filas en dw.fact_recaudacion_diaria")


if __name__ == "__main__":
    main()
