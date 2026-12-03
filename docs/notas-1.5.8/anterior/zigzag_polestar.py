"""1.5.8 «anterior»: lo mismo que zigzag.py con el buscador de la 1.4.6 (Polestar_Nav, solo medir)."""
import math, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import comparar
ps = comparar.Polestar()
for nombre, a, b in [("SW posada -> cocina", (-8867.79, 673.67, 97.99), (-8610.90, 364.64, 99.71)),
                     ("Villadorada -> Villanorte", (-9462.66, 16.19, 57.05), (-8902.59, -162.61, 82.02))]:
    P, cost, exp, ms = ps.camino(0, a, b)
    segs = [math.hypot(P[k+1][0]-P[k][0], P[k+1][1]-P[k][1]) for k in range(len(P)-1)]
    giros = []
    for k in range(1, len(P)-1):
        a1 = math.atan2(P[k][1]-P[k-1][1], P[k][0]-P[k-1][0]); a2 = math.atan2(P[k+1][1]-P[k][1], P[k+1][0]-P[k][0])
        giros.append(math.degrees(abs((a2 - a1 + math.pi) % (2*math.pi) - math.pi)))
    print("%s: %d puntos, %.0f yd; tramos < 13 yd: %d de %d; giros >= 40: %d; mediana tramo %.1f yd" % (
        nombre, len(P), sum(segs), sum(1 for s in segs if s < 13), len(segs), sum(1 for g in giros if g >= 40), sorted(segs)[len(segs)//2]))
