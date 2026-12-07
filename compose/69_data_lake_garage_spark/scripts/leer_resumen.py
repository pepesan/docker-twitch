# Comprueba el resultado: lee el Parquet que escribió el job desde el bucket.
from pyspark.sql import SparkSession

spark = SparkSession.builder.appName("leer-resumen").getOrCreate()
spark.sparkContext.setLogLevel("WARN")
spark.read.parquet("s3a://data-lake/resumen/ventas_por_categoria/").orderBy("categoria").show(truncate=False)
spark.stop()
