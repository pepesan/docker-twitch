#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -f runtime/deploy/quickstart-camel-log.xml ]]; then
  rm runtime/deploy/quickstart-camel-log.xml
  echo 'Ejemplo retirado; Fuse desmontará la ruta automáticamente.'
else
  echo 'El ejemplo no está desplegado.'
fi
