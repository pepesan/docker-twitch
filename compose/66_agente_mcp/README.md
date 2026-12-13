# Agente con herramientas: modelo local, servidor MCP y Open WebUI sobre un data warehouse

Laboratorio de un **agente** con **harness**: un modelo de lenguaje local decide qué herramientas usar, las ejecuta y responde con el resultado. Las herramientas se exponen con **MCP** (Model Context Protocol) desde un servidor independiente que da acceso de solo lectura a un data warehouse.

Todo se ejecuta en **CPU**, con el modelo `gemma4:e4b` servido por Ollama. Las llamadas MCP de `03_mcp_directo.sh` no necesitan modelo.

Además, **Open WebUI** ofrece una interfaz de chat sobre el mismo modelo y sobre las herramientas del DW, expuestas por **mcpo** (pasarela MCP a OpenAPI).

---

## Arquitectura

```
          pregunta
              │
              ▼
┌─────────────────────────────┐   API /api/chat (tools)   ┌────────────────────┐
│ agente (scripts/agente.py)  │ ────────────────────────► │ Ollama             │
│  bucle: modelo → herramienta│ ◄──────────────────────── │ gemma4:e4b (CPU)   │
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
│  consultar (solo SELECT)    │                                     ▲
└─────────────────────────────┘                                     │ SELECT (rol lectura)
                                                                    │
┌─────────────────────────────┐   API /api/chat (Ollama)  ┌──────────┴─────────┐
│ Open WebUI (puerto 3011)    │ ────────────────────────► │ Ollama (mismo      │
│  herramientas OpenAPI       │                           │ modelo)            │
└──────────────┬──────────────┘                           └────────────────────┘
               │ HTTP, OpenAPI (Bearer)
               ▼
┌─────────────────────────────┐   MCP por stdio (proceso hijo de mcpo)
│ mcpo (puerto 8000, interno) │ ──► servidor MCP del DW (el mismo scripts/servidor_mcp_dw.py)
└─────────────────────────────┘
```

- **Harness:** el código que llama al modelo, ejecuta sus herramientas y vuelve a llamarlo con el resultado. Aquí está en `scripts/agente.py`.
- **Servidor MCP:** expone herramientas con un contrato (nombre, descripción y parámetros). Cualquier cliente MCP podría usarlo, no solo este agente.
- **Pasarela mcpo:** Open WebUI solo usa herramientas externas por OpenAPI o por MCP Streamable HTTP. El servidor del DW usa stdio, así que `mcpo` lo convierte en una API OpenAPI que Open WebUI llama como herramienta.
- **Mínimo privilegio:** el servidor se conecta con el rol `lectura`, que solo puede leer las vistas de la capa semántica. La tabla de hechos no es accesible para el agente.

---

## Servicios de Docker Compose

El proyecto se llama `agente_mcp` (fijado con `name:` en `compose.yaml`; los scripts no usan `-p`).

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `ollama` | Predeterminado | Runtime del modelo (Ollama 0.40.21, CPU), contexto de 8192 tokens (`OLLAMA_CONTEXT_LENGTH`) | `11436` | `./01_lanzar.sh` |
| `dw_postgres` | Predeterminado | DW de ejemplo (PostgreSQL 19.0) | `5444` | `./01_lanzar.sh` |
| `adminer` | Predeterminado | Cliente web para el DW (Adminer 6.3.1) | `8182` | `./01_lanzar.sh` |
| `mcpo` | Predeterminado | Pasarela MCP a OpenAPI (mcpo 0.0.22, MIT) sobre el servidor MCP del DW | Ninguno: red interna, `http://mcpo:8000/dw` | `./01_lanzar.sh` |
| `open-webui` | Predeterminado | Interfaz de chat (Open WebUI v0.14.0) con Ollama y las herramientas de mcpo | `3011` | `./01_lanzar.sh` |
| `agente` | `jobs` | Agente y servidor MCP; se ejecuta bajo demanda | Ninguno | `./04_demo_preguntas.sh`, `./05_pregunta.sh` |

---

## Scripts del directorio raíz

Los scripts se ejecutan en orden numérico. Cada uno hace una sola cosa.

