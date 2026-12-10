"""Ficheros que escribió cada commit de silver.liquidaciones: agrupa las filas de la tabla Hudi por
_hoodie_commit_time y _hoodie_file_name. Lo ejecuta ../09_registro_hudi.sh."""

import os

from pyspark.sql import SparkSession

RUTA = os.environ.get("RUTA_HUDI", "s3a://lakehouse/warehouse/silver/liquidaciones")


def main():
    spark = SparkSession.builder.appName("registro-hudi").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")
    df = spark.read.format("hudi").load(RUTA)
    print("Ficheros escritos por commit (_hoodie_commit_time, _hoodie_file_name y filas)")
    (df.groupBy("_hoodie_commit_time", "_hoodie_file_name").count()
       .orderBy("_hoodie_commit_time", "_hoodie_file_name")
       .show(truncate=False))
    spark.stop()


if __name__ == "__main__":
    main()
