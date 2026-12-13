"""Agente con herramientas: un modelo local (Ollama) decide qué herramientas MCP usar.

Arranca el servidor MCP (servidor_mcp.py) como proceso hijo por stdio, convierte sus
herramientas al formato de llamadas de Ollama y repite el bucle modelo -> herramienta ->
resultado hasta que el modelo responde sin pedir más herramientas.

Uso: agente.py [pregunta ...]   (sin preguntas, ejecuta la demostración)
"""
import asyncio
import json
import os
import sys
import urllib.request

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

OLLAMA = os.environ.get("OLLAMA_URL", "http://ollama:11434")
MODELO = os.environ.get("MODELO", "gemma4:e4b")
MAX_PASOS = 6
SERVIDOR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "servidor_mcp.py")

SISTEMA = (
    "Eres un asistente de datos de calidad del aire de Euskadi, edición 2024. Responde en español. "
    "Usa las herramientas antes de contestar. "
    "Para cifras por zona usa consultar sobre el DW (las vistas v_* son la forma preferida). "
    "Para qué mide el ICA, sus categorías y cómo se calcula, usa buscar_documentos. "
    "Si una herramienta no devuelve la información pedida, dilo: nunca inventes datos ni cifras. "
    "Los datos son por zona, no por municipio. "
    "En las consultas, las categorías diarias van en minúsculas: 'muy buena', 'buena', 'mejorable', 'mala'. "
    "En SQL los textos van entre comillas simples, por ejemplo WHERE zona = 'Kostaldea'."
)

DEMO = [
    "¿Qué es el índice de calidad del aire y qué categorías tiene?",
    "¿Qué porcentaje de días de 2024 tuvo calidad buena o muy buena la zona Kostaldea?",
    "¿Cuántos días de 2024 tuvo calidad mala la zona Donostialdea?",
]


def llamar_ollama(mensajes, herramientas):
    cuerpo = json.dumps({
        "model": MODELO,
        "messages": mensajes,
        "tools": herramientas,
        "stream": False,
        "options": {"temperature": 0},
    }).encode("utf-8")
    peticion = urllib.request.Request(
        f"{OLLAMA}/api/chat", data=cuerpo, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(peticion, timeout=900) as respuesta:
        return json.load(respuesta)["message"]


def llamadas_en_texto(contenido, nombres):
    """Algunos modelos escriben la llamada como JSON dentro del texto.
    Se reconoce solo si el nombre es una herramienta MCP real."""
    llamadas = []
    decodificador = json.JSONDecoder()
    posicion = contenido.find('{"name"')
    while posicion != -1:
        try:
            objeto, fin = decodificador.raw_decode(contenido, posicion)
        except json.JSONDecodeError:
            break
        if objeto.get("name") in nombres:
            argumentos = objeto.get("parameters", objeto.get("arguments", {}))
            llamadas.append({"function": {"name": objeto["name"], "arguments": argumentos}})
        posicion = contenido.find('{"name"', fin)
    return llamadas


async def responder(sesion, herramientas, sistema, pregunta):
    mensajes = [
        {"role": "system", "content": sistema},
        {"role": "user", "content": pregunta},
    ]
    for _ in range(MAX_PASOS):
        mensaje = llamar_ollama(mensajes, herramientas)
        mensajes.append(mensaje)
        llamadas = mensaje.get("tool_calls") or []
        if not llamadas:
            nombres = {h["function"]["name"] for h in herramientas}
            llamadas = llamadas_en_texto(mensaje.get("content") or "", nombres)
            if not llamadas:
                return (mensaje.get("content") or "").strip()
            print("  (el modelo escribió la llamada como texto; el agente la ejecuta)")
        for llamada in llamadas:
            funcion = llamada["function"]
            argumentos = funcion.get("arguments") or {}
            if isinstance(argumentos, str):
                argumentos = json.loads(argumentos)
            print(f"  -> {funcion['name']} {json.dumps(argumentos, ensure_ascii=False)}")
            resultado = await sesion.call_tool(funcion["name"], argumentos)
            texto = "".join(c.text for c in resultado.content if hasattr(c, "text"))
            print(f"  <- {texto[:160]}{'...' if len(texto) > 160 else ''}")
            mensajes.append({"role": "tool", "content": texto})
    return "(sin respuesta final tras %d pasos)" % MAX_PASOS


async def main(preguntas):
    # El servidor necesita las variables de conexión: stdio_client recibe el entorno completo
    parametros = StdioServerParameters(command=sys.executable, args=[SERVIDOR], env=dict(os.environ))
    async with stdio_client(parametros) as (lectura, escritura):
        async with ClientSession(lectura, escritura) as sesion:
            await sesion.initialize()
            lista = await sesion.list_tools()
            herramientas = [
                {"type": "function", "function": {
                    "name": t.name,
                    "description": t.description or "",
                    "parameters": t.input_schema,
                }}
                for t in lista.tools
            ]
            print(f"Modelo: {MODELO}. Herramientas MCP: {', '.join(t.name for t in lista.tools)}")
            # El esquema del DW se obtiene al arrancar y se añade al prompt de sistema:
            # con un modelo pequeño, pedirlo por iniciativa propia hace que invente tablas.
            esquema = await sesion.call_tool("listar_tablas", {})
            esquema_txt = "".join(c.text for c in esquema.content if hasattr(c, "text"))
            print(f"Esquema del DW obtenido con listar_tablas: {esquema_txt}")
            sistema = SISTEMA + "\n\nEsquema del DW (listar_tablas):\n" + esquema_txt
            for pregunta in preguntas:
                print(f"\nPregunta: {pregunta}")
                respuesta = await responder(sesion, herramientas, sistema, pregunta)
                print(f"Respuesta: {respuesta}")


if __name__ == "__main__":
    asyncio.run(main(sys.argv[1:] or DEMO))
