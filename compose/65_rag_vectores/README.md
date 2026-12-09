# RAG con vectores: pgvector y Qdrant con un modelo local

Laboratorio para entender los **requisitos de datos de un RAG** (Retrieval-Augmented Generation): documentos troceados, convertidos en vectores (embeddings), guardados en una base vectorial y recuperados por similitud antes de que un modelo genere la respuesta. Se compara **pgvector** (extensión de PostgreSQL) con **Qdrant** (base vectorial dedicada) usando los mismos documentos y el mismo modelo.

Todo se ejecuta en **CPU**. Los modelos son pequeños y el laboratorio funciona en un portátil sin GPU.

Los documentos son ficticios (Tienda Ficticia) y la respuesta del modelo puede variar en la redacción, pero las cifras salen de los documentos.

Hay dos tipos de documentos: los **reales de ejemplo** (`config/documentos/`, escritos a mano) y los **sintéticos** (`config/sinteticos/`), que el propio modelo local redacta a partir de unos hechos fijados en una especificación. Ver la sección «Documentos sintéticos».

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
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/rag-vectores:0.1` (el cliente RAG). Sin él, Compose usa la imagen de Docker Hub. |
| `./00c_subir_imagen.sh` | Sube a Docker Hub la imagen local con ese nombre (requiere `docker login`). |
| `./01_launch.sh` | Arranca Ollama, PostgreSQL y Qdrant, descarga `nomic-embed-text` y `llama3.2:1b` (generación de los sintéticos), hace la ingesta y lanza las preguntas de demostración. |
| `./02_ps.sh` | Estado de los contenedores. |
| `./03_logs.sh [servicio]` | Logs en vivo. Sin argumentos muestra todos los servicios. |
| `./04_ingesta.sh [pgvector\|qdrant\|ambos]` | Genera los documentos sintéticos con el modelo local, trocea los reales (`volumes/documentos`) y los sintéticos (`volumes/sinteticos`), calcula los vectores y los guarda. Solo genera los sintéticos que faltan (los existentes se conservan; `REGENERAR=1` los vuelve a generar todos). Los vectores se recrean en cada ingesta. |
| `./05_consultas.sh` | Hace las tres preguntas de demostración contra pgvector y contra Qdrant. |
| `./06_simular_actualizacion.sh` | Cambia la política de devoluciones de 30 a 45 días, reingesta y repite la pregunta para ver cómo cambia la respuesta sin reentrenar nada. |
| `./20_destroy.sh` | Para y elimina contenedores y bases vectoriales, y borra la copia de documentos y los sintéticos generados. Conserva los modelos. |

### Ficheros específicos del ejemplo (`scripts/` y `config/`)

| Fichero | Función |
|---|---|
| `scripts/rag.py` | Trocea los documentos, pide los embeddings a Ollama, guarda en pgvector o Qdrant y consulta. Comandos: `ingesta`, `consulta "<pregunta>" [pgvector\|qdrant]` y `demo`. |
| `config/documentos/*.md` | Documentos reales de ejemplo: devoluciones, envíos, garantías y programa de fidelidad. |
| `config/actualizacion/politica_devoluciones_v2.md` | Versión nueva de la política de devoluciones (45 días), usada por `06_simular_actualizacion.sh`. |
| `config/sinteticos/especificaciones.json` | Tres especificaciones (tema y hechos) de los documentos sintéticos. |
| `scripts/generar_sinteticos.py` | Pide al modelo local una ficha por especificación, comprueba las cifras y los marcadores frente a los hechos y guarda las que pasan. |
| `Dockerfile.rag` y `requirements.txt` | Imagen del cliente Python (psycopg 3.3.9). |

---

## Documentos sintéticos

Los documentos reales de `config/documentos/` son pocos. Para tener un corpus algo mayor sin escribir más a mano, `04_ingesta.sh` genera tres documentos sintéticos con `llama3.2:1b`, uno por cada especificación de `config/sinteticos/especificaciones.json`:

- Cada especificación tiene un tema (por ejemplo, «Recogida en tienda») y una lista de hechos con cifras (plazos, importes, puntos).
- El modelo recibe los hechos en un prompt de ficha de ayuda y redacta el texto.
- El script comprueba que **todas las cifras** de los hechos aparecen en el texto, que el texto no tiene cifras que no estén en los hechos, y que no quedan marcadores de plantilla (como «[insertar código]»). Si falla alguna, o si el modelo se niega a escribir, vuelve a generar hasta cuatro veces más. Un texto que no supera la comprobación no se guarda.
- Cada fichero lleva una cabecera que indica que los datos son ficticios y que el resto del texto debe revisarse.

Los sintéticos se guardan en `volumes/sinteticos` y `rag.py` los trocea y los ingesta junto a los reales. Por eso una pregunta puede recuperar fragmentos de cualquiera de los dos grupos, y la fuente lo indica.

**Qué comprueba el script y qué no:** comprueba las cifras, los marcadores y las negativas del modelo. No comprueba que el texto no contradiga los hechos ni que no invente condiciones. Al generar el corpus de este laboratorio aparecieron estos casos:

- En `fidelidad_nivel_plata` el modelo invirtió los requisitos del nivel (ganar 500 euros en lugar de gastar, y una pérdida mal descrita). Las cifras estaban todas, así que el script lo aceptó. Como el modelo de 1B no lo redacta bien, la especificación se quitó del corpus.
- En `fidelidad_resenas` el modelo inventó una penalización («restarán 20 puntos») y suspensiones de cuenta. También se quitó del corpus.
- En `envios_express` el modelo dejó un marcador («[insertar código de producto]») y frases que no estaban en los hechos. Ahora el script rechaza los marcadores y las cifras ajenas, y el documento regenerado sí es correcto.
- Una frase como «un documento de identidad» en los hechos hacía que el modelo se negara a escribir la ficha de recogida. Se cambió por «acreditar la identidad».
- Un sintético sobre cosméticos con un plazo de 72 horas compitió con la política de devoluciones en la demostración de actualización: tras cambiar la política a 45 días, la respuesta citaba el sintético. Se quitó la especificación. Un sintético no debe tratar el mismo concepto que la pregunta de demostración.

Por eso los documentos sintéticos son material para practicar la ingesta y la recuperación, no una fuente de datos fiables. Si se quiere usar un corpus sintético para evaluar un RAG, hay que revisarlo a mano antes.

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
- **Datos sintéticos:** un corpus para pruebas puede generarse con el propio modelo, pero la calidad del contenido hay que revisarla. Comprobar cifras no basta para saber si un texto es correcto.

---

## Problemas conocidos

- Si otro ejemplo usa los puertos `11435`, `5439` o `6333`, cambia el mapeo de `compose.yaml` antes de arrancar.
- El modelo `llama3.2:1b` es pequeño. Puede parafrasear mal o responder con datos sueltos; por eso la demostración muestra siempre las fuentes.
- La primera ejecución descarga `nomic-embed-text`. Se guarda en la carpeta de modelos y no se vuelve a descargar.
- Si el disco externo de `MODELS_ROOT` no está montado, `00_init.sh` se detiene con un mensaje claro.
- La generación de sintéticos usa `llama3.2:1b` en CPU y tarda varios minutos. Si una ficha no supera la comprobación de cifras, se reintenta; si ninguno de los intentos la supera, el documento no se guarda y el script lo indica con `[fallo]`.
- Las respuestas de `05_consultas.sh` pueden citar un documento que no es el más adecuado. Con el corpus sintético, la recuperación se puede desviar hacia un documento con un tema parecido a la pregunta (ver el caso de cosméticos en «Documentos sintéticos»). Las fuentes muestran de dónde sale cada respuesta.
