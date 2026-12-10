"""ETL de laboratorio sobre el dominio tributos: extrae, transforma y carga el resumen de liquidaciones.

  liquidaciones --extraer--> liquidaciones_extraccion --transformar--> liquidaciones_por_contribuyente --cargar--> resumen_liquidaciones

Las tres tareas son SQL sobre la conexión tributos_postgres. El plugin de DataHub para Airflow registra
el DAG (DataFlow) y cada tarea (DataJob) con las tablas de salida de su SQL. La última tarea,
registrar_linaje, declara en DataHub de qué tabla sale cada una (linaje a nivel de dataset), porque
el plugin no emite las tablas de origen.
Datos ficticios; se ejecuta a demanda (sin programación).
"""
from datetime import datetime

from airflow.providers.common.sql.operators.sql import SQLExecuteQueryOperator
from airflow.sdk import dag, task

CONEXION = "tributos_postgres"
GMS = "http://datahub-gms:8080"

# destino -> origen (tablas de la base tributos, esquema public)
ARISTAS = {
    "liquidaciones_extraccion": ["liquidaciones"],
    "liquidaciones_por_contribuyente": ["liquidaciones_extraccion"],
    "resumen_liquidaciones": ["liquidaciones_por_contribuyente"],
}


@dag(
    dag_id="resumen_liquidaciones",
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["tributos", "laboratorio"],
)
def resumen_liquidaciones():
    extraer = SQLExecuteQueryOperator(
        task_id="extraer",
        conn_id=CONEXION,
        sql=[
            "DROP TABLE IF EXISTS liquidaciones_extraccion;",
            """
              CREATE TABLE liquidaciones_extraccion AS
              SELECT contribuyente_id, fecha, importe FROM public.liquidaciones;
            """,
        ],
    )
    transformar = SQLExecuteQueryOperator(
        task_id="transformar",
        conn_id=CONEXION,
        sql=[
            "DROP TABLE IF EXISTS liquidaciones_por_contribuyente;",
            """
              CREATE TABLE liquidaciones_por_contribuyente AS
              SELECT contribuyente_id, COUNT(*) AS liquidaciones, SUM(importe) AS importe_total
              FROM public.liquidaciones_extraccion GROUP BY contribuyente_id;
            """,
        ],
    )
    cargar = SQLExecuteQueryOperator(
        task_id="cargar",
        conn_id=CONEXION,
        sql=[
            "DROP TABLE IF EXISTS resumen_liquidaciones;",
            """
              CREATE TABLE resumen_liquidaciones AS
              SELECT * FROM public.liquidaciones_por_contribuyente;
            """,
        ],
    )

    @task
    def registrar_linaje():
        from datahub.emitter.mce_builder import make_dataset_urn
        from datahub.emitter.mcp import MetadataChangeProposalWrapper
        from datahub.emitter.rest_emitter import DatahubRestEmitter
        from datahub.metadata.schema_classes import (
            DatasetLineageTypeClass, UpstreamClass, UpstreamLineageClass,
        )

        def urn(tabla):
            return make_dataset_urn(platform="postgres", name=f"tributos.public.{tabla}", env="PROD")

        emisor = DatahubRestEmitter(gms_server=GMS)
        try:
            for destino, origenes in ARISTAS.items():
                emisor.emit(MetadataChangeProposalWrapper(
                    entityUrn=urn(destino),
                    aspect=UpstreamLineageClass(upstreams=[
                        UpstreamClass(dataset=urn(o), type=DatasetLineageTypeClass.TRANSFORMED)
                        for o in origenes
                    ]),
                ))
                print(f"[ok] linaje {origenes} -> {destino}")
        finally:
            emisor.close()

    linaje = registrar_linaje()
    extraer >> transformar >> cargar >> linaje


resumen_liquidaciones()
