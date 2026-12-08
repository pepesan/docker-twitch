# Runtime de modelos de lenguaje con Ollama

Laboratorio sobre los **runtimes** de IA generativa: el software que carga un modelo y lo sirve por una API HTTP. Aquí se usa Ollama con un modelo pequeño que corre en un portátil sin GPU.

---

## Dónde se guardan los modelos

Los modelos pesan gigas y no deben llenar `/home`. Por eso:

- Los modelos se guardan en `MODELS_ROOT` (por defecto `/media/pepesan/0c40c1c3-4dfe-4fa9-90e7-da72bcc3b6aa1/pepesan/lab-ia-modelos`, la partición externa con más espacio libre).
- `./00_init.sh` crea en `volumes/ollama` un **enlace simbólico** a esa ruta, y el contenedor monta `volumes/ollama`.
- Si la partición externa no está montada, `00_init.sh` se detiene con un mensaje de error.
- `./20_destroy.sh` borra el contenedor y el enlace, pero **no** borra los modelos, porque son recursos reutilizables por otros ejemplos.

Para usar otra ubicación: `MODELS_ROOT=/ruta/fuera/de/home ./01_launch.sh`.

---

## Servicios de Docker Compose

| Servicio | Función | Puerto publicado | Script de arranque |
|---|---|---|---|
| `ollama` | Runtime y API de modelos (imagen `ollama/ollama:0.40.21`) | `11434` | `./01_launch.sh` |
| `open-webui` | Interfaz de chat (imagen `ghcr.io/open-webui/open-webui:v0.13.5`). Usa Ollama por la red de Compose (`http://ollama:11434`) | `3010` (web) | `./01_launch.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Comprueba la partición de modelos y crea el enlace `volumes/ollama`. |
| `./01_launch.sh` | Arranca el runtime, descarga el modelo de `config/modelo.env` si falta y ejecuta una prueba. |
| `./02_ps.sh` | Estado del contenedor y lista de modelos instalados. |
| `./03_logs.sh [servicio]` | Logs en vivo. |
| `./04_descargar_modelo.sh <modelo>` | Descarga otro modelo a la caché compartida. Ejemplo: `./04_descargar_modelo.sh qwen2.5:0.5b`. |
| `./05_consultas.sh` | Lista los modelos, genera una respuesta y muestra los tokens por segundo. |
| `./06_simular_carga.sh` | Tres peticiones seguidas para ver cómo el runtime las atiende. |
| `./19_e2e.sh` | Prueba de extremo a extremo desde cero: arranque, generación, Open WebUI y destroy. Su log queda en `evidencias/`. |
| `./20_destroy.sh` | Borra los contenedores, el volumen de Open WebUI y el enlace. Conserva los modelos. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `config/modelo.env` | Modelo por defecto (`llama3.2:1b`, unos 1,3 GB). |
| `scripts/demo_runtime.py` | Cliente de la API HTTP de Ollama (solo biblioteca estándar de Python). |

---

## Acceso desde el host

| Servicio | Dirección |
|---|---|
| API de Ollama | `http://localhost:11434` |
| Open WebUI | `http://localhost:3010`. Administrador de laboratorio: `admin@example.com` / `admin-laboratorio` |
| Prueba directa | `docker run --rm --network runtime_ollama_default alpine:3.21 wget -qO- http://ollama:11434/api/tags` |

El puerto de Open WebUI es el `3010` y no el `3000`, porque el `3000` lo usaba otro proyecto en la máquina de pruebas.

En el primer arranque, Open WebUI descarga de Hugging Face el modelo de embeddings `all-MiniLM-L6-v2` (unos 90 MB). Necesita salida a internet la primera vez; después queda en su volumen.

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
- Versiones verificadas el 2026-12-07 en GitHub y en el registro: Ollama `0.40.21` (publicada el 2026-12-04) y Open WebUI `v0.13.5` (publicada el 2026-11-25; su aviso de seguridad recomienda actualizar a esta versión). Conviene volver a comprobarlas antes de usar el laboratorio en otra fecha.
- Open WebUI deja registrado en `compose.yaml` la contraseña del administrador de laboratorio. Es solo para este ejemplo y no debe usarse fuera de él.
- Si el disco externo se desmonta, los modelos quedan inaccesibles hasta que se vuelva a montar.