| Script | Función |
|---|---|
| `./00_init.sh` | Comprueba la carpeta de modelos `../64_ollama_runtime/models` (compartida con `64`) y prepara `volumes/`. Es idempotente. |
| `./01_lanzar.sh` | Arranca Ollama, el DW, Adminer, mcpo y Open WebUI, y espera a que estén sanos. Muestra las direcciones y el paso manual de la integración. |
| `./02_descargar_modelo.sh [modelo...]` | Descarga el modelo de `config/modelo.env` (por defecto) o los modelos indicados. Los que ya están descargados se saltan. |
| `./03_mcp_directo.sh` | Llamadas MCP sin modelo: lista las herramientas, hace un SELECT correcto y tres consultas que el servidor o la base de datos rechazan. |
| `./04_demo_preguntas.sh` | Ejecuta las tres preguntas de demostración del agente. |
| `./05_pregunta.sh "<pregunta>"` | Hace una pregunta al agente y muestra las llamadas a herramientas. |
| `./06_verificar_sql.sh` | Calcula las respuestas de referencia directamente en SQL. |
| `./07_solucion.sh` | Solución del ejercicio práctico: comprueba que la respuesta del agente coincide con SQL (región Norte). |
| `./08_ps.sh` | Estado de los contenedores. |
| `./09_logs.sh [servicio]` | Logs en vivo. |
| `./18_construir_imagenes.sh [--subir]` | Construye las imágenes `pepesan/agente-mcp-dw:0.1` y `pepesan/mcpo-dw:0.1`. Con `--subir` las publica en Docker Hub (requiere `docker login`). |
| `./19_e2e.sh` | Prueba completa desde cero: destruye, inicializa, construye, lanza, descarga los modelos, comprueba y destruye. Guarda el registro en `evidencias/`. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y datos del DW. Conserva los modelos de `../64_ollama_runtime/models`. |

Orden de la primera puesta en marcha: `00` → `18` (opcional; si no, Compose descarga las imágenes) → `01` → `02` → demostración (`03` a `07`).

### Ficheros específicos del ejemplo (`scripts/`, `config/` y Dockerfiles)

| Fichero | Función |
|---|---|
| `scripts/servidor_mcp_dw.py` | Servidor MCP con las herramientas `listar_tablas`, `describir_tabla` y `consultar` (solo SELECT, con límite de filas y tiempo). Usa mcp 2.x. |
| `scripts/agente.py` | Agente: bucle modelo–herramienta–resultado sobre la API de Ollama. Sin argumentos ejecuta la demostración. Lee el modelo de la variable `MODELO`. |
| `scripts/mcp_directo.py` | Cliente MCP que llama directamente a las herramientas del servidor, sin modelo (lo usa `03_mcp_directo.sh`). |
| `scripts/verificar.sql` | Respuestas de referencia para comparar con las del agente. |
| `config/postgres/01_dw.sql` | DW de ejemplo: dimensiones, tabla de hechos (90 días × 5 regiones × 3 canales), vistas de capa semántica y rol `lectura`. |
| `config/modelo.env` | Modelo por defecto del ejemplo (`MODELO=gemma4:e4b`). |
| `config/mcpo.json` | Configuración de mcpo: lanza el servidor MCP del DW y le pasa las variables `PG_*` (rol `lectura`). |
| `Dockerfile.agente` y `requirements.txt` | Imagen del agente con `mcp` 2.3.0 y psycopg 3.3.9, instalados con uv. |
| `Dockerfile.mcpo` y `requirements-mcpo.txt` | Imagen de mcpo con dos entornos: mcpo 0.0.22 (exige `mcp<2`) y el servidor del DW (`mcp` 2.3.0). Arranca con `ENTRYPOINT ["/opt/mcpo/bin/mcpo"]`. |

---

## Acceso desde el host

| Uso | Dirección |
|---|---|
| Ollama (API) | `http://localhost:11436` |
| PostgreSQL (DW) | `localhost:5444`, base `dw_ventas`, usuario `dw`, contraseña `dw` |
| Adminer (cliente web del DW) | `http://localhost:8182`. Sistema PostgreSQL, servidor `dw_postgres`, usuario `dw`, contraseña `dw`, base `dw_ventas` |
| Open WebUI (chat) | `http://localhost:3011`. Administrador `admin@example.com` / `admin-laboratorio` (lo crea el arranque) |
| mcpo (OpenAPI del DW) | Solo dentro de la red del ejemplo: `http://mcpo:8000/dw`, con Bearer `mcpo-laboratorio` (valor por defecto de `MCPO_API_KEY`) |

El agente usa el rol `lectura` (contraseña `lectura`), definido en `config/postgres/01_dw.sql`. Son credenciales de laboratorio.

### Integrar las herramientas en Open WebUI (manual, una vez)

1. Entra en `http://localhost:3011` con la cuenta de administrador.
2. Ve a **Ajustes > Integraciones > Herramientas** y pulsa **+**.
3. URL: `http://mcpo:8000/dw`. Autenticación: **Bearer** con la clave `mcpo-laboratorio`.
4. Pulsa **Verificar conexión** y guarda. Las herramientas `listar_tablas`, `describir_tabla` y `consultar` aparecen en el chat.

