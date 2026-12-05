#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
zip=${1:-./fuse-karaf-quickstarts-7.13.0.zip}
[[ -f $zip ]] || { echo "No se encuentra el ZIP de quickstarts: $zip" >&2; exit 1; }
[[ -f .env && -d runtime/deploy ]] || { echo 'Inicializa Fuse primero con ./00_init.sh.' >&2; exit 1; }
command -v unzip >/dev/null || { echo 'Instala unzip.' >&2; exit 1; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
mapfile -t matches < <(unzip -Z1 "$zip" | awk '/\/beginner\/camel-log\/src\/main\/resources\/OSGI-INF\/blueprint\/camel-log\.xml$/')
[[ ${#matches[@]} == 1 ]] || { echo 'No se encuentra un único Blueprint camel-log en el ZIP.' >&2; exit 1; }
unzip -p "$zip" "${matches[0]}" > "$tmp"
[[ -s $tmp ]] || { echo 'El Blueprint está vacío.' >&2; exit 1; }
docker compose up -d
if [[ -f runtime/deploy/quickstart-camel-log.xml ]] && ! cmp -s "$tmp" runtime/deploy/quickstart-camel-log.xml; then
  echo 'El archivo desplegado ya existe y es diferente; no se sobrescribirá.' >&2
  exit 1
fi
if [[ ! -f runtime/deploy/quickstart-camel-log.xml ]]; then
  cp "$tmp" runtime/deploy/quickstart-camel-log.xml
fi
echo 'Blueprint camel-log desplegado. Ejecuta ./scripts/01_probar_camel_log.sh.'
