#!/bin/bash
# Actividad nueva en el dominio urbanismo: inserta 30 expedientes (ids 251 a 280). No regenera el producto de consumo:
# para verlo, ejecutar ./06_consultas.sh. Es de una sola vez: si el cambio ya está aplicado, no hace nada.
set -e
cd "$(dirname "$0")"

YA=$(docker compose -p data_mesh exec -T urbanismo_mysql \
  sh -c 'mysql -N -uetl -p"$MYSQL_PASSWORD" urbanismo -e "SELECT COUNT(*) FROM expedientes WHERE expediente_id = 251"' 2>/dev/null || echo 0)
if [ "$YA" = "1" ]; then
  echo "El cambio de urbanismo ya está aplicado (expedientes 251 a 280). Para repetirlo: ./20_destroy.sh, ./00_init.sh y ./01_launch.sh."
  exit 0
fi

docker compose -p data_mesh exec -T urbanismo_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" urbanismo' < scripts/cambio_urbanismo.sql
echo "Cambio aplicado: 30 expedientes nuevos en urbanismo. Siguiente paso: ./06_consultas.sh"
