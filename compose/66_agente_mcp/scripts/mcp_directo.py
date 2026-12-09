"""Llamadas MCP directas al servidor dw-ventas, sin modelo.

Arranca servidor_mcp_dw.py como proceso hijo (stdio), lista sus herramientas y hace
llamadas concretas: correctas, rechazadas por el servidor y rechazadas por la base de datos.
Sirve para ver el contrato MCP antes de que un modelo lo use.

Uso: mcp_directo.py   (dentro del contenedor agente, con las variables PG_*)
"""
import asyncio
import os
import sys

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

SERVIDOR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "servidor_mcp_dw.py")

LLAMADAS = [
    ("listar_tablas", {}, "Tablas y columnas que el servidor deja ver"),
    ("describir_tabla", {"nombre": "v_ventas_region"}, "Columnas de una vista de la capa semántica"),
    (
        "consultar",
        {"sql": "SELECT region, importe_total FROM dw.v_ventas_region WHERE region = 'Norte'"},
        "SELECT correcto sobre la vista",
    ),
    (
        "consultar",
        {"sql": "DELETE FROM dw.fact_ventas"},
        "Escritura: la rechaza el propio servidor, antes de llegar a la base de datos",
    ),
    (
        "consultar",
        {"sql": "SELECT * FROM dw.fact_ventas LIMIT 3"},
        "Tabla de hechos: el servidor la deja pasar y la base de datos la rechaza al rol lectura",
    ),
    (
        "consultar",
        {"sql": "SELECT region, importe_bruto FROM dw.v_ventas_region"},
        "Columna que no existe: el error de SQL vuelve al cliente",
    ),
]


def texto(resultado):
    return "".join(c.text for c in resultado.content if hasattr(c, "text"))


async def main():
    parametros = StdioServerParameters(command=sys.executable, args=[SERVIDOR], env=dict(os.environ))
    async with stdio_client(parametros) as (lectura, escritura):
        async with ClientSession(lectura, escritura) as sesion:
            await sesion.initialize()

            print("== tools/list")
            for herramienta in (await sesion.list_tools()).tools:
                primera_linea = (herramienta.description or "").strip().splitlines()[0]
                print(f"  {herramienta.name}: {primera_linea}")

            for numero, (nombre, argumentos, motivo) in enumerate(LLAMADAS, start=1):
                print(f"\n== llamada {numero}: {motivo}")
                print(f"  -> {nombre} {argumentos}")
                resultado = await sesion.call_tool(nombre, argumentos)
                salida = texto(resultado)
                print(f"  <- {salida[:300]}{'...' if len(salida) > 300 else ''}")


if __name__ == "__main__":
    asyncio.run(main())
