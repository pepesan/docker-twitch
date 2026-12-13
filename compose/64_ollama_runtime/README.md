# Runtime de modelos de lenguaje con Ollama

Laboratorio sobre los **runtimes** de IA generativa: el software que carga un modelo y lo sirve por una API HTTP. Aquí se usa Ollama con un modelo de 3.000 millones de parámetros que corre en un portátil sin GPU.

---

## Dónde se guardan los modelos

Los modelos se guardan **dentro de este ejemplo**, en `models/` (ignorado por git). Así el ejemplo se ejecuta desde su propio directorio y no depende de discos externos.

- `./00_init.sh` crea `models/` si falta y comprueba que se puede escribir.
- `./03_modelos.sh` arranca solo el servicio `ollama` con Docker Compose, comprueba con `ollama list` si el modelo ya está en `models/` y solo lo descarga si falta.
- `./01_arrancar.sh` arranca Ollama y Open WebUI. No descarga el modelo: eso lo hace `./03_modelos.sh`.
- `./20_destroy.sh` borra los contenedores y el volumen de Open WebUI, pero **no** borra `models/`.

Para borrar los modelos: `rm -rf models/`.

---

## Servicios de Docker Compose

| Servicio | Función | Puerto publicado | Script de arranque |
|---|---|---|---|
| `ollama` | Runtime y API de modelos (imagen `ollama/ollama:0.40.21`) | `11434` | `./01_arrancar.sh` |
| `open-webui` | Interfaz de chat (imagen `ghcr.io/open-webui/open-webui:v0.14.0`). Usa Ollama por la red de Compose (`http://ollama:11434`) | `3010` (web) | `./01_arrancar.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea la carpeta `models/` y comprueba que se puede escribir. |
| `./01_arrancar.sh` | Arranca Ollama y Open WebUI. No descarga modelos. |
| `./02_estado.sh` | Estado del contenedor y lista de modelos instalados. |
| `./03_modelos.sh [modelo]` | Descarga el modelo de `config/modelo.env` solo si falta. |
| `./10_logs.sh [servicio]` | Logs en vivo. |
| `./04_descargar_modelo.sh <modelo>` | Descarga otro modelo a la caché compartida. Ejemplo: `./04_descargar_modelo.sh qwen2.5:0.5b`. |
| `./05_consultas.sh` | Lista los modelos, genera una respuesta y muestra los tokens por segundo. |
| `./06_simular_carga.sh` | Tres peticiones seguidas para ver cómo el runtime las atiende. |
| `./19_e2e.sh` | Prueba de extremo a extremo desde cero: arranque, generación, Open WebUI y destroy. Su log queda en `evidencias/`. |
| `./20_destroy.sh` | Borra los contenedores y el volumen de Open WebUI. Conserva `models/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `config/modelo.env` | Modelo por defecto (`llama3.2:3b`). |
| `scripts/demo_runtime.py` | Cliente de la API HTTP de Ollama (solo biblioteca estándar de Python). |

---

## Acceso desde el host

| Servicio | Dirección |
|---|---|
| API de Ollama | `http://localhost:11434` |
| Open WebUI | `http://localhost:3010`. Administrador de laboratorio: `admin@example.com` / `admin-laboratorio` |
| Prueba directa | `docker run --rm --network runtime_ollama_default alpine:3.21 wget -qO- http://ollama:11434/api/tags` |

El puerto de Open WebUI es el `3010` y no el `3000`, porque el `3000` lo usaba otro proyecto en la máquina de pruebas.

El RAG de Open WebUI usa el embedding `nomic-embed-text` de Ollama (`RAG_EMBEDDING_ENGINE=ollama` en `compose.yaml`). Así el primer arranque no descarga nada de Hugging Face. Open WebUI sí descarga de Hugging Face, al arrancar, un modelo de voz (Whisper `base`, unos 140 MB) y su caché de la interfaz: la primera vez necesita internet y el arranque tarda unos minutos. La caché queda en su volumen.

---

## Conceptos que demuestra

- **Runtime frente a modelo:** el modelo es un fichero de pesos; el runtime lo carga, gestiona la memoria y expone la API.
- **Modelo pequeño en local:** se mide el rendimiento real (tokens por segundo) en el equipo del alumno.
- **Calidad frente a tamaño:** un modelo de 1.000 millones de parámetros responde con menos precisión que uno grande. Es un compromiso habitual al elegir un modelo.
- **Almacenamiento de modelos:** los pesos no pertenecen al contenedor, así que se separan del ciclo de vida del runtime.

---

## Problemas conocidos

- Las respuestas de un modelo de 1B pueden contener errores. Es normal en este tamaño.
- Este laboratorio ejecuta los modelos solo en CPU, para que funcione en cualquier portátil. Cada respuesta tarda unos segundos. Las ejecuciones con GPU no forman parte de este laboratorio.
- Versiones verificadas el 2026-12-07 en GitHub y en el registro: Ollama `0.40.21` (publicada el 2026-12-04) y Open WebUI `v0.14.0` (publicada el 2026-12-07, según la release de GitHub; la anterior `v0.13.5` era del 2026-11-25). Conviene volver a comprobarlas antes de usar el laboratorio en otra fecha.
- Open WebUI deja registrado en `compose.yaml` la contraseña del administrador de laboratorio. Es solo para este ejemplo y no debe usarse fuera de él.
- No ejecutar a la vez este ejemplo y `66_agente_mcp` sobre la misma carpeta `models/`: dos servidores Ollama escribiendo en ella pueden corromper la descarga.
