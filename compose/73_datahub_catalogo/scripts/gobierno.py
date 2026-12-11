"""Gobierno del catálogo (laboratorio, datos ficticios).

- Dominios tributos, urbanismo y plataforma, cada uno con su propietario de dominio.
- Usuarios de laboratorio (corpUserInfo) para iniciar sesión y ver «Your Assets».
- Descripciones de bases de datos, esquemas, bucket, carpeta y datasets.
- Etiquetas de clasificación (Confidencial, Interno) y de producto de datos.
- Glosario «Ayuntamiento» con sus términos, asignados a los datasets.
Las credenciales de los usuarios están en config/datahub/user.props (solo laboratorio).
Idempotente: emite los mismos aspectos en cada ejecución.
"""
import os
import time
import requests
from datahub.emitter.mce_builder import make_user_urn
from datahub.emitter.mcp import MetadataChangeProposalWrapper
from datahub.emitter.rest_emitter import DatahubRestEmitter
from datahub.metadata.schema_classes import (
    CorpUserInfoClass, DomainPropertiesClass, DomainsClass, OwnerClass, OwnershipClass, OwnershipTypeClass,
    EditableDatasetPropertiesClass, EditableContainerPropertiesClass,
    GlobalTagsClass, TagAssociationClass, TagPropertiesClass,
    GlossaryNodeInfoClass, GlossaryTermInfoClass, GlossaryTermsClass, GlossaryTermAssociationClass, AuditStampClass,
)

GMS = os.environ.get("DATAHUB_GMS_URL", "http://datahub-gms:8080")
PLAT = "postgres"

USUARIOS = {
    "ana.tributos": "Ana (responsable de tributos)",
    "luis.urbanismo": "Luis (responsable de urbanismo)",
    "eva.plataforma": "Eva (responsable de la plataforma)",
}
DOMINIOS = {
    "tributos": ("Tributos", "ana.tributos"),
    "urbanismo": ("Urbanismo", "luis.urbanismo"),
    "plataforma": ("Plataforma de datos", "eva.plataforma"),
}
DESCRIPCION_DOMINIO = {
    "tributos": "Liquidaciones, contribuyentes y el producto dp_liquidaciones. Responsable: Ana.",
    "urbanismo": "Expedientes de licencias y el producto dp_expedientes. Responsable: Luis.",
    "plataforma": "Producto de consumo por distrito en el bucket plataforma. Responsable: Eva.",
}
CONTENEDORES = {  # nombre en DataHub -> descripción
    "tributos": "Base de datos del dominio tributos: contribuyentes, liquidaciones y el producto dp_liquidaciones.",
    "public": "Esquema público de tributos: tablas operativas y la vista de publicación dp_liquidaciones.",
    "urbanismo": "Base de datos del dominio urbanismo: expedientes y el producto dp_expedientes.",
    "plataforma": "Bucket S3 de Garage con los productos de consumo de la plataforma.",
    "consumo": "Productos de consumo que cruzan los dominios tributos y urbanismo.",
}
DATASETS = {  # nombre parcial -> (descripción, etiqueta de clasificación, etiqueta de producto, término)
    "tributos.public.contribuyentes": ("Contribuyentes del municipio: identificador, nombre y distrito.", "Confidencial", None, "contribuyente"),
    "tributos.public.liquidaciones": ("Liquidaciones de tributos: contribuyente, fecha e importe.", "Confidencial", None, "liquidacion"),
    "tributos.public.dp_liquidaciones": ("Producto de datos de liquidaciones publicado por el dominio tributos.", "Confidencial", "Producto de datos", "liquidacion"),
    "urbanismo.expedientes": ("Expedientes urbanísticos: fecha de solicitud, de resolución y distrito.", "Interno", None, "expediente"),
    "urbanismo.dp_expedientes": ("Producto de datos de expedientes publicado por el dominio urbanismo.", "Interno", "Producto de datos", "expediente"),
    "plataforma/consumo/resolucion_por_distrito.csv": ("Tiempo medio de resolución de expedientes por distrito, producto de consumo.", "Interno", "Producto de datos", "tiempo-resolucion"),
    # Tablas que crea el DAG de Airflow (dags/resumen_liquidaciones.py): no las ingesta ninguna receta
    "tributos.public.liquidaciones_extraccion": ("Liquidaciones extraídas por el ETL de Airflow: contribuyente, fecha e importe.", "Confidencial", None, "liquidacion"),
    "tributos.public.liquidaciones_por_contribuyente": ("Resumen del ETL de Airflow: número de liquidaciones e importe total por contribuyente.", "Confidencial", None, "liquidacion"),
    "tributos.public.resumen_liquidaciones": ("Resumen de liquidaciones por contribuyente cargado por el ETL de Airflow.", "Confidencial", None, "liquidacion"),
}
# Datasets sin ingesta: el dominio y el propietario se asignan aquí (la receta de ingesta no los conoce)
DATASETS_ETL = {
    "tributos.public.liquidaciones_extraccion",
    "tributos.public.liquidaciones_por_contribuyente",
    "tributos.public.resumen_liquidaciones",
}
TERMINOS = {  # id -> (nombre, definición)
    "contribuyente": ("Contribuyente", "Persona física o jurídica obligada al pago de tributos municipales."),
    "liquidacion": ("Liquidación", "Cálculo de una deuda tributaria con su importe y su fecha."),
    "expediente": ("Expediente", "Tramitación administrativa de una licencia u otra solicitud urbanística."),
    "tiempo-resolucion": ("Tiempo de resolución", "Días medios que tarda el ayuntamiento en resolver un expediente."),
}
ETIQUETAS = ["Confidencial", "Interno", "Producto de datos"]
CLASIFICACION_CONTENEDORES = {  # contenedor -> (clasificación, término del glosario)
    "tributos": ("Confidencial", "liquidacion"),
    "public": ("Confidencial", "liquidacion"),
    "urbanismo": ("Interno", "expediente"),
    "plataforma": ("Interno", "tiempo-resolucion"),
    "consumo": ("Interno", "tiempo-resolucion"),
}


