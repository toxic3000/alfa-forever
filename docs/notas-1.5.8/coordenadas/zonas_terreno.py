"""¿La zona que el paquete le pone a cada lugar (la rejilla de /alfa mapas, 400x400 celdas por continente)
es la del juego? La del juego: el área del trozo de terreno (MCNK) donde está el punto, subiendo por
AreaTable hasta su zona, y el mapa (UiMapAssignment.AreaID) de esa zona. Muestra: los PNJ que dan o
reciben misiones y los de servicio (instructor, comerciante, vuelos, posada, banco)."""
import sys, json, math, pathlib, struct, collections, random
AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools")); sys.path.insert(0, str(AQUI))
from paquete import bloques, lugares
import viajes
A = viajes.Areas()
from juego import asignaciones
asign = asignaciones()
mapa_de_area = {}
for k, f in asign.items():
    if int(f[7]) and int(f[4]) != 947:
        mapa_de_area[int(f[7])] = int(f[4])
def raiz(a):
    vistos = 0
    while a and vistos < 8:
        p = A.padre(a)
        if not p: return a
        a, vistos = p, vistos + 1
    return a
B = bloques()
pnj, info, alreves = B["pnj"], B["pnj_info"], B.get("alreves", {})
SERV = 2 | 4 | 8 | 16 | 128 | 256
ids = []
for i, t in info.items():
    f = t.split(";")
    fl = int(f[3]) if len(f) > 3 and f[3] else 0
    if fl & SERV and i in pnj:
        ids.append(i)
puntos = []
for i in ids:
    for l in lugares(pnj[i]):
        if l[0] in (0, 1):
            puntos.append((i, l))
random.seed(158)
muestra = random.sample(puntos, min(int(sys.argv[1]) if len(sys.argv) > 1 else 3000, len(puntos)))
iguales = distintos = sin = ciudad = 0
ej = []
for i, (c, x, y, r, z, zona) in muestra:
    t = A.trozo(c, x, y)
    if not t:
        sin += 1; continue
    zj = mapa_de_area.get(raiz(t[0]))
    if zj is None:
        sin += 1; continue
    CIUDAD = {1455: 1426, 1458: 1420, 1453: 1429, 1454: 1411, 1456: 1412, 1457: 1438}
    if CIUDAD.get(zona) == zj:
        ciudad += 1; continue
    if zj == (zona or 0):
        iguales += 1
    else:
        distintos += 1
        if len(ej) < 25: ej.append((i, c, x, y, "paquete", zona, "juego", zj, "área", t[0]))
print(f"PNJ de servicio: {len(ids)}; lugares en continentes {len(puntos)}; muestra {len(muestra)}")
print(f"  zona igual {iguales}  distinta {distintos} ({100*distintos/max(1,iguales+distintos):.1f} %)  sin saber {sin}  ciudad (edificio del juego: el paquete acierta) {ciudad}")
for e in ej: print("   ", e)
