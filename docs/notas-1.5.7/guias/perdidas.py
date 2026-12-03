"""Análisis 1.5.7 (guías, idea D): ¿dónde se pierde el tiempo de caminar? Sobre tramos_pie.json y
caminos_pie.json (Senderos). Reparte el tiempo de más (camino de verdad - recta) en:
  - barco/zepelín/tranvía del MISMO continente que el planificador no usa (Teldrassil, el tranvía
    Forjaz-Ventormenta, el zepelín Entrañas-Grom'gol, el transbordador de Feralas, Menethil-Costasur):
    la caminata sería más corta con él;
  - ir al muelle a pie (el planificador nunca toma grifo para llegar al barco);
  - rodeos grandes (camino >= 2 veces la recta: montañas, riscos, lagos, islas);
  - rodeos chicos (1,1 a 2 veces: lo normal de un camino).
Y las zonas donde más se pierde.
Uso: python -I perdidas.py
"""
import json
import math
import pathlib
import sys
from collections import defaultdict

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

R = json.loads((AQUI / "tramos_pie.json").read_text(encoding="utf-8"))
CM = json.loads((AQUI / "caminos_pie.json").read_text(encoding="utf-8"))
sys.path.insert(0, str(AQUI))
from medir import NOMBRE  # noqa: E402

TR = []
for i, c in G.leer_lua_viajes("Transportes.lua"):
    if len(c) >= 13 and str(c[12]).strip():
        continue
    a = [float(x) for x in c[3].split(",")]
    b = [float(x) for x in c[4].split(",")]
    if int(a[0]) == int(b[0]) and int(a[0]) in (0, 1):
        TR.append((i, int(c[2]), int(a[0]), (a[1], a[2]), (b[1], b[2]), 120 if int(c[0]) == 3 else 240))
w = G.Mundo()
LADO = {"A": 1, "H": 2}


def clave(p):
    a, b = p["a"], p["b"]
    return ",".join(str(x) for x in (a[0], round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))


def h(x, y):
    return math.hypot(x[0] - y[0], x[1] - y[1])


cat_tot = defaultdict(float)
zonas = defaultdict(float)
por_tr = defaultdict(lambda: [0, 0.0])
n_rutas = len(R)
for k, r in R.items():
    fac = k.split("/")[0]
    for p in r["piernas"]:
        a, b = p["a"], p["b"]
        if a[0] != b[0] or a[0] not in (0, 1):
            continue
        d = h(a[1:], b[1:])
        if d < 60:
            continue
        v = CM.get(clave(p))
        if not v or v[0] is None:
            # sin camino (isla sin barco del mismo continente, rincón cerrado): con el barco del mismo
            # continente si lo hay
            real = None
        else:
            real = max(d, v[0])
        # ¿con un transporte del mismo continente?
        mejor_tr = None
        for i, lado, c, e1, e2, seg in TR:
            if c != a[0] or lado not in (3, LADO[fac]):
                continue
            for x, y in ((e1, e2), (e2, e1)):
                alt = (h(a[1:], x) * 1.15 + h(y, b[1:]) * 1.15) / p["v"] + seg
                if mejor_tr is None or alt < mejor_tr[0]:
                    mejor_tr = (alt, i)
        t_recta = d / p["v"]
        t_real = (real / p["v"]) if real else None
        if mejor_tr and (t_real is None or mejor_tr[0] < t_real * 0.8) and mejor_tr[0] < (t_real or 1e9):
            cat = "transporte del mismo continente"
            extra = (t_real if t_real else mejor_tr[0]) - t_recta
            por_tr[mejor_tr[1]][0] += 1
            por_tr[mejor_tr[1]][1] += (t_real or mejor_tr[0]) - mejor_tr[0]
        elif t_real is None:
            cat = "sin camino (sin transporte)"
            extra = 0.0
        elif p["que"] == "al barco" and real / d >= 1.3:
            cat = "al muelle a pie (sin grifo)"
            extra = t_real - t_recta
        elif real / d >= 2.0:
            cat = "rodeo grande (>= 2x)"
            extra = t_real - t_recta
        else:
            cat = "rodeo normal (< 2x)"
            extra = t_real - t_recta
        cat_tot[cat] += extra
        z = w.zona(tuple(a))
        zonas[(z, cat == "rodeo grande (>= 2x)")] += extra
tot = sum(cat_tot.values())
print(f"tiempo de más (camino de verdad - recta), media por ruta: {tot / n_rutas / 3600:.1f} h")
for c, s in sorted(cat_tot.items(), key=lambda x: -x[1]):
    print(f"  {c}: {s / n_rutas / 3600:.1f} h por ruta ({100 * s / tot:.0f} %)")
print("transportes del mismo continente que ahorrarían (caminatas, h ahorradas por ruta):")
for i, (n, s) in sorted(por_tr.items(), key=lambda x: -x[1][1]):
    print(f"  {i}: {n} caminatas, {s / n_rutas / 3600:.2f} h")
print("zonas donde más se pierde (todas las rutas, h por ruta; * = rodeos grandes):")
agr = defaultdict(float)
for (z, g), s in zonas.items():
    agr[z] += s
for z, s in sorted(agr.items(), key=lambda x: -x[1])[:15]:
    print(f"  {NOMBRE.get(z, z)}: {s / n_rutas / 3600:.2f} h (rodeos grandes {zonas[(z, True)] / n_rutas / 3600:.2f} h)")
