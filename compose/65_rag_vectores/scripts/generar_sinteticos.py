"""Genera documentos sintéticos con el modelo local a partir de hechos dados.

Cada especificación de config/sinteticos/especificaciones.json lista los hechos que el
documento debe contener. El modelo redacta el texto, pero los hechos los pone el laboratorio.
Se comprueba que las cifras del texto son exactamente las de los hechos (ni faltan ni sobran)
y que no quedan marcadores de plantilla. Si algo falla, o si el modelo se niega a escribir,
se vuelve a generar (hasta REINTENTOS veces). Un documento que no supera la comprobación no se guarda.
Que el texto no contradiga los hechos no se comprueba: es responsabilidad de quien revisa.

Si el fichero de un documento ya existe, no se vuelve a generar (así las reingestas son estables).
Para regenerarlos todos: REGENERAR=1.

Uso: generar_sinteticos.py   (variables: OLLAMA_URL, GEN_MODEL, SINTETICOS_DIR, ESPECS, REGENERAR)
"""

import json
import os
import re
import urllib.request

OLLAMA = os.environ.get("OLLAMA_URL", "http://localhost:11435")
GEN_MODEL = os.environ.get("GEN_MODEL", "gemma4:e4b")
SALIDA = os.environ.get("SINTETICOS_DIR", "/app/sinteticos")
ESPECS = os.environ.get("ESPECS", "/app/config/sinteticos/especificaciones.json")
REINTENTOS = 4
REGENERAR = os.environ.get("REGENERAR", "") == "1"


def generar(prompt):
    datos = json.dumps({"model": GEN_MODEL, "prompt": prompt, "stream": False, "think": False,
                        "options": {"temperature": 0.3, "num_predict": 400}}).encode("utf-8")
    req = urllib.request.Request(f"{OLLAMA}/api/generate", data=datos,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=900) as resp:
        return json.loads(resp.read().decode("utf-8"))["response"].strip()


def cifras(texto):
    """Números con decimales o con unidades: lo que hay que conservar tal cual."""
    return set(re.findall(r"\d+(?:[.,]\d+)?", texto))


REFUSAL = re.compile(r"no puedo|lo siento|no es posible", re.IGNORECASE)
PLANTILLA = re.compile(r"[\[\]{}]")  # marcadores como «[insertar código]» que el modelo deja sin rellenar


def valido(texto, requeridas):
    """Pasa si: tiene longitud, no es una negativa, no deja marcadores y sus cifras son solo las de los hechos."""
    return (len(texto) >= 200 and not REFUSAL.search(texto) and not PLANTILLA.search(texto)
            and requeridas <= cifras(texto) <= requeridas)


def prompt_para(espec):
    """Formato de ficha de ayuda: con «escribe un texto» el modelo se negaba en algunos temas."""
    hechos = " ".join(espec["hechos"])
    return (f"Ficha de ayuda de Tienda Ficticia, sección «{espec['tema']}». {hechos} "
            "Redacta la ficha completa en tres párrafos.")


def main():
    os.makedirs(SALIDA, exist_ok=True)
    with open(ESPECS, encoding="utf-8") as f:
        especs = json.load(f)
    correctos = 0
    for espec in especs:
        requeridas = set().union(*(cifras(h) for h in espec["hechos"]))
        ruta = os.path.join(SALIDA, f"sintetico_{espec['id']}.md")
        if os.path.exists(ruta) and not REGENERAR:
            print(f"[existe] {ruta}: se conserva (REGENERAR=1 para volver a generarlo)")
            correctos += 1
            continue
        for intento in range(1 + REINTENTOS):
            texto = generar(prompt_para(espec))
            if valido(texto, requeridas):
                with open(ruta, "w", encoding="utf-8") as f:
                    f.write(f"# {espec['tema']} (documento sintético)\n\n"
                            f"> Datos ficticios generados con {GEN_MODEL} a partir de hechos dados. "
                            "Las cifras están comprobadas; el resto del texto debe revisarse.\n\n"
                            f"{texto}\n")
                print(f"[ok] {ruta} (intentos: {intento + 1})")
                correctos += 1
                break
        else:
            print(f"[fallo] {espec['id']}: ningún intento superó la comprobación; no se guarda")
    print(f"Documentos sintéticos guardados: {correctos} de {len(especs)}")


if __name__ == "__main__":
    main()
