# Lakehouse con Delta Lake: bronze, silver y gold sobre Spark

Laboratorio de la arquitectura **lakehouse** con **Delta Lake**: las tablas se guardan como ficheros Parquet con un
registro de transacciones (`_delta_log`) que permite MERGE, evolución de esquema y viajes en el tiempo. Todo lo procesa
**Apache Spark 4.2.0** en un cluster standalone de Docker Compose.

Mismo caso que los ejemplos 60 (Iceberg) y 72 (Hudi): un ayuntamiento ficticio con tributos, liquidaciones y
contribuyentes. Todo se ejecuta en **CPU**. Los datos son ficticios y deterministas: los resultados son siempre los mismos.

---

## Arquitectura

```
ficheros CSV (raw)  ──►  bronze (tal cual llega)  ──►  silver (tipos y MERGE)  ──►  gold (agregados)
                                                              │
                                                              ▼
                                         Delta Lake: _delta_log + Parquet
                                         (tablas identificadas por su ruta en s3://lakehouse/warehouse, en Garage)
```

Delta no usa catálogo en este ejemplo: cada tabla se referencia por su ruta con la sintaxis ``delta.`s3a://ruta` ``.
El `spark_catalog` de la sesión está configurado con `DeltaCatalog` (ver `config/spark-defaults.conf`), así que
las consultas por ruta funcionan con `spark-sql` sin registrar nada.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `spark-master` | (siempre) | Master del cluster Spark standalone. Recibe las aplicaciones y muestra su estado | `8090` (UI web), `7078` (publicado; los trabajos usan `spark://spark-master:7077` dentro de la red) | `./03_arrancar_spark.sh` |
| `spark-worker` | (siempre) | Worker que ejecuta las aplicaciones. Se registra en el master | `8091` (UI web) | `./03_arrancar_spark.sh` |
| `spark` | `jobs` | Contenedor efímero con `spark-submit` y `spark-sql`. Se lanza con `run --rm` para cada trabajo | ninguno | `./05_cargar_bronze.sh, ./07_cargar_silver.sh y ./09_cargar_gold.sh`, `./11_consultas.sh`, `./12_solucion.sh` |
| `garage` | (siempre) | Almacenamiento S3 (Garage v2.6.0). Guarda el bucket `lakehouse` con las tablas Delta | `3900` (API S3) | `./01_arrancar_garage.sh` |
| `garage-ui` | (siempre) | Interfaz web de Garage (v0.14.0), sin login en el laboratorio | `127.0.0.1:8092` | `./01_arrancar_garage.sh` |