Open WebUI v0.14.0 solo admite MCP nativo por Streamable HTTP. El servidor del DW usa stdio, por eso se expone a través de mcpo.

---

## Puesta en marcha

```bash
./00_init.sh                                # directorios y carpeta de modelos
./01_lanzar.sh                              # Ollama, DW, Adminer, mcpo y Open WebUI
./02_descargar_modelo.sh                    # gemma4:e4b (por defecto); la primera vez tarda
./03_mcp_directo.sh                         # llamadas MCP directas, sin modelo
./04_demo_preguntas.sh                      # demostración del agente
./05_pregunta.sh "¿Cuál fue el importe total de ventas en la región Sur?"
./06_verificar_sql.sh                       # respuestas de referencia
./07_solucion.sh                            # comprobación del ejercicio práctico
./20_destroy.sh                             # limpieza (conserva los modelos)
```

Resultados de referencia (`06_verificar_sql.sh`): importe total de la región Norte **188.055,00**; región Sur **188.325,00**; canal con más pedidos, **web con 4.050**.

### Cambiar el modelo o el contexto

- **Modelo por defecto:** la variable `MODELO` de `config/modelo.env`. Después, `./02_descargar_modelo.sh` descarga el nuevo si hace falta. Para descargar otro sin cambiar el defecto: `./02_descargar_modelo.sh <modelo>`.
- **Contexto de Ollama:** la variable `OLLAMA_CONTEXT_LENGTH` del servicio `ollama` en `compose.yaml` (8192 en este ejemplo). Tras cambiarla, `docker compose up -d --wait ollama`. Un contexto mayor consume más memoria.
- Open WebUI elige el modelo en su propio selector; cambiar `MODELO` no altera ese selector.

---

## Conceptos que demuestra

- **Agente frente a modelo:** el modelo solo genera texto. Es el harness el que ejecuta las herramientas y devuelve sus resultados.
- **MCP:** las herramientas tienen un contrato estándar. El servidor es independiente del agente, y `mcpo` lo expone además como OpenAPI para una interfaz de chat.
- **Capa semántica:** el agente consulta vistas con los totales ya calculados, no las tablas base. Con un modelo pequeño acierta más.
- **Mínimo privilegio:** el rol del servidor solo lee las vistas. Aunque el modelo escriba una consulta peligrosa, la base de datos la rechaza, y el servidor filtra además las sentencias que no son SELECT.
- **Verificación:** la respuesta del modelo se compara con SQL. El ejemplo no da por buena una cifra sin comprobarla.

---

## Modelos probados

Pregunta de la región Sur, tres ejecuciones con cada modelo (`05_pregunta.sh`):

| Modelo | Errores SQL por ejecución | Respuesta correcta |
|---|---|---|
| `llama3.2:3b` | 2 (escribe `"Sur"` con comillas dobles) | Sí, tras dos reintentos |
| `gemma4:e4b` (por defecto) | 0 | Sí, a la primera |

Son resultados de las pruebas de este ejemplo, no una afirmación general sobre los modelos. Un modelo más grande suele dar mejores resultados, pero necesita más RAM y tarda más en CPU. Probarlo es cambiar `MODELO` en `config/modelo.env` y volver a ejecutar `./19_e2e.sh` (o los pasos de la puesta en marcha).

---

## Problemas conocidos

- Si otro ejemplo usa los puertos `11436`, `5444`, `8182` o `3011`, cambia el mapeo de `compose.yaml` antes de arrancar.
- Los modelos se descargan en `../64_ollama_runtime/models`, la carpeta que comparte con el ejemplo `64`. Gemma 4 e4b ocupa unos 6,6 GB.
- La primera arrancada de Open WebUI descarga su modelo de embeddings y tarda varios minutos.
- Si Open WebUI da el error «the prompt is longer than the context length», sube `OLLAMA_CONTEXT_LENGTH` (ver arriba).
- Las contraseñas del DW, del rol `lectura`, de la cuenta de Open WebUI y la clave de mcpo son de laboratorio y están en `compose.yaml`, `config/mcpo.json` y `config/postgres/01_dw.sql`. No exponer estos puertos fuera del laboratorio sin cambiarlas.

---

## Imágenes publicadas en Docker Hub

- `pepesan/agente-mcp-dw:0.1`: imagen del agente. `pepesan/mcpo-dw:0.1`: imagen de mcpo con el servidor del DW. El compose las usa directamente; si no están en local, las descarga de Docker Hub.
- Para construirlas en local (por ejemplo, si cambias un Dockerfile): `./18_construir_imagenes.sh`. Para publicarlas con los mismos nombres: `./18_construir_imagenes.sh --subir` (requiere `docker login`).
