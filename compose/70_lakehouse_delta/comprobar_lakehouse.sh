# Comprueba que el lakehouse está preparado antes de lanzar Spark: configuración de Garage y clave practica.
# Se carga desde los scripts que lanzan tareas Spark con «. ./comprobar_lakehouse.sh» (tras el cd al directorio).
# Si falta algo, sale con un mensaje claro. Sin esta comprobación, Docker crea como directorio el fichero
# de configuración de Garage cuando no existe y el servicio no arranca.
if [ ! -f volumes/garage/garage.toml ] || [ ! -f volumes/garage/practica.env ]; then
  echo "El lakehouse no está preparado (falta volumes/garage/garage.toml o volumes/garage/practica.env)." >&2
  echo "Ejecute antes ./00_init.sh, ./01_arrancar_garage.sh y ./02_crear_lago.sh" >&2
  exit 1
fi
