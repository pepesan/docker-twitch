# Arquitectura híbrida: lago, streaming y data warehouse

Laboratorio de una arquitectura **híbrida**: un **lakehouse** (datos en ficheros abiertos sobre almacenamiento de objetos, con tablas Iceberg), un **flujo de eventos** (Kafka) y un **data warehouse** (PostgreSQL) que recibe la capa de servicio. Los datos llegan por lotes (CRM y ventanilla) y por eventos (pagos web), se combinan en el lago y se exportan al DW para el análisis.

Todo se ejecuta en **CPU**. Los datos son ficticios y deterministas: los resultados son siempre los mismos.

---

## Arquitectura

```
Lotes (padrón, ventanilla)                 Streaming (pagos web)
generar_batch.py ─► CSV             generar_eventos.py ─► Kafka (topic pagos_web)
        │                                                        │ kafka-console-consumer
        ▼                                                        ▼
  ┌─────────────────────── Lakehouse ───────────────────────────────────────────┐
  │ Spark 4.1.4 + Iceberg 1.12.0  ──► catálogo Nessie (REST /iceberg)           │
  │   bronze ─► silver ─► gold      tablas Iceberg en el bucket "lakehouse"     │
  │                                 de Garage (S3 compatible)                   │
  └─────────────────────────────────────────────┬───────────────────────────────┘
                                                │ export CSV de gold
                                                ▼
                                   PostgreSQL 19: dw_ayuntamiento (dw.fact_recaudacion_diaria)
```

- **Bronze:** datos tal cual llegan. Los eventos web se cargan con MERGE por `event_id`, así que re-enviar un evento no lo duplica.
- **Silver:** tipos correctos, contribuyentes y pagos de ventanilla y web unificados con su canal.
- **Gold:** recaudación diaria por fecha, distrito y canal.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `garage` | Predeterminado | Almacenamiento S3 del lago (Garage v2.6.0) | `3920` (API S3) | `./01_levantar_servicios.sh` |
| `garage-ui` | Predeterminado | Consola web de Garage (Garage UI v0.14.0) | `127.0.0.1:8091` | `./01_levantar_servicios.sh` |
| `kafka-ui` | Predeterminado | Consola web de Kafka (Redpanda Console v3.15.0) | `127.0.0.1:8093` | `./01_levantar_servicios.sh` |
| `nessie` | Predeterminado | Catálogo Iceberg REST (Nessie 0.110.1) | `19120` | `./01_levantar_servicios.sh` |
| `kafka` | Predeterminado | Streaming en modo KRaft (Kafka 4.2.0) | `9092` | `./01_levantar_servicios.sh` |
| `dw_postgres` | Predeterminado | Data warehouse (PostgreSQL 19.0) | `5443` | `./01_levantar_servicios.sh` |
| `spark` | `jobs` | Spark 4.1.4 con Iceberg 1.12.0 y entorno Python (uv); se ejecuta bajo demanda | Ninguno | `./07_lakehouse_hibrido.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `volumes/` y genera la configuración de Garage con secretos aleatorios. Es idempotente. |
| `./01_levantar_servicios.sh` | Levanta Garage, Kafka y el DW, y después Nessie y las consolas web. Requiere `./00_init.sh`. |
| `./02_preparar_garage.sh` | Prepara Garage: layout de un nodo, clave de laboratorio y bucket `lakehouse`. |
| `./03_esperar_nessie.sh` | Espera a que el catálogo Nessie responda. Falla si no responde en 2 minutos. |
| `./18_construir_spark.sh` | Construye la imagen de Spark que usan los pasos 04, 05, 07, 08 y 11. Es opcional. |
| `./04_generar_batch.sh` | Genera las fuentes por lotes y las publica como `lh.landing.contribuyentes` y `lh.landing.pagos_ventanilla` (Iceberg en Nessie, versionadas). |
| `./05_productor_kafka.sh [inicio] [cantidad]` | Envía eventos web al topic `pagos_web` (por defecto, 200 desde el índice 0). |
| `./06_consumir_kafka.sh` | Vuelca el topic a `volumes/landing/eventos/pagos_web.jsonl` y lo publica como `lh.landing.eventos_web`. |
| `./07_lakehouse_hibrido.sh` | Pipeline Spark: bronze (desde `lh.landing`), silver, gold y exportación a CSV. |
| `./08_cargar_dw.sh` | Carga completa de gold en el DW dentro de una transacción. |
| `./09_consultas.sh` | Consultas analíticas sobre el DW. |
| `./10_simular_eventos_nuevos.sh [inicio]` | Llegan 50 eventos nuevos (por defecto desde el 250): el MERGE añade solo esos y se recalcula todo. |
| `./11_historial_snapshots.sh` | Instantánea vigente de cada tabla del lago. |
| `./12_ps.sh` | Estado de los contenedores. |
| `./13_logs.sh [servicio]` | Logs en vivo. |
| `./19_e2e.sh [--mantener]` | Validación de extremo a extremo: entorno desde cero, scripts 00 a 12 y comprobaciones de cada capa. Con `--mantener` deja el entorno levantado. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y `volumes/` (datos del lago, Kafka y DW). |

### Ficheros específicos del ejemplo (`scripts/` y `config/`)

| Fichero | Función |
|---|---|
| `scripts/garage_setup.sh` | Layout de un nodo, clave de laboratorio y bucket `lakehouse`. |
| `scripts/generar_batch.py` | Contribuyentes (30) y pagos de ventanilla (200) en CSV. |
| `scripts/generar_eventos.py` | Eventos web en JSON Lines, uno por línea. |
| `scripts/lakehouse_hibrido.py` | Pipeline bronze, silver y gold con Iceberg, MERGE y exportación. |
| `scripts/cargar_dw.py` | Carga de gold en PostgreSQL (psycopg). |
| `scripts/historial_snapshots.py` | Lectura de la instantánea vigente de cada tabla. |
| `scripts/consultas_dw.sql` | Consultas analíticas sobre `dw.fact_recaudacion_diaria`. |
| `config/garage/garage.toml.tpl` | Plantilla de configuración de Garage. |
| `config/postgres/01_dw_schema.sql` | Esquema del DW. Se ejecuta en el primer arranque. |
| `Dockerfile.spark` | Spark 4.1.4 con Iceberg 1.12.0 (runtime y bundle AWS, verificados por SHA-1) y uv. |
| `requirements.txt` | Dependencias Python del entorno (`psycopg[binary]==3.3.9`), instaladas con uv. |

---

## Acceso desde el host

| Uso | Dirección |
|---|---|
| Garage UI (consola web) | `http://localhost:8091`, sin login en el laboratorio |
| Garage (API S3) | `http://localhost:3920`, bucket `lakehouse`, clave en `.env` (`GARAGE_KEY_ID`) |
| Nessie (catálogo REST) | `http://localhost:19120/iceberg/v1/config?warehouse=lab` |
| Kafka | `localhost:9092`, topic `pagos_web` |
| Kafka UI (consola web) | `http://localhost:8093`, sin login en el laboratorio |
| PostgreSQL (DW) | `localhost:5443`, base `dw_ayuntamiento`, usuario `dw`, contraseña `dw` |

