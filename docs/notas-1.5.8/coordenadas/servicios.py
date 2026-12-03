"""PNJ de servicio (misiones, comerciante, vuelos, instructor, posada, banco, subasta, establos, reparar)
con más de un lugar: ¿cuántos y qué tan lejos?"""
import sys, math, pathlib, collections, json
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from paquete import bloques, lugares
B = bloques()
pnj, info = B["pnj"], B["pnj_info"]
alreves = B.get("alreves", {})
SERV = 2 | 4 | 8 | 16 | 128 | 256 | 4096 | 8192 | 16384
filas = []
cuenta = collections.Counter()
for i, txt in pnj.items():
    inf = info.get(i, "").split(";")
    flags = int(inf[3]) if len(inf) > 3 and inf[3] else 0
    rango = int(inf[0]) if inf and inf[0] else 0
    if not flags & SERV:
        continue
    ls = lugares(txt)
    cuenta["servicio"] += 1
    if len(ls) < 2:
        continue
    cuenta["con varios"] += 1
    dmax = 0
    for a in range(len(ls)):
        for b in range(a + 1, len(ls)):
            if ls[a][0] == ls[b][0]:
                dmax = max(dmax, math.hypot(ls[a][1] - ls[b][1], ls[a][2] - ls[b][2]))
            else:
                dmax = float("inf")
    filas.append((dmax, int(i), flags, len(ls), [(l[0], l[1], l[2], l[3], l[5]) for l in ls[:6]]))
filas.sort(reverse=True)
print(cuenta)
lejos = [f for f in filas if f[0] > 300]
print("con lugares a más de 300 yd entre sí:", len(lejos), " (otro continente:", sum(1 for f in filas if f[0] == float('inf')), ")")
for f in lejos[:60]:
    print(f"  {f[1]:6d} flags {f[2]:5d} lugares {f[3]:2d} dmax {f[0]:.0f}  {f[4]}")
