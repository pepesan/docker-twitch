"""Genera los ficheros de origen del lakehouse (CSV ficticios y deterministas).

- contribuyentes.csv         : maestro de contribuyentes (carga inicial)
- liquidaciones_dia1.csv     : 300 liquidaciones, sin columna canal_pago (carga inicial)
- liquidaciones_dia2.csv     : 40 filas: 20 correcciones de liquidaciones existentes + 20 nuevas,
                               con la columna canal_pago (carga incremental con MERGE)
"""

import csv
import os
from datetime import date, timedelta

DESTINO = os.environ.get("RAW_DIR", "/raw")
DISTRITOS = ["Norte", "Sur", "Este", "Oeste", "Centro"]
TRIBUTOS = [
    ("IBI urbano", 412.50), ("IAE", 180.00), ("Tasa de basuras", 118.00),
    ("Tasa de agua", 64.30), ("Tasa de terrazas", 310.00),
    ("Licencia de obra menor", 85.00), ("Licencia de actividad", 240.00),
    ("Multa de tráfico", 90.00),
]
CANALES_PAGO = ["oficina", "web", "domiciliacion"]
INICIO = date(2025, 1, 6)


def liquidacion(i):
    tributo, cuota = TRIBUTOS[(i * 5) % len(TRIBUTOS)]
    recibos = (i % 4) + 1
    return {
        "liquidacion_id": i,
        "contribuyente_id": ((i * 7) % 30) + 1,
        "tributo": tributo,
        "recibos": recibos,
        "importe": f"{cuota * recibos:.2f}",
        "fecha": (INICIO + timedelta(days=(i * 13) % 540)).isoformat(),
    }


def escribir(nombre, filas, campos):
    os.makedirs(DESTINO, exist_ok=True)
    ruta = os.path.join(DESTINO, nombre)
    with open(ruta, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=campos)
        writer.writeheader()
        writer.writerows(filas)
    print(f"[ok] {ruta}: {len(filas)} filas")


def main():
    contribuyentes = [
        {"contribuyente_id": c, "nombre": f"Contribuyente {c:02d}",
         "distrito": DISTRITOS[c % len(DISTRITOS)]}
        for c in range(1, 31)
    ]
    escribir("contribuyentes.csv", contribuyentes, ["contribuyente_id", "nombre", "distrito"])

    dia1 = [liquidacion(i) for i in range(1, 301)]
    escribir("liquidaciones_dia1.csv", dia1,
             ["liquidacion_id", "contribuyente_id", "tributo", "recibos", "importe", "fecha"])

    # Día 2: las liquidaciones 1-20 se corrigen (anulación parcial) y las 301-320 son nuevas
    dia2 = []
    for i in range(1, 21):
        l = liquidacion(i)
        l["importe"] = f"{float(l['importe']) * 0.9:.2f}"
        l["canal_pago"] = CANALES_PAGO[i % len(CANALES_PAGO)]
        dia2.append(l)
    for i in range(301, 321):
        l = liquidacion(i)
        l["canal_pago"] = CANALES_PAGO[i % len(CANALES_PAGO)]
        dia2.append(l)
    escribir("liquidaciones_dia2.csv", dia2,
             ["liquidacion_id", "contribuyente_id", "tributo", "recibos", "importe", "fecha",
              "canal_pago"])


if __name__ == "__main__":
    main()
