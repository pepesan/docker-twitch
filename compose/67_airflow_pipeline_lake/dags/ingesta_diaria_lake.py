"""Pipeline diario: llegada de un fichero, validación y carga en el lake por fecha.

  landing/ventas_AAAA-MM-DD.csv  ->  validar  ->  raw/fecha=AAAA-MM-DD/ventas.csv

Cada ejecución trabaja con su fecha lógica. Si se repite, sobrescribe la misma
partición con el mismo contenido: el pipeline es idempotente.
"""

import csv
import random
import shutil
from datetime import datetime
from pathlib import Path

from airflow.sdk import dag, task

LAKE = Path("/opt/airflow/lake")
DISTRITOS = ["Centro", "Norte", "Sur", "Este", "Oeste"]
TRIBUTOS = ["IBI", "IAE", "ICIO", "Tasa de basuras"]
COLUMNAS = ["id", "fecha", "distrito", "tributo", "importe"]


@dag(
    dag_id="ingesta_diaria_lake",
    schedule="@daily",
    start_date=datetime(2026, 12, 1),
    catchup=False,
    default_args={"retries": 1},
    tags=["lake", "laboratorio"],
)
def ingesta_diaria_lake():
    @task
    def llegada(dag_run=None) -> str:
        """Simula la entrega diaria del sistema de origen (un fichero por día).

        Las ejecuciones programadas tienen fecha lógica; las manuales no, así que
        se usa run_after como respaldo.
        """
        fecha_logica = dag_run.logical_date or dag_run.run_after
        fecha = fecha_logica.strftime("%Y-%m-%d")
        destino = LAKE / "landing" / f"ventas_{fecha}.csv"
        destino.parent.mkdir(parents=True, exist_ok=True)
        generador = random.Random(fecha)  # misma fecha, mismo contenido
        with destino.open("w", newline="", encoding="utf-8") as f:
            escritor = csv.writer(f)
            escritor.writerow(COLUMNAS)
            for i in range(1, 51):
                escritor.writerow([
                    i,
                    fecha,
                    generador.choice(DISTRITOS),
                    generador.choice(TRIBUTOS),
                    round(generador.uniform(20, 900), 2),
                ])
        print(f"Llegado {destino.name} con 50 filas")
        return fecha

    @task
    def validar(fecha: str) -> str:
        """Comprueba la cabecera, que haya filas y que los importes sean positivos."""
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
    def cargar_raw(fecha: str) -> int:
        """Copia el fichero validado a su partición de fecha (sobrescribe si ya existe)."""
        origen = LAKE / "landing" / f"ventas_{fecha}.csv"
        particion = LAKE / "raw" / f"fecha={fecha}"
        particion.mkdir(parents=True, exist_ok=True)
        destino = particion / "ventas.csv"
        shutil.copyfile(origen, destino)
        with destino.open(encoding="utf-8") as f:
            filas = sum(1 for _ in f) - 1
        print(f"Cargado {destino} ({filas} filas)")
        return filas

    cargar_raw(validar(llegada()))


ingesta_diaria_lake()
