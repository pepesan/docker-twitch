#!/bin/bash
# Descarga los históricos de calidad del aire de Euskadi 2024 (Open Data Euskadi, licencia CC BY).
# Los ficheros pesan más de 2 MB y no se versionan: quedan en datos/eustat-calidad-aire-2024/descargas/.
# Cada fichero se verifica con su tamaño y su SHA-256. Uso: ./15_descargar_datos_eustat.sh
set -euo pipefail
cd "$(dirname "$0")"

BASE=https://opendata.euskadi.eus/contenidos/ds_informes_estudios/calidad_aire_2024/es_def/adjuntos
DEST=datos/eustat-calidad-aire-2024/descargas
mkdir -p "$DEST"

descargar() { # nombre, bytes esperados, sha256 esperado
  local f=$1 bytes=$2 sha=$3
  local out="$DEST/$f"
  if [ ! -f "$out" ] || [ "$(stat -c %s "$out")" != "$bytes" ]; then
    echo "Descargando $f ..."
    curl -fL --retry 3 -o "$out.part" "$BASE/$f"
    mv "$out.part" "$out"
  else
    echo "[ok] $f ya descargado"
  fi
  if [ "$(stat -c %s "$out")" != "$bytes" ]; then
    echo "Tamaño inesperado en $f: $(stat -c %s "$out") bytes (esperados $bytes)" >&2
    exit 1
  fi
  echo "$sha  $out" | sha256sum -c -
}

descargar datos_historicos_csv.zip 8044528 921de2a6b665b1680e5c07281c86351a2cbbb768b7f9324064d5bd3f4f6e44c8
descargar datos_historicos_indice_csv.zip 10726818 7c351a727d6cd38457c858a5d1fabf37d9348196d7ec30e00f611393a19e404a
echo "Datos listos en $DEST"
