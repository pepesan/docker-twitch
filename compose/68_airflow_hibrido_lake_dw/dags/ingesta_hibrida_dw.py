"""Pipeline híbrido orquestado por Airflow: fichero de origen -> lake -> DW -> capa gold.

  landing/ventas_AAAA-MM-DD.csv
      -> validar
      -> lake: raw/fecha=AAAA-MM-DD/ventas.csv        (archivo del dato tal cual llega)
      -> DW: tabla ventas (PostgreSQL)                 (carga idempotente por fecha)
      -> control de calidad: filas del origen = filas del DW
      -> capa gold: resumen_distrito                   (agregado diario)

Cada tarea depende de la anterior: si la validación falla, no se carga nada.
Repetir una fecha sustituye sus filas en el DW, así que no duplica datos.
"""

import csv
import random
import shutil
from datetime import datetime
from pathlib import Path

from airflow.providers.postgres.hooks.postgres import PostgresHook
from airflow.sdk import dag, task

LAKE = Path("/opt/airflow/lake")
CONEXION_DW = "dw_postgres"
DISTRITOS = ["Centro", "Norte", "Sur", "Este", "Oeste"]
TRIBUTOS = ["IBI", "IAE", "ICIO", "Tasa de basuras"]
COLUMNAS = ["id", "fecha", "distrito", "tributo", "importe"]
FILAS_POR_DIA = 50


@dag(
    dag_id="ingesta_hibrida_dw",
    schedule="@daily",
    start_date=datetime(2026, 12, 1),
    catchup=False,
    default_args={"retries": 1},
    tags=["hibrida", "lake", "dw", "laboratorio"],
)
def ingesta_hibrida_dw():
    @task
    def llegada(dag_run=None) -> str:
        """Simula la entrega diaria del sistema de origen.

        Las ejecuciones manuales no tienen fecha lógica: se usa run_after como respaldo.
        """
        fecha = (dag_run.logical_date or dag_run.run_after).strftime("%Y-%m-%d")
        destino = LAKE / "landing" / f"ventas_{fecha}.csv"
        destino.parent.mkdir(parents=True, exist_ok=True)
        generador = random.Random(fecha)  # misma fecha, mismo contenido
        with destino.open("w", newline="", encoding="utf-8") as f:
            escritor = csv.writer(f)
            escritor.writerow(COLUMNAS)
            for i in range(1, FILAS_POR_DIA + 1):
                escritor.writerow([i, fecha, generador.choice(DISTRITOS),
                                   generador.choice(TRIBUTOS),
                                   round(generador.uniform(20, 900), 2)])
        print(f"Llegado {destino.name} con {FILAS_POR_DIA} filas")
        return fecha

    @task
    def validar(fecha: str) -> str:
        """Cabecera, filas y importes positivos. Si algo falla, el DAG se detiene aquí."""
        origen = LAKE / "landing" / f"ventas_{fecha}.csv"
        if not origen.exists():
            raise FileNotFoundError(f"No ha llegado {origen.name}")
        with origen.open(encoding="utf-8") as f:
            lector = csv.DictReader(f)
            if lector.fieldnames != COLUMNAS:
                raise ValueError(f"Cabecera inesperada: {lector.fieldnames}")
            filas = list(lector)
        if not filas:
            raise ValueError("El fichero no tiene filas")
        if any(float(fila["importe"]) <= 0 for fila in filas):
            raise ValueError("Hay importes no positivos")
        print(f"Validado {origen.name}: {len(filas)} filas")
        return fecha

    @task
    def cargar_lake(fecha: str) -> str:
        """Guarda el fichero validado en su partición del lake (sobrescribe si existe)."""
        particion = LAKE / "raw" / f"fecha={fecha}"
        particion.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(LAKE / "landing" / f"ventas_{fecha}.csv", particion / "ventas.csv")
        print(f"Lake: raw/fecha={fecha}/ventas.csv")
        return fecha

    @task
    def cargar_dw(fecha: str) -> int:
        """Sustituye las filas de la fecha en el DW dentro de una transacción."""
        filas = []
        with (LAKE / "raw" / f"fecha={fecha}" / "ventas.csv").open(encoding="utf-8") as f:
            for fila in csv.DictReader(f):
                filas.append((int(fila["id"]), fila["fecha"], fila["distrito"],
                              fila["tributo"], float(fila["importe"])))
        conexion = PostgresHook(postgres_conn_id=CONEXION_DW).get_conn()
        try:
            with conexion.cursor() as cur:
                cur.execute("DELETE FROM ventas WHERE fecha = %s", (fecha,))
                cur.executemany(
                    "INSERT INTO ventas (id, fecha, distrito, tributo, importe) "
                    "VALUES (%s, %s, %s, %s, %s)", filas)
            conexion.commit()
        finally:
            conexion.close()
        print(f"DW: {len(filas)} filas de {fecha} en ventas")
        return len(filas)

    @task
    def control_calidad(fecha: str, filas_cargadas: int) -> str:
        """Compara las filas del origen con las del DW y deja constancia en control_cargas."""
        with (LAKE / "landing" / f"ventas_{fecha}.csv").open(encoding="utf-8") as f:
            filas_origen = sum(1 for _ in f) - 1
        filas_dw = PostgresHook(postgres_conn_id=CONEXION_DW).get_first(
            "SELECT COUNT(*) FROM ventas WHERE fecha = %s", parameters=(fecha,))[0]
        if not (filas_origen == filas_cargadas == filas_dw):
            raise ValueError(f"Control: origen={filas_origen}, cargado={filas_cargadas}, dw={filas_dw}")
        PostgresHook(postgres_conn_id=CONEXION_DW).run(
            "INSERT INTO control_cargas (fecha, filas_origen, filas_dw) VALUES (%s, %s, %s) "
            "ON CONFLICT (fecha) DO UPDATE SET filas_origen = EXCLUDED.filas_origen, "
            "filas_dw = EXCLUDED.filas_dw, cargado_en = now()",
            parameters=(fecha, filas_origen, filas_dw))
        print(f"Control correcto para {fecha}: {filas_dw} filas")
        return fecha

    @task
    def resumen_gold(fecha: str) -> int:
        """Recalcula el agregado diario por distrito a partir del DW."""
        PostgresHook(postgres_conn_id=CONEXION_DW).run(
            "INSERT INTO resumen_distrito (fecha, distrito, liquidaciones, recaudado) "
            "SELECT fecha, distrito, COUNT(*), SUM(importe) FROM ventas WHERE fecha = %s "
            "GROUP BY fecha, distrito "
            "ON CONFLICT (fecha, distrito) DO UPDATE SET "
            "liquidaciones = EXCLUDED.liquidaciones, recaudado = EXCLUDED.recaudado",
            parameters=(fecha,))
        filas = PostgresHook(postgres_conn_id=CONEXION_DW).get_first(
            "SELECT COUNT(*) FROM resumen_distrito WHERE fecha = %s", parameters=(fecha,))[0]
        print(f"Capa gold: {filas} distritos para {fecha}")
        return filas

    fecha_lake = cargar_lake(validar(llegada()))
    filas = cargar_dw(fecha_lake)
    fecha_ok = control_calidad(fecha_lake, filas)
    resumen_gold(fecha_ok)


ingesta_hibrida_dw()
