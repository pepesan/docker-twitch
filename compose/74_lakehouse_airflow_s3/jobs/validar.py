"""Validación previa a silver: recuento frente al origen, claves únicas, importes no negativos y nulos."""

from pyspark.sql import functions as F

from lago import fecha_argumento, leer_origen, leer_particion, sesion

fecha = fecha_argumento()
spark = sesion("validar_bronze")

bronze = leer_particion(spark, "bronze", "liquidaciones", fecha).cache()
origen_filas = leer_origen(spark, fecha).count()
bronze_filas = bronze.count()

errores = []
if bronze_filas != origen_filas:
    errores.append(f"recuento distinto: origen={origen_filas} bronze={bronze_filas}")
if bronze.where(F.col("liquidacion_id").isNull()).count() > 0:
    errores.append("hay liquidacion_id nulos")
if bronze.groupBy("liquidacion_id").count().where("count > 1").count() > 0:
    errores.append("hay liquidacion_id duplicados")
if bronze.where(F.col("importe") < 0).count() > 0:
    errores.append("hay importes negativos")

if errores:
    raise SystemExit("VALIDACION FALLIDA: " + "; ".join(errores))
print(f"RESUMEN validar fecha={fecha} filas={bronze_filas} OK")
spark.stop()
