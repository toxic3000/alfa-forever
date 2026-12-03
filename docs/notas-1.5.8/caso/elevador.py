"""El camino «de siempre» de Theramore a Gadgetzan: por los Baldíos y el Gran Elevador (Mil Agujas).

Con la red de los Senderos (fuentes/senderos/1/red.pkl): Theramore -> arriba del elevador, abajo del
elevador -> Dirge, y el largo de cada pedazo; para comparar con el camino que halla la flecha (la sierra).
Uso: .venv/Scripts/python -I docs/notas-1.5.8/caso/elevador.py
"""
import heapq
import math
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos as SD  # noqa: E402

red = SD.Red(1)
ELEV = (-4665.4, -1827.7)  # Alfa_Viajes/Elevadores.lua 4 y 6 (11898/11899): abajo -43.9, arriba 85.4


def nodos_cerca(x, y, z, radio=40):
    out = []
    for i in red.cerca(x, y, radio=radio):
        n = red.nodos[i]
        if abs(n[4] - z) <= 12:
            out.append(i)
    return out


def camino(ini, fin_set, tx, ty):
    g, de, ab = {}, {}, []
    for i in ini:
        g[i] = 0.0
        cx, cy = SD.centro(red.nodos[i])
        heapq.heappush(ab, (math.hypot(cx - tx, cy - ty), i))
    while ab:
        f, u = heapq.heappop(ab)
        ux, uy = SD.centro(red.nodos[u])
        if f > g[u] + math.hypot(ux - tx, uy - ty) + 1e-6:
            continue
        if u in fin_set:
            cad = [u]
            while cad[-1] in de:
                cad.append(de[cad[-1]])
            cad.reverse()
            pts = [SD.centro(red.nodos[i]) for i in cad]
            return sum(math.hypot(pts[k + 1][0] - pts[k][0], pts[k + 1][1] - pts[k][1]) for k in range(len(pts) - 1)), cad
        for v in red.vec[u]:
            vx, vy = SD.centro(red.nodos[v])
            nc = g[u] + math.hypot(vx - ux, vy - uy) * (red.costo(u) + red.costo(v)) / 2
            if nc < g.get(v, 1e18):
                g[v] = nc
                de[v] = u
                heapq.heappush(ab, (nc + math.hypot(vx - tx, vy - ty), v))
    return None, None


ther = red.cerca(-3825.4, -4516.6)
arriba = set(nodos_cerca(ELEV[0], ELEV[1], 85.4, 60))
abajo = nodos_cerca(ELEV[0], ELEV[1], -43.9, 60)
dirge = set(red.cerca(-7168.0, -3850.0))
print("nodos arriba", len(arriba), "abajo", len(abajo))
a, ca = camino(ther, arriba, *ELEV)
print("Theramore -> arriba del Gran Elevador: %s yd" % (round(a) if a else None))
if ca:
    zs = [red.nodos[i][4] for i in ca]
    print("   z max %.0f" % max(zs))
b, cb = camino(abajo, dirge, -7168.0, -3850.0)
print("abajo del Gran Elevador -> Dirge: %s yd" % (round(b) if b else None))
if cb:
    zs = [red.nodos[i][4] for i in cb]
    print("   z max %.0f min %.0f" % (max(zs), min(zs)))
if a and b:
    print("total por el elevador: %.0f yd (+ ~30 s de elevador) = ~%.1f min a 7 yd/s" % (a + b, (a + b) / 7 / 60 + 0.5))
