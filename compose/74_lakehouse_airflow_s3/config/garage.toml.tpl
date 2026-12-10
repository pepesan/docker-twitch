metadata_dir = "/var/lib/garage/meta"
data_dir = "/var/lib/garage/data"

block_size = 1048576
replication_factor = 1
consistency_mode = "consistent"

rpc_bind_addr = "0.0.0.0:3901"
rpc_public_addr = "garage:3901"
# Plantilla: 00b_configuracion_garage.sh sustituye __RPC_SECRET__ por un valor aleatorio (openssl rand -hex 32)
# y escribe el resultado en volumes/garage/garage.toml, fuera del repositorio.
rpc_secret = "__RPC_SECRET__"
[s3_api]
api_bind_addr = "0.0.0.0:3900"
s3_region = "garage"

[s3_web]
bind_addr = "0.0.0.0:3902"
root_domain = "localhost"
# API de administración: la usa Garage UI (interfaz web) y solo se publica en la red de Compose.
[admin]
api_bind_addr = "0.0.0.0:3903"
admin_token = "__ADMIN_TOKEN__"
