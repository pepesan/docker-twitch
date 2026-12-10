#!/bin/bash
# Orquesta el arranque de la malla: levanta los dominios, valida los contratos y construye el
# producto de consumo. Cada paso está en su propio script (02, 03 y 04); este solo los encadena.
set -e
cd "$(dirname "$0")"

if [ ! -d ./volumes/tributos ] || [ ! -d ./volumes/urbanismo ] || [ ! -d ./volumes/salida ]; then
  echo "Faltan los directorios de datos. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi

./02_arrancar_dominios.sh
./03_validar_contratos.sh
./04_consultas.sh

echo
echo "Dominios:"
echo "  tributos (PostgreSQL):    localhost:5437  base tributos, usuario tributos"
echo "  urbanismo (MySQL):      localhost:3317  base urbanismo, usuario etl"
echo "Catálogo:  ./volumes/salida/catalogo.md"
echo "Producto de consumo: ./volumes/salida/resolucion_por_distrito.csv"