def buscar(tipo, nombre_busqueda="*"):
    consulta = {"query": "query($t: EntityType!, $q: String!) { search(input:{type:$t, query:$q, start:0, count:100}) { searchResults { entity { urn type ... on Container { properties { name } } ... on Dataset { name } } } } }",
                "variables": {"t": tipo, "q": nombre_busqueda}}
    r = requests.post(f"{GMS}/api/graphql", json=consulta, timeout=30)
    r.raise_for_status()
    return [x["entity"] for x in r.json()["data"]["search"]["searchResults"]]


def emitir(emisor, urn, aspecto):
    emisor.emit(MetadataChangeProposalWrapper(entityUrn=urn, aspect=aspecto))


def main():
    emisor = DatahubRestEmitter(gms_server=GMS)

    for usuario, nombre in USUARIOS.items():
        emitir(emisor, make_user_urn(usuario),
               CorpUserInfoClass(active=True, displayName=nombre, fullName=nombre, title="Laboratorio"))
        print(f"[ok] usuario {usuario}")

    for dominio, (nombre, responsable) in DOMINIOS.items():
        urn = f"urn:li:domain:{dominio}"
        emitir(emisor, urn, DomainPropertiesClass(name=nombre, description=DESCRIPCION_DOMINIO[dominio]))
        emitir(emisor, urn, OwnershipClass(owners=[OwnerClass(
            owner=make_user_urn(responsable), type=OwnershipTypeClass.BUSINESS_OWNER)]))
        print(f"[ok] dominio {dominio} propietario: {responsable}")

    contenedores = {}
    for e in buscar("CONTAINER"):
        contenedores.setdefault(e["properties"]["name"], e["urn"])
    for nombre, descripcion in CONTENEDORES.items():
        if nombre in contenedores:
            emitir(emisor, contenedores[nombre], EditableContainerPropertiesClass(description=descripcion))
            clasif, termino = CLASIFICACION_CONTENEDORES[nombre]
            etiquetas = [TagAssociationClass(tag=f"urn:li:tag:{clasif}")]
            if nombre == "consumo":
                etiquetas.append(TagAssociationClass(tag="urn:li:tag:Producto de datos"))
            emitir(emisor, contenedores[nombre], GlobalTagsClass(tags=etiquetas))
            emitir(emisor, contenedores[nombre], GlossaryTermsClass(
                terms=[GlossaryTermAssociationClass(urn=f"urn:li:glossaryTerm:{termino}")],
                auditStamp=AuditStampClass(time=int(time.time() * 1000), actor="urn:li:corpuser:datahub")))
            print(f"[ok] descripción, etiqueta y término del contenedor {nombre}")
        else:
            print(f"[aviso] contenedor {nombre} no encontrado todavía")

    for etiqueta in ETIQUETAS:
        emitir(emisor, f"urn:li:tag:{etiqueta}", TagPropertiesClass(name=etiqueta))

    nodo = "urn:li:glossaryNode:ayuntamiento"
    emitir(emisor, nodo, GlossaryNodeInfoClass(name="Ayuntamiento", definition="Términos del ayuntamiento ficticio del laboratorio."))
    for tid, (nombre, definicion) in TERMINOS.items():
        emitir(emisor, f"urn:li:glossaryTerm:{tid}", GlossaryTermInfoClass(
            name=nombre, definition=definicion, termSource="INTERNAL", parentNode=nodo))
    print("[ok] glosario Ayuntamiento con", len(TERMINOS), "términos")

    datasets = {}
    for e in buscar("DATASET"):
        # urn:li:dataset:(urn:li:dataPlatform:<plataforma>,<nombre completo>,PROD)
        datasets[e["urn"].split(",", 1)[1].rsplit(",", 1)[0]] = e["urn"]
    for nombre_corto, (descripcion, clasif, producto, termino) in DATASETS.items():
        urn = datasets.get(nombre_corto)
        if urn is None:
            print(f"[aviso] dataset {nombre_corto} no encontrado todavía")
            continue
        emitir(emisor, urn, EditableDatasetPropertiesClass(description=descripcion))
        if nombre_corto in DATASETS_ETL:
            dominio, responsable = DOMINIOS["tributos"]
            emitir(emisor, urn, DomainsClass(domains=["urn:li:domain:tributos"]))
            emitir(emisor, urn, OwnershipClass(owners=[OwnerClass(
                owner=make_user_urn(responsable), type=OwnershipTypeClass.DATAOWNER)]))
        etiquetas = [TagAssociationClass(tag=f"urn:li:tag:{clasif}")]
        if producto:
            etiquetas.append(TagAssociationClass(tag=f"urn:li:tag:{producto}"))
        emitir(emisor, urn, GlobalTagsClass(tags=etiquetas))
        emitir(emisor, urn, GlossaryTermsClass(
            terms=[GlossaryTermAssociationClass(urn=f"urn:li:glossaryTerm:{termino}")],
            auditStamp=AuditStampClass(time=int(time.time() * 1000), actor="urn:li:corpuser:datahub")))
        print(f"[ok] dataset {nombre_corto}: {clasif}, término {termino}")


if __name__ == "__main__":
    main()
