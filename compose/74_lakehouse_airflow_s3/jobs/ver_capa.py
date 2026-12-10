"""Muestra una capa del lago para una fecha: recuento de filas, esquema y primeras filas.
Uso: spark-submit ver_capa.py bronze|silver|gold AAAA-MM-DD (las tablas son Iceberg en Garage, no se ven en Garage UI)."""

import sys

from lago import leer_particion, sesion, tabla

TABLAS = {"bronze": "liquidaciones", "silver": "liquidaciones", "gold": "recaudacion_diaria"}

if len(sys.argv) != 3 or sys.argv[1] not in TABLAS:
    sys.exit("Uso: ver_capa.py bronze|silver|gold AAAA-MM-DD")
capa, fecha = sys.argv[1], sys.argv[2]
nombre = TABLAS[capa]

spark = sesion(f"ver_{capa}")
df = leer_particion(spark, capa, nombre, fecha)
print(f"VER {tabla(capa, nombre)} fecha={fecha} filas={df.count()}")
df.printSchema()
df.show(10, truncate=False)
