"""Servidor MCP de solo lectura sobre el data warehouse de ventas.

Expone tres herramientas al agente:
  - listar_tablas(): tablas y columnas del esquema dw.
  - describir_tabla(nombre): columnas de una tabla.
  - consultar(sql): una sentencia SELECT, en una transacción de solo lectura, con límite de filas.

El servidor se conecta con un rol sin permisos de escritura (lectura). Aun así, valida
la consulta antes de enviarla al DW.
"""
import json
import os
import re

import psycopg
from mcp.server.mcpserver import MCPServer

MAX_FILAS = 50
PROHIBIDAS = re.compile(
    r"\b(insert|update|delete|drop|alter|create|grant|revoke|truncate|copy|call|do)\b",
    re.IGNORECASE,
)
SOLO_SELECT = re.compile(r"^(select|with)\b", re.IGNORECASE)
NOMBRE_TABLA = re.compile(r"^[a-z_][a-z0-9_]*$")

mcp = MCPServer("dw-ventas")


def conectar():
    conn = psycopg.connect(
        host=os.environ["PG_HOST"],
        port=os.environ["PG_PORT"],
        dbname=os.environ["PG_DB"],
        user=os.environ["PG_USER"],
        password=os.environ["PG_PASSWORD"],
    )
    conn.read_only = True
    return conn


def ejecutar(sql, params=None):
    """Devuelve (columnas, filas). Lanza psycopg.Error si la consulta falla."""
    conn = conectar()
    try:
        with conn.cursor() as cur:
            cur.execute("SET statement_timeout = '5s'")
            cur.execute(sql, params)
            columnas = [d.name for d in cur.description] if cur.description else []
            filas = cur.fetchmany(MAX_FILAS + 1) if cur.description else []
            return columnas, filas
    finally:
        conn.close()


@mcp.tool()
def listar_tablas() -> str:
    """Lista las tablas y vistas del esquema dw a las que tiene acceso el agente, con sus columnas y tipos."""
    columnas, filas = ejecutar(
        "SELECT table_name, column_name, data_type FROM information_schema.columns "
        "WHERE table_schema = 'dw' ORDER BY table_name, ordinal_position"
    )
    tablas = {}
    for tabla, columna, tipo in filas:
        tablas.setdefault(tabla, []).append(f"{columna} ({tipo})")
    return json.dumps(tablas, ensure_ascii=False)


@mcp.tool()
def describir_tabla(nombre: str) -> str:
    """Devuelve las columnas y tipos de una tabla del esquema dw. nombre es el nombre de la tabla."""
    if not NOMBRE_TABLA.match(nombre):
        return "ERROR: nombre de tabla no válido"
    _, filas = ejecutar(
        "SELECT column_name, data_type FROM information_schema.columns "
        "WHERE table_schema = 'dw' AND table_name = %s ORDER BY ordinal_position",
        (nombre,),
    )
    if not filas:
        return f"ERROR: la tabla dw.{nombre} no existe"
    return json.dumps([{"columna": c, "tipo": t} for c, t in filas], ensure_ascii=False)


@mcp.tool()
def consultar(sql: str) -> str:
    """Ejecuta una consulta SELECT sobre el DW (solo lectura, máximo 50 filas). sql es la sentencia completa."""
    limpia = sql.strip().rstrip(";").strip()
    if ";" in limpia or not SOLO_SELECT.match(limpia) or PROHIBIDAS.search(limpia):
        return "ERROR: solo se admite una sentencia SELECT de lectura"
    try:
        columnas, filas = ejecutar(limpia)
    except psycopg.Error as error:
        # Se devuelve el error para que el modelo corrija la consulta
        return "ERROR SQL: " + str(error).splitlines()[0]
    truncado = len(filas) > MAX_FILAS
    return json.dumps(
        {
            "columnas": columnas,
            "filas": [list(f) for f in filas[:MAX_FILAS]],
            "truncado": truncado,
        },
        ensure_ascii=False,
        default=str,
    )


if __name__ == "__main__":
    mcp.run()
