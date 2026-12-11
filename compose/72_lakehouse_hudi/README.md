# Lakehouse con Apache Hudi: bronze, silver y gold sobre Spark

Laboratorio de la arquitectura **lakehouse** con **Apache Hudi**: las tablas se guardan como ficheros Parquet con un
registro de cambios (*timeline*) que permite upserts, evolución de esquema y viajes en el tiempo. Todo lo procesa
**Apache Spark 4.1.4** en un cluster standalone de Docker Compose.

Mismo caso que los ejemplos 60 (Iceberg) y 70 (Delta): un ayuntamiento ficticio con tributos, liquidaciones y
contribuyentes. Todo se ejecuta en **CPU**. Los datos son ficticios y deterministas: los resultados son siempre los mismos.

---

## Arquitectura

```
ficheros CSV (raw)  ──►  bronze (tal cual llega)  ──►  silver (tipos y upsert)  ──►  gold (agregados)
                                                              │
                                                              ▼
                                         Hudi: timeline (.hoodie/) + Parquet
                                         (tablas identificadas por su ruta en s3://lakehouse/warehouse, en Garage)
```

Hudi no usa catálogo en este ejemplo: cada tabla se lee y se escribe por su *basePath* (la carpeta de la tabla).
Las consultas registran una vista temporal a partir de esa ruta, igual que con una tabla externa.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `spark-master` | (siempre) | Master del cluster Spark standalone. Recibe las aplicaciones y muestra su estado | `8180` (UI web en el host; 8080 dentro del contenedor), `7077` (conexión de los trabajos) | `./05_arrancar_spark.sh` |
| `spark-worker` | (siempre) | Worker que ejecuta las aplicaciones. Se registra en el master | `8181` (UI web en el host; 8081 dentro del contenedor) | `./05_arrancar_spark.sh` |
| `spark` | `jobs` | Contenedor efímero con `spark-submit` y `pyspark`. Se lanza con `run --rm` para cada trabajo | ninguno | `./06_generar_datos.sh`, `./07_cargar_bronze.sh`, `./08_ver_bronze.sh`, `./09_cargar_silver.sh`, `./10_ver_silver.sh`, `./11_cargar_gold.sh`, `./12_ver_gold.sh`, `./13_consultas.sh`, `./14_solucion.sh` |
| `garage` | (siempre) | Almacenamiento S3 (Garage v2.6.0). Guarda el bucket `lakehouse` con las tablas Hudi | `3910` (API S3) | `./01_arrancar_garage.sh` |
| `garage-ui` | (siempre) | Interfaz web de Garage (v0.14.0), sin login en el laboratorio | `127.0.0.1:8093` | `./01_arrancar_garage.sh` |

