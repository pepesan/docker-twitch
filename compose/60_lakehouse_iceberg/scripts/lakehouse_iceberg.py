"""Pipeline del lakehouse municipal en tablas Apache Iceberg, una tarea Spark por capa.

Uso: spark-submit lakehouse_iceberg.py {bronze|silver|gold}

  bronze  Ficheros CSV tal cual llegan (todo como texto), en lh.bronze.*.
  silver  Tipos correctos (CTAS), evolución de esquema, MERGE del día 2 y viaje en el tiempo
          (VERSION AS OF) sobre la instantánea inicial. Lee lh.bronze.*.
  gold    Recaudación mensual por distrito y canal, a partir de silver. Lee lh.silver.*.

El catálogo es de tipo Hadoop y el warehouse está en el bucket lakehouse de Garage (s3a://lakehouse/warehouse).
"""

import os
import sys

from pyspark.sql import SparkSession

RAW = os.environ.get("RAW_DIR", "/raw")
CAPAS = ("bronze", "silver", "gold")


def crear_sesion():
    return (
        SparkSession.builder.appName("lakehouse-iceberg")
        .config("spark.sql.extensions",
                "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.lh", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.lh.type", "hadoop")
        .config("spark.sql.catalog.lh.warehouse", "s3a://lakehouse/warehouse")
        .getOrCreate()
    )


def paso(titulo):
    print(f"\n=== {titulo}")


def exigir_tabla(spark, nombre):
    """Falla con un mensaje claro si la capa anterior no se ha cargado."""
    if not spark.catalog.tableExists(nombre):
        sys.exit(f"La tabla {nombre} no existe. Ejecute antes la capa anterior.")


def capa_bronze(spark):
    paso("1. Namespaces bronze, silver y gold")
    for ns in ("bronze", "silver", "gold"):
        spark.sql(f"CREATE NAMESPACE IF NOT EXISTS lh.{ns}")

    paso("2. Bronze: ficheros tal cual llegan (todo como texto)")
    lectura = spark.read.option("header", True)
    for fichero, tabla in (("contribuyentes.csv", "contribuyentes"),
                           ("liquidaciones_dia1.csv", "liquidaciones_dia1"),
                           ("liquidaciones_dia2.csv", "liquidaciones_dia2")):
        lectura.csv(f"{RAW}/{fichero}").writeTo(f"lh.bronze.{tabla}") \
            .using("iceberg").createOrReplace()
        print(f"lh.bronze.{tabla}: {spark.table(f'lh.bronze.{tabla}').count()} filas")


def capa_silver(spark):
    exigir_tabla(spark, "lh.bronze.liquidaciones_dia1")
    exigir_tabla(spark, "lh.bronze.liquidaciones_dia2")

    paso("1. Silver: tipos correctos y carga inicial")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.contribuyentes USING iceberg AS
        SELECT CAST(contribuyente_id AS INT) AS contribuyente_id, nombre, distrito
        FROM lh.bronze.contribuyentes
    """)
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.liquidaciones USING iceberg
        TBLPROPERTIES ('format-version' = '2') AS
        SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
               CAST(contribuyente_id AS INT) AS contribuyente_id,
               tributo,
               CAST(recibos AS INT) AS recibos,
               CAST(importe AS DECIMAL(10,2)) AS importe,
               CAST(fecha AS DATE) AS fecha
        FROM lh.bronze.liquidaciones_dia1
    """)
    instantanea_inicial = spark.sql("""
        SELECT snapshot_id FROM lh.silver.liquidaciones.snapshots
        ORDER BY committed_at DESC LIMIT 1
    """).first()[0]
    print(f"Instantánea tras la carga inicial: {instantanea_inicial}")
    print("Filas tras la carga inicial:",
          spark.sql("SELECT COUNT(*) FROM lh.silver.liquidaciones").first()[0])

    paso("2. Evolución de esquema: se añade la columna canal_pago (sin reescribir datos)")
    spark.sql("ALTER TABLE lh.silver.liquidaciones ADD COLUMN canal_pago STRING")

    paso("3. Carga incremental con MERGE (día 2)")
    spark.sql("""
        MERGE INTO lh.silver.liquidaciones t
        USING (
          SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
                 CAST(contribuyente_id AS INT) AS contribuyente_id,
                 tributo,
                 CAST(recibos AS INT) AS recibos,
                 CAST(importe AS DECIMAL(10,2)) AS importe,
                 CAST(fecha AS DATE) AS fecha,
                 canal_pago
          FROM lh.bronze.liquidaciones_dia2
        ) s
        ON t.liquidacion_id = s.liquidacion_id
        WHEN MATCHED THEN UPDATE SET *
        WHEN NOT MATCHED THEN INSERT *
    """)
    print("Filas tras el MERGE:",
          spark.sql("SELECT COUNT(*) FROM lh.silver.liquidaciones").first()[0])

    paso("4. Viaje en el tiempo: la tabla silver en la instantánea inicial")
    antes = spark.sql(
        f"SELECT COUNT(*) FROM lh.silver.liquidaciones VERSION AS OF {instantanea_inicial}"
    ).first()[0]
    ahora = spark.sql("SELECT COUNT(*) FROM lh.silver.liquidaciones").first()[0]
    print(f"Filas en la instantánea {instantanea_inicial}: {antes}")
    print(f"Filas en la versión actual: {ahora}")


def capa_gold(spark):
    exigir_tabla(spark, "lh.silver.liquidaciones")
    exigir_tabla(spark, "lh.silver.contribuyentes")

    paso("1. Gold: recaudación mensual por distrito y canal de pago")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.gold.recaudacion_mensual USING iceberg AS
        SELECT date_format(l.fecha, 'yyyy-MM') AS mes,
               c.distrito,
               COALESCE(l.canal_pago, 'no_informado') AS canal_pago,
               COUNT(*) AS liquidaciones,
               SUM(l.importe) AS importe_total
        FROM lh.silver.liquidaciones l
        JOIN lh.silver.contribuyentes c ON c.contribuyente_id = l.contribuyente_id
        GROUP BY 1, 2, 3
    """)
    print("Filas en gold.recaudacion_mensual:",
          spark.sql("SELECT COUNT(*) FROM lh.gold.recaudacion_mensual").first()[0])


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CAPAS:
        sys.exit("Uso: lakehouse_iceberg.py {bronze|silver|gold}")
    capa = sys.argv[1]

    spark = crear_sesion()
    spark.sparkContext.setLogLevel("ERROR")
    {"bronze": capa_bronze, "silver": capa_silver, "gold": capa_gold}[capa](spark)
    print(f"\n[ok] Capa {capa} construida.")
    spark.stop()


if __name__ == "__main__":
    main()
