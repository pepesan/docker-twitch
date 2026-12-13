# Servidores de lenguaje (LSP) para omp: pyright, typescript-language-server y jdtls

Ejemplo de omp con los servidores de lenguaje de Python, TypeScript y Java. Todo se ejecuta desde la imagen de Docker. La instalación en el equipo del alumnado es opcional (ver `instalar_local.sh`).

Imagen: `pepesan/lsp-servidores:0.2` (Docker Hub). El ejemplo la descarga sola; no hace falta construirla.

Servicios de larga duración: solo `ollama` (perfil `omp`). Las pruebas y las sesiones de omp corren en contenedores que terminan al acabar. El ejemplo no publica puertos.

---

## Ejecución desde Docker (camino principal)

Requisitos: Docker con Compose. Sin instalar nada más.

```bash
./00_init.sh          # descarga la imagen de Docker Hub y el modelo gemma4:e4b si faltan
./21_omp.sh python    # omp con el proyecto Python (también: ts, java)
```

`./00_init.sh` crea `workspace/`, una copia editable de `proyectos/`. omp trabaja sobre esa copia.

---

## Versiones

| Componente | Versión | Origen |
|---|---|---|
| omp (`@oh-my-pi/pi-coding-agent`) | 19.6.0 | npm (con Bun 1.4.5) |
| Python | 3.15.2 (imagen base `python:3.15.2-slim`) | Docker Hub |
| Node.js | 26 LTS (v26.15.0), copiado de `node:26-bookworm-slim` | Docker Hub |
| Java | Temurin 25 (LTS), copiado de `eclipse-temurin:25-jdk` | Docker Hub |
| pyright | 1.1.414 | npm |
| typescript-language-server | 6.1.0 | npm |
| typescript | 6.0.3 (TypeScript 7 no trae `tsserver.js`) | npm |
| jdtls | snapshot 1.65.0-202612102129 | download.eclipse.org |
| Ollama | 0.40.21 | Docker Hub |
| Modelo | gemma4:e4b (Apache 2.0) | Ollama |

---

## Proyectos de ejemplo (`proyectos/`)

| Carpeta | Marcador de raíz | Error a propósito | Símbolo de la prueba |
|---|---|---|---|
| `python/` | `requirements.txt` | `informe.py`: asignar un texto a un `int` | `importe_total`, definido en `calculo.py` |
| `ts/` | `package.json` y `tsconfig.json` | `src/informe.ts`: asignar un texto a un `number` | `importeTotal`, definido en `src/calculo.ts` |
| `java/` | `pom.xml` | `src/main/java/ejemplo/Informe.java`: asignar un `int` a un `String` | `importeTotal`, definido en `Calculo.java` |

`proyectos/` se monta en solo lectura. La prueba `02_probar_lsp.sh` trabaja sobre una copia temporal, porque jdtls escribe `.project`, `.classpath` y `.settings` en la carpeta del proyecto.

---

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Prepara el ejemplo: descarga la imagen si falta, crea `workspace/`, arranca Ollama y descarga `gemma4:e4b` si falta. |
| `./21_omp.sh python\|ts\|java` | Abre omp en el contenedor del lenguaje indicado, con `workspace/<lenguaje>` como directorio de trabajo. |
| `./02_probar_lsp.sh [python\|ts\|java\|todos]` | Prueba los servidores sobre los proyectos (sin omp). Sale con código 1 si falla alguna comprobación. |
| `./19_e2e.sh` | Prueba completa: destruye contenedores, comprueba la imagen, prueba los tres servidores y destruye. Guarda el registro en `evidencias/`. |
| `./20_destroy.sh` | Elimina los contenedores. Conserva la imagen y los modelos. |
| `./17_construir_imagen.sh` | **Opcional.** Construye la imagen en local (mantenimiento del ejemplo). |
| `./18_subir_imagen.sh` | **Opcional.** Sube la imagen local a Docker Hub (requiere `docker login`). |

---

## Instalación local (opcional)

`instalar_local.sh` instala en el equipo del alumnado Node.js (nvm), Java (SDKMAN), uv con Python 3.15, pyright, typescript-language-server, TypeScript y jdtls. Solo instala lo que falta, sin `sudo`.

```bash
./instalar_local.sh --comprobar   # solo informa de lo que falta
./instalar_local.sh               # instala lo que falte
```

Requisitos del sistema: `curl`, `unzip`, `zip`, `tar` y `libatomic1`. No es necesario para el ejemplo: `./21_omp.sh` funciona igual sin ella.

---

## Prueba de los servidores

```bash
./02_probar_lsp.sh todos
./19_e2e.sh
```

Para probar un solo lenguaje: `./02_probar_lsp.sh java`.

---

## Notas

- jdtls tarda en importar el proyecto. La prueba espera a `ServiceReady` y reabre el fichero de error antes de pedir diagnósticos.
- TypeScript 7 no trae `tsserver.js`, así que el servidor no arranca con esa versión.
- omp arranca ya configurado: el modelo local (`omp/agent/config.yml` y `models.yml`), el directorio del proyecto y los servidores LSP que encuentra por el marcador de raíz. `OMP_SKIP_SETUP=1` evita el asistente de inicio de sesión en proveedores que omp muestra en el primer arranque.
- omp necesita `OLLAMA_CONTEXT_LENGTH=16384`: el prompt del sistema y las herramientas no caben en 8192 tokens. Ya viene configurado en `compose.yaml`.
- Las credenciales y los puertos no aplican: el ejemplo no publica ningún puerto.
