"""Pipeline del lakehouse municipal con Apache Hudi, una tarea Spark por capa.

Uso: spark-submit lakehouse_hudi.py {bronze|silver|gold}

  bronze  Ficheros CSV tal cual llegan (todo como texto, en Parquet) en s3a://lakehouse/warehouse.
  silver  Tipos correctos (commit inicial), evolución de esquema con canal_pago y upsert del día 2,
          y viaje en el tiempo (as.of.instant) sobre el commit inicial. Lee bronze.
  gold    Recaudación mensual por distrito y canal, a partir de silver. Lee silver.

Las tablas se identifican por su ruta (basePath). Hudi no usa catálogo en este ejemplo.
"""

import os
import sys

from pyspark.sql import SparkSession
from pyspark.sql import functions as F

RAW = os.environ.get("RAW_DIR", "/raw")
WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "s3a://lakehouse/warehouse")
CAPAS = ("bronze", "silver", "gold")


def ruta(capa, tabla):
    return f"{WAREHOUSE}/{capa}/{tabla}"


def opciones(tabla, clave, precombinacion, operacion="upsert"):
    return {
        "hoodie.table.name": tabla,
        "hoodie.datasource.write.recordkey.field": clave,
        "hoodie.datasource.write.precombine.field": precombinacion,
        "hoodie.datasource.write.keygenerator.class": "org.apache.hudi.keygen.NonpartitionedKeyGenerator",
        "hoodie.datasource.write.operation": operacion,
        "hoodie.datasource.write.reconcile.schema": "true",
    }


def listar_timeline(spark, path):
    """Nombres de los ficheros de .hoodie/timeline, con la API de Hadoop (funciona en S3A y en local)."""
    jvm = spark.sparkContext._jvm
    directorio = jvm.org.apache.hadoop.fs.Path(f"{path}/.hoodie/timeline")
    fs = directorio.getFileSystem(spark.sparkContext._jsc.hadoopConfiguration())
    return [st.getPath().getName() for st in fs.listStatus(directorio)]


def instantes(spark, path):
    """Instantes completados del timeline de Hudi (commit, replacecommit y deltacommit).

    Con timeline layout 2, los commits completados están en .hoodie/timeline/ con el nombre
    <instante_inicio>_<instante_fin>.<tipo>. Se usa el instante de inicio como identificador.
    """
    tipos = ("commit", "replacecommit", "deltacommit")
    encontrados = set()
    for nombre in listar_timeline(spark, path):
        partes = nombre.split(".")
        if len(partes) == 2 and partes[1] in tipos:
            encontrados.add(partes[0].split("_")[0])
    return sorted(encontrados)


def ultimo_commit(spark, path):
    return instantes(spark, path)[-1]


def primer_commit(spark, path):
    return instantes(spark, path)[0]


def leer_hudi(spark, capa, tabla):
    """Lee una tabla Hudi. Si la capa anterior no existe, termina con un mensaje claro."""
    try:
        return spark.read.format("hudi").load(ruta(capa, tabla))
    except Exception:
        sys.exit(f"La tabla {capa}.{tabla} no existe. Ejecute antes la capa anterior.")


def crear_sesion():
    return SparkSession.builder.appName("lakehouse-hudi").getOrCreate()


def paso(titulo):
    print(f"\n=== {titulo}")


def capa_bronze(spark):
    paso("1. Bronze: ficheros tal cual llegan (todo como texto, en Parquet)")
    lectura = spark.read.option("header", True)
    for nombre in ("contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"):
        lectura.csv(f"{RAW}/{nombre}.csv").write.mode("overwrite") \
            .parquet(ruta("bronze", nombre))
        print(f"bronze.{nombre}: {spark.read.parquet(ruta('bronze', nombre)).count()} filas")


