"""Consultas sobre el lakehouse Hudi (tablas identificadas por su ruta). Ejecutar con ../05_consultas.sh

Hudi no tiene catálogo en este ejemplo: cada consulta lee la tabla por su basePath (en Garage, S3A)
y registra una vista temporal, igual que se haría con una tabla externa.
"""

import os

from pyspark.sql import SparkSession

WAREHOUSE = os.environ.get("WAREHOUSE_DIR", "s3a://lakehouse/warehouse")


def ruta(capa, tabla):
    return f"{WAREHOUSE}/{capa}/{tabla}"


def listar_timeline(spark, path):
    """Nombres de los ficheros de .hoodie/timeline, con la API de Hadoop (funciona en S3A y en local)."""
    jvm = spark.sparkContext._jvm
    directorio = jvm.org.apache.hadoop.fs.Path(f"{path}/.hoodie/timeline")
    fs = directorio.getFileSystem(spark.sparkContext._jsc.hadoopConfiguration())
    return [st.getPath().getName() for st in fs.listStatus(directorio)]


def main():
    spark = SparkSession.builder.appName("consultas-hudi").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")

    gold = spark.read.format("hudi").load(ruta("gold", "recaudacion_mensual"))
    gold.createOrReplaceTempView("gold")
    silver = spark.read.format("hudi").load(ruta("silver", "liquidaciones"))

    print("\n=== Recaudación mensual por distrito y canal de pago (capa gold, 20 primeras filas)")
    spark.sql("""
        SELECT mes, distrito, canal_pago, liquidaciones, importe_total
        FROM gold ORDER BY mes, distrito, canal_pago
    """).show(20, truncate=False)
    print(f"Filas en gold.recaudacion_mensual: {gold.count()}")

    print("\n=== Commits de silver.liquidaciones (timeline de Hudi)")
    for nombre in sorted(listar_timeline(spark, ruta("silver", "liquidaciones"))):
        if nombre.split(".")[-1] in ("commit", "replacecommit", "deltacommit") and "_" in nombre:
            print(nombre)

    print("\n=== Esquema actual de silver.liquidaciones (canal_pago tras la evolución)")
    silver.printSchema()
    spark.stop()


if __name__ == "__main__":
    main()
