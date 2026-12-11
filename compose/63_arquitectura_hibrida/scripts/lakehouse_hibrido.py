"""Pipeline del lakehouse híbrido: bronze, silver y gold en Iceberg sobre Garage.

Fuentes:
  - por lotes: contribuyentes y pagos de ventanilla (CSV en $LANDING_DIR/batch).
  - streaming (micro-lotes): eventos de pagos web leídos del fichero que
    vuelca 08_consumir_kafka.sh desde el topic de Kafka.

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

    paso("2. Bronze por lotes: contribuyentes del padrón y pagos de ventanilla")
    lote = spark.read.option("header", True)
    lote.csv(f"{LANDING}/batch/contribuyentes.csv").writeTo("lh.bronze.contribuyentes") \
        .using("iceberg").createOrReplace()
    lote.csv(f"{LANDING}/batch/pagos_ventanilla.csv").writeTo("lh.bronze.pagos_ventanilla") \
        .using("iceberg").createOrReplace()

    paso("3. Bronze streaming: eventos web, carga incremental con MERGE por event_id")
    # Kafka puede traer el mismo evento varias veces: se deduplica la fuente antes del MERGE
    eventos = spark.read.json(f"{LANDING}/eventos/pagos_web.jsonl").dropDuplicates(["event_id"])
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
        CREATE OR REPLACE TABLE lh.silver.contribuyentes USING iceberg AS
        SELECT CAST(contribuyente_id AS INT) AS contribuyente_id, nombre, distrito
        FROM lh.bronze.contribuyentes
    """)
    spark.sql("""
        CREATE OR REPLACE TABLE lh.silver.pagos USING iceberg AS
        SELECT CAST(p.pago_id AS STRING) AS pago_id,
               CAST(p.contribuyente_id AS INT) AS contribuyente_id,
               CAST(p.fecha AS DATE) AS fecha,
               CAST(p.importe AS DECIMAL(10,2)) AS importe,
               'ventanilla' AS canal
        FROM lh.bronze.pagos_ventanilla p
        UNION ALL
        SELECT e.event_id AS pago_id,
               CAST(e.contribuyente_id AS INT) AS contribuyente_id,
               CAST(e.fecha AS DATE) AS fecha,
               CAST(e.importe AS DECIMAL(10,2)) AS importe,
               'web' AS canal
        FROM lh.bronze.eventos_web e
    """)
    print("Pagos en silver:", spark.table("lh.silver.pagos").count())

    paso("5. Gold: recaudación diaria por distrito y canal")
    spark.sql("""
        CREATE OR REPLACE TABLE lh.gold.recaudacion_diaria USING iceberg AS
        SELECT p.fecha, c.distrito, p.canal,
               COUNT(*) AS pagos,
               SUM(p.importe) AS importe_total
        FROM lh.silver.pagos p
        JOIN lh.silver.contribuyentes c ON c.contribuyente_id = p.contribuyente_id
        GROUP BY p.fecha, c.distrito, p.canal
    """)
    gold = spark.table("lh.gold.recaudacion_diaria")
    print("Filas en gold:", gold.count())

    paso("6. Exportación de gold a CSV para el data warehouse")
    EXPORT.mkdir(parents=True, exist_ok=True)
    filas = gold.orderBy("fecha", "distrito", "canal").collect()
    with open(EXPORT / "recaudacion_diaria.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["fecha", "distrito", "canal", "pagos", "importe_total"])
        for r in filas:
            w.writerow([r["fecha"], r["distrito"], r["canal"], r["pagos"], r["importe_total"]])
    print(f"Exportadas {len(filas)} filas a {EXPORT / 'recaudacion_diaria.csv'}")

    paso("7. Instantánea vigente de la tabla de eventos")
    spark.sql("SELECT COUNT(*) AS instantaneas FROM lh.bronze.eventos_web.snapshots").show()

    spark.stop()


if __name__ == "__main__":
    main()
