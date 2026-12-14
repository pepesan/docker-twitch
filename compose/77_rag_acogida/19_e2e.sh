#!/bin/bash
# Prueba de extremo a extremo: init, arranque, modelos, creación del modelo, consulta, evaluación y destrucción.
# No borra ./models: los modelos se conservan entre ejecuciones (20_destroy.sh tampoco los borra).
set -e
cd "$(dirname "$0")"
paso() { echo; echo "=== $1 ==="; }

paso "00 init";              ./00_init.sh
paso "01 arrancar";          ./01_arrancar.sh
paso "02 modelos";           ./02_modelos.sh
paso "03 crear modelo";      ./03_crear_modelo.sh
paso "04 consulta";          ./04_consultar.sh "¿Dónde se encuentra el comedor?"
paso "05 evaluación";        ./05_evaluar.sh | tee evidencias/e2e_evaluacion.log
paso "resumen";              grep -E "HECHOS|FUERA_DEL_MANUAL" evidencias/e2e_evaluacion.log
paso "20 destruir";          ./20_destroy.sh
echo
echo "E2E correcto. Modelos conservados en ./models."
