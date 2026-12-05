"""ETL del ejemplo 59: extrae del OLTP (MySQL), transforma y carga el DW (PostgreSQL).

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
            SELECT c.cliente_id, c.nombre, r.nombre
            FROM clientes c
            JOIN regiones r ON r.region_id = c.region_id
            """
        )
        clientes = cur.fetchall()

        cur.execute(
            """
            SELECT p.producto_id, p.nombre, cat.nombre
            FROM productos p
            JOIN categorias cat ON cat.categoria_id = p.categoria_id
            """
        )
        productos = cur.fetchall()

        cur.execute(
            """
            SELECT pe.fecha, pe.cliente_id, l.producto_id, l.cantidad,
                   l.cantidad * l.precio_unitario
            FROM lineas_pedido l
            JOIN pedidos pe ON pe.pedido_id = l.pedido_id
            """
        )
        lineas = cur.fetchall()
    return clientes, productos, lineas


def clave_fecha(fecha: date) -> int:
    return int(f"{fecha:%Y%m%d}")


def cargar(pg, clientes, productos, lineas):
    fechas = sorted({linea[0] for linea in lineas})

    with pg.cursor() as cur:
        # Recarga completa: vacía el DW dentro de la misma transacción
        cur.execute(
            "TRUNCATE fact_ventas, dim_cliente, dim_producto, dim_fecha "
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
            "INSERT INTO dim_cliente (cliente_id, nombre, region) VALUES (%s, %s, %s)",
            clientes,
        )
        cur.execute("SELECT cliente_id, cliente_sk FROM dim_cliente")
        sk_cliente = dict(cur.fetchall())

        cur.executemany(
            "INSERT INTO dim_producto (producto_id, nombre, categoria) VALUES (%s, %s, %s)",
            productos,
        )
        cur.execute("SELECT producto_id, producto_sk FROM dim_producto")
        sk_producto = dict(cur.fetchall())

        # Tabla de hechos: se traduce cada clave de negocio a su clave subrogada
        cur.executemany(
            """
            INSERT INTO fact_ventas (fecha_id, cliente_sk, producto_sk, cantidad, importe)
            VALUES (%s, %s, %s, %s, %s)
            """,
            [
                (
                    clave_fecha(fecha),
                    sk_cliente[cliente_id],
                    sk_producto[producto_id],
                    cantidad,
                    importe,
                )
                for fecha, cliente_id, producto_id, cantidad, importe in lineas
            ],
        )

    return len(fechas), len(clientes), len(productos), len(lineas)


def main():
    esperar("MySQL (OLTP)", conectar_mysql)
    esperar("PostgreSQL (DW)", conectar_postgres)

    mysql = conectar_mysql()
    try:
        clientes, productos, lineas = extraer(mysql)
    finally:
        mysql.close()
    print(f"[extraer] {len(clientes)} clientes, {len(productos)} productos, {len(lineas)} líneas")

    with conectar_postgres() as pg:
        fechas, n_clientes, n_productos, n_lineas = cargar(pg, clientes, productos, lineas)

    print(
        f"[cargar] dim_fecha={fechas}, dim_cliente={n_clientes}, "
        f"dim_producto={n_productos}, fact_ventas={n_lineas}"
    )
    print("[ok] DW actualizado")


if __name__ == "__main__":
    main()
