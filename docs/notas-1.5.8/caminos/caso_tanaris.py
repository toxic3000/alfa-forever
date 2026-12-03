"""El caso del coordinador (capturas 5 y 6): Marjal Revolcafango 65.5, 66.6 -> Dirge Hojágil (Gadgetzan).
¿Qué hace Senderos? ¿Y la red de antes? Y los vecinos: Theramore, Baldíos, Las Mil Agujas -> Tanaris."""
import json
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes, RAIZ, largo  # noqa: E402

MARCOS = json.load(open(os.path.join(RAIZ, "tools", "mapas.json")))["marcos"]


def mundo(ui, mx, my):
    m = MARCOS[str(ui)]
    return m["c"], m["top"] + (m["bottom"] - m["top"]) * my / 100, m["left"] + (m["right"] - m["left"]) * mx / 100


def amapa(ui, wx, wy):
    m = MARCOS[str(ui)]
    return 100 * (wy - m["left"]) / (m["right"] - m["left"]), 100 * (wx - m["top"]) / (m["bottom"] - m["top"])


def zonas_de(pl, c=1):
    """Por dónde pasa: la zona (uiMap) de cada ~300 yd, sin repetir"""
    out = []
    pts = [(pl[k], pl[k + 1]) for k in range(0, len(pl) - 1, 2)]
    for (x, y) in pts:
        z = None
        for ui, m in MARCOS.items():
            if m["c"] != c or m.get("tipo") != 3:
                continue
            if m["bottom"] <= x <= m["top"] and m["right"] <= y <= m["left"]:
                z = int(ui)
                break
        if not out or out[-1] != z:
            out.append(z)
    return out


NOMBRES = {1411: "Durotar", 1412: "Mulgore", 1413: "Baldíos", 1414: "Kalimdor", 1440: "Vallefresno", 1442: "Sierra Espolón",
           1443: "Desolace", 1444: "Feralas", 1445: "Marjal Revolcafango", 1446: "Tanaris", 1441: "Las Mil Agujas",
           1449: "Un'Goro", 1454: "Orgrimmar", 1456: "Cima del Trueno", 1447: "Azshara", 1448: "Frondavil", 1439: "Costa Oscura"}

if __name__ == "__main__":
    A = Arnes(mapas=(1,))
    dirge = (1, -7168, -3850)
    casos = [
        ("Marjal 65.5,66.6 -> Dirge (Gadgetzan)", mundo(1445, 65.5, 66.6), dirge),
        ("Theramore (vuelo) -> Dirge", (1, -3825.4, -4516.6), dirge),
        ("Marjal 46,22 (Campamento) -> Dirge", mundo(1445, 46, 22), dirge),
        ("Baldíos Trinquete 63,37 -> Dirge", mundo(1413, 63, 37), dirge),
        ("Baldíos sur (Gran Elevador) 44,90 -> Dirge", mundo(1413, 44, 90), dirge),
        ("Mil Agujas Desolación del Rastro 79,77 -> Dirge", mundo(1441, 79, 77), dirge),
        ("Mil Agujas Ciudad Peñasco 46,51 -> Dirge", mundo(1441, 46, 51), dirge),
        ("Marjal 65.5,66.6 -> Theramore", mundo(1445, 65.5, 66.6), (1, -3825.4, -4516.6)),
    ]
    for nombre, (c1, x1, y1), (c2, x2, y2) in casos:
        recto = math.hypot(x2 - x1, y2 - y1)
        r = A.buscar(c1, x1, y1, x2, y2)
        red, ydr = A.red.camino(c1, x1, y1, x2, y2)
        print("== %s: recta %.0f yd" % (nombre, recto))
        if "pts" in r:
            print("   SENDEROS %.0f yd (%.2fx) en %.0f ms, %s nodos%s | por: %s" % (
                r["yd"], r["yd"] / recto, r["ms"], r["vistos"], " (corredor)" if r["corredor"] else "",
                " > ".join(NOMBRES.get(z, str(z)) for z in zonas_de(r["pts"]))))
            cl = A.clases(c1, r.get("celdas", []))
            nado = sum(1 for q in cl if q[3] == 2)
            baja = sum(1 for q in cl if q[3] == 1)
            print("   celdas %d, a nado %d, agua baja %d" % (len(cl), nado, baja))
        else:
            print("   SENDEROS sin camino: %s en %.0f ms, %s nodos%s" % (r["motivo"], r["ms"], r["vistos"], " (probó el corredor)" if r["corredor"] else ""))
        print("   RED DE ANTES %.0f yd (%.2fx) | por: %s" % (ydr, ydr / recto, " > ".join(NOMBRES.get(z, str(z)) for z in zonas_de(red))))
        print("     puntos de la red (mapa de zona):", " ".join("(%.0f,%.0f)" % (red[k], red[k + 1]) for k in range(0, len(red), max(2, (len(red) // 24) * 2))))
