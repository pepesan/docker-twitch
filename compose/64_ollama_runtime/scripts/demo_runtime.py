"""Demostración del runtime Ollama mediante su API HTTP (solo biblioteca estándar).

Uso: demo_runtime.py <modelo> [prompt] [--sin-lista]
Variable opcional OLLAMA_URL (por defecto http://localhost:11434).
"""

import json
import os
import sys
import time
import urllib.request

URL = os.environ.get("OLLAMA_URL", "http://localhost:11434")
PROMPT_DEFECTO = ("Explica en tres frases qué es un data warehouse y "
                  "en qué se diferencia de un data lake.")


def peticion(ruta, datos=None):
    cuerpo = json.dumps(datos).encode("utf-8") if datos is not None else None
    req = urllib.request.Request(URL + ruta, data=cuerpo,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as resp:
        return json.loads(resp.read().decode("utf-8"))


def listar_modelos():
    modelos = peticion("/api/tags")["models"]
    print("Modelos instalados:")
    for m in modelos:
        print(f"  - {m['name']}  ({m['size'] / 1e9:.2f} GB)")
    print()


def generar(modelo, prompt):
    inicio = time.time()
    respuesta = peticion("/api/generate", {
        "model": modelo,
        "prompt": prompt,
        "stream": False,
        "options": {"temperature": 0.2, "num_predict": 200},
    })
    total = time.time() - inicio
    tokens = respuesta.get("eval_count", 0)
    duracion = respuesta.get("eval_duration", 0) / 1e9 or 1
    print(f"Pregunta: {prompt}\n")
    print(respuesta["response"].strip())
    print(f"\n[{tokens} tokens en {total:.1f} s, {tokens / duracion:.1f} tokens/s]\n")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        sys.exit(__doc__)
    modelo = args[0]
    prompt = args[1] if len(args) > 1 else PROMPT_DEFECTO
    if "--sin-lista" not in sys.argv:
        listar_modelos()
    generar(modelo, prompt)


if __name__ == "__main__":
    main()
