#!/bin/bash
# Comprueba que la clave 'practica' accede a Garage por la API S3 (vía AWS CLI en Docker).
set -e
cd "$(dirname "$0")"

./aws.sh s3 ls
echo "Conexión S3 verificada: la clave practica accede a Garage."
