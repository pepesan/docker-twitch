#!/bin/bash
# Solución del ejercicio 8 (presentación M3, sección 6): revisar una skill ajena antes de instalarla.
# Busca skills de PDF, toma la primera de anthropics/skills, lee su SKILL.md y lista los ficheros
# de su carpeta. No instala nada y no ejecuta ningún script de la skill.
set -e
cd "$(dirname "$0")"

OWNER_REPO=anthropics/skills
SKILL=pdf

echo "==> Búsqueda: npx skills find $SKILL (solo el listado)"
npx -y skills find "$SKILL" | grep -E "^[^ ]+@[^ ]+ " | head -5

echo
echo "==> Carpeta de la skill en $OWNER_REPO (sin instalar)"
curl -sf "https://api.github.com/repos/$OWNER_REPO/contents/skills/$SKILL" \
  | python3 -c '
import json, sys
for f in json.load(sys.stdin):
    print("{:5} {}".format(f["type"], f["name"]))
'

echo
echo "==> Primeras líneas de SKILL.md (nombre, descripción y permisos que declara)"
curl -sf "https://raw.githubusercontent.com/$OWNER_REPO/main/skills/$SKILL/SKILL.md" | head -20

echo
echo "Revisión: anota origen, si hay scripts/ y qué comandos ejecutaría antes de instalarla."
