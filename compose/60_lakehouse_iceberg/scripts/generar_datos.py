"""Genera los ficheros de origen del lakehouse (CSV ficticios y deterministas).

- clientes.csv          : maestro de clientes (carga inicial)
- pedidos_dia1.csv      : 300 pedidos, sin columna canal (carga inicial)
- pedidos_dia2.csv      : 40 filas: 20 cambios de pedidos existentes + 20 pedidos nuevos,
                          con la columna canal (carga incremental con MERGE)
"""

import csv
import os
from datetime import date, timedelta

DESTINO = os.environ.get("RAW_DIR", "/raw")
REGIONES = ["Norte", "Sur", "Este", "Oeste", "Centro"]
PRODUCTOS = [
    ("Portatil", 899.00), ("Auriculares", 79.90), ("Monitor", 249.00),
    ("Cafetera", 59.50), ("Silla", 319.00), ("Teclado", 89.00),
    ("Bicicleta", 540.00), ("Botella", 18.50),
]
CANALES = ["web", "tienda", "telefono"]
INICIO = date(2025, 1, 6)


def pedido(i):
    producto, precio = PRODUCTOS[(i * 5) % len(PRODUCTOS)]
    cantidad = (i % 4) + 1
    return {
        "pedido_id": i,
        "cliente_id": ((i * 7) % 30) + 1,
        "producto": producto,
        "cantidad": cantidad,
        "importe": f"{precio * cantidad:.2f}",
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
    clientes = [
        {"cliente_id": c, "nombre": f"Cliente {c:02d}", "region": REGIONES[c % len(REGIONES)]}
        for c in range(1, 31)
    ]
    escribir("clientes.csv", clientes, ["cliente_id", "nombre", "region"])

    dia1 = [pedido(i) for i in range(1, 301)]
    escribir("pedidos_dia1.csv", dia1,
             ["pedido_id", "cliente_id", "producto", "cantidad", "importe", "fecha"])

    # Día 2: los pedidos 1-20 cambian de importe (devolución parcial) y los 301-320 son nuevos
    dia2 = []
    for i in range(1, 21):
        p = pedido(i)
        p["importe"] = f"{float(p['importe']) * 0.9:.2f}"
        p["canal"] = CANALES[i % len(CANALES)]
        dia2.append(p)
    for i in range(301, 321):
        p = pedido(i)
        p["canal"] = CANALES[i % len(CANALES)]
        dia2.append(p)
    escribir("pedidos_dia2.csv", dia2,
             ["pedido_id", "cliente_id", "producto", "cantidad", "importe", "fecha", "canal"])


if __name__ == "__main__":
    main()
