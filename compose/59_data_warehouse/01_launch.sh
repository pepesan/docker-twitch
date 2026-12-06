#!/bin/bash
# Arranca el entorno completo: OLTP (MySQL), DW (PostgreSQL) y Adminer,
# espera a que estén sanos y carga el DW con el ETL.
set -e
cd "$(dirname "$0")"

./00_init.sh

docker compose -p data_warehouse up -d --build --wait oltp_mysql dw_postgres adminer
./04_cargar_dw.sh

echo
echo "Entorno de data warehouse listo:"
echo "  OLTP MySQL:   localhost:3316  (base ayuntamiento, usuario etl / etl)"
echo "  DW PostgreSQL: localhost:5436  (base dw_ayuntamiento, usuario dw / dw)"
echo "  Adminer:      http://localhost:8086  (sistema: MySQL o PostgreSQL)"
echo
echo "Consultas analíticas:  ./05_consultas.sh"
echo "Simular liquidaciones nuevas: ./06_simular_nuevas_liquidaciones.sh"
