#!/bin/bash
cd "$(dirname "$0")"
docker compose logs --tail=100 "$@"
