# Lakehouse con Apache Iceberg: bronze, silver y gold sobre Spark

Laboratorio de la arquitectura **lakehouse**: los datos se guardan como ficheros Parquet, y una capa de tablas **Apache Iceberg** añade lo que un data warehouse ofrece: transacciones, esquema versionado, instantáneas (*snapshots*) y viajes en el tiempo. Todo lo procesa **Apache Spark 4.1.4** en un contenedor efímero.

Todo se ejecuta en **CPU**. Los datos son ficticios y deterministas: los resultados son siempre los mismos.

---

## Arquitectura

```
ficheros CSV (raw)  ──►  bronze (tal cual llega)  ──►  silver (tipos y MERGE)  ──►  gold (agregados)
                                                              │
                                                              ▼
                                              Iceberg: metadatos + Parquet
                                              (catálogo Hadoop en s3://lakehouse/warehouse, en Garage)
```

Las tres capas (bronze, silver y gold) son namespaces del mismo catálogo Iceberg. Los datos y los metadatos de Iceberg se guardan en el bucket `lakehouse` de Garage (almacenamiento S3 compatible). El catálogo es de tipo Hadoop: no es un servidor; guarda un puntero a la versión vigente de cada tabla dentro del propio warehouse.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `garage` | (siempre) | Almacenamiento S3 (Garage v2.6.0). Guarda el bucket `lakehouse` con el warehouse de Iceberg | `3900` (API S3) | `./01_launch.sh` |
| `garage-ui` | (siempre) | Interfaz web de Garage (v0.14.0), sin login en el laboratorio | `127.0.0.1:8090` | `./01_launch.sh` |
| `spark-master` | (siempre) | Master del cluster Spark standalone. Recibe las aplicaciones y muestra su estado | `8180` (UI web en el host; 8080 dentro del contenedor), `7077` (conexión de los trabajos) | `./01_launch.sh` |
| `spark-worker` | (siempre) | Worker que ejecuta las aplicaciones. Se registra en el master | `8181` (UI web en el host; 8081 dentro del contenedor) | `./01_launch.sh` |
| `spark` | `jobs` | Imagen con Spark 4.1.4, Java 21 y el runtime de Iceberg 1.12.0. Se ejecuta bajo demanda, envía cada tarea al master y termina | Ninguno | `./04_cargar_bronze.sh`, `./06_cargar_silver.sh`, `./08_cargar_gold.sh`, `./10_consultas.sh` |

Los servicios `spark-master` y `spark-worker` quedan levantados. El contenedor `spark` es efímero: cada paso lanza uno con `docker compose run`, el trabajo se ejecuta en el worker y el contenedor se elimina al terminar.

