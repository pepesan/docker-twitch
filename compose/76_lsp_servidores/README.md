# Servidores de lenguaje (LSP) para omp: pyright, typescript-language-server y jdtls

Prueba de que los tres servidores de lenguaje que usa omp responden en un proyecto real, sin omp. Un cliente de prueba habla JSON-RPC con cada servidor por stdio y comprueba diagnósticos, definición, referencias y hover.

Imagen: `pepesan/lsp-servidores:0.1`. Sin servicios de larga duración: cada prueba corre en un contenedor que termina al acabar.

---

## Versiones

| Componente | Versión | Origen |
|---|---|---|
| Python | 3.15.2 (imagen base `python:3.15.2-slim`) | Docker Hub |
| Node.js | 26 LTS (v26.15.0), copiado de `node:26-bookworm-slim` | Docker Hub |
| Java | Temurin 25 (LTS), copiado de `eclipse-temurin:25-jdk` | Docker Hub |
| pyright | 1.1.414 | npm |
| typescript-language-server | 6.1.0 | npm |
| typescript | 6.0.3 (TypeScript 7 no trae `tsserver.js`) | npm |
| jdtls | snapshot 1.65.0-202612102129 | download.eclipse.org |

---

## Proyectos de ejemplo (`proyectos/`)

| Carpeta | Marcador de raíz | Error a propósito | Símbolo de la prueba |
|---|---|---|---|
| `python/` | `requirements.txt` | `informe.py`: asignar un texto a un `int` | `importe_total`, definido en `calculo.py` |
| `ts/` | `package.json` y `tsconfig.json` | `src/informe.ts`: asignar un texto a un `number` | `importeTotal`, definido en `src/calculo.ts` |
| `java/` | `pom.xml` | `src/main/java/ejemplo/Informe.java`: asignar un `int` a un `String` | `importeTotal`, definido en `Calculo.java` |

Los proyectos se montan en solo lectura. La prueba trabaja sobre una copia en un directorio temporal, porque jdtls escribe `.project`, `.classpath` y `.settings` en la carpeta del proyecto.

---

## Scripts

| Script | Función |
|---|---|
| `./17_construir_imagen.sh` | Construye `pepesan/lsp-servidores:0.1` en local. |
| `./18_subir_imagen.sh` | Sube la imagen local a Docker Hub (requiere `docker login`). |
| `./02_probar_lsp.sh [python\|ts\|java\|todos]` | Prueba los servidores sobre los proyectos. Sale con código 1 si falla alguna comprobación. |
| `./19_e2e.sh` | Prueba completa: destruye contenedores, comprueba la imagen local, prueba los tres servidores y destruye. Guarda el registro en `evidencias/`. |
| `./20_destroy.sh` | Elimina los contenedores. Conserva la imagen local. |

`17` y `18` se pueden ejecutar mientras se ejecuta `19`, porque la imagen local ya existe.

---

## Uso

```bash
./17_construir_imagen.sh
./02_probar_lsp.sh todos
./18_subir_imagen.sh      # opcional: publicar la imagen
./20_destroy.sh
```

Para probar un solo lenguaje: `./02_probar_lsp.sh java`.

---

## Notas

- jdtls tarda en importar el proyecto. La prueba espera a `ServiceReady` y reabre el fichero de error antes de pedir diagnósticos.
- TypeScript 7 no trae `tsserver.js`, así que el servidor no arranca con esa versión.
- Las credenciales y los puertos no aplican: el ejemplo no publica ningún puerto.
- omp no se prueba dentro del contenedor: se instala en el host, y esta prueba cubre los servidores que omp arranca.
