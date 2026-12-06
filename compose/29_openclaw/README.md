# Gateway de OpenClaw: agente con interfaz de control

Laboratorio del **gateway** de OpenClaw, el proceso que recibe las órdenes del agente, expone una interfaz de control web y una API protegida con token. Sirve para ver cómo se despliega un agente como servicio: imagen fijada, configuración separada del código, secretos generados en local y comprobaciones de salud.

---

## Servicios de Docker Compose

| Servicio | Contenedor | Función | Puerto publicado | Script de arranque |
|---|---|---|---|---|
| `openclaw-gateway` | `openclaw` | Gateway y interfaz de control (imagen oficial `ghcr.io/openclaw/openclaw:2026.12.3`) | `18789` (por defecto) | `./01_launch.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `.env` con un token aleatorio y la versión de imagen, y copia la configuración a `volumes/openclaw/`. Es idempotente: no regenera el token si ya existe. |
| `./01_launch.sh` | Ejecuta `00_init.sh`, descarga la imagen y arranca el gateway esperando a que esté sano. |
| `./02_ps.sh` | Estado del contenedor. |
| `./03_logs.sh [servicio]` | Logs en vivo del gateway. |
| `./20_destroy.sh` | Para el stack, borra los volúmenes y los ficheros locales `.env` y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `config/openclaw.json.tpl` | Plantilla de la configuración del gateway, sin secretos. Se copia a `volumes/openclaw/openclaw.json`. |

---

## Secretos y configuración

- **Token del gateway:** `00_init.sh` lo genera (`openssl rand -hex 32`) y lo guarda en `.env`, que no se versiona. Compose lo pasa al contenedor como `OPENCLAW_GATEWAY_TOKEN`.
- **Configuración:** la plantilla del repositorio no contiene tokens ni claves. Un fichero de configuración con un token o un token de bot de Telegram nunca va al repositorio.
- **Monta el directorio completo** `volumes/openclaw` (no un solo fichero), porque OpenClaw reescribe su configuración al arrancar.

Para cambiar el puerto del host sin editar el compose, usa la variable: `OPENCLAW_GATEWAY_PORT=18790 ./01_launch.sh`, o edita `.env`.

---

## Acceso desde el host

| Servicio | Dirección |
|---|---|
| Interfaz de control | `http://127.0.0.1:18789/` (o el puerto que indique `OPENCLAW_GATEWAY_PORT`) |
| Salud | `http://127.0.0.1:18789/healthz` |

Desde la red de Compose, el host del servicio es `openclaw-gateway`. El token para la interfaz está en `.env`, variable `OPENCLAW_GATEWAY_TOKEN`: pégalo en *Settings* de la interfaz.

---

## Problemas conocidos

- **El puerto `18789` puede estar ocupado** en el equipo, por ejemplo por otra instalación local de OpenClaw. En ese caso, arranca con `OPENCLAW_GATEWAY_PORT=18790 ./01_launch.sh`.
- **El gateway necesita `bind: lan`** en la configuración para que Docker pueda reenviarle el puerto publicado. Con `loopback` el contenedor queda sano, pero el puerto del host no responde.
- **Sin proveedor de modelos no hay respuestas del agente.** La plantilla apunta a Ollama en el host (`host.docker.internal:11434`) con el modelo `qwen3.5:9b`, que es grande para CPU. Para un laboratorio en CPU conviene cambiar el modelo por uno pequeño como `llama3.2:3b`. Este ejemplo no configura canales de mensajería.
- **Consumo de memoria:** el gateway arranca con unos 1,7 GB de memoria resident en esta prueba.
- **Actualizar la versión:** cambia `OPENCLAW_IMAGE` en `.env` y repite `./01_launch.sh`.
