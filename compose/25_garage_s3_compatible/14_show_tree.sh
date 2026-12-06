#!/bin/bash
# AWS CLI no tiene un comando de árbol: se listan todas las claves del bucket.
set -e
cd "$(dirname "$0")"
./aws.sh s3 ls s3://data-lake/ --recursive
