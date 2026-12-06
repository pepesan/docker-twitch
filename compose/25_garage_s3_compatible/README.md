# Almacenamiento S3 compatible con Garage

Laboratorio de un almacenamiento de objetos compatible con la API de S3, con **Garage** (`dxflrs/garage:v2.2.0`) como servidor y el cliente `mc` (MinIO Client) para operar sobre él. Sirve para practicar buckets, claves de acceso y objetos sin depender de AWS.

---

## Servicios de Docker Compose

| Servicio | Función | Puertos publicados | Script de arranque |
|---|---|---|---|
| `garage` | Servidor S3 (API), RPC interna y web estática | `3900` (API S3), `3901` (RPC), `3902` (web) | `./01_launch.sh` |

---

## Configuración y secretos

`./00_init.sh` genera `volumes/garage/garage.toml` a partir de `config/garage.toml.tpl` y sustituye `__RPC_SECRET__` por un valor aleatorio de 32 bytes (`openssl rand -hex 32`). Cada máquina tiene su propio secreto:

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
| `./04_status.sh` | Estado del nodo. Anota el ID del nodo para el paso siguiente. |
| `./05_create_node.sh` | Asigna capacidad al nodo y aplica el layout (`layout apply --version 1`). |
| `./06_create_key.sh` | Crea la clave `practica`. Anota el KEY ID y el Secret KEY que muestra. |
| `./07_create_bucket.sh` | Crea el bucket `data-lake` y da permisos a la clave `practica`. |
| `./08_check_bucket.sh` | Comprueba el bucket. |
| `./09_install_minio_cli.sh` | Instala el cliente `mc`. |
| `./10_configure_minio_cli_alias.sh` | Configura el alias `garage` de `mc`. |
| `./11_show_minio_buckets.sh` a `./19_delete_bucket.sh` | Operaciones sobre buckets y objetos: listar, subir, mover, borrar. |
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
| API S3 | `http://localhost:3900` (región `garage`) |

Desde la red de Compose, el host del servicio es `garage`. Las credenciales de acceso las crea `06_create_key.sh`; no están fijas en el repositorio.

---

## Problemas conocidos

- Los scripts `05_create_node.sh` y `10_configure_minio_cli_alias.sh` tienen fijados el ID del nodo y las claves de la ejecución de referencia. Hay que sustituirlos por los valores que muestran `04_status.sh` y `06_create_key.sh`.
- Si otro ejemplo usa los puertos `3900`, `3901` o `3902`, cambia el mapeo de `compose.yaml`.
