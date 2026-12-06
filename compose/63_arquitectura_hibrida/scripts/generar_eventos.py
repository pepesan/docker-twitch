"""Genera eventos de pagos web en JSON Lines, uno por línea, para enviarlos a Kafka.

Uso: generar_eventos.py <primer_indice> <cantidad>
El índice define el event_id, así que volver a enviar el mismo rango no duplica eventos
para la capa bronze (el MERGE los descarta).
"""
import json
import sys
from datetime import date, timedelta


def main():
    inicio = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    cantidad = int(sys.argv[2]) if len(sys.argv) > 2 else 100
    base = date(2026, 1, 5)
    for i in range(inicio, inicio + cantidad):
        evento = {
            "event_id": f"web-{i:06d}",
            "contribuyente_id": ((i * 11) % 30) + 1,
            "fecha": (base + timedelta(days=(i * 17) % 120)).isoformat(),
            "importe": round(15 + (i * 53) % 420 + 0.5, 2),
        }
        print(json.dumps(evento, ensure_ascii=False))


if __name__ == "__main__":
    main()
