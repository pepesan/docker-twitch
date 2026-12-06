#!/bin/bash
cd "$(dirname "$0")"
docker compose -p agente_mcp ps
