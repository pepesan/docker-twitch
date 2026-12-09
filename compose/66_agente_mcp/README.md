# Agente con herramientas: modelo local y servidor MCP sobre un data warehouse

Laboratorio de un **agente** con **harness**: un modelo de lenguaje local decide qué herramientas usar, las ejecuta y responde con el resultado. Las herramientas se exponen con **MCP** (Model Context Protocol) desde un servidor independiente que da acceso de solo lectura a un data warehouse.

Todo se ejecuta en **CPU**, con el modelo `llama3.2:3b` servido por Ollama. Las llamadas MCP de `08_mcp_directo.sh` no necesitan modelo.

---

## Arquitectura

```
          pregunta
              │
              ▼
┌─────────────────────────────┐   API /api/chat (tools)   ┌────────────────────┐
│ agente (scripts/agente.py)  │ ────────────────────────► │ Ollama             │
│  bucle: modelo → herramienta│ ◄──────────────────────── │ llama3.2:3b (CPU)  │
│         → resultado         │   llamada / respuesta     └────────────────────┘
└──────────────┬──────────────┘
               │ MCP por stdio (proceso hijo)
               ▼
┌─────────────────────────────┐   SELECT (rol lectura)    ┌────────────────────┐
│ servidor MCP                │ ────────────────────────► │ PostgreSQL 19 (DW) │
│ scripts/servidor_mcp_dw.py  │                           │ dw.fact_ventas,    │
│ herramientas:               │                           │ dw.v_ventas_region,│
│  listar_tablas              │                           │ dw.v_ventas_canal  │
│  describir_tabla            │                           └────────────────────┘
│  consultar (solo SELECT)    │
└─────────────────────────────┘
```

- **Harness:** el código que llama al modelo, ejecuta sus herramientas y vuelve a llamarlo con el resultado. Aquí está en `scripts/agente.py`.
- **Servidor MCP:** expone herramientas con un contrato (nombre, descripción y parámetros). Cualquier cliente MCP podría usarlo, no solo este agente.
- **Mínimo privilegio:** el servidor se conecta con el rol `lectura`, que solo puede leer las vistas de la capa semántica. La tabla de hechos no es accesible para el agente.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `ollama` | Predeterminado | Runtime del modelo (Ollama 0.40.21, CPU) | `11436` | `./01_launch.sh` |
| `dw_postgres` | Predeterminado | DW de ejemplo (PostgreSQL 19.0) | `5444` | `./01_launch.sh` |
| `adminer` | Predeterminado | Cliente web para el DW (Adminer 6.3.1) | `8082` | `./01_launch.sh` |
| `agente` | `jobs` | Agente y servidor MCP; se ejecuta bajo demanda | Ninguno | `./04_pregunta.sh`, `./05_demo_preguntas.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Comprueba la carpeta de modelos `../64_ollama_runtime/models` (compartida con `64`) y crea `volumes/postgres`. Es idempotente. |
| `./01_launch.sh` | Arranca Ollama y el DW, descarga el modelo solo si falta, construye el agente, hace las llamadas MCP directas, ejecuta la demostración y la comprobación SQL. |
| `./08_mcp_directo.sh` | Llamadas MCP sin modelo: lista las herramientas, hace un SELECT correcto y tres consultas que el servidor o la base de datos rechazan. |
| `./02_ps.sh` | Estado de los contenedores. |
| `./03_logs.sh [servicio]` | Logs en vivo. |
| `./04_pregunta.sh "<pregunta>"` | Hace una pregunta al agente y muestra las llamadas a herramientas. |
| `./05_demo_preguntas.sh` | Ejecuta las tres preguntas de demostración. |
| `./06_verificar_sql.sh` | Calcula las respuestas de referencia directamente en SQL. |
| `./20_destroy.sh` | Elimina contenedores y datos del DW. Conserva los modelos de `../64_ollama_runtime/models`. |

### Ficheros específicos del ejemplo (`scripts/` y `config/`)

| Fichero | Función |
|---|---|
| `scripts/servidor_mcp_dw.py` | Servidor MCP con las herramientas `listar_tablas`, `describir_tabla` y `consultar` (solo SELECT, con límite de filas y tiempo). |
| `scripts/agente.py` | Agente: bucle modelo–herramienta–resultado sobre la API de Ollama. Sin argumentos ejecuta la demostración. |
| `scripts/mcp_directo.py` | Cliente MCP que llama directamente a las herramientas del servidor, sin modelo (lo usa `08_mcp_directo.sh`). |
| `scripts/verificar.sql` | Respuestas de referencia para comparar con las del agente. |
| `config/postgres/01_dw.sql` | DW de ejemplo: dimensiones, tabla de hechos (90 días × 5 regiones × 3 canales), vistas de capa semántica y rol `lectura`. |
| `config/modelo.env` | Modelo del agente (`llama3.2:3b`). |
| `Dockerfile.agente` y `requirements.txt` | Imagen del agente con `mcp` 2.3.0 y psycopg 3.3.9, instalados con uv. |

---

## Acceso desde el host

| Uso | Dirección |
|---|---|
| Ollama (API) | `http://localhost:11436` |
| PostgreSQL (DW) | `localhost:5444`, base `dw_ventas`, usuario `dw`, contraseña `dw` |
| Adminer (cliente web del DW) | `http://localhost:8082`. Sistema PostgreSQL, servidor `dw_postgres`, usuario `dw`, contraseña `dw`, base `dw_ventas` |

