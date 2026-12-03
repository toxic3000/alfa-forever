"""¿El centro de cada grupo (lo que la flecha señala) cae sobre algún punto de verdad?
Usa los grupos de tools/datos.py (grupos) sobre los puntos de VMaNGOS de la 1.12 y mide la
distancia del centro al punto más cercano del grupo."""
import sys, math, pathlib, sqlite3, collections, statistics
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import datos
c = sqlite3.connect(f"file:{(RAIZ/'fuentes/vmangos/mundo.sqlite').as_posix()}?mode=ro", uri=True)
def puntos(tabla, cols):
    d = collections.defaultdict(list)
    for r in c.execute(f"select {cols}, map, position_x, position_y from {tabla} where patch_min <= 10 and patch_max >= 10 and map in (0,1)"):
        ids, m, x, y = r[:-3], r[-3], r[-2], r[-1]
        for i in ids:
            if i and i > 0:
                d[i].append((m, round(x, 1), round(y, 1)))
    return d
res = {}
for nombre, tabla, cols in (("pnj", "creature", "id,id2,id3,id4,id5"), ("obj", "gameobject", "id")):
    d = puntos(tabla, cols)
    lejos, total, ejemplos = 0, 0, []
    dist = []
    for i, pts in d.items():
        for m, cx, cy, r, n in datos.grupos(pts):
            if n < 3:
                continue
            total += 1
            cerca = min(math.hypot(px - cx, py - cy) for pm, px, py in pts if pm == m)
            dist.append(cerca)
            if cerca > 40:
                lejos += 1
                ejemplos.append((round(cerca), i, m, cx, cy, r, n))
    ejemplos.sort(reverse=True)
    print(f"{nombre}: grupos de 3+ puntos {total}; centro a más de 40 yd del punto más cercano: {lejos} "
          f"({100*lejos/max(1,total):.1f} %); mediana {statistics.median(dist):.1f} yd; p90 {sorted(dist)[int(.9*len(dist))]:.1f} yd")
    for e in ejemplos[:12]:
        print("   ", e)
