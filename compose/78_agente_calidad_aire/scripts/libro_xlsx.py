"""Lector mínimo de libros .xlsx con la biblioteca estándar (zipfile y xml), sin dependencias.

Devuelve, por hoja, una lista de filas. Cada fila es una lista de valores (texto, número o None) con
la posición de cada columna, de modo que el índice de fila coincide con el número de fila del libro menos uno.
Solo lee: el fichero se trata como dato no confiable y nunca se ejecuta.
"""
import re
import xml.etree.ElementTree as ET
import zipfile

NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
      "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships"}


def _columna(referencia):
    letras = re.match(r"[A-Z]+", referencia).group(0)
    indice = 0
    for letra in letras:
        indice = indice * 26 + (ord(letra) - ord("A") + 1)
    return indice - 1


def _cadenas_compartidas(libro):
    if "xl/sharedStrings.xml" not in libro.namelist():
        return []
    raiz = ET.fromstring(libro.read("xl/sharedStrings.xml"))
    return ["".join(t.text or "" for t in si.iter(f"{{{NS['m']}}}t")) for si in raiz.findall("m:si", NS)]


def _valor(celda, cadenas):
    tipo = celda.get("t")
    if tipo == "inlineStr":
        return "".join(t.text or "" for t in celda.iter(f"{{{NS['m']}}}t")) or None
    v = celda.find("m:v", NS)
    if v is None or v.text is None:
        return None
    if tipo == "s":
        return cadenas[int(v.text)]
    if tipo in ("str", "e"):
        return v.text
    if tipo == "b":
        return v.text == "1"
    try:
        numero = float(v.text)
        return int(numero) if numero.is_integer() else numero
    except ValueError:
        return v.text


def hojas(ruta):
    """Devuelve {nombre_de_hoja: [fila, fila, ...]}."""
    with zipfile.ZipFile(ruta) as libro:
        cadenas = _cadenas_compartidas(libro)
        relaciones = ET.fromstring(libro.read("xl/_rels/workbook.xml.rels"))
        destino = {r.get("Id"): r.get("Target") for r in relaciones}
        raiz = ET.fromstring(libro.read("xl/workbook.xml"))
        resultado = {}
        for hoja in raiz.find("m:sheets", NS):
            nombre = hoja.get("name")
            rid = hoja.get(f"{{{NS['r']}}}id")
            ruta_hoja = "xl/" + destino[rid].lstrip("/").removeprefix("xl/")
            xml_hoja = ET.fromstring(libro.read(ruta_hoja))
            filas = []
            for fila in xml_hoja.iter(f"{{{NS['m']}}}row"):
                numero = int(fila.get("r"))
                while len(filas) < numero - 1:
                    filas.append([])
                valores = {}
                for celda in fila.findall("m:c", NS):
                    valores[_columna(celda.get("r"))] = _valor(celda, cadenas)
                ancho = max(valores) + 1 if valores else 0
                filas.append([valores.get(c) for c in range(ancho)])
            resultado[nombre] = filas
        return resultado
