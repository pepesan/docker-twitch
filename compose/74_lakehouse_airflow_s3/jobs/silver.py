"""Capa silver: tipos normalizados, distrito en mayúsculas y sin duplicados, en la tabla lh.silver.liquidaciones (Iceberg en Garage)."""

from pyspark.sql import functions as F

from lago import escribir_particion, fecha_argumento, leer_particion, sesion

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

escribir_particion(silver, "silver", "liquidaciones")

print(f"RESUMEN silver fecha={fecha} filas={silver.count()}")
spark.stop()
