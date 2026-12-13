"""RAG de ejemplo: ingesta y consulta sobre dos backends vectoriales (pgvector y Qdrant).

Uso:
  rag.py ingesta [pgvector|qdrant|ambos]
  rag.py consulta "<pregunta>" [pgvector|qdrant]
  rag.py demo                      # ingesta en ambos y 3 preguntas en cada backend

Variables: OLLAMA_URL, QDRANT_URL, PG_HOST, PG_PORT, PG_DB, PG_USER, PG_PASSWORD,
EMBED_MODEL (embeddings), GEN_MODEL (generación), DOCS_DIR, TOP_K.
"""

import glob
import json
import os
import sys
import urllib.request

import psycopg

OLLAMA = os.environ.get("OLLAMA_URL", "http://localhost:11435")
QDRANT = os.environ.get("QDRANT_URL", "http://localhost:6333")
EMBED_MODEL = os.environ.get("EMBED_MODEL", "nomic-embed-text")
GEN_MODEL = os.environ.get("GEN_MODEL", "gemma4:e4b")
DOCS_DIR = os.environ.get("DOCS_DIR", "/app/documentos")
SINTETICOS_DIR = os.environ.get("SINTETICOS_DIR", "/app/sinteticos")
TOP_K = int(os.environ.get("TOP_K", "3"))
COLECCION = "documentos"
DIM = 768  # dimensión de nomic-embed-text


def http(metodo, url, datos=None):
    cuerpo = json.dumps(datos).encode("utf-8") if datos is not None else None
    req = urllib.request.Request(url, data=cuerpo, method=metodo,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as resp:
        raw = resp.read().decode("utf-8")
        return json.loads(raw) if raw else {}


def trozos():
    """Divide cada documento en párrafos (separados por líneas en blanco).

    Lee los documentos reales (DOCS_DIR) y los sintéticos (SINTETICOS_DIR), si existe la carpeta.
    """
    resultado = []
    rutas = sorted(glob.glob(os.path.join(DOCS_DIR, "*.md")))
    rutas += sorted(glob.glob(os.path.join(SINTETICOS_DIR, "*.md")))
    for ruta in rutas:
        doc = os.path.basename(ruta)
        with open(ruta, encoding="utf-8") as f:
            parrafos = [p.strip() for p in f.read().split("\n\n") if p.strip()]
        for pos, texto in enumerate(parrafos):
            resultado.append({"doc": doc, "pos": pos, "texto": texto})
    return resultado


def embeber(textos):
    respuesta = http("POST", f"{OLLAMA}/api/embed", {"model": EMBED_MODEL, "input": textos})
    return respuesta["embeddings"]


def literal_vector(v):
    return "[" + ",".join(f"{x:.8f}" for x in v) + "]"


# ---------- pgvector ----------
def conectar_pg():
    return psycopg.connect(host=os.environ["PG_HOST"], port=int(os.environ["PG_PORT"]),
                           dbname=os.environ["PG_DB"], user=os.environ["PG_USER"],
                           password=os.environ["PG_PASSWORD"])


def ingesta_pgvector(fragmentos, vectores):
    with conectar_pg() as conn, conn.cursor() as cur:
        cur.execute("CREATE EXTENSION IF NOT EXISTS vector")
        cur.execute(f"""
            CREATE TABLE IF NOT EXISTS chunks (
              id SERIAL PRIMARY KEY, doc TEXT NOT NULL, pos INT NOT NULL,
              texto TEXT NOT NULL, embedding vector({DIM}) NOT NULL)""")
        cur.execute("TRUNCATE chunks")
        for f, v in zip(fragmentos, vectores):
            cur.execute("INSERT INTO chunks (doc, pos, texto, embedding) VALUES (%s, %s, %s, %s::vector)",
                        (f["doc"], f["pos"], f["texto"], literal_vector(v)))
    print(f"[ok] pgvector: {len(fragmentos)} fragmentos")


def buscar_pgvector(vector, k):
    with conectar_pg() as conn, conn.cursor() as cur:
        cur.execute(f"""
            SELECT doc, texto, 1 - (embedding <=> %s::vector) AS similitud
            FROM chunks ORDER BY embedding <=> %s::vector LIMIT %s""",
                    (literal_vector(vector), literal_vector(vector), k))
        return [{"doc": d, "texto": t, "similitud": float(s)} for d, t, s in cur.fetchall()]


# ---------- Qdrant ----------
def ingesta_qdrant(fragmentos, vectores):
    try:
        http("DELETE", f"{QDRANT}/collections/{COLECCION}")
    except Exception:  # noqa: BLE001 - la colección puede no existir todavía
        pass
    http("PUT", f"{QDRANT}/collections/{COLECCION}",
         {"vectors": {"size": DIM, "distance": "Cosine"}})
    puntos = [{"id": i, "vector": v, "payload": {"doc": f["doc"], "pos": f["pos"], "texto": f["texto"]}}
              for i, (f, v) in enumerate(zip(fragmentos, vectores), start=1)]
    http("PUT", f"{QDRANT}/collections/{COLECCION}/points?wait=true", {"points": puntos})
    print(f"[ok] qdrant: {len(puntos)} puntos en la colección '{COLECCION}'")


def buscar_qdrant(vector, k):
    respuesta = http("POST", f"{QDRANT}/collections/{COLECCION}/points/query",
                     {"query": vector, "limit": k, "with_payload": True})
    return [{"doc": p["payload"]["doc"], "texto": p["payload"]["texto"], "similitud": p["score"]}
            for p in respuesta["result"]["points"]]


# ---------- RAG ----------
def ingesta(backend):
    fragmentos = trozos()
    vectores = embeber([f["texto"] for f in fragmentos])
    if backend in ("pgvector", "ambos"):
        ingesta_pgvector(fragmentos, vectores)
    if backend in ("qdrant", "ambos"):
        ingesta_qdrant(fragmentos, vectores)


def consulta(pregunta, backend):
    vector = embeber([pregunta])[0]
    if backend == "pgvector":
        hits = buscar_pgvector(vector, TOP_K)
    else:
        hits = buscar_qdrant(vector, TOP_K)

    contexto = "\n\n".join(f"[{h['doc']}] {h['texto']}" for h in hits)
    prompt = ("Usa el contexto para responder en español, en una o dos frases.\n\n"
              f"Contexto:\n{contexto}\n\nPregunta: {pregunta}\nRespuesta breve:")
    gen = http("POST", f"{OLLAMA}/api/generate",
               {"model": GEN_MODEL, "prompt": prompt, "stream": False, "think": False,
                "options": {"temperature": 0, "num_predict": 150}})

    print(f"\n[{backend}] {pregunta}")
    print(gen["response"].strip())
    print("  fuentes:")
    for h in hits:
        print(f"    - {h['doc']} (similitud {h['similitud']:.3f})")


PREGUNTAS_DEMO = [
    "¿Cuánto tiempo tengo para devolver un producto?",
    "¿Cuánto cuesta el envío a la península?",
    "¿Cuántos puntos necesito para un cupón de 5 euros?",
]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    orden = sys.argv[1]
    if orden == "ingesta":
        ingesta(sys.argv[2] if len(sys.argv) > 2 else "ambos")
    elif orden == "consulta":
        pregunta = sys.argv[2]
        backend = sys.argv[3] if len(sys.argv) > 3 else "pgvector"
        consulta(pregunta, backend)
    elif orden == "demo":
        ingesta("ambos")
        for backend in ("pgvector", "qdrant"):
            for p in PREGUNTAS_DEMO:
                consulta(p, backend)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
