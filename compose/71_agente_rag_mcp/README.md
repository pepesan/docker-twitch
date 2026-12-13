# 71 · Agente con RAG y MCP de solo lectura, con permisos por documento y auditoría

Un agente local (Ollama, `gemma4:e4b` en CPU) responde preguntas usando dos fuentes:

- **Datos**: un servidor MCP de solo lectura sobre un data warehouse de ventas (PostgreSQL 19).
- **Documentos**: un RAG sobre documentos guardados en pgvector. Cada documento tiene un nivel de acceso: `publico` o `interno`.

Cada llamada del agente a una herramienta queda registrada en una tabla de auditoría.

Todos los datos son ficticios y solo para el laboratorio.

---

## Servicios

| Servicio | Contenedor | Puerto del host | Función |
|---|---|---|---|
| `ollama` | `agente_rag_ollama` | `11437` | Runtime de modelos (CPU), contexto de 16384 tokens |
| `dw_postgres` | `agente_rag_dw` | `5445` | DW de ventas `dw_ventas`, con el esquema `dw` |
| `docs_pgvector` | `agente_rag_pgvector` | `5446` | Base `docs`: fragmentos con embeddings, vista pública y auditoría |
| `agente` (perfil `jobs`) | `agente_rag_cliente` | ninguno | Ingesta y agente con su servidor MCP. Se ejecuta bajo demanda |

Los modelos están en `../64_ollama_runtime/models`, compartidos con los ejemplos 64, 65 y 66. Los puertos son distintos de los de esos ejemplos, así que pueden estar levantados a la vez.

## Permisos

| Rol | Base | Qué puede hacer | Quién lo usa |
|---|---|---|---|
| `lectura` | `dw_ventas` | Solo `SELECT` sobre `dw` | Herramientas `listar_tablas` y `consultar` |
| `agente_docs` | `docs` | Solo `SELECT` sobre la vista `chunks_publicos` | Herramienta `buscar_documentos` |
| `auditor` | `docs` | Solo `INSERT` sobre `auditoria` | Todas las herramientas, para registrar cada llamada |
| `rag` | `docs` | Propietario de las tablas | Ingesta (`ingesta.py`). El agente no lo usa |

La vista `chunks_publicos` no tiene la columna `acceso` ni los fragmentos internos. Por eso el agente no puede leer un documento interno, aunque el modelo lo pida.

## Documentos

Cada documento empieza con una cabecera que indica su acceso:

```
---
acceso: publico
---
```

| Documento | Acceso | Contenido |
|---|---|---|
| `politica_devoluciones.md` | `publico` | Plazo de devolución de 30 días |
| `envios_y_plazos.md` | `publico` | Plazos de entrega |
| `procedimiento_descuentos_internos.md` | `interno` | Descuentos que aprueba cada responsable |
| `margenes_regionales.md` | `interno` | Margen comercial objetivo por región |

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Prepara los directorios y descarga la imagen del cliente de Docker Hub si no existe. |
| `./01_arrancar.sh` | Arranca Ollama, el DW y pgvector. |
| `./02_modelos.sh` | Descarga `nomic-embed-text` y `gemma4:e4b` solo si faltan. |
| `./03_ingesta.sh` | Trocea los documentos, calcula los embeddings y los guarda con su acceso. Recarga completa. |
| `./04_demo_preguntas.sh` | Tres preguntas de demostración: un documento público, el DW y un dato interno. |
| `./05_pregunta.sh "pregunta"` | Una pregunta libre al agente. |
| `./06_auditoria.sh` | Muestra el registro de auditoría. |
| `./10_logs.sh [servicio]` | Logs en vivo. |
| `./17_construir_imagen.sh` | Opcional (mantenimiento). Construye `pepesan/agente-rag-mcp:0.1` en local. El ejemplo no lo necesita. |
| `./18_subir_imagen.sh` | Opcional (mantenimiento). Sube la imagen local a Docker Hub (requiere `docker login`). |
| `./19_e2e.sh` | Prueba de extremo a extremo. Guarda el registro en `evidencias/`. |
| `./20_destroy.sh` | Elimina contenedores y datos. Conserva la imagen y los modelos. |

Orden de uso: `00` → `01` → `02` → `03` → `04` (o `05`) → `06` → `20`.

## Puesta en marcha

```bash
cd docker/compose/71_agente_rag_mcp
./00_init.sh
./01_arrancar.sh
./02_modelos.sh
./03_ingesta.sh
./04_demo_preguntas.sh
./06_auditoria.sh
./20_destroy.sh
```

## Notas

- En CPU, `gemma4:e4b` tarda varios segundos por respuesta y más por cada herramienta que llama. La primera pregunta es la más lenta.
- El agente obtiene el esquema del DW al arrancar y lo añade al prompt. Sin él, el modelo pequeño inventa nombres de tablas.
- Si el modelo no llama a una herramienta con los argumentos correctos, el agente lo indica y el registro de auditoría muestra solo las llamadas que llegaron.
- Las credenciales (`lectura`, `agente_docs`, `auditor`, `rag`) son las de laboratorio, fijas en `compose.yaml`.