La UI del master (http://localhost:8090) muestra en **Running Applications** las aplicaciones en marcha y en **Completed Applications** las terminadas. La del worker está en http://localhost:8091. Garage UI está en http://localhost:8092.

Dentro de la red de Compose, los trabajos se conectan a `spark://spark-master:7077`. Los puertos publicados solo sirven para el host.

Credenciales: las interfaces web de Spark no piden contraseña. Garage UI tampoco en este laboratorio. La clave de acceso a Garage la crea `./02_crear_lago.sh` en `volumes/garage/` (no versionada); Spark la usa para escribir, y `./aws.sh` la usa en modo solo lectura.

---

## Versiones

| Componente | Versión | Motivo |
|---|---|---|
| Imagen base | `spark:4.2.0-scala2.13-java25-python3-ubuntu` | Spark 4.2.0 con Java 25, la combinación que usa Delta 4.4.0. |
| Delta Lake | 4.4.0 (`delta-spark_2.13` y `delta-storage`) | Última versión publicada para Spark 4.2. Se añaden a `/opt/spark/jars/` con su SHA-1 comprobado en el Dockerfile. |
| `hadoop-aws` | 3.5.0 | Cliente S3A del Hadoop 3.5.0 que trae Spark 4.2.0. Para escribir en Garage. SHA-1 comprobado en el Dockerfile. |
| Bundle del SDK de AWS | 2.35.4 | El que declara `hadoop-aws` 3.5.0 (`aws-java-sdk-v2.version`). SHA-1 comprobado en el Dockerfile. |

Delta 4.1.0 no funciona con `spark:4.1.4`: falla con `NoClassDefFoundError: IgnoreCachedData`. Por eso este ejemplo usa Spark 4.2.0.
El ejemplo 72 (Hudi) usa Spark 4.1.4 porque el bundle de Hudi 1.2.1 solo existe para Spark 4.1.

---

## Arranque

```bash
./00_init.sh         # crea volumes/raw y la configuración de Garage (volumes/garage)
# ./00b_construir_imagen.sh  # opcional: construye la imagen en local (si no, se descarga de Docker Hub)
./01_arrancar_garage.sh    # levanta Garage y Garage UI
./02_crear_lago.sh         # crea el nodo, las claves y el bucket lakehouse
./03_arrancar_spark.sh     # levanta el master y el worker de Spark
./04_generar_datos.sh      # genera los CSV de origen en volumes/raw
./05_cargar_bronze.sh      # carga la capa bronze (tarea Spark)
./06_ver_bronze.sh         # muestra la capa bronze (Parquet no visible en Garage UI)
./07_cargar_silver.sh      # carga la capa silver: tipos, MERGE y viaje en el tiempo
./08_ver_silver.sh         # muestra la capa silver, con canal_pago
./09_cargar_gold.sh        # carga la capa gold: recaudación mensual
./10_ver_gold.sh           # muestra la capa gold
./11_consultas.sh          # consultas sobre gold, historial y esquema de silver
./12_solucion.sh           # solución del ejercicio: viaje en el tiempo
./13_registro_delta.sh     # ficheros de _delta_log y acciones add/remove de la última versión
./14_optimizar.sh          # compactación con OPTIMIZE
./20_destroy.sh      # elimina contenedores y datos
```

Cada paso lo ejecuta un script propio: `01_arrancar_garage.sh` levanta Garage, `02_crear_lago.sh` crea el bucket `lakehouse` y sus claves, y `03_arrancar_spark.sh` levanta el cluster Spark. `04_generar_datos.sh` crea los CSV de origen en `volumes/raw`. Los scripts `05`, `07` y `09` cargan cada capa con su tarea Spark, y `06`, `08` y `10` la muestran por pantalla porque el Parquet no se puede abrir desde Garage UI, en s3://lakehouse/warehouse, en este orden:

1. **Bronze**: los ficheros CSV tal cual llegan, con todas las columnas como texto, en Parquet.
2. **Silver, carga inicial** (día 1): tipos correctos en una tabla Delta. Es la versión 0 de la tabla.
3. **Evolución de esquema**: `ALTER TABLE ... ADD COLUMNS (canal_pago STRING)`. No reescribe los datos.
4. **Silver, carga incremental** (día 2): `MERGE INTO` con `WHEN MATCHED THEN UPDATE SET *` y `WHEN NOT MATCHED THEN INSERT *`.
5. **Gold**: recaudación mensual por distrito y canal de pago.
6. **Viaje en el tiempo**: `SELECT COUNT(*) ... VERSION AS OF 0` sobre silver.

---

## Inspección del registro de Delta

| Script | Función |
|---|---|
| `./02_crear_lago.sh` | Crea el nodo y el bucket `lakehouse` de Garage, y las claves `practica` (escritura, para Spark) y `lector` (solo lectura, para `aws.sh`). Se ejecuta después de `./01_arrancar_garage.sh`. |
| `./13_registro_delta.sh [versión]` | Lista los ficheros de `_delta_log` de `silver.liquidaciones` y las acciones `add` (fichero que entra) y `remove` (fichero que sale) de una versión. Sin argumento, la última. |
| `./14_optimizar.sh` | Ejecuta `OPTIMIZE` sobre `silver.liquidaciones` y muestra los ficheros activos antes y después. |
| `./aws.sh` | AWS CLI en Docker con la clave de solo lectura. Ejemplo: `./aws.sh s3 ls s3://lakehouse/warehouse/ --recursive`. |

## Consultas y solución del ejercicio

- `11_consultas.sh`: tres consultas con título: las primeras 20 filas de gold, el historial de silver (`DESCRIBE HISTORY`, con versión, fecha y operación) y el esquema actual de silver.
- `12_solucion.sh`: solución del viaje en el tiempo. Compara las filas de la versión 0 (300) con las actuales (320).

---

## Validación

```bash
./19_e2e.sh
```

Arranca el lakehouse desde cero, comprueba que el master y el worker responden, que silver tiene 320 filas actuales y 300 en la versión 0, que gold tiene filas y que el historial registra la operación `MERGE`. Al final destruye el ejemplo. Los logs quedan en `evidencias/` (ignorado por git).

---

## Problemas conocidos

- Si los puertos `7078`, `8090` u `8091` están ocupados por otro proyecto, `03_arrancar_spark.sh` falla al levantar el master o el worker. Hay que parar ese proyecto antes.
- `volumes/` es un directorio de datos del contenedor. Si se borra a mano, los ficheros pueden seguir siendo de root; usar `./20_destroy.sh`.
