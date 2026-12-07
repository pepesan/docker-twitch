# Job Spark: lee los CSV de ventas del bucket data-lake por S3A, agrega por categoría
# y escribe el resultado en Parquet dentro del mismo bucket.
from pyspark.sql import SparkSession, functions as F

ENTRADA = "s3a://data-lake/ventas/"
SALIDA = "s3a://data-lake/resumen/ventas_por_categoria/"

spark = SparkSession.builder.appName("ventas-por-categoria").getOrCreate()
spark.sparkContext.setLogLevel("WARN")

ventas = spark.read.option("header", True).option("inferSchema", True).csv(ENTRADA)
print(f"Filas leídas de {ENTRADA}: {ventas.count()}")

resumen = (
    ventas.groupBy("categoria")
    .agg(
        F.count("*").alias("ventas"),
        F.sum("cantidad").alias("unidades"),
        F.round(F.sum("importe"), 2).alias("importe_total"),
    )
    .orderBy("categoria")
)
resumen.write.mode("overwrite").parquet(SALIDA)

print(f"Resumen escrito en {SALIDA}")
resumen.show(truncate=False)
spark.stop()
