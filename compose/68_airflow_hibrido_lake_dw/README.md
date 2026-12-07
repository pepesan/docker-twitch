# Orquestación de un pipeline híbrido: lake y almacén con Apache Airflow

Ejemplo de **arquitectura híbrida** orquestada con Airflow. Un DAG diario recoge el fichero de
origen, lo guarda en el lake por fecha, lo carga en el almacén (PostgreSQL), controla que las
cifras cuadren y recalcula la capa gold. El orden lo fija el DAG: si una tarea falla, las
siguientes no se ejecutan.

Todo se ejecuta en **Docker**: el host solo necesita Docker y Docker Compose.

---

## Arquitectura

```
landing/ventas_AAAA-MM-DD.csv
   │ llegada
   ▼
validar ──► lake: raw/fecha=AAAA-MM-DD/ventas.csv
                 │ cargar_dw
                 ▼
            DW: tabla ventas  (carga idempotente por fecha)
                 │ control_calidad
                 ▼
            control_cargas    (filas del origen = filas del DW)
                 │ resumen_gold
                 ▼
            resumen_distrito  (capa gold: agregado diario por distrito)
```

---

## Servicios de Docker Compose

| Servicio | Función | Puertos publicados |
|---|---|---|
| `postgres` | Base de metadatos de Airflow | Ninguno |
| `dw_postgres` | Almacén (DW): tablas `ventas`, `resumen_distrito` y `control_cargas` | `5444` (usuario `dw`, contraseña `dw`, base `dw`) |
| `airflow-init` | Migra la base de metadatos y termina | Ninguno |
| `airflow-api-server` | API y UI web de Airflow | `8080` |
| `airflow-scheduler` | Ejecuta las tareas; tiene la conexión `dw_postgres` | Ninguno |
| `airflow-dag-processor` | Lee los DAG de `dags/` | Ninguno |
| `airflow-triggerer` | Gestiona las esperas asíncronas | Ninguno |

Imágenes: `apache/airflow:3.4.0` y `postgres:19.0`.

La conexión `dw_postgres` se define con la variable `AIRFLOW_CONN_DW_POSTGRES` en `compose.yaml`.
El esquema del DW está en `config/dw/01_dw_schema.sql` y se aplica la primera vez que se crea el volumen.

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
| `./06_consultar_dw.sh` | Consulta `control_cargas` y `resumen_distrito`. |
| `./07_ver_lake.sh` | Árbol del lake: llegadas y particiones `raw`. |
| `./19_e2e.sh` | Prueba de extremo a extremo: desde cero, dos ejecuciones y comprobaciones del DW. |
| `./20_destroy.sh` | Elimina contenedores, bases de datos y `volumes/`. |

---

## Puesta en marcha

```bash
./00_init.sh
./01_launch.sh            # UI en http://localhost:8080
./04_show_user_password.sh
./05_ejecutar_dag.sh      # ejecución manual
./06_consultar_dw.sh
./07_ver_lake.sh
./20_destroy.sh
```

Para consultar el DW desde el host con un cliente SQL: `localhost:5444`, usuario `dw`, contraseña `dw`.

---

## Qué demuestra

1. **Orquestación:** el DAG encadena lake, DW y control de calidad. Si el control falla, la capa gold no se recalcula.
2. **Carga idempotente:** repetir una fecha borra sus filas en el DW y las vuelve a insertar: no hay duplicados.
3. **Control de calidad:** `control_cargas` guarda las filas del origen y las del DW para cada fecha.
4. **Capa gold:** `resumen_distrito` se recalcula a partir del DW, no del fichero.

---

## Prueba de extremo a extremo

```bash
./19_e2e.sh      # registra todo en ./e2e.log
```

Comprueba los servicios, ejecuta el DAG dos veces y verifica las filas del lake, del DW, del control
y de la capa gold. Al final destruye el entorno.

---

## Problemas conocidos

- El origen es simulado: la tarea `llegada` genera el fichero. En producción leería del sistema de origen.
- La conexión y las contraseñas son de laboratorio: no sirven fuera de él.
- `SimpleAuthManager` no es para producción: Airflow lo advierte al arrancar.
- La capa gold se recalcula solo para la fecha de la ejecución; no hay reprocesado de históricos.
