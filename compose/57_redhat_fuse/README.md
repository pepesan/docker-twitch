# Red Hat Fuse 7.13 sobre Karaf

Laboratorio local de Red Hat Fuse sobre Apache Karaf, con consola Hawtio y una prueba de ruta Camel oficial. Sigue el esquema habitual de los ejemplos Compose del repositorio: inicialización, lanzamiento, consulta de estado y logs, ejecución de comandos, parada, reanudación y destrucción confirmada.

## Requisitos y distribución

Necesitas Docker Engine, Docker Compose, `unzip`, `curl` y acceso autorizado a la descarga de Red Hat Fuse. La distribución y los quickstarts de Red Hat **no se incluyen en este repositorio**.

1. Descarga **Red Hat Fuse 7.13.0 on Karaf Installer** desde el [portal de descargas](https://access.redhat.com/downloads/content/421) y guarda `fuse-karaf-7.13.0.zip` en esta carpeta, sin descomprimirlo.
2. Opcionalmente, descarga **Red Hat Fuse 7.13.0 Quickstarts for Karaf** y guarda `fuse-karaf-quickstarts-7.13.0.zip` aquí para ejecutar la prueba Camel.

Los ZIP, la instalación extraída, datos locales, volúmenes y `.env` están excluidos por `.gitignore`. No añadas la distribución ni archivos de ella al repositorio.

## Inicializar y arrancar

Desde esta carpeta:

```bash
./00_init.sh ./fuse-karaf-7.13.0.zip
./01_launch_compose.sh
./02_ps_compose.sh
./03_logs_compose.sh
```

`00_init.sh` extrae localmente la distribución en `runtime/`, prepara `.env` con el UID/GID actual, valida Compose y descarga la imagen Java. No modifica ni elimina el ZIP. Si `runtime/` o `.env` ya existen, la inicialización los conserva y se detiene. Sal de los logs con Ctrl+C y espera a que Fuse termine de arrancar.

## Acceso y comandos

- Consola Fuse/Hawtio: <http://localhost:8181/hawtio/> (publicada solo en `127.0.0.1`).
- Credenciales iniciales de laboratorio: `admin` / `admin`.

Para cambiarlas, edita `runtime/etc/users.properties` y conserva el grupo `_g_:admingroup`. No uses estas credenciales en producción.

`./04_exec_compose.sh fuse bin/client -u admin -p admin` abre el cliente Karaf. También puedes ejecutar `./04_exec_compose.sh fuse <comando...>`.

## Probar la ruta Camel oficial

Con Fuse arrancado y el ZIP opcional de quickstarts disponible:

```bash
./scripts/00_desplegar_camel_log.sh
./scripts/01_probar_camel_log.sh
```

El primer script extrae solamente el Blueprint `camel-log.xml` del ZIP a `runtime/deploy/`; Karaf lo despliega automáticamente. La prueba espera un mensaje nuevo `Hello from Fuse based Camel route!` en `runtime/data/log/fuse.log`. Para retirarlo sin detener Fuse:

```bash
./scripts/02_retirar_camel_log.sh
```

## Parar y destruir

```bash
./05_stop_compose.sh       # detiene; conserva instalación y datos
./06_start_compose.sh      # reanuda
./07_down_compose.sh       # elimina contenedor y red; conserva runtime
./99_destroy.sh            # pide confirmación y elimina contenedor, runtime y .env
```

`99_destroy.sh` requiere escribir `SI`. El ZIP original no se borra. Fuse 7 finalizó su soporte de mantenimiento en junio de 2024; las condiciones de soporte extendido dependen de la suscripción. Consulta la [guía de instalación de Fuse en Karaf](https://docs.redhat.com/en/documentation/red_hat_fuse/7.13/html-single/installing_on_apache_karaf/index) y el [aviso de fin de soporte](https://access.redhat.com/articles/7021729).
