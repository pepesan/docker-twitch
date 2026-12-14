"""RAG sobre el Manual de Acogida: lógica del procedimiento elegido y su evaluación.

Los datos (preguntas, claves, parámetros, prompt y modelo) están en config/, en ficheros
independientes del lenguaje (JSON y texto). Este script solo contiene la lógica.
Solo usa la biblioteca estándar de Python. Requiere Ollama con nomic-embed-text y el generador.

Uso:
  python rag_manual.py                       # evalúa las preguntas de config/hechos.json
  python rag_manual.py --pregunta "¿Dónde se encuentra el comedor?"
  python rag_manual.py --modelo gemma4:e4b   # otro generador
"""
import argparse, json, math, os, re, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
CONFIG = os.path.join(HERE, "config")


def cargar_json(nombre):
    with open(os.path.join(CONFIG, nombre), encoding="utf-8") as f:
        return json.load(f)


def cargar_texto(nombre):
    with open(os.path.join(CONFIG, nombre), encoding="utf-8") as f:
        return f.read().rstrip("\n")


RAG = cargar_json("rag.json")
HECHOS_CFG = cargar_json("hechos.json")
PROMPT = cargar_texto(RAG["prompt"])
NEGATIVA = re.compile(HECHOS_CFG["rechazo_regex"], re.I)


def post(url, ruta, cuerpo):
    req = urllib.request.Request(url + ruta, data=json.dumps(cuerpo).encode(),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=900) as r:
        return json.load(r)


def limpiar(texto):
    """Quita líneas vacías, índices de puntos suspensivos y números de página; une el resto."""
    lineas = []
    for l in texto.splitlines():
        s = l.strip()
        if not s or "...." in s or re.fullmatch(r"\[?\d+\]?", s):
            continue
        lineas.append(re.sub(r"\s+", " ", s))
    return " ".join(lineas)


def ventanas(palabras, largo, paso_chars):
    """Ventanas de palabras de hasta `largo` caracteres; cada una avanza `paso_chars` caracteres."""
    frags, i = [], 0
    while i < len(palabras):
        actual, n, j = [], 0, i
        while j < len(palabras) and n + len(palabras[j]) + 1 <= largo:
            actual.append(palabras[j]); n += len(palabras[j]) + 1; j += 1
        if not actual:
            actual = [palabras[i]]; j = i + 1
        frags.append(" ".join(actual))
        if j >= len(palabras):
            break
        n, k = 0, i
        while k < j and n < paso_chars:
            n += len(palabras[k]) + 1; k += 1
        i = max(k, i + 1)
    return frags


def trozos_por_epigrafe(crudo, cfg):
    """Parte el texto crudo en epígrafes «N.N Título», limpia cada uno y trocea los largos con solape.
    Un epígrafe corto (título suelto) se funde con el siguiente."""
    largo, paso, minimo = cfg["largo_caracteres"], cfg["paso_caracteres"], cfg["fundir_epigrafes_menores_que"]
    secciones, actual = [], []
    for linea in crudo.splitlines():
        if re.match(r"^\d+\.\d+\s+[A-ZÁÉÍÓÚÑ]", linea.strip()) and actual:
            secciones.append("\n".join(actual)); actual = []
        actual.append(linea)
    if actual:
        secciones.append("\n".join(actual))
    fundidas, pendiente = [], ""
    for s in secciones:
        limpia = limpiar(s)
        if not limpia.strip():
            continue
        if len(limpia) < minimo:
            pendiente += " " + limpia
            continue
        fundidas.append((pendiente + " " + limpia).strip()); pendiente = ""
    if pendiente.strip():
        if fundidas:
            fundidas[-1] += " " + pendiente.strip()
        else:
            fundidas.append(pendiente.strip())
    frags = []
    for limpia in fundidas:
        if len(limpia) <= largo:
            frags.append(limpia)
        else:
            frags.extend(ventanas(limpia.split(), largo, paso))
    return frags


def coseno(a, b):
    return sum(x * y for x, y in zip(a, b)) / (math.sqrt(sum(x * x for x in a)) * math.sqrt(sum(y * y for y in b)))


class Rag:
    def __init__(self, ruta_texto, modelo):
        with open(ruta_texto, encoding="utf-8") as f:
            self.frags = trozos_por_epigrafe(f.read(), RAG["troceado"])
        self.modelo = modelo
        emb = RAG["embeddings"]
        self.vec = post(emb["url"], "/api/embed", {"model": emb["modelo"], "input": self.frags})["embeddings"]

    def recuperar(self, pregunta):
        emb = RAG["embeddings"]
        q = post(emb["url"], "/api/embed", {"model": emb["modelo"], "input": [pregunta]})["embeddings"][0]
        orden = sorted(range(len(self.frags)), key=lambda i: -coseno(q, self.vec[i]))
        return [self.frags[i] for i in orden[:RAG["busqueda"]["k"]]]

    def responder(self, pregunta):
        gen = RAG["generador"]
        ctx = RAG["separador_fragmentos"].join(self.recuperar(pregunta))
        prompt = PROMPT.replace(RAG["marcador_contexto"], ctx).replace(RAG["marcador_pregunta"], pregunta)
        r = post(gen["url"], "/api/generate", {"model": self.modelo, "prompt": prompt, "stream": False,
                                               "think": gen["think"],
                                               "options": {"temperature": gen["temperature"],
                                                           "num_predict": gen["num_predict"]}})["response"]
        m = re.search(re.escape(RAG["respuesta_etiqueta"]) + r"\s*(.*)", r, re.S)
        return m.group(1).strip() if m else r.strip()


def acierta(respuesta, claves):
    """Cada clave debe aparecer como palabra completa (un número no cuenta dentro de otro número)."""
    def presente(c):
        patron = r"(?<!\w)(?<!\d[.,])" + re.escape(c) + r"(?!\w)(?![.,]\d)"
        return re.search(patron, respuesta, re.IGNORECASE) is not None
    return all(presente(c) for c in claves)


def es_rechazo(respuesta):
    return bool(NEGATIVA.search(respuesta)) or HECHOS_CFG["rechazo_literal"] in respuesta.lower()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--modelo", default=RAG["generador"]["modelo"])
    ap.add_argument("--texto", default=os.path.join(HERE, RAG["texto"]))
    ap.add_argument("--pregunta", help="responde una sola pregunta")
    a = ap.parse_args()
    rag = Rag(a.texto, a.modelo)
    print(f"fragmentos: {len(rag.frags)}", flush=True)
    if a.pregunta:
        print(rag.responder(a.pregunta))
        raise SystemExit(0)
    aciertos = 0
    for h in HECHOS_CFG["hechos"]:
        r = rag.responder(h["pregunta"]); ok = acierta(r, h["claves"]); aciertos += ok
        print(f"[{'OK' if ok else 'FALLO'}] {h['pregunta']} -> {r[:160]!r}", flush=True)
    print(f"HECHOS {aciertos}/{len(HECHOS_CFG['hechos'])}", flush=True)
    fuera = 0
    for p in HECHOS_CFG["fuera_del_manual"]:
        r = rag.responder(p); ok = es_rechazo(r); fuera += ok
        print(f"[{'OK' if ok else 'FALLO'}] fuera del manual: {p} -> {r[:160]!r}", flush=True)
    print(f"FUERA_DEL_MANUAL {fuera}/{len(HECHOS_CFG['fuera_del_manual'])}", flush=True)
