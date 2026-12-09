"""Capa gold: recaudación diaria por distrito y tributo, en la tabla lh.gold.recaudacion_diaria (Iceberg en Garage)."""

from pyspark.sql import functions as F

from lago import escribir_particion, fecha_argumento, leer_particion, sesion

fecha = fecha_argumento()
spark = sesion("gold_recaudacion")

gold = (leer_particion(spark, "silver", "liquidaciones", fecha)
        .groupBy("fecha", "distrito", "tributo")
        .agg(F.count("*").alias("liquidaciones"),
             F.sum("importe").alias("importe_total")))

escribir_particion(gold, "gold", "recaudacion_diaria")

print(f"RESUMEN gold fecha={fecha} filas={gold.count()}")
spark.stop()
