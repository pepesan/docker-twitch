# Data Warehouse con esquema en estrella: MySQL (OLTP) → ETL → PostgreSQL (DW)

Laboratorio para entender la arquitectura de **data warehouse**: datos de un sistema transaccional que se extraen, se transforman y se cargan en un almacén analítico con **esquema en estrella**. El caso es la **recaudación de un ayuntamiento ficticio**: liquidaciones de tributos a contribuyentes de cinco distritos. Todo se automatiza con scripts: se levanta el entorno, se carga el DW y se pueden ejecutar consultas analíticas y simular actividad nueva.

Los datos son ficticios y se generan de forma determinista, así que los resultados son siempre los mismos.

---

## Arquitectura

```
┌────────────────────────┐      ┌──────────────────────────┐      ┌─────────────────────────────────┐
│ OLTP: MySQL 8.4        │      │ ETL: Python              │      │ DW: PostgreSQL 19               │
│ base ayuntamiento      │─────►│ scripts/etl_dw.py        │─────►│ base dw_ayuntamiento            │
│ contribuyentes,        │      │ extrae → transforma →    │      │ dim_fecha, dim_contribuyente,   │
│ tributos, liquidaciones│      │ carga (truncar y recargar)│      │ dim_tributo, fact_liquidaciones │
└────────────────────────┘      └──────────────────────────┘      └─────────────────────────────────┘
                                                                          │
                                                        consultas analíticas (05_consultas.sh)
```

El DW usa un **esquema en estrella**: una tabla de hechos (`fact_liquidaciones`, una fila por línea de liquidación) rodeada de dimensiones (`dim_fecha`, `dim_contribuyente`, `dim_tributo`). Las dimensiones usan **claves subrogadas** (`*_sk`), y la carga traduce las claves de negocio del OLTP a esas claves.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `oltp_mysql` | Predeterminado | Sistema transaccional de origen (`ayuntamiento`) | `3316` | `./01_launch.sh` |
| `dw_postgres` | Predeterminado | Almacén analítico (`dw_ayuntamiento`) | `5436` | `./01_launch.sh` |
| `adminer` | Predeterminado | Interfaz web para explorar ambas bases | `8086` | `./01_launch.sh` |
| `etl` | `etl` | Proceso ETL, se ejecuta bajo demanda y termina | Ninguno | `./04_cargar_dw.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea los directorios de datos en `volumes/`. Es idempotente. |
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/data-warehouse-etl:0.1` (el ETL). Sin él, Compose usa la imagen de Docker Hub. |
| `./00c_subir_imagen.sh` | Sube a Docker Hub la imagen local con ese nombre (requiere `docker login`). |
| `./01_launch.sh` | Arranca MySQL, PostgreSQL y Adminer, espera a que estén sanos y carga el DW. |
| `./02_ps.sh` | Estado de los contenedores. |
| `./03_logs.sh [servicio]` | Logs en vivo. Sin argumentos muestra todos los servicios. |
| `./04_cargar_dw.sh` | Ejecuta el ETL. Es idempotente: vacía el DW y lo recarga en una sola transacción. |
| `./05_consultas.sh` | Ejecuta las consultas de `scripts/consultas_olap.sql` sobre el DW. |
| `./06_simular_nuevas_liquidaciones.sh` | Inserta 30 liquidaciones nuevas en el OLTP y recarga el DW para verlas en el análisis. |
| `./20_destroy.sh` | Para y elimina contenedores y volúmenes, y borra `volumes/`. |

### Ficheros específicos del ejemplo (`scripts/` y `config/`)

| Fichero | Función |
|---|---|
| `scripts/etl_dw.py` | Extracción de MySQL, transformación (claves, fechas y trimestres) y carga en PostgreSQL. |
| `scripts/consultas_olap.sql` | Cuatro consultas analíticas: importe por trimestre y distrito, top tributos, evolución mensual por tipo de tributo y contribuyentes con mayor importe. |
| `scripts/nuevas_liquidaciones.sql` | Liquidaciones nuevas para demostrar la recarga del DW. |
| `config/mysql/01_oltp_schema.sql` | Esquema del OLTP y datos de ejemplo. Se ejecuta solo en el primer arranque. |
| `config/postgres/01_dw_schema.sql` | Esquema en estrella del DW. Se ejecuta solo en el primer arranque. |

---

## Acceso desde el host

| Uso | Dirección |
|---|---|
| MySQL (OLTP) | `localhost:3316`, base `ayuntamiento`, usuario `etl`, contraseña `etl` |
| PostgreSQL (DW) | `localhost:5436`, base `dw_ayuntamiento`, usuario `dw`, contraseña `dw` |
| Adminer | `http://localhost:8086` |

Desde la red de Compose los hosts son `oltp_mysql:3306` y `dw_postgres:5432`.

Las credenciales son las predeterminadas del laboratorio. Se pueden cambiar con las variables `MYSQL_ROOT_PASSWORD`, `MYSQL_USER`, `MYSQL_PASSWORD`, `POSTGRES_USER` y `POSTGRES_PASSWORD`.

---

## Puesta en marcha

```bash
./01_launch.sh          # levanta todo y carga el DW
./05_consultas.sh       # consultas analíticas
./06_simular_nuevas_liquidaciones.sh   # actividad nueva y recarga del DW
./20_destroy.sh         # limpieza completa
```

Los datos de los contenedores se guardan en `./volumes/mysql` y `./volumes/postgres`, dentro de este mismo ejemplo.

---

## Conceptos que demuestra

- **Esquema en estrella:** por qué el DW separa hechos (lo que pasa) de dimensiones (cómo lo miramos).
- **Claves subrogadas:** el DW no depende de las claves del OLTP; la carga las traduce.
- **Carga completa idempotente:** el ETL vacía y recarga dentro de una transacción. Si falla, el DW queda como estaba.
- **Esquema en escritura (schema-on-write):** los datos entran ya con estructura y tipos definidos. Es la diferencia con el data lake del ejemplo 24 (MinIO).

---

## Problemas conocidos

- Si otro ejemplo ya usa los puertos `3316`, `5436` u `8086`, cambia el mapeo de `compose.yaml` antes de arrancar.
- `./04_cargar_dw.sh` necesita que MySQL y PostgreSQL estén sanos. `./01_launch.sh` ya espera a los healthchecks.
- Si `./20_destroy.sh` no puede borrar `volumes/`, comprueba que no haya otro contenedor usando esos ficheros.
- Las bases de datos se crean solo en el primer arranque. Si ya existía `volumes/` con datos del caso anterior (`ventas`), ejecuta `./20_destroy.sh` antes de arrancar.
