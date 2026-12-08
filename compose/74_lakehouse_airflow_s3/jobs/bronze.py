"""Capa bronze: copia tal cual la partición de la fecha desde el origen PostgreSQL a s3a://lakehouse/bronze."""

from pyspark.sql import functions as F

from lago import fecha_argumento, leer_origen, ruta, sesion

fecha = fecha_argumento()
spark = sesion("bronze_liquidaciones")

origen = leer_origen(spark, fecha)
if origen.isEmpty():
    raise SystemExit(f"El origen no tiene liquidaciones para {fecha}")

(origen.withColumn("ingestado_en", F.current_timestamp())
       .write.mode("overwrite").partitionBy("fecha")
       .parquet(ruta("bronze", "liquidaciones")))

print(f"RESUMEN bronze fecha={fecha} filas={origen.count()}")
spark.stop()
