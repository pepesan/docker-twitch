"""Capa silver: tipos normalizados, distrito en mayúsculas y sin duplicados, en s3a://lakehouse/silver."""

from pyspark.sql import functions as F

from lago import fecha_argumento, leer_particion, ruta, sesion

fecha = fecha_argumento()
spark = sesion("silver_liquidaciones")

silver = (leer_particion(spark, "bronze", "liquidaciones", fecha)
          .dropDuplicates(["liquidacion_id"])
          .select(
              F.col("liquidacion_id").cast("long"),
              F.col("contribuyente_id").cast("long"),
              F.upper(F.trim("distrito")).alias("distrito"),
              F.trim("tributo").alias("tributo"),
              F.col("importe").cast("decimal(12,2)"),
              F.col("fecha"),
          ))

(silver.write.mode("overwrite").partitionBy("fecha")
       .parquet(ruta("silver", "liquidaciones")))

print(f"RESUMEN silver fecha={fecha} filas={silver.count()}")
spark.stop()
