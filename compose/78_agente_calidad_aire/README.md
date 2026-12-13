# 78 · Agente de calidad del aire con datos oficiales de Eustat (RAG y MCP de solo lectura)

Caso del taller de M3: un agente local (Ollama, `gemma4:e4b` en CPU) responde preguntas sobre la calidad del aire de Euskadi en 2024 con dos fuentes:

- **Datos**: un servidor MCP de solo lectura sobre un DW con las cifras oficiales por zona (PostgreSQL 19).
- **Documentos**: un RAG sobre la metodología del ICA (qué mide, categorías y cálculo).

Cada llamada del agente a una herramienta queda registrada en una tabla de auditoría.

## Fuente de datos

| Qué | Dónde | Licencia |
|---|---|---|
| Estadística de calidad del aire (ICA) 2024, libro `ICA_2024_es.xlsx` | <https://www.euskadi.eus/contenidos/estadistica/amb_ica_2024/opendata/ICA_2024_es.xlsx> | CC BY 4.0 (Gobierno Vasco, con Eustat) |
| Ficha metodológica | <https://www.euskadi.eus/contenidos/estadistica/amb_ica_2024/es_def/090203_ICA_Ficha_Metodologica_ca.pdf> | CC BY 4.0 |

`./00_init.sh` descarga el libro en `volumes/fuentes/` y comprueba su suma SHA-256 (`8b0f4843…a3f5`). El libro **no se versiona** (`volumes/` está en `.gitignore`).

Hojas que usa el ejemplo:

| Hoja | Qué aporta | Destino |
|---|---|---|
| `1.1` | Estaciones y % de días con calidad buena o muy buena, por zona y año (2014-2024) | `dw.calidad_anual` |
| `2.3` | Categoría de cada día de 2024 por zona | `dw.ica_diario` |
| `Detalle` | Metodología del ICA (texto, sin la lista de municipios) | `chunks` (documento `metodologia_ica.md`, público) |

Comprobación hecha al preparar el ejemplo: el % de días buenos o muy buenos de 2024 calculado sobre la hoja `2.3` coincide con el de la hoja `1.1` en las 8 zonas.

## Servicios

| Servicio | Contenedor | Puerto del host | Función |
|---|---|---|---|
| `ollama` | `calidad_aire_ollama` | `11439` | Runtime de modelos (CPU), contexto de 16384 tokens |
| `dw_postgres` | `calidad_aire_dw` | `5447` | DW `dw_aire`, con el esquema `dw` |
| `docs_pgvector` | `calidad_aire_pgvector` | `5448` | Base `docs`: fragmentos con embeddings, vista pública y auditoría |
| `agente` (perfil `jobs`) | `calidad_aire_cliente` | ninguno | Carga y agente con su servidor MCP. Se ejecuta bajo demanda |

El agente usa la imagen `pepesan/agente-rag-mcp:0.1` del ejemplo 71; los scripts de este ejemplo se montan encima.

Los modelos están en `../64_ollama_runtime/models`, compartidos con los ejemplos 64, 65, 66 y 71.

## Permisos

| Rol | Base | Qué puede hacer | Quién lo usa |
|---|---|---|---|
| `lectura` | `dw_aire` | Solo `SELECT` sobre `v_calidad_anual` y `v_dias_categoria` | Herramientas `listar_tablas` y `consultar` |
| `agente_docs` | `docs` | Solo `SELECT` sobre la vista `chunks_publicos` | Herramienta `buscar_documentos` |
| `auditor` | `docs` | Solo `INSERT` sobre `auditoria` | Todas las herramientas, para registrar cada llamada |
| `dw` | `dw_aire` | Propietario del esquema | Carga (`ingesta.py`). El agente no lo usa |
| `rag` | `docs` | Propietario de las tablas | Carga de documentos. El agente no lo usa |

Las tablas base (`dw.calidad_anual`, `dw.ica_diario`) no son legibles por `lectura`: el agente solo ve las vistas.

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Prepara los directorios, descarga y verifica el libro de Eustat y descarga la imagen del cliente si falta. |
| `./01_arrancar.sh` | Arranca Ollama, el DW y pgvector. |
| `./02_modelos.sh` | Descarga `nomic-embed-text` y `gemma4:e4b` solo si faltan. |
| `./03_ingesta.sh` | Carga el DW (hojas 1.1 y 2.3) y la metodología (hoja Detalle) con sus embeddings. Recarga completa. |
| `./04_demo_preguntas.sh` | Tres preguntas de demostración: metodología, porcentaje anual de una zona y días de una categoría. |
| `./05_pregunta.sh "pregunta"` | Una pregunta libre al agente. |
| `./06_auditoria.sh` | Muestra el registro de auditoría. |
| `./10_logs.sh [servicio]` | Logs en vivo. |
| `./19_e2e.sh` | Prueba de extremo a extremo. Guarda el registro en `evidencias/`. |
| `./20_destroy.sh` | Elimina contenedores y datos de los volúmenes. Conserva la imagen, los modelos y el libro descargado. |

Orden de uso: `00` → `01` → `02` → `03` → `04` (o `05`) → `06` → `20`.

## Puesta en marcha

```bash
cd docker/compose/78_agente_calidad_aire
./00_init.sh
./01_arrancar.sh
./02_modelos.sh
./03_ingesta.sh
./04_demo_preguntas.sh
./06_auditoria.sh
./20_destroy.sh
```

## Notas

- Los datos son por zona, no por municipio. Una pregunta sobre un municipio debe recibir la respuesta de que el dato no existe a ese nivel.
- Las categorías de la hoja `2.3` son «Muy buena», «Buena», «Mejorable» y «Mala». La tabla de la hoja `Detalle` usa otros nombres («Muy Bueno», «Bueno», «Regular», «Malo», «Muy Malo»). La base guarda las categorías diarias tal cual; la vista `v_dias_categoria` las devuelve en minúsculas.
- En CPU, `gemma4:e4b` tarda varios segundos por respuesta y más por cada herramienta que llama.
- Las credenciales (`lectura`, `agente_docs`, `auditor`, `dw`, `rag`) son las de laboratorio, fijas en `compose.yaml`.
