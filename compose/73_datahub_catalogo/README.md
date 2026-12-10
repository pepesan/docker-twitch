# 73 · Catálogo de datos con DataHub sobre la malla de datos

Ejemplo del módulo 2. Es la malla de datos del ejemplo 61 (dos dominios, almacenamiento S3 en Garage y su plataforma de datos) con el catálogo DataHub encima. DataHub ingiere los metadatos de los tres orígenes (tablas, vistas y CSV) y declara el linaje del producto de consumo. El catálogo guarda esquemas, tipos y relaciones; no copia los datos.

## Arranque

```bash
cd docker/compose/73_datahub_catalogo
./00_init.sh          # directorios, configuración de Garage y secretos de DataHub (no van al repo)
./01_launch.sh        # levanta los contenedores y espera a DataHub GMS
./02_crear_nodo.sh    # asigna el nodo de Garage (1 GB)
./03_crear_claves.sh  # clave plataforma en volumes/garage/s3.env
./04_crear_bucket.sh  # bucket plataforma con permisos para la clave
./05_validar_contratos.sh   # valida los contratos y publica el catálogo en el bucket
./06_producto_consumo.sh    # construye el producto de consumo y lo publica en el bucket
./08_ingestar_catalogo.sh   # ingesta de PostgreSQL, MySQL y S3 en DataHub
./08b_ejecutar_etl.sh       # ETL de Airflow (extraer, transformar, cargar) sobre tributos
./08c_gobernar_catalogo.sh  # dominios, propietarios, descripciones, etiquetas y glosario
./09_emitir_linaje.sh       # linaje de los productos de dominio hacia el producto de consumo
./10_consultar_catalogo.sh  # datasets que conoce DataHub
./11_ver_metadatos.sh liquidaciones   # columnas y tipos de un dataset
./12_ver_linaje.sh          # de qué depende el producto de consumo
./20_destroy.sh             # elimina contenedores, volúmenes y datos locales
```

`19_e2e.sh` ejecuta todo el ciclo desde cero, con las comprobaciones, una segunda ingesta sin duplicados y la destrucción. Con `./19_e2e.sh --mantener` deja el entorno levantado al terminar, para revisarlo a mano; se destruye después con `./20_destroy.sh`.

Las imágenes de la ingesta se construyen con `./00b_construir_imagen.sh` y se publican con `./00c_subir_imagen.sh` (`pepesan/datahub-ingesta:1.9.0.4` en Docker Hub). `08_ingestar_catalogo.sh` usa esa imagen y no la construye.

## Gobernanza y ETL de Airflow

- **Usuarios de laboratorio** (`config/datahub/user.props`): `ana.tributos`, `luis.urbanismo` y `eva.plataforma`, cada uno responsable de su dominio. Sirven para iniciar sesión en DataHub y ver «Your Assets».
- **Dominios**: `tributos`, `urbanismo` y `plataforma`. Las recetas asignan cada dataset a su dominio y su propietario (`simple_add_domain` y `simple_add_ownership`).
- **Gobernanza** (`08c_gobernar_catalogo.sh`, `scripts/gobierno.py`): descripciones, etiquetas (`Confidencial`, `Interno`, `Producto de datos`) y términos del glosario «Ayuntamiento» en bases de datos, esquemas, bucket, carpetas y datasets, incluidas las tablas del ETL.
- **ETL de Airflow** (`dags/resumen_liquidaciones.py`, servicio `airflow` en `http://localhost:8095`, usuario `admin`, contraseña `airflow`): lee `tributos.public.liquidaciones`, la transforma en dos tablas intermedias y carga `resumen_liquidaciones`. El plugin oficial de DataHub para Airflow registra el DAG y sus tareas con las tablas de salida. La última tarea, `registrar_linaje`, declara el linaje de tabla a tabla, porque el plugin no emite las tablas de origen.

  ```
  liquidaciones --extraer--> liquidaciones_extraccion --transformar--> liquidaciones_por_contribuyente --cargar--> resumen_liquidaciones
  ```

Los scripts `13_ps.sh` y `14_logs.sh` muestran el estado y los logs de los servicios.

## Arquitectura

```
tributos_postgres ──┐                                   ┌── broker (Kafka, eventos)
(dominio tributos)  │ ingesta                           │
urbanismo_mysql ────┼──▶ datahub-gms ──▶ mysql (metadatos)
(dominio urbanismo) │      ▲     └──▶ search (OpenSearch, búsqueda)
garage (S3) ────────┘      │
(bucket plataforma)        └── datahub-frontend-react (interfaz web, 9002)

plataforma (05, 06) ──▶ garage: catalogo/catalogo.md y consumo/resolucion_por_distrito.csv
linaje (09): dp_liquidaciones ─┐
                               ├──▶ consumo/resolucion_por_distrito.csv
linaje (09): dp_expedientes ───┘
```

