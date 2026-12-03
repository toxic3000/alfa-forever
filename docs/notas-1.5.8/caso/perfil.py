"""Perfil de alturas de un camino de los Senderos (red.pkl de fuentes/senderos): ¿sube un cerro?

Uso: .venv/Scripts/python -I docs/notas-1.5.8/caso/perfil.py MAPA X1 Y1 X2 Y2
"""
import math
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos as SD  # noqa: E402

mapa = int(sys.argv[1])
x1, y1, x2, y2 = map(float, sys.argv[2:6])
red = SD.Red(mapa)
cad, vistos = red.camino(x1, y1, x2, y2)
if not cad:
    print("sin camino", vistos)
    sys.exit(0)
pts = [SD.centro(red.nodos[i]) + (red.nodos[i][4],) for i in cad]
acc = 0.0
prev = None
peor = []
print("pasos: %d" % len(pts))
for k, (x, y, z) in enumerate(pts):
    if prev:
        d = math.hypot(x - prev[0], y - prev[1])
        acc += d
        dz = z - prev[2]
        if d > 0:
            peor.append((abs(dz) / d, acc, prev[2], z, x, y))
    if k % 25 == 0 or k == len(pts) - 1:
        print("  %6.0f yd  x=%8.1f y=%8.1f z=%7.1f" % (acc, x, y, z))
    prev = (x, y, z)
peor.sort(reverse=True)
print("pendientes más fuertes (dz/d, en yd del camino):")
for p in peor[:12]:
    print("  %.2f (%.0f°) a %.0f yd: z %.1f -> %.1f  en (%.0f, %.0f)" % (p[0], math.degrees(math.atan(p[0])), p[1], p[2], p[3], p[4], p[5]))
zs = [p[2] for p in pts]
print("z min %.1f max %.1f" % (min(zs), max(zs)))
