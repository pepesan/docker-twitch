"""Pipeline del lakehouse municipal con Delta Lake: capas bronze, silver y gold.

Mismo caso que los ejemplos 60 (Iceberg) y 72 (Hudi). Demuestra sobre Delta Lake:
  1. Carga inicial desde ficheros CSV de origen (versión 0 de la tabla).
  2. Evolución de esquema (ALTER TABLE ... ADD COLUMNS, sin reescribir datos).
  3. Carga incremental con MERGE (ACID: actualiza existentes e inserta nuevos).
  4. Viaje en el tiempo (VERSION AS OF) sobre la versión inicial.

Las tablas se identifican por su ruta (delta.`s3a://lakehouse/warehouse/...`); no hay catálogo externo.
La configuración de Delta está en config/spark-defaults.conf.
"""

import os

from pyspark.sql import SparkSession

RAW = os.environ.get("RAW_DIR", "/raw")
WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "s3a://lakehouse/warehouse")


def ruta(capa, tabla):
    return f"{WAREHOUSE}/{capa}/{tabla}"


def delta(capa, tabla):
    """Referencia SQL a una tabla Delta por su ruta."""
    return f"delta.`{ruta(capa, tabla)}`"


def crear_sesion():
    return SparkSession.builder.appName("lakehouse-delta").getOrCreate()


def paso(titulo):
    print(f"\n=== {titulo}")


def main():
    spark = crear_sesion()
    spark.sparkContext.setLogLevel("WARN")
    lectura = spark.read.option("header", True)

    paso("1. Bronze: ficheros tal cual llegan (todo como texto)")
    for nombre in ("contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"):
        lectura.csv(f"{RAW}/{nombre}.csv").write.format("delta").mode("overwrite") \
            .save(ruta("bronze", nombre))
        spark.read.format("delta").load(ruta("bronze", nombre)) \
            .createOrReplaceTempView(f"bronze_{nombre}")

    paso("2. Silver: tipos correctos y carga inicial (versión 0)")
    spark.sql("""
        SELECT CAST(contribuyente_id AS INT) AS contribuyente_id, nombre, distrito
        FROM bronze_contribuyentes
    """).write.format("delta").mode("overwrite").save(ruta("silver", "contribuyentes"))
    spark.sql("""
        SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
               CAST(contribuyente_id AS INT) AS contribuyente_id,
               tributo,
               CAST(recibos AS INT) AS recibos,
               CAST(importe AS DECIMAL(10,2)) AS importe,
               CAST(fecha AS DATE) AS fecha
        FROM bronze_liquidaciones_dia1
    """).write.format("delta").mode("overwrite").save(ruta("silver", "liquidaciones"))
    print("Filas tras la carga inicial:",
          spark.sql(f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')}").first()[0])

    paso("3. Evolución de esquema: se añade la columna canal_pago (sin reescribir datos)")
    spark.sql(f"ALTER TABLE {delta('silver', 'liquidaciones')} ADD COLUMNS (canal_pago STRING)")

    paso("4. Carga incremental con MERGE (día 2)")
    spark.sql(f"""
        MERGE INTO {delta('silver', 'liquidaciones')} t
        USING (
          SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
                 CAST(contribuyente_id AS INT) AS contribuyente_id,
                 tributo,
                 CAST(recibos AS INT) AS recibos,
                 CAST(importe AS DECIMAL(10,2)) AS importe,
                 CAST(fecha AS DATE) AS fecha,
                 canal_pago
          FROM bronze_liquidaciones_dia2
        ) s
        ON t.liquidacion_id = s.liquidacion_id
        WHEN MATCHED THEN UPDATE SET *
        WHEN NOT MATCHED THEN INSERT *
    """)
    print("Filas tras el MERGE:",
          spark.sql(f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')}").first()[0])

    paso("5. Gold: recaudación mensual por distrito y canal de pago")
    spark.read.format("delta").load(ruta("silver", "liquidaciones")) \
        .createOrReplaceTempView("silver_liquidaciones")
    spark.read.format("delta").load(ruta("silver", "contribuyentes")) \
        .createOrReplaceTempView("silver_contribuyentes")
    spark.sql("""
        SELECT date_format(l.fecha, 'yyyy-MM') AS mes,
               c.distrito,
               COALESCE(l.canal_pago, 'sin_canal') AS canal_pago,
               COUNT(*) AS liquidaciones,
               SUM(l.importe) AS importe_total
        FROM silver_liquidaciones l
        JOIN silver_contribuyentes c ON c.contribuyente_id = l.contribuyente_id
        GROUP BY 1, 2, 3
    """).write.format("delta").mode("overwrite").save(ruta("gold", "recaudacion_mensual"))
    print("Filas en gold.recaudacion_mensual:",
          spark.sql(f"SELECT COUNT(*) FROM {delta('gold', 'recaudacion_mensual')}").first()[0])

    paso("6. Viaje en el tiempo: la tabla silver en la versión 0")
    antes = spark.sql(
        f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')} VERSION AS OF 0"
    ).first()[0]
    ahora = spark.sql(f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')}").first()[0]
    print(f"Filas en la versión 0: {antes}")
    print(f"Filas en la versión actual: {ahora}")

    print("\n[ok] Lakehouse construido. Consultas en ../05_consultas.sh")
    spark.stop()


if __name__ == "__main__":
    main()
