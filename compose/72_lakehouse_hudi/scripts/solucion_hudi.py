"""Solución del ejercicio de la unidad 3: compara silver.liquidaciones en el commit inicial
con la versión actual (as.of.instant). Lo ejecuta ../07_solucion.sh."""

import os

from pyspark.sql import SparkSession

WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "/warehouse")
RUTA = f"{WAREHOUSE}/silver/liquidaciones"


def main():
    spark = SparkSession.builder.appName("solucion-hudi").getOrCreate()
    spark.sparkContext.setLogLevel("WARN")
    commits = sorted(
        n.split(".")[0].split("_")[0] for n in os.listdir(f"{RUTA}/.hoodie/timeline")
        if n.split(".")[-1] in ("commit", "replacecommit", "deltacommit") and "_" in n
    )
    inicial = commits[0]
    actuales = spark.read.format("hudi").load(RUTA).count()
    primera = spark.read.format("hudi").option("as.of.instant", inicial).load(RUTA).count()
    print(f"Primer commit: {inicial}")
    print(f"Filas actuales: {actuales}")
    print(f"Filas en la primera versión: {primera}")
    spark.stop()


if __name__ == "__main__":
    main()
