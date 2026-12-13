#!/bin/bash
# Arranca todo el ejemplo: Ollama, el DW, Adminer, la pasarela mcpo y Open WebUI. Espera a que estén sanos.
# Requiere ./00_init.sh. Las imágenes se construyen con ./18_construir_imagenes.sh (si no, Compose las descarga).
# Open WebUI tarda varios minutos la primera vez (descarga su modelo de embeddings).
set -e
cd "$(dirname "$0")"

[ -d ../64_ollama_runtime/models ] || { echo "Ejecuta antes ./00_init.sh" >&2; exit 1; }

docker compose up -d --wait ollama dw_postgres adminer mcpo open-webui

echo
echo "Ollama:      http://localhost:11436   (API; sin interfaz)"
echo "DW:          localhost:5444 (base dw_ventas, usuario dw, contraseña dw)"
echo "Adminer:     http://localhost:8182   (sistema PostgreSQL, servidor dw_postgres, usuario dw, contraseña dw)"
echo "Open WebUI:  http://localhost:3011   (admin@example.com / admin-laboratorio)"
echo
echo "mcpo no publica puerto en el host; Open WebUI lo llama en http://mcpo:8000/dw dentro de la red del ejemplo."
echo "Paso manual en Open WebUI (una vez): Ajustes > Integraciones > Herramientas, añadir http://mcpo:8000/dw"
echo "con autenticación Bearer. Clave de laboratorio: mcpo-laboratorio (valor de MCPO_API_KEY por defecto)."
