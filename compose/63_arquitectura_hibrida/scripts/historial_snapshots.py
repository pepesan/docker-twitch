"""Muestra la instantánea vigente de las tablas Iceberg del lago (metadatos `.snapshots`).

Cada escritura crea una instantánea en Iceberg. Con el catálogo Nessie observado en este ejemplo
solo aparece la vigente; no hay que dar por hecho el historial completo.
"""
from lakehouse_hibrido import sesion


def main():
    spark = sesion()
    spark.sparkContext.setLogLevel("ERROR")
    for tabla in ("bronze.eventos_web", "silver.pagos", "gold.recaudacion_diaria"):
        print(f"\n=== lh.{tabla}")
        spark.sql(f"SELECT committed_at, operation, snapshot_id "
                  f"FROM lh.{tabla}.snapshots ORDER BY committed_at").show(truncate=False)
    spark.stop()


if __name__ == "__main__":
    main()
