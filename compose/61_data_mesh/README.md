# Data Mesh: dominios con sus propios datos y productos de datos

Laboratorio de la arquitectura **data mesh** en un ayuntamiento ficticio. Hay dos dominios, cada uno con su propia base de datos y su propio equipo: **tributos** (liquidaciones de los contribuyentes) y **urbanismo** (expedientes de licencias). Cada uno publica **productos de datos** con un contrato. Una plataforma común valida esos contratos, publica el catálogo en un bucket S3 (Garage) y consume los productos para construir uno nuevo: el tiempo medio de resolución de licencias por distrito.

Los datos son ficticios y deterministas.

---

## Arquitectura

```
┌─────────────────────────────┐         ┌─────────────────────────────┐
│ Dominio TRIBUTOS (PostgreSQL) │         │ Dominio URBANISMO (MySQL)   │
│ contribuyentes, liquidaciones│        │ expedientes                 │
│ ► dp_liquidaciones (producto)│        │ ► dp_expedientes (producto) │
└──────────────┬──────────────┘         └──────────────┬──────────────┘
               │  contrato data-products/*.json        │
               └───────────────┬───────────────────────┘
                               ▼
                 ┌───────────────────────────────┐
                 │ Plataforma de datos (Python)  │
                 │ 1. valida contratos           │
                 │ 2. genera el catálogo         │
                 │ 3. cruza los dos productos    │
                 └───────────────┬───────────────┘
                                 ▼
          Garage (S3) · bucket plataforma: catalogo/catalogo.md · consumo/resolucion_por_distrito.csv
```

Cada dominio es dueño de sus datos y los expone solo a través de su producto (una vista). La plataforma no toca las tablas internas.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `tributos_postgres` | Predeterminado | Dominio tributos (`tributos`) | `5437` | `./01_launch.sh` |
| `urbanismo_mysql` | Predeterminado | Dominio urbanismo (`urbanismo`) | `3317` | `./01_launch.sh` |
| `adminer` | Predeterminado | Navegador web de las bases de datos de los dominios | `127.0.0.1:8087` | `./01_launch.sh` |
| `garage` | Predeterminado | Almacenamiento S3 con el bucket `plataforma` | Ninguno (red de Compose) | `./01_launch.sh` |
| `garage-ui` | Predeterminado | Interfaz web de Garage | `127.0.0.1:8090` | `./01_launch.sh` |
| `plataforma` | `jobs` | Validación de contratos y producto de consumo, bajo demanda | Ninguno | `./05_validar_contratos.sh`, `./06_consultas.sh` |

---

## Scripts del directorio raíz

Cada paso es un script con una sola responsabilidad. Se ejecutan en el orden de la tabla.

