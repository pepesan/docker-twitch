#!/bin/bash
cd "$(dirname "$0")"
docker compose logs -f --tail=100 ${1:-openclaw-gateway}
