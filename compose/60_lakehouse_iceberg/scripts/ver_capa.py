"""Muestra el contenido de una capa del lakehouse (tablas Iceberg en Parquet) por la salida estándar.

Uso: spark-submit ver_capa.py {bronze|silver|gold}

Parquet no se puede abrir desde Garage UI: esta tarea lo lee con Spark y muestra el resultado.
Para cada tabla imprime el número de filas, los tipos de sus columnas y las primeras filas.
"""

import sys

from pyspark.sql import SparkSession

# Tablas de cada capa y filas a mostrar (la capa gold tiene pocas filas: se muestran todas)
CAPAS = {
    "bronze": (["contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"], 5),
    "silver": (["contribuyentes", "liquidaciones"], 5),
    "gold": (["recaudacion_mensual"], 20),
}


def crear_sesion():
    return (
        SparkSession.builder.appName("ver-capa")
        .config("spark.sql.extensions",
                "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.lh", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.lh.type", "hadoop")
        .config("spark.sql.catalog.lh.warehouse", "s3a://lakehouse/warehouse")
        .getOrCreate()
    )


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CAPAS:
        sys.exit("Uso: ver_capa.py {bronze|silver|gold}")
    capa = sys.argv[1]
    tablas, filas = CAPAS[capa]

    spark = crear_sesion()
    spark.sparkContext.setLogLevel("ERROR")
    print(f"=== Capa {capa}")
    for tabla in tablas:
        df = spark.table(f"lh.{capa}.{tabla}")
        if capa == "gold":  # en gold, el orden legible es mes, distrito y canal
            df = df.orderBy("mes", "distrito", "canal_pago")
        print(f"\n--- lh.{capa}.{tabla}: {df.count()} filas")
        print("tipos: " + ", ".join(f"{nombre}:{tipo}" for nombre, tipo in df.dtypes))
        df.show(filas, truncate=False)
    spark.stop()


if __name__ == "__main__":
    main()
