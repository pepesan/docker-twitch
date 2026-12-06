#!/bin/bash
set -e
cd "$(dirname "$0")"
./aws.sh s3 rm s3://data-lake/raw/ventas/ --recursive