| Servicio | Imagen | Función | Puerto en el host |
|---|---|---|---|
| `tributos_postgres` | `postgres:19.0` | Dominio tributos (`dp_liquidaciones`) | 5437 |
| `urbanismo_mysql` | `mysql:8.4.13` | Dominio urbanismo (`dp_expedientes`) | 3317 |
| `garage` | `dxflrs/garage:v2.6.0` | Almacenamiento S3, bucket `plataforma` | — |
| `garage-ui` | `noooste/garage-ui:v0.14.0` | Interfaz web de Garage | 127.0.0.1:8090 |
| `adminer` | `adminer:6.3.2` | Navegador de las dos bases de datos | 127.0.0.1:8087 |
| `plataforma` | `pepesan/data-mesh-plataforma:0.2` | Valida contratos y construye el producto (perfil `jobs`) | — |
| `datahub-gms` | `acryldata/datahub-gms:v1.9.1` | API de metadatos (GMS) | 8085 |
| `datahub-frontend-react` | `acryldata/datahub-frontend-react:v1.9.1` | Interfaz web de DataHub | 9002 |
| `datahub-system-update` | `acryldata/datahub-upgrade:v1.9.1` | Prepara el esquema y los índices al arrancar (job único) | — |
| `mysql` | `mysql:8.4.9` | Almacén de metadatos de DataHub | — |
| `search` | `opensearchproject/opensearch:2.19.3` | Índice de búsqueda | — |
| `broker` | `confluentinc/cp-kafka:8.2.2` | Bus de eventos (KRaft, sin ZooKeeper) | — |
| `ingesta` | `pepesan/datahub-ingesta:1.9.0.4` (construida con `Dockerfile.ingesta`, `acryl-datahub 1.9.0.4`) | Ingesta, gobernanza y linaje (perfil `jobs`) | — |
| `airflow` | `apache/airflow:3.4.0` (modo standalone) | ETL de tributos y plugin de linaje de DataHub | 127.0.0.1:8095 |

Desde la red de Compose: GMS es `http://datahub-gms:8080`, PostgreSQL es `tributos_postgres:5432`, MySQL es `urbanismo_mysql:3306` y Garage es `http://garage:3900`.

## Qué ingiere cada receta

| Receta (`config/ingesta/`) | Origen | Datasets |
|---|---|---|
| `postgres_tributos.yml` | base `tributos` | `contribuyentes`, `liquidaciones`, `dp_liquidaciones` (vista) |
| `mysql_urbanismo.yml` | base `urbanismo` | `expedientes`, `dp_expedientes` (vista) |
| `s3_plataforma.yml` | bucket `plataforma`, `consumo/*.csv` | `resolucion_por_distrito.csv` |

`catalogo/catalogo.md` no se ingiere: no es un formato tabular. El linaje de las vistas hacia sus tablas lo registra la propia ingesta. El linaje del CSV lo declara `scripts/linaje.py` (modo `emitir`), porque la ingesta no puede deducir que el producto se calcula cruzando dos dominios.

## Credenciales de laboratorio

Solo para este ejemplo, en local.

| Servicio | Usuario | Contraseña |
|---|---|---|
| Interfaz DataHub (`http://localhost:9002`) | `datahub` | `datahub` |
| PostgreSQL del dominio tributos (`localhost:5437`, base `tributos`) | `tributos` | `tributos` |
| MySQL del dominio urbanismo (`localhost:3317`, base `urbanismo`) | `etl` | `etl` |
| Adminer (`http://localhost:8087`) | Ver la fila de cada dominio | Igual que arriba |
| Garage UI (`http://localhost:8090`) | Sin login en el laboratorio | — |
| Airflow (`http://localhost:8095`) | `admin` | `airflow` |
| Usuarios de DataHub (`config/datahub/user.props`) | `ana.tributos` / `luis.urbanismo` / `eva.plataforma` | `tributos` / `urbanismo` / `plataforma` |
| MySQL de metadatos de DataHub | `datahub` | `datahub` (solo interno) |

## Versiones

| Componente | Versión | Fuente |
|---|---|---|
| DataHub (GMS, frontend, upgrade) | v1.9.1 | imágenes `acryldata/*:v1.9.1` |
| CLI de ingesta (`acryl-datahub`) | 1.9.0.4 | PyPI, fijada en `Dockerfile.ingesta` |
| graphql-core | 3.3.2 | PyPI, fijada en `Dockerfile.ingesta` (la usa el SDK de linaje) |
| MySQL (metadatos de DataHub) | 8.4.9 | `mysql:8.4.9` |
| MySQL (dominio urbanismo) | 8.4.13 | `mysql:8.4.13` |
| OpenSearch | 2.19.3 | `opensearchproject/opensearch:2.19.3` |
| Kafka (cp-kafka) | 8.2.2 | `confluentinc/cp-kafka:8.2.2` |
| PostgreSQL | 19.0 | `postgres:19.0` |
| Garage | v2.6.0 | `dxflrs/garage:v2.6.0` |
| Airflow | 3.4.0 | `apache/airflow:3.4.0` |
| Plugin de DataHub para Airflow | 1.9.0.1 | PyPI, instalado al arrancar `airflow` (`_PIP_ADDITIONAL_REQUIREMENTS`) |

## Problemas conocidos

- **La indexación es asíncrona.** Tras la ingesta, la búsqueda puede tardar unos segundos en ver los datasets nuevos. `19_e2e.sh` espera hasta 5 minutos.
- **El catálogo guarda estructura, no filas.** El número de filas no forma parte del esquema, así que DataHub no lo registra como metadato.
- **El SDK de linaje es experimental en esta versión.** `scripts/linaje.py` lo importa desde `datahub.sdk`, y la CLI emite un aviso de «experimental» que el script silencia con `-W ignore`.
- **Primer arranque lento.** GMS y el job `datahub-system-update` tardan varios minutos la primera vez. `01_launch.sh` espera a GMS con un máximo de 10 minutos.
- **Memoria.** OpenSearch y GMS necesitan varios GB de RAM libres, además de los dos dominios y Garage.
- **El plugin de Airflow no parsea bloques SQL con varias sentencias.** Con `DROP` y `CREATE` en un mismo string no emite el linaje de la tarea («Block contains 2 statements»). Por eso cada sentencia es un elemento de la lista `sql=[...]`, y el linaje de tabla a tabla lo declara `registrar_linaje`.
- **Choque con el 61.** Este ejemplo usa los mismos nombres de contenedor (`dm_*`) y los mismos puertos del 61. Hay que parar el 61 antes de arrancar este (`docker compose -p data_mesh down`).
