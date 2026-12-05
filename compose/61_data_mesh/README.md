# Data Mesh: dominios con sus propios datos y productos de datos

Laboratorio de la arquitectura **data mesh**. Hay dos dominios de negocio, cada uno con su propia base de datos y su propio equipo, que publican **productos de datos** con un contrato. Una plataforma común valida esos contratos y consume los productos para construir un producto nuevo: el tiempo medio de entrega por región.

Los datos son ficticios y deterministas.

---

## Arquitectura

```
┌─────────────────────────────┐         ┌─────────────────────────────┐
│ Dominio VENTAS (PostgreSQL) │         │ Dominio LOGÍSTICA (MySQL)   │
│ clientes, pedidos           │         │ envios                      │
│ ► dp_pedidos (producto)     │         │ ► dp_envios (producto)      │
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
          volumes/salida/catalogo.md · entrega_por_region.csv
```

Cada dominio es dueño de sus datos y los expone solo a través de su producto (una vista). La plataforma no toca las tablas internas.

---

## Servicios de Docker Compose

| Servicio | Perfil | Función | Puertos publicados | Script de arranque |
|---|---|---|---|---|
| `ventas_postgres` | Predeterminado | Dominio ventas (`ventas`) | `5437` | `./01_launch.sh` |
| `logistica_mysql` | Predeterminado | Dominio logística (`logistica`) | `3317` | `./01_launch.sh` |
| `plataforma` | `jobs` | Validación de contratos y producto de consumo, bajo demanda | Ninguno | `./04_validar_contratos.sh`, `./05_consultas.sh` |

---

## Scripts del directorio raíz

| Script | Función |
|---|---|
| `./00_init.sh` | Crea los directorios de datos. |
| `./01_launch.sh` | Levanta los dos dominios, espera a que estén sanos y ejecuta la plataforma completa. |
| `./02_ps.sh` | Estado de los dominios. |
| `./03_logs.sh [servicio]` | Logs en vivo. |
| `./04_validar_contratos.sh` | Valida los contratos contra las fuentes. Acepta `REFERENCIA=AAAA-MM-DD`. |
| `./05_consultas.sh` | Construye el producto de consumo y lo muestra. |
| `./06_simular_cambio_dominio.sh` | Inserta 30 envíos nuevos en logística y regenera el producto de consumo. |
| `./20_destroy.sh` | Elimina contenedores, volúmenes y `volumes/`. |

### Ficheros específicos del ejemplo

| Fichero | Función |
|---|---|
| `data-products/ventas_pedidos.json` | Contrato del producto `dp_pedidos`: propietario, esquema y SLA de frescura. |
| `data-products/logistica_envios.json` | Contrato del producto `dp_envios`. |
| `scripts/plataforma_datos.py` | Validación de contratos, catálogo y producto de consumo. |
| `scripts/cambio_logistica.sql` | Actividad nueva del dominio logística. |
| `config/ventas/01_ventas.sql` | Esquema y datos del dominio ventas, con la vista `dp_pedidos`. |
| `config/logistica/01_logistica.sql` | Esquema y datos del dominio logística, con la vista `dp_envios`. |

---

## Acceso desde el host

| Dominio | Dirección |
|---|---|
| Ventas (PostgreSQL) | `localhost:5437`, base `ventas`, usuario `ventas`, contraseña `ventas` |
| Logística (MySQL) | `localhost:3317`, base `logistica`, usuario `etl`, contraseña `etl` |

---

## Puesta en marcha

```bash
./01_launch.sh                       # levanta los dominios y genera el catálogo y el producto de consumo
./06_simular_cambio_dominio.sh       # actividad nueva en logística y producto regenerado
./04_validar_contratos.sh            # validación de contratos
REFERENCIA=2028-01-01 ./04_validar_contratos.sh   # simula un incumplimiento del SLA de frescura
./20_destroy.sh
```

Los resultados están en `./volumes/salida/`: `catalogo.md` y `entrega_por_region.csv`.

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
