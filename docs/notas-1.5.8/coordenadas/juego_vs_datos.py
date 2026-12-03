"""Lo que el juego dijo (los SavedVariables de Alfa de Toxic, solo leer) contra AlfaDatos:
comerciantes visitados (comercio.comerciantesPos: dónde estabas al abrir su ventana) y PNJ aprendidos
con lugar (aprende.p[id][1] = {c, wx, wy}). -> distancia en yardas al lugar del paquete."""
import sys, json, math, pathlib
AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(AQUI))
from sv import cargar
from paquete import bloques, lugares
SV = r"C:/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/389859538#1/SavedVariables/Alfa_Nucleo.lua"
db = cargar(SV, "AlfaNucleoDB")
marcos = json.load(open(RAIZ / "tools/mapas.json", encoding="utf-8"))["marcos"]
B = bloques()
pnj, info = B["pnj"], B["pnj_info"]
def al_mundo(mapa, x, y):
    f = marcos[str(mapa)]
    return f["c"], f["top"] + (f["bottom"] - f["top"]) * y / 100, f["left"] + (f["right"] - f["left"]) * x / 100
vend = []
for i, t in pnj.items():
    inf = info.get(i, "").split(";")
    fl = int(inf[3]) if len(inf) > 3 and inf[3] else 0
    for l in lugares(t):
        vend.append((int(i), fl, l))
print("== Comerciantes visitados (posición tuya al abrir la ventana) contra el comerciante más cercano del paquete")
nombres = db["comercio"]["comerciantes"]
for k in sorted(db["comercio"]["comerciantesPos"], key=int):
    m, x, y = (db["comercio"]["comerciantesPos"][k][j] for j in (1, 2, 3))
    c, wx, wy = al_mundo(m, x, y)
    mejor = min(((math.hypot(l[1] - wx, l[2] - wy), i, fl) for i, fl, l in vend if l[0] == c and fl & 4), default=None)
    print(f"  {nombres.get(k, '?')[:40]:40s} mapa {m} {x},{y} -> mundo ({wx:.0f},{wy:.0f}); comerciante más cercano {mejor[1]} a {mejor[0]:.1f} yd")
print("== PNJ aprendidos con lugar (aprende.p)")
for i, p in db["aprende"]["p"].items():
    if 1 in p:
        c, wx, wy = p[1][1], p[1][2], p[1][3]
        t = pnj.get(str(i))
        if t:
            d = min(math.hypot(l[1] - wx, l[2] - wy) for l in lugares(t) if l[0] == c)
            print(f"  {i} {p.get('n', '')!s:25s} juego ({wx},{wy}) paquete a {d:.1f} yd")
        else:
            print(f"  {i} {p.get('n', '')!s:25s} juego ({wx},{wy}) NO ESTÁ en el paquete")