Desde la red de Compose los hosts son `garage:3900`, `nessie:19120`, `kafka:29092` y `dw_postgres:5432`.

Las credenciales son las predeterminadas del laboratorio. Las credenciales de Garage (`GARAGE_KEY_ID` y `GARAGE_KEY_SECRET`) y el `rpc_secret` se generan en `00_init.sh` y quedan en `.env` y `volumes/`, que no se versionan.

---

## Puesta en marcha

```bash
./00_init.sh                      # configuración y credenciales de laboratorio, una vez
./18_construir_spark.sh           # opcional: construye la imagen de Spark en local
./01_levantar_servicios.sh       # servicios (Garage, Kafka, DW, Nessie y consolas)
./02_preparar_garage.sh          # layout, clave y bucket lakehouse
./03_esperar_nessie.sh           # espera al catálogo
./04_generar_batch.sh            # fuentes por lotes
./05_productor_kafka.sh 0 200     # 200 eventos web al topic pagos_web
./06_consumir_kafka.sh            # volcado del topic al landing
./07_lakehouse_hibrido.sh         # bronze, silver y gold en Iceberg
./08_cargar_dw.sh                 # carga de gold en el DW
./09_consultas.sh                 # consultas sobre el DW
./10_simular_eventos_nuevos.sh    # llegan 50 eventos web nuevos
./11_historial_snapshots.sh       # instantánea vigente de las tablas
./20_destroy.sh                   # limpieza completa
```

Cada paso requiere los anteriores; el orden es el de la lista. `./19_e2e.sh` ejecuta la secuencia completa y comprueba los resultados.

Resultado esperado tras los pasos 00 a 08: 200 eventos en bronze, 400 pagos en silver, 210 filas en gold y 400 pagos en el DW (importe total 86.420,00). Tras `10_simular_eventos_nuevos.sh` (50 eventos nuevos, del 250 al 299): 250 eventos en bronze, 450 pagos en silver y 450 pagos en el DW (importe total 98.100,00). Las filas de gold siguen en 210 en esta ejecución.

---

## Conceptos que demuestra

- **Lakehouse frente a DW:** los datos del lago están en ficheros abiertos (Parquet) con metadatos Iceberg; el DW guarda solo la capa de servicio.
- **Catálogo:** Nessie expone las tablas por la API REST de Iceberg, así que Spark no conoce la ruta física de cada tabla.
- **Lotes y streaming en el mismo lago:** bronze recibe ambas fuentes; silver las unifica con su canal.
- **Carga incremental idempotente:** el MERGE por `event_id` añade solo los eventos nuevos, aunque se reenvíen.
- **Exportación al DW:** la capa gold se carga completa dentro de una transacción; si falla, el DW queda como estaba.

---

## Problemas conocidos

- **Java 21 y no Java 25:** la imagen oficial de Spark 4.1.4 solo soporta Java 17 y 21, y el runtime de Iceberg para Spark 4.2 o 4.3 no está publicado en Maven Central. Revisar cuando exista.
- **Checksums de AWS:** Garage no acepta los checksums en trailer de los SDK recientes. Por eso Nessie y Spark usan `AWS_REQUEST_CHECKSUM_CALCULATION=when_required`.
- **Historial de instantáneas:** con Nessie 0.110.1 el listado `.snapshots` muestra solo la instantánea vigente, aunque cada MERGE sí cambia los datos. No se ha verificado si es el comportamiento esperado de Nessie.
- **Mensaje `TimeoutException` al volcar Kafka:** es la salida normal del consumidor cuando agota `--timeout-ms`. No indica error.
- Si otro ejemplo usa los puertos `3920`, `19120`, `9092` o `5443`, cambia el mapeo de `compose.yaml` antes de arrancar.
- La imagen de Spark es `pepesan/hibrida-spark:4.1.4`. Compose la descarga de Docker Hub si no está en local. Para construirla en local: `./14_construir_imagen.sh`. Para publicarla: `./15_subir_imagen.sh`.
