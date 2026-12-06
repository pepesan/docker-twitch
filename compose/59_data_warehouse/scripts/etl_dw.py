"""ETL del ejemplo 59: extrae del OLTP (MySQL) del ayuntamiento, transforma y carga el DW (PostgreSQL).

Modelo de carga: "truncar y recargar" dentro de una única transacción.
Ejecutarlo varias veces deja siempre el mismo resultado (es idempotente).
"""

import os
import sys
import time
from datetime import date

import psycopg
import pymysql

MESES = [
    "enero", "febrero", "marzo", "abril", "mayo", "junio",
    "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
]


def env(nombre, defecto=None):
    valor = os.environ.get(nombre, defecto)
    if valor is None:
        sys.exit(f"Falta la variable de entorno {nombre}")
    return valor


def conectar_mysql():
    return pymysql.connect(
        host=env("MYSQL_HOST"),
        port=int(env("MYSQL_PORT", "3306")),
        user=env("MYSQL_USER"),
        password=env("MYSQL_PASSWORD"),
        database=env("MYSQL_DATABASE"),
        charset="utf8mb4",
    )


def conectar_postgres():
    return psycopg.connect(
        host=env("PG_HOST"),
        port=int(env("PG_PORT", "5432")),
        user=env("PG_USER"),
        password=env("PG_PASSWORD"),
        dbname=env("PG_DATABASE"),
    )


def esperar(nombre, funcion_conexion, intentos=30):
    """Reintenta la conexión: el healthcheck de Compose ya espera, esto es un colchón."""
    for intento in range(1, intentos + 1):
        try:
            funcion_conexion().close()
            print(f"[ok] {nombre} responde")
            return
        except Exception as error:  # noqa: BLE001 - cualquier fallo de conexión se reintenta
            print(f"[espera] {nombre} no responde ({intento}/{intentos}): {error}")
            time.sleep(2)
    sys.exit(f"{nombre} no responde tras {intentos} intentos")


def extraer(mysql):
    """Lee las tablas del OLTP tal cual, sin transformar."""
    with mysql.cursor() as cur:
        cur.execute(
            """
            SELECT c.contribuyente_id, c.nombre, d.nombre
            FROM contribuyentes c
            JOIN distritos d ON d.distrito_id = c.distrito_id
            """
        )
        contribuyentes = cur.fetchall()

        cur.execute(
            """
            SELECT t.tributo_id, t.nombre, tt.nombre
            FROM tributos t
            JOIN tipos_tributo tt ON tt.tipo_id = t.tipo_id
            """
        )
        tributos = cur.fetchall()

        cur.execute(
            """
            SELECT li.fecha, li.contribuyente_id, l.tributo_id, l.recibos,
                   l.recibos * l.cuota_unitaria
            FROM lineas_liquidacion l
            JOIN liquidaciones li ON li.liquidacion_id = l.liquidacion_id
            """
        )
        lineas = cur.fetchall()
    return contribuyentes, tributos, lineas


def clave_fecha(fecha: date) -> int:
    return int(f"{fecha:%Y%m%d}")


def cargar(pg, contribuyentes, tributos, lineas):
    fechas = sorted({linea[0] for linea in lineas})

    with pg.cursor() as cur:
        # Recarga completa: vacía el DW dentro de la misma transacción
        cur.execute(
            "TRUNCATE fact_liquidaciones, dim_contribuyente, dim_tributo, dim_fecha "
            "RESTART IDENTITY"
        )

        cur.executemany(
            """
            INSERT INTO dim_fecha (fecha_id, fecha, anio, trimestre, mes, nombre_mes)
            VALUES (%s, %s, %s, %s, %s, %s)
            """,
            [
                (
                    clave_fecha(f),
                    f,
                    f.year,
                    (f.month - 1) // 3 + 1,
                    f.month,
                    MESES[f.month - 1],
                )
                for f in fechas
            ],
        )

        cur.executemany(
            "INSERT INTO dim_contribuyente (contribuyente_id, nombre, distrito) VALUES (%s, %s, %s)",
            contribuyentes,
        )
        cur.execute("SELECT contribuyente_id, contribuyente_sk FROM dim_contribuyente")
        sk_contribuyente = dict(cur.fetchall())

        cur.executemany(
            "INSERT INTO dim_tributo (tributo_id, nombre, tipo) VALUES (%s, %s, %s)",
            tributos,
        )
        cur.execute("SELECT tributo_id, tributo_sk FROM dim_tributo")
        sk_tributo = dict(cur.fetchall())

        # Tabla de hechos: se traduce cada clave de negocio a su clave subrogada
        cur.executemany(
            """
            INSERT INTO fact_liquidaciones (fecha_id, contribuyente_sk, tributo_sk, recibos, importe)
            VALUES (%s, %s, %s, %s, %s)
            """,
            [
                (
                    clave_fecha(fecha),
                    sk_contribuyente[contribuyente_id],
                    sk_tributo[tributo_id],
                    recibos,
                    importe,
                )
                for fecha, contribuyente_id, tributo_id, recibos, importe in lineas
            ],
        )

    return len(fechas), len(contribuyentes), len(tributos), len(lineas)


def main():
    esperar("MySQL (OLTP)", conectar_mysql)
    esperar("PostgreSQL (DW)", conectar_postgres)

    mysql = conectar_mysql()
    try:
        contribuyentes, tributos, lineas = extraer(mysql)
    finally:
        mysql.close()
    print(f"[extraer] {len(contribuyentes)} contribuyentes, {len(tributos)} tributos, {len(lineas)} líneas")

    with conectar_postgres() as pg:
        fechas, n_contribuyentes, n_tributos, n_lineas = cargar(pg, contribuyentes, tributos, lineas)

    print(
        f"[cargar] dim_fecha={fechas}, dim_contribuyente={n_contribuyentes}, "
        f"dim_tributo={n_tributos}, fact_liquidaciones={n_lineas}"
    )
    print("[ok] DW actualizado")


if __name__ == "__main__":
    main()