El agente usa el rol `lectura` (contraseña `lectura`), definido en `config/postgres/01_dw.sql`. Son credenciales de laboratorio.

---

## Puesta en marcha

```bash
./01_launch.sh                              # levanta todo y ejecuta la demostración
./08_mcp_directo.sh                         # llamadas MCP directas, sin modelo
./04_pregunta.sh "¿Cuál fue el importe total de ventas en la región Sur?"
./06_verificar_sql.sh                       # respuestas de referencia
./20_destroy.sh                             # limpieza (conserva los modelos)
```

Resultados de referencia (`06_verificar_sql.sh`): importe total de la región Norte **188.055,00**; canal con más pedidos, **web con 4.050**.

---

## Conceptos que demuestra

- **Agente frente a modelo:** el modelo solo genera texto. Es el harness el que ejecuta las herramientas y devuelve sus resultados.
- **MCP:** las herramientas tienen un contrato estándar. El servidor es independiente del agente.
- **Capa semántica:** el agente consulta vistas con los totales ya calculados, no las tablas base. Con un modelo pequeño acierta más.
- **Mínimo privilegio:** el rol del servidor solo lee las vistas. Aunque el modelo escriba una consulta peligrosa, la base de datos la rechaza, y el servidor filtra además las sentencias que no son SELECT.
- **Verificación:** la respuesta del modelo se compara con SQL. El ejemplo no da por buena una cifra sin comprobarla.

---

## Limitaciones observadas con `llama3.2:3b`

Son resultados de la validación del ejemplo, no una afirmación general sobre el modelo:

- **No pide el esquema por iniciativa propia.** Sin ayuda inventaba tablas (`region`, `pedidos`). Por eso el agente llama a `listar_tablas` al arrancar y añade el esquema al prompt.
- **Escribe a veces la llamada como texto JSON** en vez de usar una llamada estructurada. El agente reconoce esa forma solo si el nombre es una herramienta MCP real.
- **Los textos los entrecomilla mal** (`"Norte"` en vez de `'Norte'`). El prompt lo indica y el agente reintenta tras el error de SQL.
- **Las respuestas sobre el esquema son incompletas:** en la primera pregunta lista solo parte de las columnas de las vistas.
- Si no consigue una consulta válida en 6 pasos, el agente lo dice y no inventa cifras.

Un modelo más grande suele reducir estas limitaciones, pero necesita más RAM y tarda más en CPU. Hay que verificar su etiqueta y su tamaño antes de usarlo. Probarlo es un cambio en `config/modelo.env` y `./01_launch.sh`.

---

## Problemas conocidos

- Si otro ejemplo usa los puertos `11436` o `5444`, cambia el mapeo de `compose.yaml` antes de arrancar.
- El modelo se descarga la primera vez (unos 2 GB) en `../64_ollama_runtime/models`. No ejecutar a la vez este ejemplo y `64_ollama_runtime` sobre esa carpeta.
- Las contraseñas del DW y del rol `lectura` son de laboratorio y están en `compose.yaml` y en `config/postgres/01_dw.sql`.

---

## Imagen publicada en Docker Hub

- `pepesan/agente-mcp-dw:0.1`: imagen de este ejemplo. El compose la usa directamente; si no está en local, la descarga de Docker Hub.
- Para construirla en local (por ejemplo, si cambias `Dockerfile.agente`): `./00b_construir_imagen.sh`. Para publicarla con el mismo nombre: `./00c_subir_imagen.sh` (requiere `docker login`).
