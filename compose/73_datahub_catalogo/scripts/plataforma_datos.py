"""Plataforma de datos federada (ejemplo 61).

Cada dominio mantiene su base de datos y publica productos de datos con un contrato
JSON en data-products/. La plataforma:
  1. valida cada contrato contra la fuente real (columnas y frescura del SLA),
  2. genera un catálogo con el resultado de la validación,
  3. consume los productos de dos dominios y produce un producto de consumo
     (días medios de resolución de licencias por distrito), cruzando tributos con urbanismo.
  4. publica el catálogo y el producto de consumo en el bucket S3 "plataforma" de Garage.

Uso: plataforma_datos.py [validar|consumir|todo]
Variables: <DOMINIO>_HOST/_PORT/_DB/_USER/_PASSWORD para cada dominio, y REFERENCIA (AAAA-MM-DD)
para fijar la fecha de referencia del SLA (por defecto, hoy). Para publicar en S3: S3_ENDPOINT,
S3_BUCKET, S3_ACCESS_KEY y S3_SECRET_KEY.
"""

import csv
import datetime as dt
import glob
import json
import os
import sys
from collections import defaultdict

import boto3
import psycopg
import pymysql
from botocore.config import Config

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


def publicar_s3(ruta_local, clave):
    """Sube un fichero del producto al bucket S3 de Garage. Sin S3_ENDPOINT no publica nada."""
    endpoint = os.environ.get("S3_ENDPOINT")
    if not endpoint:
        print(f"[aviso] sin S3_ENDPOINT, no se publica {clave}")
        return
    if not os.environ.get("S3_ACCESS_KEY") or not os.environ.get("S3_SECRET_KEY"):
        sys.exit("Faltan las claves S3: ejecuta antes ./03_crear_claves.sh")
    bucket = env("S3_BUCKET")
    s3 = boto3.client("s3", endpoint_url=endpoint, region_name="garage",
                      aws_access_key_id=os.environ["S3_ACCESS_KEY"],
                      aws_secret_access_key=os.environ["S3_SECRET_KEY"],
                      config=Config(s3={"addressing_style": "path"}))
    s3.upload_file(ruta_local, bucket, clave)
    print(f"[ok] s3://{bucket}/{clave}")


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
    publicar_s3(ruta, "catalogo/catalogo.md")


def producto_consumo():
    """Consume dp_liquidaciones (tributos) y dp_expedientes (urbanismo) y calcula los días
    de resolución de las licencias por distrito del contribuyente."""
    contratos = {c["dominio"]: c for c in cargar_contratos()}

    c_tributos = conectar("tributos", contratos["tributos"]["motor"])
    try:
        distrito_de = {fila[0]: fila[1] for fila in consulta(
            c_tributos, "SELECT DISTINCT contribuyente_id, distrito FROM dp_liquidaciones")}
    finally:
        c_tributos.close()

    c_urb = conectar("urbanismo", contratos["urbanismo"]["motor"])
    try:
        expedientes = consulta(c_urb, "SELECT contribuyente_id, fecha_solicitud, fecha_resolucion "
                                      "FROM dp_expedientes WHERE fecha_resolucion IS NOT NULL")
    finally:
        c_urb.close()

    dias = defaultdict(list)
    for contribuyente_id, solicitud, resolucion in expedientes:
        if contribuyente_id in distrito_de:
            dias[distrito_de[contribuyente_id]].append((resolucion - solicitud).days)

    filas = []
    for distrito in sorted(dias):
        valores = dias[distrito]
        filas.append({"distrito": distrito, "expedientes_resueltos": len(valores),
                      "dias_medios_resolucion": round(sum(valores) / len(valores), 2)})

    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, "resolucion_por_distrito.csv")
    with open(ruta, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["distrito", "expedientes_resueltos",
                                               "dias_medios_resolucion"])
        writer.writeheader()
        writer.writerows(filas)

    print("\nTiempo medio de resolución de licencias por distrito (producto de consumo)")
    print(f"{'distrito':<10}{'expedientes':>13}{'días medios':>14}")
    for fila in filas:
        print(f"{fila['distrito']:<10}{fila['expedientes_resueltos']:>13}{fila['dias_medios_resolucion']:>14}")
    print(f"[ok] {ruta}")
    publicar_s3(ruta, "consumo/resolucion_por_distrito.csv")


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
