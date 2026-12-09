"""Utilidades comunes de los jobs de Spark: tablas Apache Iceberg en el catálogo "lh" (warehouse en Garage, S3A)
y lectura del origen por JDBC.

Cada escritura reemplaza solo la partición fecha=... que se procesa (overwritePartitions): repetir una fecha
no duplica filas. La primera escritura de una tabla la crea particionada por fecha.
"""

import os
import sys

from pyspark.sql import DataFrame, SparkSession

CAPAS = ("bronze", "silver", "gold")


def fecha_argumento() -> str:
    """La fecha llega como primer argumento de spark-submit (AAAA-MM-DD)."""
    if len(sys.argv) < 2:
        sys.exit("Uso: spark-submit job.py AAAA-MM-DD")
    return sys.argv[1]


def tabla(capa: str, nombre: str) -> str:
    return f"lh.{capa}.{nombre}"


def sesion(nombre: str) -> SparkSession:
    spark = SparkSession.builder.appName(nombre).getOrCreate()
    for capa in CAPAS:
        spark.sql(f"CREATE NAMESPACE IF NOT EXISTS lh.{capa}")
    return spark


def leer_particion(spark: SparkSession, capa: str, nombre: str, fecha: str) -> DataFrame:
    return spark.table(tabla(capa, nombre)).where(f"fecha = DATE '{fecha}'")


def escribir_particion(df: DataFrame, capa: str, nombre: str) -> None:
    """Reemplaza la partición de fecha del DataFrame. Crea la tabla si todavía no existe."""
    destino = tabla(capa, nombre)
    if df.sparkSession.catalog.tableExists(destino):
        df.writeTo(destino).overwritePartitions()
    else:
        df.writeTo(destino).partitionedBy("fecha").create()


def leer_origen(spark: SparkSession, fecha: str) -> DataFrame:
    consulta = f"(SELECT * FROM liquidaciones WHERE fecha = DATE '{fecha}') AS t"
    return (spark.read.format("jdbc")
            .option("url", os.environ["ORIGEN_JDBC_URL"])
            .option("dbtable", consulta)
            .option("user", os.environ["ORIGEN_USUARIO"])
            .option("password", os.environ["ORIGEN_CLAVE"])
            .option("driver", "org.postgresql.Driver")
            .load())