La UI del master (http://localhost:8180) muestra en **Running Applications** las aplicaciones en marcha y en **Completed Applications** las terminadas. La del worker está en http://localhost:8181.

Credenciales: no hay. Son interfaces de solo lectura.

---

## Versiones

| Componente | Versión | Motivo |
|---|---|---|
| Imagen base | `spark:4.1.4-scala2.13-java21-python3-ubuntu` | El bundle de Hudi 1.2.1 que hay en Maven Central es para Spark 4.1 (`hudi-spark4.1-bundle_2.13`). No hay bundle para Spark 4.2. |
| Apache Hudi | 1.2.1 (`hudi-spark4.1-bundle_2.13`) | Último bundle publicado para Spark 4.1. Se añade a `/opt/spark/jars/` con su SHA-1 comprobado en el Dockerfile. |

El ejemplo 70 (Delta) usa Spark 4.2.0 con Java 25, porque Delta 4.4.0 es la versión que se publica para Spark 4.2. Los dos ejemplos usan puertos distintos en el host (70: 8090, 7078 y 8091), así que pueden estar arrancados a la vez.

---

## Arranque

```bash
./00_init.sh                # crea volumes/ y genera la configuración de Garage y de Garage UI
# ./00b_construir_imagen.sh  # opcional: construye la imagen en local (si no, se descarga de Docker Hub)
./01_arrancar_garage.sh    # levanta Garage y su UI
./02_crear_nodo.sh         # asigna el rol de almacenamiento del nodo
./03_crear_claves.sh       # crea las claves de acceso practica y lector
./04_crear_bucket.sh       # crea el bucket lakehouse y sus permisos
./05_arrancar_spark.sh     # levanta el master y el worker de Spark
./06_generar_datos.sh      # genera los CSV de origen en volumes/raw
./07_cargar_bronze.sh      # carga la capa bronze (tarea Spark)
./08_ver_bronze.sh         # muestra la capa bronze (Parquet no visible en Garage UI)
./09_cargar_silver.sh      # carga la capa silver: tipos, upsert y viaje en el tiempo
./10_ver_silver.sh         # muestra la capa silver, con canal_pago
./11_cargar_gold.sh        # carga la capa gold
./12_ver_gold.sh           # muestra la capa gold
./13_consultas.sh          # consultas sobre gold y el timeline de silver
./14_solucion.sh           # solución del ejercicio
./15_registro_hudi.sh      # ficheros escritos por cada commit
./20_destroy.sh      # elimina contenedores y datos
```

Cada paso lo ejecuta un script propio. `01_arrancar_garage.sh` levanta Garage, `02_crear_nodo.sh`, `03_crear_claves.sh` y `04_crear_bucket.sh` configuran el nodo, las claves y el bucket `lakehouse`, y `05_arrancar_spark.sh` levanta el cluster Spark. `06_generar_datos.sh` crea los CSV de origen. Los scripts `07`, `09` y `11` cargan cada capa en s3://lakehouse/warehouse, en este orden, y `08`, `10` y `12` la muestran por pantalla porque el Parquet y los ficheros de Hudi no se pueden abrir desde Garage UI:

1. **Bronze**: los ficheros CSV tal cual llegan, con todas las columnas como texto, en Parquet.
2. **Silver, carga inicial** (día 1): tipos correctos y una tabla Hudi con `liquidacion_id` como clave de registro. Es el primer commit del timeline.
3. **Silver, carga incremental** (día 2): un `upsert` con `mode("append")` y la opción `hoodie.datasource.write.operation=upsert`. El día 2 trae la columna nueva `canal_pago`; con `hoodie.datasource.write.reconcile.schema=true` Hudi añade la columna a la tabla al escribir.
4. **Gold**: recaudación mensual por distrito y canal de pago. Su clave de registro es la concatenación `mes|distrito|canal_pago`.
5. **Viaje en el tiempo**: lectura de silver con la opción `as.of.instant` en el instante del commit inicial.

---

## Diferencias con Iceberg y Delta

- Hudi no tiene `ALTER TABLE ... ADD COLUMNS` ni `MERGE INTO` en este ejemplo. La evolución de esquema se hace al escribir (`reconcile.schema`) y el upsert es una escritura con `operation=upsert`.
- El historial es el **timeline** de la carpeta `.hoodie/timeline/`. Cada escritura completada deja un fichero `<instante_inicio>_<instante_fin>.commit` (o `replacecommit` si se reescribe la tabla). `17_ps.sh` y `13_consultas.sh` lo listan.
- Los ficheros `.commit.requested` e `.inflight` son escrituras en curso o pendientes, no versiones completadas. Por eso el script solo cuenta los `.commit`.
- Con `timeline.layout.version=2` (el que crea Hudi 1.2.1), el timeline está en `.hoodie/timeline/`, no en `.hoodie/`. Leer `.hoodie/` directamente no encuentra los commits.

---

## Consultas y solución del ejercicio

- `13_consultas.sh`: muestra las primeras 20 filas de gold, el número de filas, los commits del timeline y el esquema actual de silver.
- `14_solucion.sh`: solución del viaje en el tiempo. Compara las filas del commit inicial (300) con las actuales (320).

---

## Validación

```bash
./19_e2e.sh
```

Arranca el lakehouse desde cero, comprueba que el master y el worker responden, que silver tiene 320 filas actuales y 300 en la primera versión, que gold tiene 130 filas de recaudación mensual y que el timeline tiene al menos dos commits. Al final destruye el ejemplo.

---

## Problemas conocidos

- Si los puertos `7077`, `8180` u `8181` están ocupados por otro proyecto, `05_arrancar_spark.sh` falla al levantar el master o el worker. Hay que parar ese proyecto antes.
- `volumes/` es un directorio de datos del contenedor. Si se borra a mano, los ficheros pueden seguir siendo de root; usar `./20_destroy.sh`.
