# 77 · RAG sobre el Manual de Acogida

Responde preguntas sobre el Manual de Acogida del Gobierno Vasco con un RAG local: el modelo solo usa los fragmentos recuperados del manual y rechaza lo que no aparece en él.

El ejemplo también muestra por qué no se usa ajuste fino para esto: ver «Resultados».

## Servicios

| Servicio | Contenedor | Puerto (host) | Descripción |
|---|---|---|---|
| `ollama` | `acogida_ollama` | `11438` | Runtime de modelos (CPU). API en `http://localhost:11438` |

Sin credenciales: el ejemplo no tiene interfaz web ni cuentas.

## Requisitos

- Docker con Compose.
- `curl`, `jq`, `pdftotext` (poppler-utils) y `python3`. `rag_manual.py` usa solo la biblioteca estándar.
- Unos 7 GB libres en `./models` (`gemma4:e4b` 6,6 GB y `nomic-embed-text` 274 MB).

## Pasos

```bash
./00_init.sh                                  # descarga el PDF oficial, comprueba su hash y extrae el texto
./01_arrancar.sh                              # arranca Ollama
./02_modelos.sh                               # descarga nomic-embed-text y gemma4:e4b si faltan
./03_crear_modelo.sh                          # crea acogida-gemma4 (no lo publica)
./04_consultar.sh "¿Dónde se encuentra el comedor?"
./05_evaluar.sh                               # 12 hechos y 4 preguntas fuera de temario
./20_destroy.sh                               # elimina el contenedor; conserva ./models
```

Otros: `./04_descargar_modelo.sh <modelo>` (descarga un modelo si falta, como el ejemplo 64), `./02_ps.sh` (estado) y `./03_logs.sh` (registros).

## Configuración

Los datos están en `scripts/config/`, en JSON y texto plano:

- `rag.json`: troceado, embeddings, búsqueda (k=3), generador y marcadores del prompt.
- `prompt_cita.txt`: prompt del RAG.
- `modelo.json`: nombre del modelo, base, prompt de sistema, parámetros y licencia.
- `hechos.json`: preguntas de evaluación y sus claves.

Para cambiar una pregunta, un parámetro o el prompt, se edita el JSON correspondiente.

## Resultados

Medidos con `gemma4:e4b`, una ejecución, temperatura 0:

| Configuración | Hechos (de 12) | Fuera de temario (de 4) |
|---|---|---|
| RAG del ejemplo (epígrafes, solape, cita) | **10/12** | **4/4** |
| Troceado fijo de 400 caracteres, prompt original | 8/12 | 4/4 |

Fallos del RAG del ejemplo: meses de inicio de los cursos de euskera (responde los meses de matrícula) y horas diarias de los cursos (el modelo inventa un horario de 7:00 a 21:00; el manual dice 5, 3 o 2 horas).

**Ajuste fino, caso negativo:**
- LoRA sobre SmolLM2-360M, 49 pares: 0/12 hechos.
- RAFT con 231 ejemplos: hasta 3/12.
- LoRA sobre Gemma 4 E4B, 49 pares, 3 épocas: pérdida baja de 0,148 a 0,012, pero 8/12 hechos en todas las épocas. No mejora al RAG base.

## Problemas conocidos

- Los modelos se guardan en `./models`, dentro del ejemplo, y no en MODELS_ROOT. Es una decisión del equipo.
- El manual es de noviembre de 2003. Sus datos (sedes, horarios, cifras) están desactualizados.
- La licencia del manual no está verificada. El ejemplo descarga el PDF de la fuente oficial y no lo redistribuye.
- La medición es de 12 hechos. Una diferencia de dos aciertos no es significativa.
