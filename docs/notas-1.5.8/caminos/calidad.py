"""Calidad de los caminos a pie (1.5.8, área caminos): cientos de pares origen-destino reales en los dos
continentes, con el buscador de la flecha tal cual (tope de nodos, prisa, corredor de la red de antes) y,
para comparar, la red de antes (bots de CMaNGOS) y el mismo buscador sin tope (lo mejor que da el mapa a pie).

  .venv/Scripts/python -I docs/notas-1.5.8/caminos/calidad.py [--pares N] [--procesos P]
Escribe docs/notas-1.5.8/caminos/calidad.json (una fila por par).
"""
import json
import math
import multiprocessing as mp
import os
import random
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes, RAIZ, largo  # noqa: E402
import puntos as PU  # noqa: E402

BINS = [(100, 400), (400, 1000), (1000, 2000), (2000, 3500), (3500, 6000)]
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "calidad.json")


def sin_tope_texto():
    t = open(os.path.join(RAIZ, "motor", "Alfa", "Viaje", "Senderos.lua"), encoding="utf-8").read()
    assert "local TOPE = 120000" in t
    return t.replace("local TOPE = 120000", "local TOPE = 4000000")


_A = {}


def arnes(c, sin_tope=False):
    k = (c, sin_tope)
    if k not in _A:
        _A[k] = Arnes(mapas=(c,), senderos_texto=sin_tope_texto() if sin_tope else None, rapido=True)
    return _A[k]


def agua(A, c, r):
    cl = A.clases(c, r.get("celdas", []))
    nado = sum(1 for q in cl if q[3] == 2)
    baja = sum(1 for q in cl if q[3] == 1)
    camino = sum(1 for q in cl if q[3] == 3)
    return nado, baja, camino, len(cl)


def medir(tarea):
    c, pares = tarea
    A = arnes(c)
    out = []
    for p in pares:
        (t1, i1, _, x1, y1, z1), (t2, i2, _, x2, y2, z2), extra = p
        recto = math.hypot(x2 - x1, y2 - y1)
        A.olvidar()
        r = A.buscar(c, x1, y1, x2, y2, z2)
        fila = {"c": c, "o": [t1, i1, round(x1, 1), round(y1, 1)], "d": [t2, i2, round(x2, 1), round(y2, 1)],
                "recto": round(recto, 1), "ms": round(r["ms"], 1), "vistos": r["vistos"], "corredor": r["corredor"],
                "otroPiso": r["otroPiso"], "zo": PU.zona(c, x1, y1), "zd": PU.zona(c, x2, y2)}
        fila.update(extra or {})
        if "pts" in r:
            fila["yd"] = round(r["yd"], 1)
            fila["nado"], fila["baja"], fila["enCamino"], fila["celdas"] = agua(A, c, r)
            fila["npts"] = len(r["pts"]) // 2
        else:
            fila["motivo"] = r["motivo"]
        red, ydr = A.red.camino(c, x1, y1, x2, y2)
        fila["red"] = round(ydr, 1)
        fila["redPts"] = len(red) // 2
        # lo mejor que da el mapa a pie (sin tope de nodos): solo si la flecha no lo halló directo o salió > 1,6x
        if "pts" not in r or r["corredor"] or r["yd"] > 1.6 * recto:
            B = arnes(c, True)
            B.olvidar()
            s = B.buscar(c, x1, y1, x2, y2, z2)
            if "pts" in s:
                fila["sinTope"] = round(s["yd"], 1)
                fila["sinTopeVistos"] = s["vistos"]
                fila["sinTopeMs"] = round(s["ms"], 1)
            else:
                fila["sinTopeMotivo"] = s["motivo"]
        out.append(fila)
    return out


