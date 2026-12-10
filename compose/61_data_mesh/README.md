# Data Mesh: dominios con sus propios datos y productos de datos

Laboratorio de la arquitectura **data mesh** en un ayuntamiento ficticio. Hay dos dominios, cada uno con su propia base de datos y su propio equipo: **tributos** (liquidaciones de los contribuyentes) y **urbanismo** (expedientes de licencias). Cada uno publica **productos de datos** con un contrato. Una plataforma común valida esos contratos y consume los productos para construir uno nuevo: el tiempo medio de resolución de licencias por distrito.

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
          volumes/salida/catalogo.md · resolucion_por_distrito.csv
```

Cada dominio es dueño de sus datos y los expone solo a través de su producto (una vista). La plataforma no toca las tablas internas.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `tributos_postgres` | Predeterminado | Dominio tributos (`tributos`) | `5437` | `./01_launch.sh` |
| `urbanismo_mysql` | Predeterminado | Dominio urbanismo (`urbanismo`) | `3317` | `./01_launch.sh` |
| `plataforma` | `jobs` | Validación de contratos y producto de consumo, bajo demanda | Ninguno | `./02_validar_contratos.sh`, `./03_consultas.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea los directorios de datos. Debe ejecutarse antes de `./01_launch.sh`. |
| `./00b_construir_imagen.sh` | Opcional. Construye en local `pepesan/data-mesh-plataforma:0.1` (la plataforma). Sin él, Compose usa la imagen de Docker Hub. |
| `./00c_subir_imagen.sh` | Sube a Docker Hub la imagen local con ese nombre (requiere `docker login`). |
| `./01_launch.sh` | Levanta los contenedores de los dos dominios y espera a que estén sanos. Nada más. |
| `./02_validar_contratos.sh` | Valida los contratos contra las fuentes y escribe el catálogo. Acepta `REFERENCIA=AAAA-MM-DD`. |
| `./03_consultas.sh` | Construye el producto de consumo y lo muestra. |
| `./04_simular_cambio_dominio.sh` | Inserta 30 expedientes nuevos en urbanismo. No regenera el producto de consumo. |
| `./05_ps.sh` | Estado de los dominios. |
| `./06_logs.sh [servicio]` | Logs en vivo. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `data-products/tributos_liquidaciones.json` | Contrato del producto `dp_liquidaciones`: propietario, esquema y SLA de frescura. |
| `data-products/urbanismo_expedientes.json` | Contrato del producto `dp_expedientes`. |
| `scripts/plataforma_datos.py` | Validación de contratos, catálogo y producto de consumo. |
| `scripts/cambio_urbanismo.sql` | Actividad nueva del dominio urbanismo. |
| `config/tributos/01_tributos.sql` | Esquema y datos del dominio tributos, con la vista `dp_liquidaciones`. |
| `config/urbanismo/01_urbanismo.sql` | Esquema y datos del dominio urbanismo, con la vista `dp_expedientes`. |

---

## Acceso desde el host

| Dominio | Dirección |
|---|---|
| Tributos (PostgreSQL) | `localhost:5437`, base `tributos`, usuario `tributos`, contraseña `tributos` |
| Urbanismo (MySQL) | `localhost:3317`, base `urbanismo`, usuario `etl`, contraseña `etl` |

---

## Puesta en marcha

```bash
./00_init.sh                         # crea los directorios de datos
./01_launch.sh                       # levanta los contenedores de los dominios
./02_validar_contratos.sh            # valida los contratos y escribe el catálogo
./03_consultas.sh                    # construye y muestra el producto de consumo
./04_simular_cambio_dominio.sh       # actividad nueva en urbanismo
./03_consultas.sh                    # el producto de consumo con los expedientes nuevos
REFERENCIA=2028-01-01 ./02_validar_contratos.sh   # simula un incumplimiento del SLA de frescura
./20_destroy.sh
```

Los resultados están en `./volumes/salida/`: `catalogo.md` y `resolucion_por_distrito.csv`.

---

## Conceptos que demuestra

- **Dominios propietarios:** cada equipo elige su motor y su modelo. Aquí, PostgreSQL y MySQL conviven.
- **Producto de datos:** una vista publicada con un contrato explícito (esquema, propietario, SLA).
- **Gobierno federado:** la plataforma valida todos los contratos con las mismas reglas, sin centralizar los datos.
- **Consumo cruzado:** el producto de consumo une dominios sin que ninguno exponga sus tablas internas.

---

## Problemas conocidos y decisiones

- **Frescura del SLA:** el contrato fija 400 días. Con la fecha de hoy los datos cumplen; si la fecha de referencia se adelanta, el SLA falla. `REFERENCIA` permite demostrarlo.
- **Cruce en Python:** la plataforma une los productos en memoria, porque el volumen es pequeño. En una malla real esto lo haría un motor de consultas federadas (ejemplo 62, con Trino).
- Si otro ejemplo usa los puertos `5437` o `3317`, cambia el mapeo en `compose.yaml`.
