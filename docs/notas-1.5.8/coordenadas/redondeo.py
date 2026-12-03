"""Cuánto se pierde al pasar un lugar al mapa con una décima (AD.EnMapa y la flecha guardan x, y con 0,1 de
0-100): el error máximo por mapa (medio paso, en yardas) y cuántos lugares del paquete caen en cada mapa."""
import sys, json, math, pathlib, collections
AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(AQUI))
from paquete import bloques, lugares
m = json.load(open(RAIZ / "tools/mapas.json", encoding="utf-8"))["marcos"]
B = bloques()
cuenta = collections.Counter()
for tipo in ("pnj", "objetos_mundo"):
    for i, t in B[tipo].items():
        for l in lugares(t):
            if l[0] in (0, 1):
                cuenta[l[5] or 0] += 1
filas = []
for k, f in m.items():
    ancho, alto = abs(f["left"] - f["right"]), abs(f["top"] - f["bottom"])
    err = math.hypot(ancho * 0.0005, alto * 0.0005)
    filas.append((err, int(k), f.get("tipo"), round(ancho), round(alto), cuenta.get(int(k), 0)))
filas.sort(reverse=True)
print("mapa  tipo  ancho x alto (yd)  error máx. con 0,1 (yd)  lugares del paquete con esa zona")
for err, k, tipo, a, h, n in filas:
    if n or tipo == 2:
        print(f"{k:5d}  {tipo}  {a:6d} x {h:6d}  {err:6.1f}   {n}")
tot = sum(cuenta.values())
print("lugares en continentes:", tot, "| sin zona (zona 0: el juego los pone en el mapa del continente):", cuenta.get(0, 0))
