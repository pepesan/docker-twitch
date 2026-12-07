#!/bin/bash
set -e
cd "$(dirname "$0")"

./00_init.sh
docker compose up -d garage garage-ui
