# Plantilla de Garage. 00_init.sh sustituye los marcadores __RPC_SECRET__ y __ADMIN_TOKEN__
# con valores generados al azar en ./volumes/garage/garage.toml (no se guardan secretos en el repo).
metadata_dir = "/var/lib/garage/meta"
data_dir = "/var/lib/garage/data"
db_engine = "sqlite"
replication_factor = 1

rpc_bind_addr = "[::]:3901"
rpc_public_addr = "garage:3901"
rpc_secret = "__RPC_SECRET__"

[s3_api]
api_bind_addr = "[::]:3900"
s3_region = "garage"
root_domain = ".s3.garage.localhost"

[admin]
api_bind_addr = "[::]:3903"
admin_token = "__ADMIN_TOKEN__"
