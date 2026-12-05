"""Plataforma de datos federada (ejemplo 61).

Cada dominio mantiene su base de datos y publica productos de datos con un contrato
JSON en data-products/. La plataforma:
  1. valida cada contrato contra la fuente real (columnas y frescura del SLA),
  2. genera un catálogo con el resultado de la validación,
  3. consume los productos de dos dominios y produce un producto de consumo
     (tiempo medio de entrega por región), cruzando ventas con logística.

Uso: plataforma_datos.py [validar|consumir|todo]
Variables: <DOMINIO>_HOST/_PORT/_DB/_USER/_PASSWORD para cada dominio, y REFERENCIA (AAAA-MM-DD)
para fijar la fecha de referencia del SLA (por defecto, hoy).
"""

import csv
import datetime as dt
import glob
import json
import os
import sys
from collections import defaultdict

import psycopg
import pymysql

CONTRATOS = os.environ.get("CONTRATOS_DIR", "/app/data-products")
SALIDA = os.environ.get("SALIDA_DIR", "/salida")
REFERENCIA = (dt.date.fromisoformat(os.environ["REFERENCIA"])
              if os.environ.get("REFERENCIA") else dt.date.today())


def env(nombre):
    valor = os.environ.get(nombre)
    if valor is None:
        sys.exit(f"Falta la variable de entorno {nombre}")
    return valor


def conectar(dominio, motor):
    p = dominio.upper()
    if motor == "postgres":
        return psycopg.connect(host=env(f"{p}_HOST"), port=int(env(f"{p}_PORT")),
                               dbname=env(f"{p}_DB"), user=env(f"{p}_USER"),
                               password=env(f"{p}_PASSWORD"))
    if motor == "mysql":
        return pymysql.connect(host=env(f"{p}_HOST"), port=int(env(f"{p}_PORT")),
                               database=env(f"{p}_DB"), user=env(f"{p}_USER"),
                               password=env(f"{p}_PASSWORD"), charset="utf8mb4")
    sys.exit(f"Motor no soportado: {motor}")


def consulta(conexion, sql, params=()):
    with conexion.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


def columnas_reales(conexion, motor, vista):
    if motor == "postgres":
        filas = consulta(conexion,
                         "SELECT column_name FROM information_schema.columns "
                         "WHERE table_name = %s ORDER BY ordinal_position", (vista,))
    else:
        filas = consulta(conexion,
                         "SELECT COLUMN_NAME FROM information_schema.COLUMNS "
                         "WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = %s "
                         "ORDER BY ORDINAL_POSITION", (vista,))
    return [f[0] for f in filas]


def validar_contrato(contrato):
    resultado = {"producto": contrato["nombre"], "dominio": contrato["dominio"],
                 "propietario": contrato["propietario"], "errores": []}
    conexion = conectar(contrato["dominio"], contrato["motor"])
    try:
        reales = columnas_reales(conexion, contrato["motor"], contrato["vista"])
        if not reales:
            resultado["errores"].append(f"la vista {contrato['vista']} no existe")
        elif reales != contrato["esquema"]:
            resultado["errores"].append(f"esquema distinto del contrato: {reales}")

        col = contrato["columna_frescura"]
        ultima = consulta(conexion, f"SELECT MAX({col}) FROM {contrato['vista']}")[0][0]
        resultado["filas"] = consulta(conexion, f"SELECT COUNT(*) FROM {contrato['vista']}")[0][0]
        resultado["ultima_fecha"] = str(ultima)
        limite = REFERENCIA - dt.timedelta(days=contrato["sla_frescura_dias"])
        if ultima is None or ultima < limite:
            resultado["errores"].append(f"incumple el SLA de frescura (límite {limite})")
    finally:
        conexion.close()
    resultado["estado"] = "CUMPLE" if not resultado["errores"] else "INCUMPLE"
    return resultado


def escribir_catalogo(validaciones):
    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, "catalogo.md")
    lineas = [
        "# Catálogo de productos de datos",
        "",
        f"Fecha de referencia del SLA: {REFERENCIA}",
        "",
        "| Producto | Dominio | Propietario | Filas | Última fecha | Estado |",
        "|---|---|---|---|---|---|",
    ]
    for v in validaciones:
        lineas.append(f"| {v['producto']} | {v['dominio']} | {v['propietario']} | "
                      f"{v.get('filas', '-')} | {v.get('ultima_fecha', '-')} | {v['estado']} |")
        for error in v["errores"]:
            lineas.append(f"|  | | | | | ↳ {error} |")
    with open(ruta, "w", encoding="utf-8") as f:
        f.write("\n".join(lineas) + "\n")
    print(f"[ok] catálogo: {ruta}")


def producto_consumo():
    """Consume dp_pedidos (ventas) y dp_envios (logística) y calcula días de entrega por región."""
    contratos = {c["dominio"]: c for c in cargar_contratos()}

    c_ventas = conectar("ventas", contratos["ventas"]["motor"])
    try:
        region_de = {fila[0]: fila[1] for fila in consulta(
            c_ventas, "SELECT pedido_id, region FROM dp_pedidos")}
    finally:
        c_ventas.close()

    c_log = conectar("logistica", contratos["logistica"]["motor"])
    try:
        envios = consulta(c_log, "SELECT pedido_id, fecha_envio, fecha_entrega "
                                 "FROM dp_envios WHERE fecha_entrega IS NOT NULL")
    finally:
        c_log.close()

    dias = defaultdict(list)
    for pedido_id, envio, entrega in envios:
        if pedido_id in region_de:
            dias[region_de[pedido_id]].append((entrega - envio).days)

    filas = []
    for region in sorted(dias):
        valores = dias[region]
        filas.append({"region": region, "envios_entregados": len(valores),
                      "dias_medios_entrega": round(sum(valores) / len(valores), 2)})

    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, "entrega_por_region.csv")
    with open(ruta, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["region", "envios_entregados", "dias_medios_entrega"])
        writer.writeheader()
        writer.writerows(filas)

    print("\nTiempo medio de entrega por región (producto de consumo)")
    print(f"{'región':<10}{'envíos':>10}{'días medios':>14}")
    for fila in filas:
        print(f"{fila['region']:<10}{fila['envios_entregados']:>10}{fila['dias_medios_entrega']:>14}")
    print(f"[ok] {ruta}")


def cargar_contratos():
    contratos = []
    for ruta in sorted(glob.glob(os.path.join(CONTRATOS, "*.json"))):
        with open(ruta, encoding="utf-8") as f:
            contratos.append(json.load(f))
    if not contratos:
        sys.exit(f"No hay contratos en {CONTRATOS}")
    return contratos


def validar_todo():
    validaciones = [validar_contrato(c) for c in cargar_contratos()]
    for v in validaciones:
        print(f"[{v['estado']}] {v['producto']} ({v['dominio']}): "
              f"{v.get('filas', '-')} filas, última fecha {v.get('ultima_fecha', '-')}")
        for error in v["errores"]:
            print(f"    - {error}")
    escribir_catalogo(validaciones)
    return validaciones


def main():
    modo = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if modo in ("validar", "todo"):
        validar_todo()
    if modo in ("consumir", "todo"):
        producto_consumo()


if __name__ == "__main__":
    main()
