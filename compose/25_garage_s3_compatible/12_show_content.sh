#!/bin/bash
set -e
cd "$(dirname "$0")"
./aws.sh s3 ls s3://data-lake/
