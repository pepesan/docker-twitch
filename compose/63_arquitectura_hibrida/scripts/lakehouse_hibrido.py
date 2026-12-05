"""Pipeline del lakehouse híbrido: bronze, silver y gold en Iceberg sobre Garage.

Fuentes:
  - por lotes: clientes y pedidos de tienda (CSV en $LANDING_DIR/batch).
  - streaming (micro-lotes): eventos de pedidos web leídos del fichero que
    vuelca 06_consumir_kafka.sh desde el topic de Kafka.

El catálogo es Nessie (API REST de Iceberg). Las tablas se escriben en el bucket
del lago de Garage (S3). La capa gold se exporta a CSV para cargar el DW.
"""
import csv
import os
from pathlib import Path

from pyspark.sql import SparkSession

LANDING = Path(os.environ.get("LANDING_DIR", "/landing"))
EXPORT = LANDING / "export"


def sesion():
    return (
        SparkSession.builder.appName("lakehouse-hibrido")
        .config("spark.sql.extensions",
                "org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions")
        .config("spark.sql.catalog.lh", "org.apache.iceberg.spark.SparkCatalog")
        .config("spark.sql.catalog.lh.type", "rest")
        .config("spark.sql.catalog.lh.uri", os.environ["NESSIE_URI"])
        .config("spark.sql.catalog.lh.warehouse", "lab")
        .config("spark.sql.catalog.lh.io-impl", "org.apache.iceberg.aws.s3.S3FileIO")
        .config("spark.sql.catalog.lh.s3.endpoint", os.environ["GARAGE_ENDPOINT"])
        .config("spark.sql.catalog.lh.s3.path-style-access", "true")
        .config("spark.sql.catalog.lh.s3.access-key-id", os.environ["GARAGE_KEY_ID"])
        .config("spark.sql.catalog.lh.s3.secret-access-key", os.environ["GARAGE_KEY_SECRET"])
        .config("spark.sql.catalog.lh.client.region", "garage")
        .getOrCreate()
    )


def paso(titulo):
    print(f"\n=== {titulo}")


def existe(spark, tabla):
    return spark.catalog.tableExists(tabla)


def main():
    spark = sesion()
    spark.sparkContext.setLogLevel("WARN")

    paso("1. Namespaces bronze, silver y gold")
    for ns in ("bronze", "silver", "gold"):
        spark.sql(f"CREATE NAMESPACE IF NOT EXISTS lh.{ns}")

    paso("2. Bronze por lotes: clientes del CRM y pedidos de tienda")
    lote = spark.read.option("header", True)
    lote.csv(f"{LANDING}/batch/clientes.csv").writeTo("lh.bronze.clientes") \
        .using("iceberg").createOrReplace()
    lote.csv(f"{LANDING}/batch/pedidos_tienda.csv").writeTo("lh.bronze.pedidos_tienda") \
        .using("iceberg").createOrReplace()

    paso("3. Bronze streaming: eventos web, carga incremental con MERGE por event_id")
    # Kafka puede traer el mismo evento varias veces: se deduplica la fuente antes del MERGE
    eventos = spark.read.json(f"{LANDING}/eventos/pedidos_web.jsonl").dropDuplicates(["event_id"])
    eventos.createOrReplaceTempView("eventos_nuevos")
    ya_existia = existe(spark, "lh.bronze.eventos_web")
    print("Tabla bronze.eventos_web existente antes de cargar:", ya_existia)
    if not ya_existia:
        eventos.writeTo("lh.bronze.eventos_web").using("iceberg").create()
    spark.sql("""
        MERGE INTO lh.bronze.eventos_web t
        USING eventos_nuevos s
        ON t.event_id = s.event_id
        WHEN NOT MATCHED THEN INSERT *
    """)
    print("Eventos en bronze:", spark.table("lh.bronze.eventos_web").count())

    paso("4. Silver: tipos correctos y canal")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.clientes USING iceberg AS
        SELECT CAST(cliente_id AS INT) AS cliente_id, nombre, region
        FROM lh.bronze.clientes
    """)
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.pedidos USING iceberg AS
        SELECT CAST(p.pedido_id AS STRING) AS pedido_id,
               CAST(p.cliente_id AS INT) AS cliente_id,
               CAST(p.fecha AS DATE) AS fecha,
               CAST(p.importe AS DECIMAL(10,2)) AS importe,
               'tienda' AS canal
        FROM lh.bronze.pedidos_tienda p
        UNION ALL
        SELECT e.event_id AS pedido_id,
               CAST(e.cliente_id AS INT) AS cliente_id,
               CAST(e.fecha AS DATE) AS fecha,
               CAST(e.importe AS DECIMAL(10,2)) AS importe,
               'web' AS canal
        FROM lh.bronze.eventos_web e
    """)
    print("Pedidos en silver:", spark.table("lh.silver.pedidos").count())

    paso("5. Gold: ventas diarias por región y canal")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.gold.ventas_diarias USING iceberg AS
        SELECT p.fecha, c.region, p.canal,
               COUNT(*) AS pedidos,
               SUM(p.importe) AS importe_total
        FROM lh.silver.pedidos p
        JOIN lh.silver.clientes c ON c.cliente_id = p.cliente_id
        GROUP BY p.fecha, c.region, p.canal
    """)
    gold = spark.table("lh.gold.ventas_diarias")
    print("Filas en gold:", gold.count())

    paso("6. Exportación de gold a CSV para el data warehouse")
    EXPORT.mkdir(parents=True, exist_ok=True)
    filas = gold.orderBy("fecha", "region", "canal").collect()
    with open(EXPORT / "ventas_diarias.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["fecha", "region", "canal", "pedidos", "importe_total"])
        for r in filas:
            w.writerow([r["fecha"], r["region"], r["canal"], r["pedidos"], r["importe_total"]])
    print(f"Exportadas {len(filas)} filas a {EXPORT / 'ventas_diarias.csv'}")

    paso("7. Instantánea vigente de la tabla de eventos")
    spark.sql("SELECT COUNT(*) AS instantaneas FROM lh.bronze.eventos_web.snapshots").show()

    spark.stop()


if __name__ == "__main__":
    main()
