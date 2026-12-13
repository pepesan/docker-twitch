"""Carga del ejemplo 78 desde el libro oficial de Eustat (ICA 2024, CC BY 4.0).

1. DW (rol dw, propietario de los esquemas):
   - hoja 1.1: zonas, estaciones y % de días con calidad buena o muy buena por año (2014-2024).
   - hoja 2.3: categoría diaria del ICA por zona en 2024.
2. Documentos (pgvector, rol rag): la hoja «Detalle» se trocea en fragmentos públicos con su metodología.
   Son los documentos que el agente consulta con buscar_documentos.

Recarga completa: vacía las tablas y las vuelve a llenar. El libro se lee con libro_xlsx (sin dependencias).
"""
import datetime
import json
import os
import re
import urllib.request

import psycopg

from libro_xlsx import hojas

OLLAMA = os.environ.get("OLLAMA_URL", "http://ollama:11434")
EMBED_MODEL = os.environ.get("EMBED_MODEL", "nomic-embed-text")
LIBRO = os.environ.get("LIBRO_XLSX", "/app/fuentes/ICA_2024_es.xlsx")
DIM = 768  # dimensión de nomic-embed-text
MESES = ["ENERO", "FEBRERO", "MARZO", "ABRIL", "MAYO", "JUNIO", "JULIO",
         "AGOSTO", "SEPTIEMBRE", "OCTUBRE", "NOVIEMBRE", "DICIEMBRE"]
ZONA = re.compile(r"^(\d+):\s*(.+?)[\s-]*$")
ANIO = 2024
DOC = "metodologia_ica.md"


def embeber(textos):
    cuerpo = json.dumps({"model": EMBED_MODEL, "input": textos}).encode("utf-8")
    peticion = urllib.request.Request(
        f"{OLLAMA}/api/embed", data=cuerpo, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(peticion, timeout=600) as respuesta:
        vectores = json.load(respuesta)["embeddings"]
    if any(len(v) != DIM for v in vectores):
        raise SystemExit(f"El modelo {EMBED_MODEL} no devuelve vectores de {DIM} dimensiones")
    return vectores


def vector_literal(valores):
    return "[" + ",".join(f"{x:.8f}" for x in valores) + "]"


def conexion(usuario, clave, base):
    return psycopg.connect(
        host=os.environ["DW_HOST"] if base == "dw" else os.environ["DOCS_HOST"],
        port=os.environ["DW_PORT"] if base == "dw" else os.environ["DOCS_PORT"],
        dbname=os.environ["DW_DB"] if base == "dw" else os.environ["DOCS_DB"],
        user=usuario,
        password=clave,
    )


def zonas_y_anual(libro):
    """Hoja 1.1: zonas con sus estaciones y su serie anual (fracción de días buenos en el libro)."""
    filas = libro["1.1"]
    anios = {c: v for c, v in enumerate(filas[3]) if isinstance(v, int)}
    zonas, anual = [], []
    for fila in filas[4:]:
        if not fila or not fila[0]:
            continue
        if fila[0].startswith("C.A."):
            break
        coincide = ZONA.match(str(fila[0]))
        if not coincide:
            continue
        zona_id, nombre = int(coincide.group(1)), coincide.group(2)
        zonas.append((zona_id, nombre))
        for columna, anio in anios.items():
            valor = fila[columna] if columna < len(fila) else None
            if isinstance(valor, (int, float)):
                anual.append((nombre, anio, int(fila[1]), round(float(valor) * 100, 2)))
    return zonas, anual


def diario_2024(libro):
    """Hoja 2.3: una fila por zona y mes; las columnas 1 a 31 son los días."""
    filas = libro["2.3"]
    registros = []
    mes = None
    for fila in filas:
        if not fila or not fila[0]:
            continue
        texto = str(fila[0]).strip()
        if texto in MESES:
            mes = MESES.index(texto) + 1
            continue
        coincide = ZONA.match(texto)
        if not coincide or mes is None:
            continue
        nombre = coincide.group(2)
        for dia in range(1, 32):
            categoria = fila[dia] if dia < len(fila) else None
            if not categoria:
                continue
            try:
                fecha = datetime.date(ANIO, mes, dia)
            except ValueError:
                continue
            registros.append((fecha, nombre, str(categoria)))
    return registros


def cargar_dw(libro):
    zonas, anual = zonas_y_anual(libro)
    diario = diario_2024(libro)
    with conexion(os.environ["DW_CARGA_USER"], os.environ["DW_CARGA_PASSWORD"], "dw") as conn:
        with conn.cursor() as cur:
            cur.execute("TRUNCATE dw.zona, dw.calidad_anual, dw.ica_diario")
            cur.executemany("INSERT INTO dw.zona (zona_id, zona) VALUES (%s, %s)", zonas)
            cur.executemany(
                "INSERT INTO dw.calidad_anual (zona, anio, estaciones, pct_dias_buenos) VALUES (%s, %s, %s, %s)",
                anual,
            )
            cur.executemany(
                "INSERT INTO dw.ica_diario (fecha, zona, categoria) VALUES (%s, %s, %s)", diario
            )
    return len(zonas), len(anual), len(diario)


def fragmentos_metodologia(libro):
    """Hoja «Detalle», desde el principio hasta la lista de municipios (que no aporta a la respuesta)."""
    parrafos = []
    for fila in libro["Detalle"]:
        textos = [str(c).strip() for c in fila if c not in (None, "")]
        if not textos:
            continue
        linea = " | ".join(textos)
        if linea.startswith("Municipios incluidos"):
            break
        if len(linea) > 20:
            parrafos.append(linea)
    return parrafos


def cargar_documentos(libro):
    parrafos = fragmentos_metodologia(libro)
    vectores = embeber(parrafos)
    with conexion(os.environ["RAG_USER"], os.environ["RAG_PASSWORD"], "docs") as conn:
        conn.execute("TRUNCATE chunks RESTART IDENTITY")
        for pos, (texto, vector) in enumerate(zip(parrafos, vectores)):
            conn.execute(
                "INSERT INTO chunks (doc, pos, acceso, texto, embedding) VALUES (%s, %s, 'publico', %s, %s::vector)",
                (DOC, pos, texto, vector_literal(vector)),
            )
    return len(parrafos)


def main():
    libro = hojas(LIBRO)
    zonas, anual, diario = cargar_dw(libro)
    print(f"DW: {zonas} zonas, {anual} registros anuales, {diario} días de 2024 con categoría")
    fragmentos = cargar_documentos(libro)
    print(f"Documentos: {DOC}, {fragmentos} fragmentos públicos")


if __name__ == "__main__":
    main()
