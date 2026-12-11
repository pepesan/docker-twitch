# Data lake con Garage y Spark: almacenar, procesar y ver el resultado

Laboratorio único de la unidad 2 (data lake). Un bucket S3 en **Garage** guarda los ficheros de ventas, un job de **Spark** los procesa y escribe el resultado en Parquet dentro del mismo bucket, y **Garage UI** y la **UI de Spark** muestran cada paso.

Todo se ejecuta con scripts sobre contenedores Docker. El host solo necesita Docker y Docker Compose.

---

## Arquitectura

```
ficheros/*.csv ──► aws.sh (AWS CLI en Docker) ──► Garage (bucket data-lake)
                                                     │  S3A
                              spark-submit (efímero) ─┤──► spark-master ──► spark-worker
                                                     │
                              resumen/ventas_por_categoria/ (Parquet) ◄──┘
```

---

## Servicios de Docker Compose

| Servicio | Función | Puertos publicados | Consola web |
|---|---|---|---|
| `garage` | Almacenamiento S3 (API) y administración | `3900` (API S3) | — |
| `garage-ui` | Interfaz web de Garage (v0.14.0, MIT) | `127.0.0.1:8090` | http://localhost:8090 |
| `spark-master` | Master de Spark standalone | `8082` (UI en el host; 8080 dentro del contenedor), `7077` | http://localhost:8082 |
| `spark-worker` | Worker de Spark | `8083` (UI en el host; 8081 dentro del contenedor) | http://localhost:8083 |
| `spark` (perfil `jobs`) | Contenedor efímero que envía el job al master | — | — |

`garage` y `garage-ui` están en `127.0.0.1` por defecto: Garage UI no pide contraseña en este laboratorio.

---

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `volumes/` y genera los secretos (RPC y token de administración) fuera del repositorio. |
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/lago_spark:4.1.4` desde el Dockerfile. Sin él, Compose descarga la imagen publicada en Docker Hub. |
| `./01_launch.sh` | Arranca Garage, Garage UI, Spark master y worker. Espera a que Garage responda. |
| `./02_ps.sh` / `./03_logs.sh` | Estado y logs. |
| `./04_crear_lago.sh` | Configura el nodo, crea la clave `practica` y el bucket `data-lake`. Es idempotente. |
| `./05_subir_ventas.sh` | Sube `ficheros/*.csv` a `s3://data-lake/ventas/`. |
| `./06_procesar_spark.sh` | Lanza el job `scripts/procesar_ventas.py` en el cluster. |
| `./07_ver_resumen.sh` | Lista el resumen del bucket y lo lee con Spark. |
| `./08_solucion.sh` | Solución del ejercicio: ejecuta 04, 05, 06 y 07 en orden. |
| `./19_e2e.sh` | Prueba completa desde cero (destruye, arranca, procesa, comprueba y destruye). |
| `./20_destroy.sh` | Para los contenedores y borra `volumes/`. La imagen de Spark queda. |
| `./aws.sh` | AWS CLI en Docker, con las credenciales de `volumes/garage/practica.env`. |

---

## Ejercicio (unidad 2)

1. Prepara el nodo, la clave y el bucket (`./04_crear_lago.sh`).
2. Sube los ficheros de ventas al lago (`./05_subir_ventas.sh`).
3. Procesa con Spark (`./06_procesar_spark.sh`) y busca en Spark UI la aplicación `ventas-por-categoria`.
4. Comprueba en Garage UI el bucket `data-lake`: las carpetas `ventas` y `resumen`.
5. Solución: `./08_solucion.sh` (ejecuta 04, 05, 06 y 07 en orden).

---

## Resultado esperado

| categoria | ventas | unidades | importe_total |
|---|---|---|---|
| Electrónica | 7 | 11 | 2111.49 |
| Oficina | 3 | 4 | 435.50 |

Las cifras se comprueban contra los CSV de `ficheros/` (10 filas).

---

## Notas

- El job se envía al master `spark://spark-master:7077`, no corre en local. Las credenciales llegan como propiedades `spark.hadoop.fs.s3a.*`, que Spark oculta en su UI.
- La imagen añade `hadoop-aws` 3.4.2 y el bundle del SDK 2.29.52 (verificados por SHA-1). Son de unos 640 MB, por lo que el primer build tarda.
- Garage UI es un proyecto de terceros: fijado a `v0.14.0`. No hay login en este laboratorio.
- **Spark UI y el modo proxy:** `config/spark-defaults.conf` activa `spark.ui.reverseProxy`. Las páginas de workers, aplicaciones y logs se abren a través del master (`http://localhost:8082/proxy/...`). Sin esta opción, los enlaces apuntan a `spark-worker:8081`, que solo resuelve dentro de la red de Compose.
- **Ejecutores en `KILLED`:** al terminar una aplicación, el master para sus ejecutores. Cada uno queda en «Removed Executors» con estado `KILLED`, y sus logs terminan con `Driver commanded a shutdown` y `RECEIVED SIGNAL TERM`. Es el final normal de un job que ha terminado bien: la aplicación figura como `FINISHED`. Ver la captura `courses/arquitecto-datos-eustat/assets/capturas/M2/M2-047-ej69-spark-ejecutores.png`.

---

## Imagen publicada en Docker Hub

- `pepesan/lago_spark:4.1.4`: imagen de este ejemplo. El compose la usa directamente; si no está en local, la descarga de Docker Hub en `./01_launch.sh`.
- Para construirla en local (por ejemplo, si cambias el Dockerfile): `./00b_construir_imagen.sh`. Compose usa la copia local con el mismo nombre.
