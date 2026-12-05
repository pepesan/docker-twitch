"""Pipeline del lakehouse: capas bronze, silver y gold en tablas Apache Iceberg.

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
    lectura.csv(f"{RAW}/clientes.csv").writeTo("lh.bronze.clientes") \
        .using("iceberg").createOrReplace()
    lectura.csv(f"{RAW}/pedidos_dia1.csv").writeTo("lh.bronze.pedidos_dia1") \
        .using("iceberg").createOrReplace()

    paso("3. Silver: tipos correctos y carga inicial")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.clientes USING iceberg AS
        SELECT CAST(cliente_id AS INT) AS cliente_id, nombre, region
        FROM lh.bronze.clientes
    """)
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.pedidos USING iceberg
        TBLPROPERTIES ('format-version' = '2') AS
        SELECT CAST(pedido_id AS INT) AS pedido_id,
               CAST(cliente_id AS INT) AS cliente_id,
               producto,
               CAST(cantidad AS INT) AS cantidad,
               CAST(importe AS DECIMAL(10,2)) AS importe,
               CAST(fecha AS DATE) AS fecha
        FROM lh.bronze.pedidos_dia1
    """)
    instantanea_inicial = spark.sql("""
        SELECT snapshot_id FROM lh.silver.pedidos.snapshots
        ORDER BY committed_at DESC LIMIT 1
    """).first()[0]
    print(f"Instantánea tras la carga inicial: {instantanea_inicial}")
    print("Filas tras la carga inicial:",
          spark.sql("SELECT COUNT(*) FROM lh.silver.pedidos").first()[0])

    paso("4. Evolución de esquema: se añade la columna canal (sin reescribir datos)")
    spark.sql("ALTER TABLE lh.silver.pedidos ADD COLUMN canal STRING")

    paso("5. Carga incremental con MERGE (día 2)")
    lectura.csv(f"{RAW}/pedidos_dia2.csv").writeTo("lh.bronze.pedidos_dia2") \
        .using("iceberg").createOrReplace()
    spark.sql("""
        MERGE INTO lh.silver.pedidos t
        USING (
          SELECT CAST(pedido_id AS INT) AS pedido_id,
                 CAST(cliente_id AS INT) AS cliente_id,
                 producto,
                 CAST(cantidad AS INT) AS cantidad,
                 CAST(importe AS DECIMAL(10,2)) AS importe,
                 CAST(fecha AS DATE) AS fecha,
                 canal
          FROM lh.bronze.pedidos_dia2
        ) s
        ON t.pedido_id = s.pedido_id
        WHEN MATCHED THEN UPDATE SET *
        WHEN NOT MATCHED THEN INSERT *
    """)
    print("Filas tras el MERGE:",
          spark.sql("SELECT COUNT(*) FROM lh.silver.pedidos").first()[0])

    paso("6. Gold: ventas mensuales por región y canal")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.gold.ventas_mensuales USING iceberg AS
        SELECT date_format(p.fecha, 'yyyy-MM') AS mes,
               c.region,
               COALESCE(p.canal, 'sin_canal') AS canal,
               COUNT(*) AS pedidos,
               SUM(p.importe) AS importe_total
        FROM lh.silver.pedidos p
        JOIN lh.silver.clientes c ON c.cliente_id = p.cliente_id
        GROUP BY 1, 2, 3
    """)
    print("Filas en gold.ventas_mensuales:",
          spark.sql("SELECT COUNT(*) FROM lh.gold.ventas_mensuales").first()[0])

    paso("7. Viaje en el tiempo: la tabla silver en la instantánea inicial")
    antes = spark.sql(
        f"SELECT COUNT(*) FROM lh.silver.pedidos VERSION AS OF {instantanea_inicial}"
    ).first()[0]
    ahora = spark.sql("SELECT COUNT(*) FROM lh.silver.pedidos").first()[0]
    print(f"Filas en la instantánea {instantanea_inicial}: {antes}")
    print(f"Filas en la versión actual: {ahora}")

    print("\n[ok] Lakehouse construido. Consultas en ../05_consultas.sh")
    spark.stop()


if __name__ == "__main__":
    main()
