"""Comprobación: cuenta filas del origen y de cada capa para una fecha, y el importe de gold frente a silver."""

from pyspark.sql import functions as F

from lago import fecha_argumento, leer_origen, leer_particion, sesion

fecha = fecha_argumento()
spark = sesion("consultar_lago")

origen = leer_origen(spark, fecha).count()
bronze = leer_particion(spark, "bronze", "liquidaciones", fecha).count()
silver_df = leer_particion(spark, "silver", "liquidaciones", fecha)
silver = silver_df.count()
importe_silver = silver_df.agg(F.sum("importe")).first()[0]
importe_gold = (leer_particion(spark, "gold", "recaudacion_diaria", fecha)
                .agg(F.sum("importe_total")).first()[0])

print(f"RESUMEN consultar fecha={fecha} origen={origen} bronze={bronze} silver={silver} "
      f"importe_silver={importe_silver} importe_gold={importe_gold}")
spark.stop()
