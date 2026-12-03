"""Las paradas de los transportes en el juego instalado (TaxiPathNode con bandera 2, solo leer) contra los
muelles de src/Alfa_Viajes/Transportes.lua (yardas)."""
import sys, re, math, pathlib, collections
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
from casc import Casc, flotante
c = Casc()
caminos = c.tabla_por_nombre("TaxiPath")
puntos = c.tabla_por_nombre("TaxiPathNode")
por = collections.defaultdict(list)
for r in puntos.values():
    por[r[2]].append((r[3], r[4], tuple(flotante(v) for v in r[0]), r[5], r[6]))
paradas = []
for camino, ns in por.items():
    ns.sort()
    for n in ns:
        if n[3] & 2:
            paradas.append((camino, caminos.get(camino, [None, 0, 0])[1:3], n[1], n[2][0], n[2][1], n[2][2], n[4]))
muelles = []
for l in (RAIZ / "src/Alfa_Viajes/Transportes.lua").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^(\d+)\t(\d);(\d+);(\d);([-\d.]+),([-\d.]+),([-\d.]+);([-\d.]+),([-\d.]+),([-\d.]+)", l)
    if m:
        tid, tipo = int(m.group(1)), int(m.group(2))
        for k in (5, 8):
            muelles.append((tid, tipo, int(m.group(k)), float(m.group(k + 1)), float(m.group(k + 2))))
print("paradas en el juego:", len(paradas), "| muelles de Alfa:", len(muelles))
for tid, tipo, cc, x, y in muelles:
    cerca = sorted((math.hypot(p[3] - x, p[4] - y), p) for p in paradas if p[2] == cc)[:1]
    if cerca:
        d, p = cerca[0]
        print(f"  {tid:7d} tipo {tipo} muelle ({x:.0f},{y:.0f}) c{cc}: parada del juego más cercana a {d:6.0f} yd (camino {p[0]} de/a {p[1]}, z {p[5]:.0f}, espera {p[6]} s)")
    else:
        print(f"  {tid:7d} tipo {tipo} muelle ({x:.0f},{y:.0f}) c{cc}: ninguna parada del juego en ese mapa")
