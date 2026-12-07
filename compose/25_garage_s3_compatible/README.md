# Almacenamiento S3 compatible con Garage

Laboratorio de un almacenamiento de objetos compatible con la API de S3, con **Garage** (`dxflrs/garage:v2.2.0`) como servidor y la AWS CLI (imagen oficial `amazon/aws-cli:2.43.3`, ejecutada con Docker) para operar sobre él. El host solo necesita Docker. Sirve para practicar buckets, claves de acceso y objetos sin depender de AWS.

---

## Servicios de Docker Compose

| Servicio | Función | Puertos publicados | Script de arranque |
|---|---|---|---|
| `garage` | Servidor S3 (API), RPC interna y web estática | `3900` (API S3), `3901` (RPC), `3902` (web) | `./01_launch.sh` |
| `garage-ui` | Interfaz web de Garage (Garage UI v0.14.0, MIT). Sin login en este laboratorio | `127.0.0.1:8090` | `./01_launch.sh` |

---

## Configuración y secretos

`./00_init.sh` genera `volumes/garage/garage.toml` a partir de `config/garage.toml.tpl` y sustituye `__RPC_SECRET__` por un valor aleatorio de 32 bytes (generado con `od` dentro de un contenedor `alpine:3.21`). Cada máquina tiene su propio secreto:

- El secreto no está en el repositorio. `config/garage.toml.tpl` solo contiene el marcador.
- `volumes/` está en `.gitignore`. Si el fichero ya existe, `00_init.sh` lo conserva y no cambia el secreto.
- `./20_destroy.sh` borra `volumes/`, así que el siguiente arranque genera un secreto nuevo.

Para ver el secreto generado: `grep rpc_secret volumes/garage/garage.toml`.

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `data/` y `volumes/garage/garage.toml` con el secreto aleatorio. Es idempotente. |
| `./01_launch.sh` | Ejecuta `00_init.sh` y arranca Garage. |
| `./02_ps.sh` | Estado de los contenedores. |
| `./03_logs.sh` | Logs en vivo. |
| `./04_status.sh` | Estado del nodo. |
| `./05_create_node.sh` | Lee el ID del nodo de `garage status`, le asigna 1 GB de capacidad y aplica el layout (`layout apply --version 1`). Se ejecuta una vez. |
| `./06_create_key.sh` | Crea la clave `practica` y guarda KEY ID y Secret KEY en `volumes/garage/practica.env` (permisos 600). No los imprime en el repositorio. Si el fichero ya existe, no crea otra clave. |
| `./07_create_bucket.sh` | Crea el bucket `data-lake` y da permisos a la clave `practica`. |
| `./08_check_bucket.sh` | Comprueba el bucket. |
| `./aws.sh` | Ejecuta la AWS CLI en Docker, en la red del contenedor `garage`, con las credenciales de `volumes/garage/practica.env`. Ejemplo: `./aws.sh s3 ls`. |
| `./10_verificar_s3.sh` | Comprueba que la clave `practica` accede a Garage por S3. |
| `./11_show_minio_buckets.sh` a `./19_delete_bucket.sh` | Operaciones sobre buckets y objetos (`aws s3 ls`, `cp`, `mv`, `rm`, `rb`), usando `aws.sh`. |
| `./20_destroy.sh` | Para el stack y borra `data/` y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `config/garage.toml.tpl` | Plantilla de la configuración de Garage. |
| `ficheros/` | Dos CSV de ventas de ejemplo para subir al bucket. |

---

## Acceso desde el host

| Servicio | Dirección |
|---|---|
| Interfaz web (Garage UI) | http://localhost:8090 |
| API S3 | `http://localhost:3900` (región `garage`). Desde el host se usa `./aws.sh`, que ejecuta la CLI en Docker |

Desde la red de Compose, el host del servicio es `garage`. Las credenciales de acceso las crea `06_create_key.sh` en `volumes/garage/practica.env`, en el momento de la ejecución. No están en el repositorio. Para usarlas fuera de los scripts, `./aws.sh` las lee de `volumes/garage/practica.env` y no hace falta copiarlas.

---

## Problemas conocidos

- Garage está en la versión `v2.6.0`, la misma que el ejemplo `63` y el `69`. Se han probado con esta versión los scripts 05 a 07 y 10; el resto de scripts no se ha vuelto a ejecutar; las versiones posteriores de la AWS CLI pueden cambiar las opciones de checksums que usa `aws.sh`.
- `./06_create_key.sh` depende de que la salida de `garage key create` incluya las líneas `Key ID:` y `Secret key:`. Si cambia el formato de la CLI, el script lo indica y no guarda nada.
- Si otro ejemplo usa los puertos `3900`, `3901` o `3902`, cambia el mapeo de `compose.yaml`.
