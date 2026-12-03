"""Los 51 vuelos que Toxic midió (VueloReloj: AlfaNucleoCharDB.vuelos.tiempos, solo leer) contra la
estimación de la red de Alfa (Ruta.lua: yardas de Vuelos.lua a 30 yd/s + 2 s por escala), por los
vuelos que conoce (AlfaCharDB.alfaViaje.conocidos)."""
import sys, re, math, heapq, pathlib, statistics
AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(AQUI))
from sv import cargar
P = r"C:/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/389859538#1/91/Toxic-Darunia/SavedVariables"
medidos = cargar(P + "/Alfa_Nucleo.lua", "AlfaNucleoCharDB")["vuelos"]["tiempos"]
conocidos = set(cargar(P + "/Alfa.lua", "AlfaCharDB")["alfaViaje"]["conocidos"])
g = {}
for l in (RAIZ / "src/Alfa_Viajes/Vuelos.lua").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^(\d+)\t([\d,]+)", l)
    if m:
        a = int(m.group(1)); v = [int(x) for x in m.group(2).split(",")]
        g[a] = {v[i]: v[i + 1] for i in range(0, len(v) - 1, 2)}
def ruta(a, b, solo):
    dist = {a: 0}; prev = {}; q = [(0, a)]
    while q:
        d, u = heapq.heappop(q)
        if u == b: break
        if d > dist.get(u, 1e18): continue
        for v, y in g.get(u, {}).items():
            if solo and v not in solo and v != b: continue
            nd = d + y / 30 + 2
            if nd < dist.get(v, 1e18):
                dist[v] = nd; prev[v] = u; heapq.heappush(q, (nd, v))
    if b not in dist: return None, None
    camino = [b]
    while camino[-1] != a: camino.append(prev[camino[-1]])
    return dist[b], camino[::-1]
filas = []
for k, s in medidos.items():
    a, b = (int(x) for x in k.split(">"))
    est, cam = ruta(a, b, conocidos)
    if est is None:
        est, cam = ruta(a, b, None)
    if est:
        filas.append((s / est, k, s, round(est), cam))
filas.sort()
rs = [f[0] for f in filas]
print(f"vuelos comparados {len(filas)}; medido/estimado: mediana {statistics.median(rs):.2f}, min {min(rs):.2f}, max {max(rs):.2f}")
print("error absoluto mediano (s):", statistics.median(abs(f[2] - f[3]) for f in filas))
for f in filas[:6] + filas[-8:]:
    print(f"  {f[1]:7s} medido {f[2]:4d} s  estimado {f[3]:4d} s  ({f[0]:.2f})  {f[4]}")