def pares(n_por_bin, semilla=158):
    rnd = random.Random(semilla)
    pts = PU.puntos()
    porC = {0: [p for p in pts if p[2] == 0], 1: [p for p in pts if p[2] == 1]}
    out = {0: [], 1: []}
    for c, l in porC.items():
        for lo, hi in BINS:
            hechos, intentos = 0, 0
            while hechos < n_por_bin and intentos < n_por_bin * 400:
                intentos += 1
                a = rnd.choice(l)
                # (los destinos: de omisión, cualquier tipo; la mitad de las veces, no de las guías)
                b = rnd.choice(l)
                d = math.hypot(b[3] - a[3], b[4] - a[4])
                if lo <= d < hi and a is not b:
                    out[c].append((a, b, {"bin": "%d-%d" % (lo, hi)}))
                    hechos += 1
    return out


def especiales():
    """Los casos del jugador y del coordinador (Ventormenta y la Cocina; Revolcafango -> Gadgetzan)."""
    M = PU.MARCOS

    def mundo(ui, mx, my):
        m = M[str(ui)]
        return (m["c"], m["top"] + (m["bottom"] - m["top"]) * my / 100, m["left"] + (m["right"] - m["left"]) * mx / 100)

    def P(nombre, ui, mx, my):
        c, x, y = mundo(ui, mx, my)
        return ("caso", nombre, c, x, y, None)

    def N(nombre, c, x, y):
        return ("caso", nombre, c, x, y, None)
    dirge = N("Dirge Hojágil (Gadgetzan)", 1, -7168, -3850)
    l = [
        (P("Revolcafango 65.5,66.6", 1445, 65.5, 66.6), dirge),
        (N("Theramore vuelo", 1, -3825.4, -4516.6), dirge),
        (P("Revolcafango 46,22", 1445, 46, 22), dirge),
        (P("Baldíos Trinquete 63,37", 1413, 63, 37), dirge),
        (P("Baldíos Gran Elevador 44,90", 1413, 44, 90), dirge),
        (P("Baldíos Encrucijada 52,30", 1413, 52, 30), dirge),
        (P("Mil Agujas 79,77", 1441, 79, 77), dirge),
        (P("Mil Agujas 46,51", 1441, 46, 51), dirge),
        (P("Mil Agujas 25,25", 1441, 25, 25), dirge),
        (P("Revolcafango 65.5,66.6", 1445, 65.5, 66.6), N("Gran Elevador (Baldíos)", 1, *mundo(1413, 44, 90)[1:])),
        (P("Ventormenta Casco Antiguo 76,54", 1453, 76, 54), N("Abadía de Villanorte", 0, -8913, -137)),
        (P("Ventormenta Mercaderes 60,70", 1453, 60, 70), N("Villadorada posada", 0, -9465.6, 16.8)),
        (P("Ventormenta Mercaderes 60,70", 1453, 60, 70), N("Lago Bermejo vuelo", 0, -9429.1, -2231.4)),
        (P("Ventormenta Mercaderes 60,70", 1453, 60, 70), N("Páramos de Poniente vuelo", 0, -10628.9, 1036.7)),
        (P("Forjaz puerta 15,85", 1455, 15, 85), N("Kharanos posada", 0, -5601, -531)),
        (P("Entrañas 61,52", 1458, 61, 52), N("Sepulcro vuelo", 0, 478.9, 1536.6)),
    ]
    out = {0: [], 1: []}
    for a, b in l:
        out[a[2]].append((a, b, {"bin": "caso"}))
    return out


if __name__ == "__main__":
    n = 90
    procesos = 12
    for k, a in enumerate(sys.argv):
        if a == "--pares":
            n = int(sys.argv[k + 1])
        if a == "--procesos":
            procesos = int(sys.argv[k + 1])
    t0 = time.time()
    todos = pares(n)
    esp = especiales()
    tareas = []
    for c in (0, 1):
        l = esp[c] + todos[c]
        trozos = max(1, procesos)
        for k in range(trozos):
            sub = l[k::trozos]
            if sub:
                tareas.append((c, sub))
    filas = []
    with mp.Pool(procesos) as pool:
        for r in pool.imap_unordered(medir, tareas):
            filas += r
            print("  %d filas, %.0f s" % (len(filas), time.time() - t0), flush=True)
    json.dump(filas, open(SALIDA, "w", encoding="utf-8"), ensure_ascii=False)
    print("listo: %d pares en %.0f s -> %s" % (len(filas), time.time() - t0, SALIDA))
