"""Solución del ejercicio de la unidad 3: compara silver.liquidaciones en el commit inicial
con la versión actual (as.of.instant). Lo ejecuta ./12_solucion.sh."""

import os

from pyspark.sql import SparkSession

WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "s3a://lakehouse/warehouse")
RUTA = f"{WAREHOUSE}/silver/liquidaciones"


def listar_timeline(spark, path):
    """Nombres de los ficheros de .hoodie/timeline, con la API de Hadoop (funciona en S3A y en local)."""
    jvm = spark.sparkContext._jvm
    directorio = jvm.org.apache.hadoop.fs.Path(f"{path}/.hoodie/timeline")
    fs = directorio.getFileSystem(spark.sparkContext._jsc.hadoopConfiguration())
    return [st.getPath().getName() for st in fs.listStatus(directorio)]


def main():
    spark = SparkSession.builder.appName("solucion-hudi").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")
    commits = sorted(
        n.split(".")[0].split("_")[0] for n in listar_timeline(spark, RUTA)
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
