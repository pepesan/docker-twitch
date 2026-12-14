#!/bin/bash
# Prepara el ejemplo: carpetas, descarga del PDF oficial del Manual de Acogida y extracción del texto.
# El PDF no se incluye en el repositorio: se descarga de la fuente oficial y se comprueba su hash.
set -e
cd "$(dirname "$0")"

PDF_URL="https://www.euskadi.eus/gobierno-vasco/contenidos/informacion/manual_acogida/es_4185/adjuntos/Manual_c.pdf"
PDF_SHA256="e1093d0c0d327d53396229384928fd6eb18b823d26e0a31d1b385d559ab78063"
command -v pdftotext >/dev/null || { echo "ERROR: falta pdftotext (poppler-utils)." >&2; exit 1; }

mkdir -p models volumes/manual
if [ ! -w models ]; then
  echo "ERROR: ./models no es escribible por este usuario." >&2
  exit 1
fi

if [ ! -f volumes/manual/manual.pdf ]; then
  curl -sSfL "$PDF_URL" -o volumes/manual/manual.pdf
fi
echo "$PDF_SHA256  volumes/manual/manual.pdf" | sha256sum -c -

pdftotext volumes/manual/manual.pdf volumes/manual/plain.txt
echo "Texto extraído: volumes/manual/plain.txt ($(wc -c < volumes/manual/plain.txt) bytes)"
echo "Siguiente paso: ./01_arrancar.sh"
