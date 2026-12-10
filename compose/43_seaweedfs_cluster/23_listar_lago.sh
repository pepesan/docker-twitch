#!/usr/bin/env bash
# Lista todos los objetos del bucket "lago" con la AWS CLI (./aws.sh).
set -euo pipefail
cd "$(dirname "$0")"

./aws.sh s3 ls s3://lago/ --recursive
