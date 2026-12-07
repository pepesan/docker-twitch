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
                                              (catálogo Hadoop en ./volumes/warehouse)
```

Las tres capas (bronze, silver y gold) son namespaces del mismo catálogo Iceberg. El catálogo es de tipo Hadoop: guarda los metadatos en el propio sistema de ficheros, sin servicio externo.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `spark-master` | (siempre) | Master del cluster Spark standalone. Recibe las aplicaciones y muestra su estado | `8080` (UI web), `7077` (conexión de los trabajos) | `./01_launch.sh` |
| `spark-worker` | (siempre) | Worker que ejecuta las aplicaciones. Se registra en el master | `8081` (UI web) | `./01_launch.sh` |
| `spark` | `jobs` | Imagen con Spark 4.1.4, Java 21 y el runtime de Iceberg 1.12.0. Se ejecuta bajo demanda, envía el trabajo al master y termina | Ninguno | `./01_launch.sh`, `./04_cargar_lakehouse.sh`, `./05_consultas.sh` |

Los servicios `spark-master` y `spark-worker` quedan levantados. El contenedor `spark` es efímero: cada paso lanza uno con `docker compose run`, el trabajo se ejecuta en el worker y el contenedor se elimina al terminar.

La UI del master (http://localhost:8080) muestra en **Running Applications** las aplicaciones en marcha y en **Completed Applications** las terminadas. La del worker está en http://localhost:8081.

Los datos se guardan en `./volumes/raw` (ficheros de origen) y `./volumes/warehouse` (tablas Iceberg). Son directorios locales del proyecto, no bases de datos.

---

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `volumes/raw` y `volumes/warehouse`. Es idempotente. |
| `./01_launch.sh` | Prepara los directorios, levanta el master y el worker de Spark, construye la imagen, genera los ficheros de origen y construye el lakehouse. |
| `./02_ps.sh` | Lista las tablas del catálogo y las instantáneas de `silver.liquidaciones`. |
| `./03_logs.sh` | Muestra el árbol de ficheros del warehouse (metadatos y Parquet por tabla). |
| `./04_cargar_lakehouse.sh` | Solo reconstruye el lakehouse, sin regenerar los ficheros de origen. |
| `./05_consultas.sh` | Ejecuta `scripts/consultas_lakehouse.sql` sobre el catálogo. |
| `./07_solucion.sh` | Solución del ejercicio de la unidad 3: busca la primera instantánea de `silver.liquidaciones` y cuenta sus filas con `VERSION AS OF`. |
| `./19_e2e.sh` | Prueba de extremo a extremo desde cero (arranque, solución, comprobaciones y destroy). Su log queda en `evidencias/`. |
| `./20_destroy.sh` | Elimina contenedores y datos (`volumes/`). La imagen queda. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `scripts/generar_datos.py` | Genera los CSV de origen: el maestro de contribuyentes, 300 liquidaciones del día 1 y 40 filas del día 2 (20 correcciones y 20 liquidaciones nuevas). |
| `scripts/lakehouse_iceberg.py` | Pipeline Spark: carga bronze, tipos en silver, evolución de esquema, MERGE y viaje en el tiempo. |
| `scripts/consultas_lakehouse.sql` | Consultas sobre la capa gold, las instantáneas, los ficheros de `silver.liquidaciones` y el esquema. |
| `config/spark-defaults.conf` | Configura el catálogo `lh` (Iceberg, tipo Hadoop, `file:///warehouse`). |
| `Dockerfile` | Imagen oficial `spark:4.1.4-scala2.13-java21-python3-ubuntu` con el runtime de Iceberg 1.12.0, verificado por SHA-1. |

---

## Puesta en marcha

```bash
./01_launch.sh      # construye, genera datos y construye el lakehouse
./05_consultas.sh   # consultas sobre gold y sobre las instantáneas
./03_logs.sh        # árbol de ficheros del warehouse
./20_destroy.sh     # limpieza
```

La primera ejecución descarga la imagen base de Spark y construye la imagen del laboratorio.

---

## Qué demuestra el pipeline

1. **Carga inicial (CTAS):** `bronze` guarda los CSV tal cual llegan; `silver` los convierte a tipos correctos.
2. **Evolución de esquema:** `ALTER TABLE ... ADD COLUMN` añade la columna `canal` sin reescribir los datos.
3. **Carga incremental con MERGE:** actualiza las liquidaciones que ya existen e inserta las nuevas. Cada escritura crea una instantánea.
4. **Viaje en el tiempo:** `VERSION AS OF` lee `silver.liquidaciones` tal como estaba antes del MERGE.

Las instantáneas y los ficheros de cada tabla se ven con `./02_ps.sh` y con `scripts/consultas_lakehouse.sql`.

---

## Conceptos que demuestra

- **Formato abierto:** los datos están en Parquet. Cualquier motor que entienda Iceberg puede leerlos.
- **Capas bronze, silver y gold:** cada capa guarda el dato en un estado más limpio o más agregado. Bronze conserva el origen.
- **Esquema versionado:** Iceberg registra los cambios de esquema sin reescribir los ficheros de datos.
- **Instantáneas:** cada escritura crea una versión consultable. Así se audita qué se cargó y cuándo.
- **Catálogo:** el catálogo dice qué tablas existen y dónde están sus metadatos. Aquí es un catálogo Hadoop local; en producción suele ser un servicio (REST, Hive o similar).

---

## Ejercicio (unidad 3)

1. Con el ejemplo levantado, localice en `silver.liquidaciones.snapshots` el `snapshot_id` de la primera escritura.
2. Cuente las filas de esa versión con `VERSION AS OF` y compárelas con las filas actuales.
3. Solución: `./07_solucion.sh`. El `snapshot_id` cambia en cada ejecución, por eso se busca en lugar de fijarlo.

Resultado esperado: 300 filas en la primera versión y 320 filas actuales.


## Problemas conocidos

- El catálogo Hadoop es local y de un solo escritor. No sirve para varios motores escribiendo a la vez; para eso se usa un catálogo REST como el del ejemplo `63`.
- El laboratorio no incluye compactación de ficheros pequeños ni expiración de instantáneas. Con muchas cargas, `silver.liquidaciones.files` crece.
- Si `./04_cargar_lakehouse.sh` se ejecuta sin haber lanzado antes `./01_launch.sh`, faltan los CSV de origen en `volumes/raw` y el pipeline falla.
- El primer `docker compose run` con `--build` tarda por la descarga de la imagen base.

---

## Datos de Euskadi (calidad del aire 2024)

Los datos oficiales de Open Data Euskadi (licencia CC BY) están en `datos/eustat-calidad-aire-2024/`:

| Fichero | Dónde está | Qué contiene |
|---|---|---|
| `estaciones.csv`, `estaciones.json` | en el repositorio | 62 estaciones: nombre, provincia, municipio y coordenadas |
| `index.json` | en el repositorio | índice de 186 ficheros JSON horarios, uno por estación |
| `datos_historicos_csv.zip` (≈8 MB) | no versionado, lo baja `./06_descargar_datos_eustat.sh` | datos históricos 2024 en CSV |
| `datos_historicos_indice_csv.zip` (≈10,7 MB) | no versionado, lo baja `./06_descargar_datos_eustat.sh` | índice de calidad del aire 2024 en CSV |

Los ZIP pesan más de 2 MB, por eso no se suben al repositorio. `./06_descargar_datos_eustat.sh` los descarga y comprueba su tamaño y su SHA-256.

Fuente: https://opendata.euskadi.eus/catalogo/-/calidad-aire-en-euskadi-2024/ (comprobada el 2026-12-07).
