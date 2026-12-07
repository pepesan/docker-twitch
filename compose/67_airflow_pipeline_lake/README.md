# Automatización de un pipeline diario con Apache Airflow

Ejemplo sencillo de **automatización** de la ingesta en un data lake. Airflow ejecuta un DAG
cada día: un fichero llega a la zona de llegada, se valida y se guarda en el lake particionado
por fecha. Cada ejecución trabaja con su **fecha lógica** y repetirla no duplica datos.

Todo se ejecuta en **Docker**: el host solo necesita Docker y Docker Compose.

---

## Arquitectura

```
landing/ventas_AAAA-MM-DD.csv  ──►  validar  ──►  raw/fecha=AAAA-MM-DD/ventas.csv
   (llegada diaria)                 (cabecera,       (partición por fecha,
                                     filas, importes)  sobrescribe si existe)
```

Airflow programa el DAG `ingesta_diaria_lake` con `@daily`. Cada tarea es un paso del pipeline:
si `validar` falla, `cargar_raw` no se ejecuta.

---

## Servicios de Docker Compose

| Servicio | Función | Puertos publicados |
|---|---|---|
| `postgres` | Base de metadatos de Airflow (ejecuciones, estados, usuarios) | Ninguno |
| `airflow-init` | Migra la base de metadatos y termina | Ninguno |
| `airflow-api-server` | API y UI web de Airflow | `8080` |
| `airflow-scheduler` | Decide cuándo se ejecuta cada tarea | Ninguno |
| `airflow-dag-processor` | Lee los DAG de `dags/` | Ninguno |
| `airflow-triggerer` | Gestiona las esperas asíncronas | Ninguno |

Imagen: `apache/airflow:3.4.0` (versión estable, verificada en GitHub el 2026-12-07) y `postgres:19.0`.

Los datos se guardan en `./volumes/lake` (zona de llegada y lake) y `./volumes/logs`.

---

## Scripts

| Script | Función |
|---|---|
| `./00_init.sh` | Crea `volumes/` con permisos para Airflow. Es idempotente. |
| `./01_launch.sh` | Levanta los servicios, espera a la API y activa el DAG. |
| `./02_ps.sh` | Estado de los servicios y de las ejecuciones del DAG. |
| `./03_logs.sh [servicio]` | Logs del scheduler o del servicio indicado. |
| `./04_show_user_password.sh` | Muestra la contraseña generada para el usuario `airflow`. |
| `./05_ejecutar_dag.sh` | Lanza una ejecución manual y espera a que termine. |
| `./06_ver_lake.sh` | Árbol del lake: llegadas y particiones `raw`. |
| `./19_e2e.sh` | Prueba de extremo a extremo: desde cero, dos ejecuciones y comprobación del lake. |
| `./20_destroy.sh` | Elimina contenedores, la base de metadatos y `volumes/`. |

---

## Puesta en marcha

```bash
./00_init.sh
./01_launch.sh          # UI en http://localhost:8080
./04_show_user_password.sh
./05_ejecutar_dag.sh    # ejecución manual
./06_ver_lake.sh
./20_destroy.sh
```

Usuario de la UI: `airflow`. La contraseña se obtiene con `./04_show_user_password.sh`.

---

## Qué demuestra

1. **Programación:** el DAG se ejecuta solo cada día (`@daily`). Con `catchup=False` no recupera
   los días pasados al activarlo.
2. **Fecha lógica:** cada ejecución programada trabaja con su fecha. Una ejecución manual usa la
   fecha de lanzamiento (no tiene fecha lógica).
3. **Dependencias y reintentos:** el orden de las tareas está en el DAG; cada tarea se reintenta una vez.
4. **Idempotencia:** volver a ejecutar la misma fecha sobrescribe la misma partición.

---

## Prueba de extremo a extremo

```bash
./19_e2e.sh      # registra todo en ./e2e.log
```

Comprueba los servicios, ejecuta el DAG dos veces, verifica la partición del lake (50 filas,
no duplicadas) y destruye el entorno al final.

---

## Problemas conocidos

- El DAG simula la llegada del fichero generando datos. En un entorno real, la tarea `llegada` leería del sistema de origen.
- La contraseña de la UI y las claves de `environment` son de laboratorio: no sirven fuera de él.
- `SimpleAuthManager` no es para producción: Airflow lo advierte al arrancar.
