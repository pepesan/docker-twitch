#!/bin/bash
# Arranca Ollama y el DW, descarga el modelo si falta, construye el agente,
# hace llamadas MCP directas, ejecuta las preguntas de demostración y la comprobación SQL.
set -e
cd "$(dirname "$0")"

./00_init.sh
source config/modelo.env

docker compose -p agente_mcp up -d --wait ollama dw_postgres adminer

if docker compose -p agente_mcp exec -T ollama ollama list \
    | awk 'NR>1 {print $1}' | grep -qx "$MODELO"; then
  echo "==> $MODELO ya está descargado; no se vuelve a descargar"
else
  echo "==> Descargando el modelo $MODELO (la primera vez tarda)"
  docker compose -p agente_mcp exec -T ollama ollama pull "$MODELO"
fi

echo "==> Construyendo el agente"
docker compose -p agente_mcp --profile jobs build agente

./08_mcp_directo.sh
./05_demo_preguntas.sh
./06_verificar_sql.sh

echo
echo "Ollama: http://localhost:11436   DW: localhost:5444 (dw_ventas)"
echo "Adminer: http://localhost:8082   (sistema PostgreSQL, servidor dw_postgres, usuario dw, contraseña dw)"
echo "Llamadas MCP sin modelo: ./08_mcp_directo.sh"
echo "Preguntas: ./04_pregunta.sh \"¿...?\""
