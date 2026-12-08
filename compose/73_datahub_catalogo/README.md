# 73 · Catálogo de datos con DataHub

Ejemplo del módulo 2: un catálogo de metadatos (DataHub) que ingiere la estructura de un PostgreSQL de origen. El origen contiene datos ficticios de tributos municipales (`contribuyentes` y `liquidaciones`). El catálogo guarda esquemas, tipos y relaciones; no almacena ni copia los datos.

## Arranque

```bash
cd docker/compose/73_datahub_catalogo
./00_init.sh          # genera los secretos de DataHub en volumes/datahub.env (no van al repo)
./01_launch.sh        # levanta el stack, espera a GMS e ingiere los metadatos del origen
./05_consultas.sh     # lista los datasets que conoce DataHub
./06_ver_metadatos.sh liquidaciones   # muestra columnas y tipos de una tabla
./20_destroy.sh       # elimina contenedores, volúmenes y datos locales
```

`19_e2e.sh` ejecuta el ciclo completo desde cero: ingesta, comprobación de datasets y esquema, segunda ingesta sin duplicados y destrucción.

## Arquitectura

```
postgres_origen ──(ingesta: datahub ingest)──▶ datahub-gms ──▶ mysql (metadatos)
   (tributos)                                      │
                                                   ├──▶ broker (Kafka, eventos de metadatos)
                                                   └──▶ search (OpenSearch, índice de búsqueda)
                                                            ▲
                       datahub-frontend-react (interfaz web) ┘
```

| Servicio | Imagen | Función | Puerto en el host |
|---|---|---|---|
| `datahub-gms` | `acryldata/datahub-gms:v1.9.1` | API de metadatos (GMS) | 8085 |
| `datahub-frontend-react` | `acryldata/datahub-frontend-react:v1.9.1` | Interfaz web | 9002 |
| `datahub-system-update` | `acryldata/datahub-upgrade:v1.9.1` | Prepara el esquema y los índices al arrancar (job único) | — |
| `mysql` | `mysql:8.4.9` | Almacén de metadatos | — |
| `search` | `opensearchproject/opensearch:2.19.3` | Índice de búsqueda | — |
| `broker` | `confluentinc/cp-kafka:8.2.2` | Bus de eventos (KRaft, sin ZooKeeper) | — |
| `postgres_origen` | `postgres:19.0` | Origen: base `tributos` | 5476 |
| `ingesta` | construido con `Dockerfile.ingesta` (`acryl-datahub 1.9.0.4`) | Job de ingesta (perfil `jobs`) | — |

Desde la red de Compose, GMS es `http://datahub-gms:8080` y el origen es `postgres_origen:5432`.

## Credenciales de laboratorio

Solo para este ejemplo, en local.

| Servicio | Usuario | Contraseña |
|---|---|---|
| Interfaz DataHub (`http://localhost:9002`) | `datahub` | `datahub` |
| Origen PostgreSQL (`localhost:5476`, base `tributos`) | `tributos` | `tributos` |
| MySQL de metadatos | `datahub` | `datahub` (solo interno) |

## Versiones

| Componente | Versión | Fuente |
|---|---|---|
| DataHub (GMS, frontend, upgrade) | v1.9.1 | imágenes `acryldata/*:v1.9.1` |
| CLI de ingesta (`acryl-datahub`) | 1.9.0.4 | PyPI, fijada en `Dockerfile.ingesta` |
| MySQL | 8.4.9 | `mysql:8.4.9` |
| OpenSearch | 2.19.3 | `opensearchproject/opensearch:2.19.3` |
| Kafka (cp-kafka) | 8.2.2 | `confluentinc/cp-kafka:8.2.2` |
| PostgreSQL | 19.0 | `postgres:19.0` |

## Qué ingiere

La receta `config/ingesta/postgres_tributos.yml` ingiere las tablas y vistas de `tributos` hacia DataHub por REST. Con las dos tablas de origen aparecen tres datasets: `contribuyentes`, `liquidaciones` y `dp_liquidaciones` (una vista que usa el origen).

## Problemas conocidos

- **La indexación es asíncrona.** Tras la ingesta, la búsqueda puede tardar unos segundos en ver los datasets nuevos (los eventos pasan por Kafka y OpenSearch). `19_e2e.sh` espera hasta 5 minutos antes de dar un fallo.
- **El log de la ingesta enmascara la palabra `tributos`** en las URN porque coincide con la contraseña de la receta. Es solo un efecto del filtro de logs; los metadatos guardados son correctos.
- **Primer arranque lento.** GMS y el job `datahub-system-update` tardan varios minutos la primera vez. `01_launch.sh` espera a GMS con un tiempo máximo de 10 minutos.
- **Memoria.** OpenSearch y GMS necesitan varios GB de RAM libres.