La UI del master (http://localhost:8180) muestra en **Running Applications** las aplicaciones en marcha y en **Completed Applications** las terminadas. La del worker está en http://localhost:8181.

Los ficheros de origen se guardan en `./volumes/raw`. Las tablas Iceberg (datos Parquet y metadatos) se guardan en el bucket `lakehouse` de Garage, en la ruta `s3://lakehouse/warehouse`. Los datos de Garage están en `./volumes/garage`; no hay bases de datos.

---

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `volumes/raw` y `volumes/garage`, y genera los secretos de Garage fuera del repositorio. Es idempotente. |
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/lakehouse-iceberg-spark:4.1.4`. Sin él, Compose usa la imagen de Docker Hub. |
| `./00c_subir_imagen.sh` | Sube a Docker Hub la imagen local con ese nombre (requiere `docker login`). |
| `./01_launch.sh` | Levanta el sistema: Garage y Garage UI, crea el bucket y las claves (`02_crear_lago.sh`), y el master y el worker de Spark. No genera datos ni tablas. |
| `./02_crear_lago.sh` | Configura el nodo de Garage, crea el bucket `lakehouse` y dos claves: `practica` (lectura y escritura, la usa Spark; `volumes/garage/practica.env`) y `lector` (solo lectura, la usa `aws.sh`; `volumes/garage/lector.env`). No versionadas. Es idempotente. |
| `./03_generar_datos.sh` | Genera los CSV de origen en `./volumes/raw` (contribuyentes, liquidaciones del día 1 y del día 2). |
| `./04_cargar_bronze.sh` | Tarea Spark de la capa bronze: carga los CSV tal cual llegan (todo como texto). Requiere `./03_generar_datos.sh`. |
| `./05_ver_bronze.sh` | Lee las tablas bronze con Spark y muestra sus filas. Garage UI no abre los Parquet. |
| `./06_cargar_silver.sh` | Tarea Spark de la capa silver: tipos correctos, evolución de esquema, MERGE del día 2 y viaje en el tiempo. Requiere `./04_cargar_bronze.sh`. |
| `./07_ver_silver.sh` | Lee las tablas silver con Spark y muestra sus tipos y filas. |
| `./08_cargar_gold.sh` | Tarea Spark de la capa gold: recaudación mensual por distrito y canal. Requiere `./06_cargar_silver.sh`. |
| `./09_ver_gold.sh` | Lee la tabla gold con Spark y muestra la recaudación mensual ordenada por mes, distrito y canal. |
| `./10_consultas.sh` | Ejecuta `scripts/consultas_lakehouse.sql` sobre el catálogo. |
| `./11_historial_snapshots.sh` | Lista el historial de instantáneas de `silver.liquidaciones` (una por escritura) con `spark-sql`. Sirve para copiar el `snapshot_id` del ejercicio. |
| `./12_solucion.sh` | Solución del ejercicio de la unidad 3: busca la primera instantánea de `silver.liquidaciones` y cuenta sus filas con `VERSION AS OF`. |
| `./13_ps.sh` | Lista las tablas del catálogo y las instantáneas de `silver.liquidaciones`. |
| `./14_logs.sh` | Lista los ficheros del warehouse en el bucket `lakehouse` (metadatos y Parquet por tabla), con `./aws.sh`. |
| `./15_descargar_datos_eustat.sh` | Descarga los históricos de calidad del aire de Euskadi 2024 (ver «Datos de Euskadi»). |
| `./19_e2e.sh` | Prueba de extremo a extremo desde cero (arranque, capas, vistas, solución, comprobaciones y destroy). Su log queda en `evidencias/`. |
| `./20_destroy.sh` | Elimina contenedores y datos (`volumes/`: Garage con el lakehouse y los ficheros de origen). La imagen queda. |

Los scripts van numerados en el orden en que se ejecutan en la demostración y en el ejercicio: `00` a `12`. Los `13` a `15` son de operación o de datos complementarios.

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `scripts/generar_datos.py` | Genera los CSV de origen: el maestro de contribuyentes, 300 liquidaciones del día 1 y 40 filas del día 2 (20 correcciones y 20 liquidaciones nuevas). |
| `scripts/lakehouse_iceberg.py` | Pipeline Spark: carga bronze, tipos en silver, evolución de esquema, MERGE y viaje en el tiempo. |
| `scripts/consultas_lakehouse.sql` | Consultas sobre la capa gold, las instantáneas, los ficheros de `silver.liquidaciones` y el esquema. |
| `config/spark-defaults.conf` | Configura el catálogo `lh` (Iceberg, tipo Hadoop, `s3a://lakehouse/warehouse`) y el acceso S3 a Garage. |
| `config/garage.toml.tpl` | Plantilla de la configuración de Garage. `00_init.sh` la completa con secretos aleatorios. |
| `compose.yaml` | Servicios Garage, Garage UI y Spark. La clave de acceso llega a Spark desde `volumes/garage/practica.env`. |
| `Dockerfile` | Imagen oficial `spark:4.1.4-scala2.13-java21-python3-ubuntu` con el runtime de Iceberg 1.12.0 y el cliente S3A (`hadoop-aws` 3.4.2 y el bundle del SDK 2.29.52), verificados por SHA-1. |

---

## Puesta en marcha

```bash
./00_init.sh               # prepara volumes/ y la configuración de Garage
./01_launch.sh             # levanta Garage, el bucket y Spark
./03_generar_datos.sh      # genera los CSV de origen
./04_cargar_bronze.sh      # capa bronze
./05_ver_bronze.sh         # muestra la capa bronze
./06_cargar_silver.sh      # capa silver
./07_ver_silver.sh         # muestra la capa silver
./08_cargar_gold.sh        # capa gold
./09_ver_gold.sh           # muestra la capa gold
./10_consultas.sh          # consultas sobre gold y sobre las instantáneas
./14_logs.sh               # ficheros del warehouse en s3://lakehouse/warehouse
./20_destroy.sh            # limpieza
```

La primera ejecución descarga la imagen base de Spark y construye la imagen del laboratorio.

---

## Qué demuestra el pipeline

1. **Carga inicial (CTAS):** `bronze` guarda los CSV tal cual llegan; `silver` los convierte a tipos correctos.
2. **Evolución de esquema:** `ALTER TABLE ... ADD COLUMN` añade la columna `canal` sin reescribir los datos.
3. **Carga incremental con MERGE:** actualiza las liquidaciones que ya existen e inserta las nuevas. Cada escritura crea una instantánea.
4. **Viaje en el tiempo:** `VERSION AS OF` lee `silver.liquidaciones` tal como estaba antes del MERGE.

Las instantáneas y los ficheros de cada tabla se ven con `./13_ps.sh` y con `scripts/consultas_lakehouse.sql` (`./10_consultas.sh`).

---

## Conceptos que demuestra

- **Formato abierto:** los datos están en Parquet. Cualquier motor que entienda Iceberg puede leerlos.
- **Capas bronze, silver y gold:** cada capa guarda el dato en un estado más limpio o más agregado. Bronze conserva el origen.
- **Esquema versionado:** Iceberg registra los cambios de esquema sin reescribir los ficheros de datos.
- **Instantáneas:** cada escritura crea una versión consultable. Así se audita qué se cargó y cuándo.
- **Catálogo:** el catálogo dice qué tablas existen y dónde están sus metadatos. Aquí es un catálogo Hadoop sin servicio: los metadatos viven en el bucket de Garage; en producción suele ser un servicio (REST, Hive o similar).

---

## Ejercicio (unidad 3)

1. Con el ejemplo levantado, localice en `silver.liquidaciones.snapshots` el `snapshot_id` de la primera escritura.
2. Cuente las filas de esa versión con `VERSION AS OF` y compárelas con las filas actuales.
3. Historial de instantáneas: `./11_historial_snapshots.sh`. Solución: `./12_solucion.sh`. El `snapshot_id` cambia en cada ejecución, por eso se busca en lugar de fijarlo.

Resultado esperado: 300 filas en la primera versión y 320 filas actuales.


## Problemas conocidos

- **Avisos `version-hint.text` en el log (no son fallos):** al crear cada tabla, Iceberg comprueba si ya existe leyendo `metadata/version-hint.text`. Como la tabla aún no existe, el fichero no está y se registra un `WARN` con traza `FileNotFoundException`, dos veces por tabla. El pipeline termina bien. **Identificado y no es un fallo real.**
- **`Unable to load native-hadoop library`:** Hadoop usa las clases en Java porque no encuentra la librería nativa en el contenedor. No afecta al resultado. **Identificado y no es un fallo real.**

- El catálogo Hadoop es de un solo escritor. Sobre S3 los renombrados de ficheros no son atómicos, así que no sirve para varios motores escribiendo a la vez; para eso se usa un catálogo REST como el del ejemplo `63`.
- El laboratorio no incluye compactación de ficheros pequeños ni expiración de instantáneas. Con muchas cargas, `silver.liquidaciones.files` crece.
- Si `./04_cargar_bronze.sh` se ejecuta sin haber lanzado antes `./03_generar_datos.sh`, faltan los CSV de origen en `volumes/raw` y el script lo indica sin lanzar Spark. Cada capa comprueba que la anterior exista y avisa si no.
- Los ejecutores de Spark necesitan la clave de Garage en su entorno. Si se cambia `volumes/garage/practica.env`, hay que recrear `spark-worker` con `docker compose -p lakehouse_iceberg up -d spark-worker`.
- La imagen se descarga de Docker Hub (`pepesan/lakehouse-iceberg-spark:4.1.4`) en la primera ejecución. Para construirla en local: `./00b_construir_imagen.sh`.

---

## Datos de Euskadi (calidad del aire 2024)

Los datos oficiales de Open Data Euskadi (licencia CC BY) están en `datos/eustat-calidad-aire-2024/`:

| Fichero | Dónde está | Qué contiene |
|---|---|---|
| `estaciones.csv`, `estaciones.json` | en el repositorio | 62 estaciones: nombre, provincia, municipio y coordenadas |
| `index.json` | en el repositorio | índice de 186 ficheros JSON horarios, uno por estación |
| `datos_historicos_csv.zip` (≈8 MB) | no versionado, lo baja `./15_descargar_datos_eustat.sh` | datos históricos 2024 en CSV |
| `datos_historicos_indice_csv.zip` (≈10,7 MB) | no versionado, lo baja `./15_descargar_datos_eustat.sh` | índice de calidad del aire 2024 en CSV |

Los ZIP pesan más de 2 MB, por eso no se suben al repositorio. `./15_descargar_datos_eustat.sh` los descarga y comprueba su tamaño y su SHA-256.

Fuente: https://opendata.euskadi.eus/catalogo/-/calidad-aire-en-euskadi-2024/ (comprobada el 2026-12-07).
