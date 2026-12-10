#!/usr/bin/env bash
# Comprueba las consolas web protegidas (UI del filer y estadísticas de HAProxy)
# con las credenciales que 00_init.sh guardó en .env. La petición se hace desde un
# contenedor alpine dentro de la red de HAProxy; las contraseñas no se muestran.
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "No existe .env. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi
set -a; . ./.env; set +a

docker run --rm --network container:seaweedfs-haproxy \
  -e FILER_UI_USER -e FILER_UI_PASSWORD -e STATS_USER -e STATS_PASSWORD \
  alpine:3.21 sh -c '
    apk add -q --no-cache curl >/dev/null
    echo "UI del filer (8888): HTTP $(curl -s -o /dev/null -w "%{http_code}" -u "$FILER_UI_USER:$FILER_UI_PASSWORD" http://localhost:8888/)"
    echo "Estadísticas HAProxy (1936): HTTP $(curl -s -o /dev/null -w "%{http_code}" -u "$STATS_USER:$STATS_PASSWORD" http://localhost:1936/)"
    echo "Sin credenciales, la UI del filer responde HTTP $(curl -s -o /dev/null -w "%{http_code}" http://localhost:8888/)"
  '
