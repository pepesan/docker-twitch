"""Pipeline del lakehouse municipal: capas bronze, silver y gold en tablas Apache Iceberg.

Demuestra sobre Iceberg:
  1. Carga inicial (CTAS) desde ficheros CSV de origen.
  2. Evolución de esquema (ALTER TABLE ... ADD COLUMN, sin reescribir datos).
  3. Carga incremental con MERGE (ACID: actualiza existentes e inserta nuevos).
  4. Viaje en el tiempo (VERSION AS OF) sobre una instantánea anterior.

El catálogo es de tipo Hadoop sobre el sistema de ficheros del contenedor
(/warehouse, montado desde ./volumes/warehouse).
"""

import os

from pyspark.sql import SparkSession

RAW = os.environ.get("RAW_DIR", "/raw")


def crear_sesion():
    return (
        SparkSession.builder.appName("lakehouse-iceberg")
        .config("spark.sql.extensions",
                "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.lh", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.lh.type", "hadoop")
        .config("spark.sql.catalog.lh.warehouse", "file:///warehouse")
        .getOrCreate()
    )


def paso(titulo):
    print(f"\n=== {titulo}")


def main():
    spark = crear_sesion()
    spark.sparkContext.setLogLevel("WARN")

    paso("1. Namespaces bronze, silver y gold")
    for ns in ("bronze", "silver", "gold"):
        spark.sql(f"CREATE NAMESPACE IF NOT EXISTS lh.{ns}")

    paso("2. Bronze: ficheros tal cual llegan (todo como texto)")
    lectura = spark.read.option("header", True)
    lectura.csv(f"{RAW}/contribuyentes.csv").writeTo("lh.bronze.contribuyentes") \
        .using("iceberg").createOrReplace()
    lectura.csv(f"{RAW}/liquidaciones_dia1.csv").writeTo("lh.bronze.liquidaciones_dia1") \
        .using("iceberg").createOrReplace()

    paso("3. Silver: tipos correctos y carga inicial")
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

    paso("4. Evolución de esquema: se añade la columna canal_pago (sin reescribir datos)")
    spark.sql("ALTER TABLE lh.silver.liquidaciones ADD COLUMN canal_pago STRING")

    paso("5. Carga incremental con MERGE (día 2)")
    lectura.csv(f"{RAW}/liquidaciones_dia2.csv").writeTo("lh.bronze.liquidaciones_dia2") \
        .using("iceberg").createOrReplace()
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

    paso("6. Gold: recaudación mensual por distrito y canal de pago")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.gold.recaudacion_mensual USING iceberg AS
        SELECT date_format(l.fecha, 'yyyy-MM') AS mes,
               c.distrito,
               COALESCE(l.canal_pago, 'sin_canal') AS canal_pago,
               COUNT(*) AS liquidaciones,
               SUM(l.importe) AS importe_total
        FROM lh.silver.liquidaciones l
        JOIN lh.silver.contribuyentes c ON c.contribuyente_id = l.contribuyente_id
        GROUP BY 1, 2, 3
    """)
    print("Filas en gold.recaudacion_mensual:",
          spark.sql("SELECT COUNT(*) FROM lh.gold.recaudacion_mensual").first()[0])

    paso("7. Viaje en el tiempo: la tabla silver en la instantánea inicial")
    antes = spark.sql(
        f"SELECT COUNT(*) FROM lh.silver.liquidaciones VERSION AS OF {instantanea_inicial}"
    ).first()[0]
    ahora = spark.sql("SELECT COUNT(*) FROM lh.silver.liquidaciones").first()[0]
    print(f"Filas en la instantánea {instantanea_inicial}: {antes}")
    print(f"Filas en la versión actual: {ahora}")

    print("\n[ok] Lakehouse construido. Consultas en ../05_consultas.sh")
    spark.stop()


if __name__ == "__main__":
    main()
