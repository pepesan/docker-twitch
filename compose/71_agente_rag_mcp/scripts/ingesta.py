"""Ingesta del ejemplo 71: trocea los documentos de DOCS_DIR, calcula sus embeddings y los guarda en pgvector.

La cabecera de cada documento indica su nivel de acceso:
    ---
    acceso: publico     (o: interno)
    ---
Los párrafos (separados por líneas vacías) son los fragmentos. Recarga completa: vacía chunks y la vuelve a llenar.
Se conecta con el rol rag (propietario de las tablas). El agente no usa este rol.
"""
import glob
import json
import os
import re
import urllib.request

import psycopg

OLLAMA = os.environ.get("OLLAMA_URL", "http://ollama:11434")
EMBED_MODEL = os.environ.get("EMBED_MODEL", "nomic-embed-text")
DOCS_DIR = os.environ.get("DOCS_DIR", "/app/documentos")
DIM = 768  # dimensión de nomic-embed-text
CABECERA = re.compile(r"---\s*\nacceso:\s*(publico|interno)\s*\n---\s*\n")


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


def leer(ruta):
    texto = open(ruta, encoding="utf-8").read()
    cabecera = CABECERA.match(texto)
    if not cabecera:
        raise SystemExit(f"{os.path.basename(ruta)}: falta la cabecera 'acceso: publico' o 'acceso: interno'")
    parrafos = [p.strip() for p in re.split(r"\n\s*\n", texto[cabecera.end():]) if p.strip()]
    return cabecera.group(1), parrafos


def main():
    rutas = sorted(glob.glob(os.path.join(DOCS_DIR, "*.md")))
    if not rutas:
        raise SystemExit(f"No hay documentos en {DOCS_DIR}")
    filas = []
    for ruta in rutas:
        acceso, parrafos = leer(ruta)
        for pos, texto in enumerate(parrafos):
            filas.append((os.path.basename(ruta), pos, acceso, texto))
    vectores = embeber([f[3] for f in filas])
    with psycopg.connect(
        host=os.environ["DOCS_HOST"],
        port=os.environ["DOCS_PORT"],
        dbname=os.environ["DOCS_DB"],
        user=os.environ["RAG_USER"],
        password=os.environ["RAG_PASSWORD"],
    ) as conn:
        conn.execute("TRUNCATE chunks RESTART IDENTITY")
        for (doc, pos, acceso, texto), vector in zip(filas, vectores):
            conn.execute(
                "INSERT INTO chunks (doc, pos, acceso, texto, embedding) VALUES (%s, %s, %s, %s, %s::vector)",
                (doc, pos, acceso, texto, vector_literal(vector)),
            )
    publicos = sum(1 for f in filas if f[2] == "publico")
    print(f"{len(rutas)} documentos, {len(filas)} fragmentos ({publicos} públicos, {len(filas) - publicos} internos)")


if __name__ == "__main__":
    main()
