"""Utilidades comunes de los jobs de Spark: rutas del lago en Garage (S3A) y lectura del origen por JDBC."""

import os
import sys

from pyspark.sql import DataFrame, SparkSession

LAGO = "s3a://lakehouse"


def fecha_argumento() -> str:
    """La fecha llega como primer argumento de spark-submit (AAAA-MM-DD)."""
    if len(sys.argv) < 2:
        sys.exit("Uso: spark-submit job.py AAAA-MM-DD")
    return sys.argv[1]


def ruta(capa: str, tabla: str) -> str:
    return f"{LAGO}/{capa}/{tabla}"


def sesion(nombre: str) -> SparkSession:
    spark = SparkSession.builder.appName(nombre).getOrCreate()
    # Solo se reemplaza la partición fecha=... que se procesa; el resto del lago queda intacto
    spark.conf.set("spark.sql.sources.partitionOverwriteMode", "dynamic")
    return spark


def leer_particion(spark: SparkSession, capa: str, tabla: str, fecha: str) -> DataFrame:
    return spark.read.parquet(ruta(capa, tabla)).where(f"fecha = DATE '{fecha}'")


def leer_origen(spark: SparkSession, fecha: str) -> DataFrame:
    consulta = f"(SELECT * FROM liquidaciones WHERE fecha = DATE '{fecha}') AS t"
    return (spark.read.format("jdbc")
            .option("url", os.environ["ORIGEN_JDBC_URL"])
            .option("dbtable", consulta)
            .option("user", os.environ["ORIGEN_USUARIO"])
            .option("password", os.environ["ORIGEN_CLAVE"])
            .option("driver", "org.postgresql.Driver")
            .load())
