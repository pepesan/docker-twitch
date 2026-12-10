"""Muestra el contenido de una capa del lakehouse Hudi por la salida estándar.

Uso: spark-submit ver_capa.py {bronze|silver|gold}

Parquet y los ficheros de Hudi no se pueden abrir desde Garage UI: esta tarea los lee con Spark.
La capa bronze está en Parquet; silver y gold, en Hudi. Las columnas internas _hoodie_* se omiten.
"""

import sys

from pyspark.sql import SparkSession

WAREHOUSE = "s3a://lakehouse/warehouse"

# Formato de cada capa, tablas y filas a mostrar (la capa gold tiene pocas filas: se muestran todas)
CAPAS = {
    "bronze": ("parquet", ["contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"], 5),
    "silver": ("hudi", ["contribuyentes", "liquidaciones"], 5),
    "gold": ("hudi", ["recaudacion_mensual"], 20),
}


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CAPAS:
        sys.exit("Uso: ver_capa.py {bronze|silver|gold}")
    capa = sys.argv[1]
    formato, tablas, filas = CAPAS[capa]

    spark = SparkSession.builder.appName("ver-capa").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")
    print(f"=== Capa {capa}")
    for tabla in tablas:
        df = spark.read.format(formato).load(f"{WAREHOUSE}/{capa}/{tabla}")
        df = df.select([c for c in df.columns if not c.startswith("_hoodie_")])
        if capa == "gold":  # en gold, el orden legible es mes, distrito y canal
            df = df.orderBy("mes", "distrito", "canal_pago")
        print(f"\n--- {capa}.{tabla}: {df.count()} filas")
        print("tipos: " + ", ".join(f"{nombre}:{tipo}" for nombre, tipo in df.dtypes))
        df.show(filas, truncate=False)
    spark.stop()


if __name__ == "__main__":
    main()