| Script | Función |
|---|---|
| `./00_init.sh` | Crea los directorios de datos y la configuración de Garage con secretos aleatorios. Debe ejecutarse antes de `./01_launch.sh`. |
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/data-mesh-plataforma:0.2` (la plataforma). Sin él, Compose usa la imagen de Docker Hub. |
| `./00c_subir_imagen.sh` | Sube a Docker Hub la imagen local con ese nombre (requiere `docker login`). |
| `./01_launch.sh` | Levanta solo los contenedores: los dos dominios, Adminer, Garage y Garage UI. |
| `./02_crear_nodo.sh` | Espera a que Garage responda y asigna al nodo 1 GB de capacidad. |
| `./03_crear_claves.sh` | Crea la clave `plataforma` y la guarda en `volumes/garage/s3.env`. |
| `./04_crear_bucket.sh` | Crea el bucket `plataforma` y da lectura y escritura a la clave. |
| `./05_validar_contratos.sh` | Valida los contratos contra las fuentes, escribe el catálogo y lo publica en el bucket. Acepta `REFERENCIA=AAAA-MM-DD`. |
| `./06_consultas.sh` | Construye el producto de consumo, lo muestra y lo publica en el bucket. |
| `./07_simular_cambio_dominio.sh` | Inserta 30 expedientes nuevos en urbanismo. Si el cambio ya está aplicado, no hace nada. No regenera el producto de consumo. |
| `./08_ps.sh` | Estado de los contenedores de la malla. |
| `./09_logs.sh [servicio]` | Logs en vivo. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `data-products/tributos_liquidaciones.json` | Contrato del producto `dp_liquidaciones`: propietario, esquema y SLA de frescura. |
| `data-products/urbanismo_expedientes.json` | Contrato del producto `dp_expedientes`. |
| `scripts/plataforma_datos.py` | Validación de contratos, catálogo, producto de consumo y publicación en S3. |
| `scripts/cambio_urbanismo.sql` | Actividad nueva del dominio urbanismo. |
| `config/tributos/01_tributos.sql` | Esquema y datos del dominio tributos, con la vista `dp_liquidaciones`. |
| `config/urbanismo/01_urbanismo.sql` | Esquema y datos del dominio urbanismo, con la vista `dp_expedientes`. |
| `config/garage/garage.toml.tpl` | Plantilla de configuración de Garage. `00_init.sh` la completa con secretos aleatorios. |

---

## Acceso desde el host

| Dominio | Dirección |
|---|---|
| Tributos (PostgreSQL) | `localhost:5437`, base `tributos`, usuario `tributos`, contraseña `tributos` |
| Urbanismo (MySQL) | `localhost:3317`, base `urbanismo`, usuario `etl`, contraseña `etl` |
| Adminer | `http://localhost:8087` (servidor `tributos_postgres` o `urbanismo_mysql`) |
| Garage UI | `http://localhost:8090`, sin login en el laboratorio |

---

## Puesta en marcha

```bash
./00_init.sh                          # directorios y configuración de Garage
./01_launch.sh                        # levanta los contenedores
./02_crear_nodo.sh                    # nodo de Garage con 1 GB
./03_crear_claves.sh                  # clave plataforma en volumes/garage/s3.env
./04_crear_bucket.sh                  # bucket plataforma
./05_validar_contratos.sh             # valida los contratos y publica el catálogo
./06_consultas.sh                     # construye y publica el producto de consumo
./07_simular_cambio_dominio.sh        # actividad nueva en urbanismo
./06_consultas.sh                     # el producto de consumo con los expedientes nuevos
REFERENCIA=2028-01-01 ./05_validar_contratos.sh   # simula un incumplimiento del SLA de frescura
./08_ps.sh                            # estado de los contenedores
./20_destroy.sh
```

Los resultados están en el bucket `plataforma` de Garage (`catalogo/catalogo.md` y `consumo/resolucion_por_distrito.csv`) y en `./volumes/salida/`.

---

## Conceptos que demuestra

- **Dominios propietarios:** cada equipo elige su motor y su modelo. Aquí, PostgreSQL y MySQL conviven.
- **Producto de datos:** una vista publicada con un contrato explícito (esquema, propietario, SLA).
- **Gobierno federado:** la plataforma valida todos los contratos con las mismas reglas, sin centralizar los datos.
- **Consumo cruzado:** el producto de consumo une dominios sin que ninguno exponga sus tablas internas.
- **Almacenamiento compartido:** la plataforma publica sus productos en un bucket S3, fuera de los dominios.

---

## Problemas conocidos y decisiones

- **Frescura del SLA:** el contrato fija 400 días. Con la fecha de hoy los datos cumplen; si la fecha de referencia se adelanta, el SLA falla. `REFERENCIA` permite demostrarlo.
- **Cruce en Python:** la plataforma une los productos en memoria, porque el volumen es pequeño. En una malla real esto lo haría un motor de consultas federadas (ejemplo 62, con Trino).
- **Publicación en S3:** la plataforma necesita las claves de `03_crear_claves.sh`. Si faltan, lo indica y no publica.
- Si otro ejemplo usa los puertos `5437`, `3317`, `8087` u `8090`, cambia el mapeo en `compose.yaml`.
