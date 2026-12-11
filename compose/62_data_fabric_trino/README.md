# Data Fabric con Trino: una sola capa SQL sobre fuentes heterogéneas

Laboratorio de la arquitectura **data fabric**. Trino actúa como capa de virtualización: expone un único punto SQL y consulta cada fuente en su propio motor, sin copiar los datos. Es el complemento del ejemplo 61 (data mesh): allí cada dominio publica un producto con su contrato, y aquí la capa de acceso une esas fuentes en una sola consulta.

Los datos son ficticios y deterministas, los mismos que en el ejemplo 61.

---

## Arquitectura

```
                 ┌─────────────────────────────────────┐
  SQL estándar ─►│ Trino 484 (capa de virtualización) │
                 └────────────┬───────────────┬────────┘
                   catálogo   │               │   catálogo
                   "tributos" ▼               ▼   "urbanismo"
          ┌──────────────────────┐   ┌──────────────────────┐
          │ PostgreSQL 19        │   │ MySQL 8.4            │
          │ dominio tributos     │   │ dominio urbanismo    │
          │ contribuyentes,      │   │ expedientes          │
          │ liquidaciones        │   │                      │
          └──────────────────────┘   └──────────────────────┘
```

Trino no guarda datos: traduce cada consulta a SQL del motor de origen y une los resultados en su propio motor.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `tributos_postgres` | Predeterminado | Fuente del catálogo `tributos` | `5438` | `./01_launch.sh` |
| `urbanismo_mysql` | Predeterminado | Fuente del catálogo `urbanismo` | `3318` | `./01_launch.sh` |
| `trino` | Predeterminado | Capa de virtualización (interfaz web y SQL) | `8088` | `./01_launch.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea los directorios de datos de las fuentes. |
| `./01_launch.sh` | Levanta las fuentes y Trino, espera a que Trino acepte consultas y lanza la consulta federada. |
| `./02_ps.sh` | Estado de los servicios. |
| `./03_logs.sh [servicio]` | Logs en vivo. |
| `./04_catalogos.sh` | Descubrimiento: catálogos y tablas que Trino ve en cada fuente. |
| `./05_consultas.sh` | Consulta federada: une tributos y urbanismo en una sola SQL. |
| `./06_simular_cambio_dominio.sh` | Inserta 30 expedientes en MySQL y muestra que Trino los ve de inmediato. |
| `./10_ejercicio_solucion.sh` | Solución del ejercicio: contribuyentes distintos e importe liquidado por tipo de licencia. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `config/catalog/tributos.properties` | Catálogo de Trino para PostgreSQL. |
| `config/catalog/urbanismo.properties` | Catálogo de Trino para MySQL. |
| `scripts/consultas_federadas.sql` | La consulta que une los dos dominios. |
| `scripts/ejercicio_solucion.sql` | Solución del ejercicio: cada contribuyente cuenta una vez por tipo de licencia. |
| `scripts/cambio_urbanismo.sql` | Actividad nueva en el origen de urbanismo. |
| `config/tributos/01_tributos.sql` y `config/urbanismo/01_urbanismo.sql` | Datos de las fuentes (los mismos que en el ejemplo 61). |

---

## Acceso desde el host

| Servicio | Dirección |
|---|---|
| Interfaz web de Trino | `http://localhost:8088` |
| PostgreSQL (fuente tributos) | `localhost:5438`, base `tributos`, usuario `tributos`, contraseña `tributos` |
| MySQL (fuente urbanismo) | `localhost:3318`, base `urbanismo`, usuario `etl`, contraseña `etl` |

Trino no pide autenticación en este laboratorio.

---

## Puesta en marcha

```bash
./01_launch.sh                    # fuentes, Trino y primera consulta federada
./04_catalogos.sh                 # qué ve Trino en cada fuente
./06_simular_cambio_dominio.sh    # cambio en el origen y consulta inmediata
./20_destroy.sh
```

---

## Conceptos que demuestra

- **Virtualización:** una consulta SQL accede a varias fuentes sin ETL ni copias.
- **Descubrimiento de metadatos:** `SHOW CATALOGS` y `SHOW TABLES` muestran el inventario de todas las fuentes desde un único punto.
- **Datos vivos:** al cambiar el origen, la siguiente consulta federada ya refleja el cambio.
- **Diferencia con el data mesh (ejemplo 61):** la malla define quién es dueño de cada dato y su contrato. El fabric es la capa técnica que da acceso unificado. Son complementarios.

---

## Problemas conocidos y decisiones

- **Sin autenticación ni autorización:** en un entorno real Trino requeriría usuarios, roles y control de acceso por catálogo. Aquí queda fuera del alcance del laboratorio.
- **Credenciales en los `.properties`:** son las predeterminadas del laboratorio. No usar estas credenciales fuera de un entorno de pruebas.
- **Las vistas de dominio** se leen tal cual. Trino no crea vistas virtuales nuevas en PostgreSQL ni MySQL; la lógica de cruce vive en el SQL de la consulta.
- Si otro ejemplo usa los puertos `5438`, `3318` o `8088`, cambia el mapeo en `compose.yaml`.
