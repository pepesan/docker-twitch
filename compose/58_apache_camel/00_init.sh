#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
docker compose config -q
docker compose pull
