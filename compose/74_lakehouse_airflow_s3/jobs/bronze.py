"""Capa bronze: copia tal cual la partición de la fecha desde el origen PostgreSQL a la tabla lh.bronze.liquidaciones (Iceberg en Garage)."""

from pyspark.sql import functions as F

from lago import escribir_particion, fecha_argumento, leer_origen, sesion

fecha = fecha_argumento()
spark = sesion("bronze_liquidaciones")

origen = leer_origen(spark, fecha)
if origen.isEmpty():
    raise SystemExit(f"El origen no tiene liquidaciones para {fecha}")

escribir_particion(origen.withColumn("ingestado_en", F.current_timestamp()), "bronze", "liquidaciones")

print(f"RESUMEN bronze fecha={fecha} filas={origen.count()}")
spark.stop()
