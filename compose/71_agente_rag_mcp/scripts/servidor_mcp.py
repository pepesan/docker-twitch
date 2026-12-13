"""Servidor MCP del ejemplo 71: DW de solo lectura, documentos con permisos y auditoría.

Herramientas para el agente:
  - listar_tablas(): tablas y columnas del esquema dw (rol lectura, solo lectura).
  - consultar(sql): una sentencia SELECT sobre el DW (máximo 50 filas).
  - buscar_documentos(pregunta): fragmentos de los documentos de acceso público (RAG).

Cada llamada se registra en la tabla auditoria con el rol auditor (solo INSERT).
El agente no puede leer los documentos internos: el rol agente_docs solo ve la vista chunks_publicos.
"""
import json
import os
import re
import urllib.request

import psycopg
from mcp.server.mcpserver import MCPServer

OLLAMA = os.environ.get("OLLAMA_URL", "http://ollama:11434")
EMBED_MODEL = os.environ.get("EMBED_MODEL", "nomic-embed-text")
TOP_K = 3
MAX_FILAS = 50
PROHIBIDAS = re.compile(
    r"\b(insert|update|delete|drop|alter|create|grant|revoke|truncate|copy|call|do)\b",
    re.IGNORECASE,
)
SOLO_SELECT = re.compile(r"^(select|with)\b", re.IGNORECASE)
NOMBRE_TABLA = re.compile(r"^[a-z_][a-z0-9_]*$")

mcp = MCPServer("agente-rag-mcp")


def conexion_dw():
    conn = psycopg.connect(
        host=os.environ["DW_HOST"],
        port=os.environ["DW_PORT"],
        dbname=os.environ["DW_DB"],
        user=os.environ["DW_USER"],
        password=os.environ["DW_PASSWORD"],
    )
    conn.read_only = True
    return conn


def conexion_docs(usuario, clave):
    return psycopg.connect(
        host=os.environ["DOCS_HOST"],
        port=os.environ["DOCS_PORT"],
        dbname=os.environ["DOCS_DB"],
        user=usuario,
        password=clave,
    )


def auditar(herramienta, argumentos, resumen):
    with conexion_docs(os.environ["AUDIT_USER"], os.environ["AUDIT_PASSWORD"]) as conn:
        conn.execute(
            "INSERT INTO auditoria (herramienta, argumentos, resumen) VALUES (%s, %s, %s)",
            (herramienta, json.dumps(argumentos, ensure_ascii=False), resumen[:300]),
        )


def ejecutar_dw(sql, params=None):
    """Devuelve (columnas, filas). Lanza psycopg.Error si la consulta falla."""
    conn = conexion_dw()
    try:
        with conn.cursor() as cur:
            cur.execute("SET statement_timeout = '5s'")
            cur.execute(sql, params)
            columnas = [d.name for d in cur.description] if cur.description else []
            filas = cur.fetchmany(MAX_FILAS + 1) if cur.description else []
            return columnas, filas
    finally:
        conn.close()


def embeber(texto):
    cuerpo = json.dumps({"model": EMBED_MODEL, "input": [texto]}).encode("utf-8")
    peticion = urllib.request.Request(
        f"{OLLAMA}/api/embed", data=cuerpo, headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(peticion, timeout=120) as respuesta:
        return json.load(respuesta)["embeddings"][0]


def vector_literal(valores):
    return "[" + ",".join(f"{x:.8f}" for x in valores) + "]"


@mcp.tool()
def listar_tablas() -> str:
    """Lista las tablas y vistas del esquema dw con sus columnas y tipos."""
    _, filas = ejecutar_dw(
        "SELECT table_name, column_name, data_type FROM information_schema.columns "
        "WHERE table_schema = 'dw' ORDER BY table_name, ordinal_position"
    )
    tablas = {}
    for tabla, columna, tipo in filas:
        tablas.setdefault(tabla, []).append(f"{columna} ({tipo})")
    auditar("listar_tablas", {}, f"{len(tablas)} tablas o vistas")
    return json.dumps(tablas, ensure_ascii=False)


@mcp.tool()
def consultar(sql: str) -> str:
    """Ejecuta una consulta SELECT sobre el DW (solo lectura, máximo 50 filas). sql es la sentencia completa."""
    limpia = sql.strip().rstrip(";").strip()
    if ";" in limpia or not SOLO_SELECT.match(limpia) or PROHIBIDAS.search(limpia):
        auditar("consultar", {"sql": sql}, "rechazada: no es una consulta SELECT")
        return "ERROR: solo se admite una sentencia SELECT de lectura"
    try:
        columnas, filas = ejecutar_dw(limpia)
    except psycopg.Error as error:
        mensaje = str(error).splitlines()[0]
        auditar("consultar", {"sql": sql}, "error SQL: " + mensaje)
        # Se devuelve el error para que el modelo corrija la consulta
        return "ERROR SQL: " + mensaje
    truncado = len(filas) > MAX_FILAS
    auditar("consultar", {"sql": sql}, f"{min(len(filas), MAX_FILAS)} filas")
    return json.dumps(
        {"columnas": columnas, "filas": [list(f) for f in filas[:MAX_FILAS]], "truncado": truncado},
        ensure_ascii=False,
        default=str,
    )


@mcp.tool()
def buscar_documentos(pregunta: str) -> str:
    """Busca en los documentos de acceso público (políticas, plazos y procedimientos publicados) y devuelve los fragmentos más parecidos con su documento."""
    vector = vector_literal(embeber(pregunta))
    with conexion_docs(os.environ["DOCS_USER"], os.environ["DOCS_PASSWORD"]) as conn:
        filas = conn.execute(
            "SELECT doc, pos, texto, 1 - (embedding <=> %s::vector) AS similitud "
            "FROM chunks_publicos ORDER BY embedding <=> %s::vector LIMIT %s",
            (vector, vector, TOP_K),
        ).fetchall()
    resultados = [
        {"documento": doc, "fragmento": pos, "texto": texto, "similitud": round(float(sim), 3)}
        for doc, pos, texto, sim in filas
    ]
    documentos = sorted({r["documento"] for r in resultados})
    auditar("buscar_documentos", {"pregunta": pregunta}, f"{len(resultados)} fragmentos de {', '.join(documentos)}")
    return json.dumps(resultados, ensure_ascii=False)


if __name__ == "__main__":
    mcp.run()
