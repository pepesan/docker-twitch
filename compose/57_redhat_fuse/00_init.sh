#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ -e runtime || -e .env ]]; then
  echo 'Ya existe runtime o .env. Se conserva la instalación. Para empezar de cero, ejecuta 99_destroy.sh.' >&2
  exit 1
fi
if [[ $# != 1 ]]; then
  echo "Uso: $0 /ruta/al/fuse-karaf-7.13.0.zip" >&2
  exit 1
fi
if [[ ! -f $1 ]]; then
  echo "No existe el instalador: $1" >&2
  echo "Comprueba su ubicación; si está en esta carpeta usa: $0 ./fuse-karaf-7.13.0.zip" >&2
  exit 1
fi
command -v unzip >/dev/null || { echo 'Instala unzip primero.' >&2; exit 1; }
tmp=$(mktemp -d ./.fuse-init.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
unzip -q "$1" -d "$tmp"
mapfile -d '' candidates < <(find "$tmp" -type f -path '*/bin/fuse' -print0)
if [[ ${#candidates[@]} != 1 ]]; then
  echo 'El ZIP debe contener una única distribución Fuse para Karaf con bin/fuse.' >&2
  exit 1
fi
root=$(dirname "$(dirname "${candidates[0]}")")
[[ -f "$root/etc/users.properties" ]] || { echo 'Distribución Fuse inválida: falta etc/users.properties.' >&2; exit 1; }
chmod +x "$root/bin/"*
cat >> "$root/etc/users.properties" <<'USERS'

admin = admin,_g_:admingroup
_g_\:admingroup = group,admin,manager,viewer,systembundles,ssh
USERS
mv "$root" runtime
printf 'LOCAL_UID=%s\nLOCAL_GID=%s\n' "$(id -u)" "$(id -g)" > .env
docker compose config -q
docker compose pull
printf '%s\n' 'Inicializado. Cambia admin/admin en runtime/etc/users.properties si lo deseas.'
