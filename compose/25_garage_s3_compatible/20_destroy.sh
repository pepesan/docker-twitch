#!/bin/bash

cd "$(dirname "$0")"
docker compose down

docker run --rm -v "$PWD:/work" -w /work alpine:3.21 rm -rf data
docker run --rm -v "$PWD:/work" -w /work alpine:3.21 rm -rf volumes
