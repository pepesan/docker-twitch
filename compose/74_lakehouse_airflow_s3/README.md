# 74 · Lakehouse orquestado con Airflow, Spark y S3 (Garage)

Ejemplo de la unidad 3 del módulo 2. Airflow orquesta un pipeline diario que extrae liquidaciones de un PostgreSQL de origen y las deja en un lago S3 con capas bronze, silver y gold. Cada tarea del DAG lanza un `spark-submit` contra un clúster Spark standalone.

## Arranque

```bash
cd docker/compose/74_lakehouse_airflow_s3
./00_init.sh                # crea volumes/, genera .env con los secretos de Airflow y la configuración de Garage
./00c_construir_imagen.sh    # opcional: construye en local las imágenes de Airflow y Spark
./01_launch.sh               # levanta todo: Garage, lago, stack, espera a Airflow y muestra los servicios
./12_ejecutar_dag.sh 2026-04-01   # ejecuta el DAG completo para una fecha y espera a que termine
./13_tarea_bronze.sh 2026-04-01    # ejecuta solo la tarea bronze
./15_tarea_validar.sh 2026-04-01   # ejecuta solo la validación de bronze
./14_ver_bronze.sh 2026-04-01      # muestra el esquema y las filas de bronze para la fecha
./16_tarea_silver.sh 2026-04-01    # ejecuta solo la tarea silver
./17_ver_silver.sh 2026-04-01      # muestra el esquema y las filas de silver para la fecha
./18_tarea_gold.sh 2026-04-01      # ejecuta solo la tarea gold
./19_ver_gold.sh 2026-04-01        # muestra el esquema y las filas de gold para la fecha
./20_ver_lake.sh 2026-04-01       # lista el lago y muestra los recuentos por capa
./22_destroy.sh   # borra contenedores, volúmenes, .env y datos locales
```

`21_e2e.sh` encadena todo lo anterior desde cero y comprueba los recuentos, la segunda ejecución (sin duplicados) y la destrucción final.

## Arquitectura

```
origen_postgres ──JDBC──▶ spark-submit (desde airflow-scheduler) ──▶ spark-master ──▶ spark-worker
   (liquidaciones)              │                                                       │
                                └──────────── s3a://lakehouse/{bronze,silver,gold} ◀───┘ garage (S3 :3900)
```

| Servicio | Imagen | Función | Puerto en el host |
|---|---|---|---|
| `garage` | `dxflrs/garage:v2.6.0` | Almacenamiento S3 (lago) | 3930 (API S3) |
| `garage-ui` | `noooste/garage-ui:v0.14.0` | Interfaz web de Garage | 127.0.0.1:8094 |
| `origen_postgres` | `postgres:19.0` | Origen: tabla `liquidaciones` | 5445 |
| `airflow_postgres` | `postgres:19.0` | Metadatos de Airflow | — |
| `spark-master` | `lakehouse-spark-s3:4.1.4` (construida aquí) | Master Spark standalone | 8095 (UI), 7079 |
| `spark-worker` | `lakehouse-spark-s3:4.1.4` | Ejecutor Spark | 8096 (UI) |
| `airflow-api-server` | `lakehouse-airflow-s3:3.4.0` | UI y API de Airflow | 8088 |
| `airflow-scheduler` | igual | Planifica el DAG y ejecuta las tareas (`LocalExecutor`) | — |
| `airflow-dag-processor` | igual | Procesa los ficheros de `dags/` | — |
| `airflow-triggerer` | igual | Soporte de triggers de Airflow | — |

Desde la red de Compose, los servicios se nombran por su nombre de servicio (`garage:3900`, `origen_postgres:5432`, `spark-master:7077`).

## Versiones

| Componente | Versión | Fuente |
|---|---|---|
| Apache Airflow | 3.4.0 | imagen `apache/airflow:3.4.0` |
| Apache Spark | 4.1.4 (Scala 2.13, Java 21) | imagen `spark:4.1.4-scala2.13-java21-python3-ubuntu` |
| hadoop-aws | 3.4.2 | jar con sha1 verificado en `Dockerfile.spark` |
| AWS SDK bundle | 2.29.52 | jar con sha1 verificado en `Dockerfile.spark` |
| PostgreSQL (driver JDBC) | 42.7.15 | jar con sha1 verificado en `Dockerfile.spark` |
| Garage | v2.6.0 | `dxflrs/garage` |
| PostgreSQL | 19.0 | `postgres:19.0` |
| Apache Iceberg | 1.12.0 (runtime para Spark 4.1) | catálogo `hadoop` `lh` con el warehouse en `s3a://lakehouse/warehouse` (Garage) |

Imágenes propias del ejemplo, publicadas en Docker Hub: `pepesan/lakehouse-airflow-s3:3.4.0` y `pepesan/lakehouse-spark-s3:4.1.4`. Compose las descarga si no están en local. Para construirlas en local: `./00c_construir_imagen.sh`. Para publicarlas: `./00d_subir_imagen.sh` (requiere `docker login`).

## Credenciales de laboratorio

Solo para este ejemplo, en local.

| Servicio | Usuario | Contraseña |
|---|---|---|
| Airflow (`localhost:8088`) | `airflow` | la genera Airflow en el contenedor: `./11_show_user_password.sh` |
| Origen PostgreSQL (`localhost:5445`, base `ayuntamiento`) | `origen` | `origen` |
| Metadatos Airflow | `airflow` | `airflow` (solo interno, sin puerto publicado) |
| Garage S3 | clave `lakehouse` | generada en `04_crear_claves.sh`, guardada en `volumes/garage/s3.env` (no versionado) |

## Qué hace el DAG

`liquidaciones_s3` (sin programación, se lanza con el parámetro `fecha`):

1. **bronze**: lee de origen las liquidaciones de la fecha y las escribe en `s3a://lakehouse/bronze/liquidaciones` con `ingestado_en`.
2. **validar_bronze**: compara recuentos con origen y comprueba nulos, duplicados de `liquidacion_id` e importes negativos. Si algo falla, la tarea termina con error y las siguientes no se ejecutan.
3. **silver**: elimina duplicados, tipa los campos (`importe` como `decimal(12,2)`) y normaliza `distrito`.
4. **gold**: agrega por fecha, distrito y tributo (`recaudacion_diaria`).

Las capas están particionadas por `fecha` con `partitionOverwriteMode=dynamic`, así que relanzar una fecha reemplaza solo su partición.

## Problemas conocidos

- **Airflow 3 crea los DAG pausados.** `12_ejecutar_dag.sh` los despausa antes de lanzar la ejecución.
- **`s3.env` debe ser legible por el usuario `airflow` del contenedor** (uid 50000). `04_crear_claves.sh` aplica `chmod 644`; es una clave de laboratorio dentro de `volumes/`.
- **El `spark-submit` corre desde el scheduler de Airflow** (modo cliente). Hace falta montar `config/spark-defaults.conf` también en los servicios de Airflow, si no el driver usa el endpoint de AWS y Garage responde `403`.
- **El seed tiene 240 filas repartidas en dos fechas** (2026-04-01 y 2026-04-02): cada ejecución trae 120.
- **Los recuentos de `20_ver_lake.sh` salen con `2>/dev/null`**: si una consulta Spark falla, la salida queda vacía en lugar de mostrar el error. Para ver el error, `./10_logs.sh airflow-scheduler`.
- **Destruir al fallar:** `21_e2e.sh` ejecuta `22_destroy.sh` si algún paso falla, así que el entorno no queda levantado tras un error del e2e.
