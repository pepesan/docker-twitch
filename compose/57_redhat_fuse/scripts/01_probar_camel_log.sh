#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env && -f runtime/deploy/quickstart-camel-log.xml ]] || { echo 'Despliega el ejemplo con ./scripts/00_desplegar_camel_log.sh.' >&2; exit 1; }
[[ $(docker compose ps --status running -q fuse | wc -l) -gt 0 ]] || { echo 'Fuse no está en ejecución.' >&2; exit 1; }
command -v curl >/dev/null || { echo 'Instala curl.' >&2; exit 1; }
curl -fsSL --retry 10 --retry-delay 2 --retry-connrefused --max-time 5 -o /dev/null http://127.0.0.1:8181/hawtio/
log=runtime/data/log/fuse.log
[[ -f $log ]] || { echo 'Aún no existe el log de Fuse.' >&2; exit 1; }
lineas=$(wc -l < "$log")
echo 'Consola Hawtio disponible. Esperando un mensaje nuevo de la ruta...'
for ((i=0; i<30; i++)); do
  actual=$(wc -l < "$log")
  if (( actual < lineas )); then lineas=0; fi
  if tail -n "+$((lineas + 1))" "$log" | grep -F '>>> Hello from Fuse based Camel route!'; then
    echo 'Prueba correcta: la ruta procesa mensajes.'
    exit 0
  fi
  sleep 1
done
echo 'No se ha recibido un mensaje nuevo en 30 segundos. Revisa runtime/data/log/fuse.log.' >&2
exit 1
