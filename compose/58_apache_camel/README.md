# Apache Camel con Docker Compose

Laboratorio local con Apache Camel JBang y una ruta HTTP de ejemplo. Sigue el esquema de los ejemplos Compose del repositorio: inicialización, lanzamiento, estado y logs, ejecución de comandos, parada, reanudación y destrucción confirmada.

## Requisitos e inicialización

Necesitas Docker Engine, Docker Compose y conexión a Internet para descargar la imagen y las dependencias. La primera ejecución puede tardar varios minutos. Desde esta carpeta ejecuta:

```bash
./00_init.sh
./01_launch_compose.sh
./02_ps_compose.sh
./03_logs_compose.sh
```

`00_init.sh` valida la configuración Compose y descarga la imagen. Sal de los logs con Ctrl+C y espera a que Camel termine de iniciar.

## Probar la ruta

- Ruta HTTP: <http://localhost:8080/hola>. Devuelve `Hola desde Apache Camel`.
- Consola de desarrollo: <http://localhost:8080/q/dev>.
- No requiere credenciales. El puerto está publicado solo en `127.0.0.1`.

La ruta está en `routes/hola.yaml`, montada en modo lectura. Para ejecutar un comando dentro del servicio, usa `./04_exec_compose.sh camel <comando...>`.

## Parar y eliminar

```bash
./05_stop_compose.sh       # detiene; conserva contenedor y caché
./06_start_compose.sh      # reanuda
./07_down_compose.sh       # elimina contenedor y red; conserva la caché
./99_destroy.sh            # pide confirmación y elimina contenedor, red y caché
```

`99_destroy.sh` requiere escribir `SI` y conserva los archivos de rutas. Para cambiar el puerto publicado, modifica el lado izquierdo del mapeo en `compose.yaml`.

Referencia: [Camel CLI en contenedor](https://camel.apache.org/manual/camel-jbang-container.html).
