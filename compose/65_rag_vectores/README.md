# RAG con vectores: pgvector y Qdrant con un modelo local

Laboratorio para entender los **requisitos de datos de un RAG** (Retrieval-Augmented Generation): documentos troceados, convertidos en vectores (embeddings), guardados en una base vectorial y recuperados por similitud antes de que un modelo genere la respuesta. Se compara **pgvector** (extensión de PostgreSQL) con **Qdrant** (base vectorial dedicada) usando los mismos documentos y el mismo modelo.

Todo se ejecuta en **CPU**. Los modelos son pequeños y el laboratorio funciona en un portátil sin GPU.

Los documentos son ficticios (Tienda Ficticia) y la respuesta del modelo puede variar en la redacción, pero las cifras salen de los documentos.

---

## Arquitectura

```
config/documentos/*.md ──► ingesta ──► trozos ──► nomic-embed-text ──► vectores (768 dimensiones)
                                                                           │
                                  ┌────────────────────────────────────────┴──────────┐
                                  ▼                                                   ▼
                    pgvector (PostgreSQL 19)                              Qdrant v1.20.3
                    tabla fragmentos, <=> coseno                          colección documentos
                                  └──────────────┬────────────────────────────────────┘
                                                 ▼
                            pregunta ─► búsqueda top-k ─► contexto ─► llama3.2:1b ─► respuesta + fuentes
```

Un único runtime (Ollama) sirve los dos modelos: el de embeddings y el de generación. Las bases vectoriales solo guardan y buscan vectores; no generan texto.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `ollama` | Predeterminado | Runtime de modelos (embeddings y generación) en CPU | `11435` | `./01_launch.sh` |
| `pgvector` | Predeterminado | PostgreSQL 19 con la extensión pgvector 0.8.7 | `5439` | `./01_launch.sh` |
| `qdrant` | Predeterminado | Base vectorial dedicada, v1.20.3 | `6333` | `./01_launch.sh` |
| `rag` | `jobs` | Ingesta y consultas, se ejecuta bajo demanda y termina | Ninguno | `./04_ingesta.sh`, `./05_consultas.sh` |

Los modelos se guardan fuera de `/home`, en la carpeta que indica `MODELS_ROOT` (ver `00_init.sh`), y `volumes/ollama` es un enlace a ella.

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Prepara `volumes/`, enlaza los modelos y copia los documentos de ejemplo. Es idempotente. |
| `./01_launch.sh` | Arranca Ollama, PostgreSQL y Qdrant, descarga `nomic-embed-text`, hace la ingesta y lanza las preguntas de demostración. |
| `./02_ps.sh` | Estado de los contenedores. |
| `./03_logs.sh [servicio]` | Logs en vivo. Sin argumentos muestra todos los servicios. |
| `./04_ingesta.sh [pgvector\|qdrant\|ambos]` | Trocea los documentos de `volumes/documentos`, calcula los vectores y los guarda. Es idempotente: recrea los vectores. |
| `./05_consultas.sh` | Hace las tres preguntas de demostración contra pgvector y contra Qdrant. |
| `./06_simular_actualizacion.sh` | Cambia la política de devoluciones de 30 a 45 días, reingesta y repite la pregunta para ver cómo cambia la respuesta sin reentrenar nada. |
| `./20_destroy.sh` | Para y elimina contenedores y bases vectoriales, y borra la copia de documentos. Conserva los modelos. |

### Ficheros específicos del ejemplo (`scripts/` y `config/`)

| Fichero | Función |
|---|---|
| `scripts/rag.py` | Trocea los documentos, pide los embeddings a Ollama, guarda en pgvector o Qdrant y consulta. Comandos: `ingesta`, `consulta "<pregunta>" [pgvector\|qdrant]` y `demo`. |
| `config/documentos/*.md` | Documentos de ejemplo: devoluciones, envíos, garantías y programa de fidelidad. |
| `config/actualizacion/politica_devoluciones_v2.md` | Versión nueva de la política de devoluciones (45 días), usada por `06_simular_actualizacion.sh`. |
| `Dockerfile.rag` y `requirements.txt` | Imagen del cliente Python (psycopg 3.3.9). |

---

## Acceso desde el host

| Uso | Dirección |
|---|---|
| Ollama (API) | `http://localhost:11435` |
| pgvector | `localhost:5439`, base `rag`, usuario `rag`, contraseña `rag` |
| Qdrant (API y panel) | `http://localhost:6333/dashboard` |

Desde la red de Compose los hosts son `ollama:11434`, `pgvector:5432` y `qdrant:6333`.

Las credenciales son las predeterminadas del laboratorio y están fijas en `compose.yaml` (bloque `PG_*` del servicio `rag`). Para cambiarlas, edita ese fichero antes de arrancar.

---

## Puesta en marcha

```bash
./01_launch.sh             # levanta todo, ingesta y preguntas de demostración
./05_consultas.sh          # las mismas preguntas, cuando se quiera repetir
./06_simular_actualizacion.sh   # cambio de la política y respuesta nueva
./20_destroy.sh            # limpieza (conserva los modelos)
```

---

## Conceptos que demuestra

- **Troceado:** los documentos se dividen en fragmentos antes de vectorizarlos. Un fragmento demasiado largo diluye el significado; uno demasiado corto pierde contexto.
- **Embedding:** cada fragmento y cada pregunta se convierten en un vector de 768 dimensiones con `nomic-embed-text`. La búsqueda compara distancias entre vectores (coseno).
- **pgvector frente a base vectorial dedicada:** los dos devuelven los mismos fragmentos. pgvector permite combinar la búsqueda vectorial con SQL normal sobre las mismas tablas; Qdrant está pensado solo para búsqueda vectorial y filtros sobre los metadatos.
- **Fuentes:** la respuesta indica de qué documento sale. Sin fuentes no se puede comprobar un RAG.
- **Actualizar el conocimiento:** cambiar un documento y reingestar basta para cambiar la respuesta. No hace falta reentrenar el modelo.

---

## Problemas conocidos

- Si otro ejemplo usa los puertos `11435`, `5439` o `6333`, cambia el mapeo de `compose.yaml` antes de arrancar.
- El modelo `llama3.2:1b` es pequeño. Puede parafrasear mal o responder con datos sueltos; por eso la demostración muestra siempre las fuentes.
- La primera ejecución descarga `nomic-embed-text`. Se guarda en la carpeta de modelos y no se vuelve a descargar.
- Si el disco externo de `MODELS_ROOT` no está montado, `00_init.sh` se detiene con un mensaje claro.