def capa_silver(spark):
    paso("2. Silver: tipos correctos y carga inicial (commit inicial)")
    for nombre in ("contribuyentes", "liquidaciones_dia1", "liquidaciones_dia2"):
        spark.read.parquet(ruta("bronze", nombre)).createOrReplaceTempView(f"bronze_{nombre}")
    contribuyentes = spark.sql("""
        SELECT CAST(contribuyente_id AS INT) AS contribuyente_id, nombre, distrito
        FROM bronze_contribuyentes
    """)
    contribuyentes.write.format("hudi") \
        .options(**opciones("contribuyentes", "contribuyente_id", "contribuyente_id")) \
        .mode("overwrite").save(ruta("silver", "contribuyentes"))

    liquidaciones = spark.sql("""
        SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
               CAST(contribuyente_id AS INT) AS contribuyente_id,
               tributo,
               CAST(recibos AS INT) AS recibos,
               CAST(importe AS DECIMAL(10,2)) AS importe,
               CAST(fecha AS DATE) AS fecha
        FROM bronze_liquidaciones_dia1
    """)
    liquidaciones.write.format("hudi") \
        .options(**opciones("liquidaciones", "liquidacion_id", "fecha")) \
        .mode("overwrite").save(ruta("silver", "liquidaciones"))
    commit_inicial = primer_commit(spark, ruta("silver", "liquidaciones"))
    print(f"Commit inicial de silver.liquidaciones: {commit_inicial}")
    print("Filas tras la carga inicial:",
          spark.read.format("hudi").load(ruta("silver", "liquidaciones")).count())

    paso("3. Carga incremental con upsert (día 2): evolución de esquema con canal_pago")
    dia2 = spark.sql("""
        SELECT CAST(liquidacion_id AS INT) AS liquidacion_id,
               CAST(contribuyente_id AS INT) AS contribuyente_id,
               tributo,
               CAST(recibos AS INT) AS recibos,
               CAST(importe AS DECIMAL(10,2)) AS importe,
               CAST(fecha AS DATE) AS fecha,
               canal_pago
        FROM bronze_liquidaciones_dia2
    """)
    dia2.write.format("hudi") \
        .options(**opciones("liquidaciones", "liquidacion_id", "fecha")) \
        .mode("append").save(ruta("silver", "liquidaciones"))
    actual = spark.read.format("hudi").load(ruta("silver", "liquidaciones"))
    print("Columnas tras la evolución:", actual.columns)
    print("Filas tras el upsert:", actual.count())

    paso("4. Viaje en el tiempo: la tabla silver en el commit inicial")
    antes = spark.read.format("hudi").option("as.of.instant", commit_inicial) \
        .load(ruta("silver", "liquidaciones")).count()
    ahora = actual.count()
    print(f"Filas en el commit {commit_inicial}: {antes}")
    print(f"Filas en la versión actual: {ahora}")
    print(f"Commit más reciente: {ultimo_commit(spark, ruta('silver', 'liquidaciones'))}")


def capa_gold(spark):
    paso("1. Gold: recaudación mensual por distrito y canal de pago")
    silver_liq = leer_hudi(spark, "silver", "liquidaciones")
    silver_con = leer_hudi(spark, "silver", "contribuyentes")
    silver_liq.createOrReplaceTempView("silver_liquidaciones")
    silver_con.createOrReplaceTempView("silver_contribuyentes")
    gold = spark.sql("""
        SELECT date_format(l.fecha, 'yyyy-MM') AS mes,
               c.distrito,
               COALESCE(l.canal_pago, 'no_informado') AS canal_pago,
               COUNT(*) AS liquidaciones,
               SUM(l.importe) AS importe_total
        FROM silver_liquidaciones l
        JOIN silver_contribuyentes c ON c.contribuyente_id = l.contribuyente_id
        GROUP BY 1, 2, 3
    """).withColumn("clave", F.concat_ws("|", "mes", "distrito", "canal_pago"))
    gold.write.format("hudi") \
        .options(**opciones("recaudacion_mensual", "clave", "liquidaciones")) \
        .mode("overwrite").save(ruta("gold", "recaudacion_mensual"))
    print("Filas en gold.recaudacion_mensual:",
          spark.read.format("hudi").load(ruta("gold", "recaudacion_mensual")).count())


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CAPAS:
        sys.exit("Uso: lakehouse_hudi.py {bronze|silver|gold}")
    capa = sys.argv[1]

    spark = crear_sesion()
    spark.sparkContext.setLogLevel("ERROR")
    {"bronze": capa_bronze, "silver": capa_silver, "gold": capa_gold}[capa](spark)
    print(f"\n[ok] Capa {capa} construida.")
    spark.stop()


if __name__ == "__main__":
    main()
