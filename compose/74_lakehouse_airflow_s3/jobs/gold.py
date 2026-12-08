"""Capa gold: recaudación diaria por distrito y tributo, en s3a://lakehouse/gold."""

from pyspark.sql import functions as F

from lago import fecha_argumento, leer_particion, ruta, sesion

fecha = fecha_argumento()
spark = sesion("gold_recaudacion")

gold = (leer_particion(spark, "silver", "liquidaciones", fecha)
        .groupBy("fecha", "distrito", "tributo")
        .agg(F.count("*").alias("liquidaciones"),
             F.sum("importe").alias("importe_total")))

(gold.write.mode("overwrite").partitionBy("fecha")
     .parquet(ruta("gold", "recaudacion_diaria")))

print(f"RESUMEN gold fecha={fecha} filas={gold.count()}")
spark.stop()
