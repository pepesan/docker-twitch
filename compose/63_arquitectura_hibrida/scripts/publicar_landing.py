"""Publica el landing como tablas Iceberg en el namespace lh.landing (catálogo Nessie).

Así las fuentes crudas quedan versionadas: cada escritura es un commit en Nessie y las tablas
se ven en su interfaz web. 07_lakehouse_hibrido.sh lee bronze desde estas tablas.

Uso (con spark-submit, desde 04_generar_batch.sh o 06_consumir_kafka.sh):
  spark-submit publicar_landing.py batch     # contribuyentes y pagos de ventanilla (CSV)
  spark-submit publicar_landing.py eventos   # eventos web volcados desde Kafka (JSON Lines)
"""
import sys

from lakehouse_hibrido import LANDING, sesion


def main():
    fuente = sys.argv[1] if len(sys.argv) > 1 else ""
    spark = sesion()
    spark.sparkContext.setLogLevel("WARN")
    spark.sql("CREATE NAMESPACE IF NOT EXISTS lh.landing")

    if fuente == "batch":
        for nombre in ("contribuyentes", "pagos_ventanilla"):
            df = spark.read.option("header", True).csv(f"{LANDING}/batch/{nombre}.csv")
            df.writeTo(f"lh.landing.{nombre}").using("iceberg").createOrReplace()
            print(f"lh.landing.{nombre}: {df.count()} filas")
    elif fuente == "eventos":
        df = spark.read.json(f"{LANDING}/eventos/pagos_web.jsonl")
        df.writeTo("lh.landing.eventos_web").using("iceberg").createOrReplace()
        print(f"lh.landing.eventos_web: {df.count()} filas")
    else:
        sys.exit("Uso: publicar_landing.py batch|eventos")

    spark.stop()


if __name__ == "__main__":
    main()
