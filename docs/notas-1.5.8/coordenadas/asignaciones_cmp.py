import json, pathlib, struct, collections, math
AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[2]
import sys; sys.path.insert(0, str(AQUI))
from juego import asignaciones
t = asignaciones()
m = json.load(open(RAIZ / "tools/mapas.json", encoding="utf-8"))["marcos"]
def fl(u): return struct.unpack("<f", struct.pack("<I", int(u) & 0xFFFFFFFF))[0]
por = collections.defaultdict(list)
for k, f in t.items():
    umin = [fl(v) for v in f[0]]; umax = [fl(v) for v in f[1]]
    reg = [fl(v) for v in f[2]]
    por[int(f[4])].append((int(k), umin, umax, reg, int(f[6]), int(f[7]), int(f[5])))
peor = 0
for ui in sorted(por):
    filas = por[ui]
    for (rid, umin, umax, reg, mapa, area, orden) in filas:
        # region: minX(norte min), minY(oeste min), minZ, maxX, maxY, maxZ
        x0, y0, z0, x1, y1, z1 = reg
        # en el mapa: u (horizontal) = de oeste (maxY) a este (minY); v (vertical) = de norte (maxX) a sur (minX)
        # extender la región a 0-1 del mapa con umin/umax
        wy_por_u = (y0 - y1) / (umax[0] - umin[0])  # negativo
        wx_por_v = (x0 - x1) / (umax[1] - umin[1])
        left = y1 - umin[0] * wy_por_u
        right = left + wy_por_u
        top = x1 - umin[1] * wx_por_v
        bottom = top + wx_por_v
        mm = m.get(str(ui))
        d = None
        if mm and mm["c"] == mapa:
            d = max(abs(mm["top"] - top), abs(mm["bottom"] - bottom), abs(mm["left"] - left), abs(mm["right"] - right))
            peor = max(peor, d)
        print(f"{ui:5d} fila {rid} mapa {mapa:5d} area {area:5d} orden {orden} umin {umin[0]:.3f},{umin[1]:.3f} umax {umax[0]:.3f},{umax[1]:.3f} "
              f"top {top:.1f} left {left:.1f} bottom {bottom:.1f} right {right:.1f} z {z0:.0f}..{z1:.0f}  vs medido: {('%.2f yd' % d) if d is not None else 'sin marco'}")
print("filas", len(t), "mapas", len(por), "con varias filas:", [u for u in por if len(por[u]) > 1], "peor diferencia", round(peor, 3))
print("medidos sin fila:", [k for k in m if int(k) not in por])
