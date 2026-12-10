"""Linaje del producto de consumo de la plataforma (ejemplo 61), con el SDK de DataHub.

La ingesta registra cada dataset por separado, pero no sabe que resolucion_por_distrito.csv se calcula cruzando
dp_liquidaciones (tributos) y dp_expedientes (urbanismo): eso lo declara la plataforma aquí.

Modos (desde la raíz del ejemplo, con el compose en marcha):
  emitir   declara las aristas origen -> producto de consumo
  ver      muestra de qué depende el producto y qué depende de cada producto de dominio
"""
import os
import sys

from datahub.metadata.urns import DatasetUrn
from datahub.sdk import DataHubClient

SERVIDOR = os.environ.get("DATAHUB_GMS_URL", "http://datahub-gms:8080")

# Nombres tal como los registra la ingesta: PostgreSQL db.schema.tabla, MySQL db.tabla, S3 bucket/ruta
PRODUCTO_CONSUMO = DatasetUrn(platform="s3", name="plataforma/consumo/resolucion_por_distrito.csv")
ORIGENES = [
    DatasetUrn(platform="postgres", name="tributos.public.dp_liquidaciones"),
    DatasetUrn(platform="mysql", name="urbanismo.dp_expedientes"),
]


def emitir(cliente):
    for origen in ORIGENES:
        cliente.lineage.add_lineage(upstream=origen, downstream=PRODUCTO_CONSUMO)
        print(f"[ok] {origen.name}  ->  {PRODUCTO_CONSUMO.name}")


def etiqueta(resultado):
    """Plataforma y nombre de un resultado de linaje (el SDK no rellena el campo name)."""
    urn = DatasetUrn.from_string(resultado.urn)
    return f"{str(urn.platform).rsplit(':', 1)[-1]} {urn.name}"


def ver(cliente):
    print("Upstream del producto de consumo (de qué depende):")
    for r in cliente.lineage.get_lineage(source_urn=PRODUCTO_CONSUMO, direction="upstream", max_hops=2):
        print(f"  ({r.hops}) {etiqueta(r)}")
    for origen in ORIGENES:
        print(f"\nDownstream de {origen.name} (qué depende de él):")
        for r in cliente.lineage.get_lineage(source_urn=origen, direction="downstream", max_hops=2):
            print(f"  ({r.hops}) {etiqueta(r)}")


MODOS = {"emitir": emitir, "ver": ver}

if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in MODOS:
        sys.exit("Uso: linaje.py emitir|ver")
    MODOS[sys.argv[1]](DataHubClient(server=SERVIDOR))
