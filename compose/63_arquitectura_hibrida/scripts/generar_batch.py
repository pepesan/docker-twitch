"""Genera las fuentes por lotes: contribuyentes del padrón y pagos de la ventanilla física.

Datos ficticios y deterministas: siempre salen los mismos ficheros.
Salida en $LANDING_DIR/batch/ (CSV).
"""
import csv
import os
from datetime import date, timedelta
from pathlib import Path

LANDING = Path(os.environ.get("LANDING_DIR", "/landing"))
DISTRITOS = ["Norte", "Sur", "Este", "Oeste", "Centro"]


def main():
    destino = LANDING / "batch"
    destino.mkdir(parents=True, exist_ok=True)

    with open(destino / "contribuyentes.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["contribuyente_id", "nombre", "distrito"])
        for i in range(1, 31):
            w.writerow([i, f"Contribuyente {i:02d}", DISTRITOS[i % 5]])

    inicio = date(2026, 1, 5)
    with open(destino / "pagos_ventanilla.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["pago_id", "contribuyente_id", "fecha", "importe"])
        for i in range(1, 201):
            contribuyente = ((i * 7) % 30) + 1
            fecha = inicio + timedelta(days=(i * 13) % 90)
            importe = 20 + (i * 37) % 380
            w.writerow([f"V{i:05d}", contribuyente, fecha.isoformat(), f"{importe:.2f}"])

    print(f"Fuentes por lotes escritas en {destino}")


if __name__ == "__main__":
    main()
