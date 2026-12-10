"""Pipeline del lakehouse municipal con Delta Lake, una tarea Spark por capa.

Uso: spark-submit lakehouse_delta.py {bronze|silver|gold}

  bronze  Ficheros CSV tal cual llegan (todo como texto), en delta sobre s3a://lakehouse/warehouse.
  silver  Tipos correctos (versión 0), evolución de esquema (ADD COLUMNS), MERGE del día 2 y viaje
          en el tiempo (VERSION AS OF 0). Lee bronze.
  gold    Recaudación mensual por distrito y canal, a partir de silver. Lee silver.

Las tablas se identifican por su ruta; no hay catálogo externo. La configuración de Delta y de Garage
está en config/spark-defaults.conf.
"""

import os
import sys

from pyspark.sql import SparkSession

RAW = os.environ.get("RAW_DIR", "/raw")
WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "s3a://lakehouse/warehouse")
CAPAS = ("bronze", "silver", "gold")


def ruta(capa, tabla):
    return f"{WAREHOUSE}/{capa}/{tabla}"


def delta(capa, tabla):
    """Referencia SQL a una tabla Delta por su ruta."""
    return f"delta.`{ruta(capa, tabla)}`"


def leer_delta(spark, capa, tabla):
    """Lee una tabla Delta por su ruta. Si la capa anterior no existe, termina con un mensaje claro."""
    try:
        return spark.read.format("delta").load(ruta(capa, tabla))
    except Exception:
        sys.exit(f"La tabla {capa}.{tabla} no existe. Ejecute antes la capa anterior.")


def crear_sesion():
    return SparkSession.builder.appName("lakehouse-delta").getOrCreate()


def paso(titulo):
    print(f"\n=== {titulo}")


def capa_bronze(spark):
    paso("1. Bronze: ficheros tal cual llegan (todo como texto)")
    lectura = spark.read.option("header", True)
    for nombre in ("contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"):
        lectura.csv(f"{RAW}/{nombre}.csv").write.format("delta").mode("overwrite") \
            .save(ruta("bronze", nombre))
        print(f"bronze.{nombre}: {leer_delta(spark, 'bronze', nombre).count()} filas")


def borrar_ruta(spark, ruta_s3):
    """Borra una tabla por su ruta. Así la carga inicial de silver vuelve a ser la versión 0 aunque se repita."""
    jvm = spark.sparkContext._jvm
    path = jvm.org.apache.hadoop.fs.Path(ruta_s3)
    fs = path.getFileSystem(spark.sparkContext._jsc.hadoopConfiguration())
    if fs.exists(path):
        fs.delete(path, True)


def capa_silver(spark):
    paso("2. Silver: tipos correctos y carga inicial (versión 0)")
    borrar_ruta(spark, ruta("silver", "contribuyentes"))
    borrar_ruta(spark, ruta("silver", "liquidaciones"))
    for nombre in ("contribuyentes", "liquidaciones_dia1"):
        leer_delta(spark, "bronze", nombre).createOrReplaceTempView(f"bronze_{nombre}")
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
    leer_delta(spark, "bronze", "liquidaciones_dia2").createOrReplaceTempView("bronze_liquidaciones_dia2")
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

    paso("5. Viaje en el tiempo: la tabla silver en la versión 0")
    antes = spark.sql(
        f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')} VERSION AS OF 0"
    ).first()[0]
    ahora = spark.sql(f"SELECT COUNT(*) FROM {delta('silver', 'liquidaciones')}").first()[0]
    print(f"Filas en la versión 0: {antes}")
    print(f"Filas en la versión actual: {ahora}")


def capa_gold(spark):
    paso("1. Gold: recaudación mensual por distrito y canal de pago")
    leer_delta(spark, "silver", "liquidaciones").createOrReplaceTempView("silver_liquidaciones")
    leer_delta(spark, "silver", "contribuyentes").createOrReplaceTempView("silver_contribuyentes")
    spark.sql("""
        SELECT date_format(l.fecha, 'yyyy-MM') AS mes,
               c.distrito,
               COALESCE(l.canal_pago, 'no_informado') AS canal_pago,
               COUNT(*) AS liquidaciones,
               SUM(l.importe) AS importe_total
        FROM silver_liquidaciones l
        JOIN silver_contribuyentes c ON c.contribuyente_id = l.contribuyente_id
        GROUP BY 1, 2, 3
    """).write.format("delta").mode("overwrite").save(ruta("gold", "recaudacion_mensual"))
    print("Filas en gold.recaudacion_mensual:",
          spark.sql(f"SELECT COUNT(*) FROM {delta('gold', 'recaudacion_mensual')}").first()[0])


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CAPAS:
        sys.exit("Uso: lakehouse_delta.py {bronze|silver|gold}")
    capa = sys.argv[1]

    spark = crear_sesion()
    spark.sparkContext.setLogLevel("ERROR")
    {"bronze": capa_bronze, "silver": capa_silver, "gold": capa_gold}[capa](spark)
    print(f"\n[ok] Capa {capa} construida.")
    spark.stop()


if __name__ == "__main__":
    main()
