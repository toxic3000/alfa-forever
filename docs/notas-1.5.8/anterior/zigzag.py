"""1.5.8 «anterior»: ¿Senderos alisa dentro de las ciudades? Cuenta puntos y giros del camino de SW a la cocina."""
import math, pathlib, sys
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos
L = senderos.Lua((0,))
lua = L.lua
f = lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
capa = lua.eval("""function(x, y) local Se = AlfaViaje._p.Senderos local R, C = Se.Celda(x, y)
  local t = {} return R, C end""")
for nombre, a, b in [("SW posada -> cocina", (-8867.79, 673.67), (-8610.90, 364.64, 99.71)),
                     ("Villadorada -> Villanorte", (-9462.66, 16.19), (-8902.59, -162.61, 82.02))]:
    pts, yd = f(0, a[0], a[1], b[0], b[1], b[2])
    l = [pts[k] for k in range(1, len(pts) + 1)]
    P = [(l[k], l[k + 1]) for k in range(0, len(l), 2)]
    segs = [math.hypot(P[k+1][0]-P[k][0], P[k+1][1]-P[k][1]) for k in range(len(P)-1)]
    giros = []
    for k in range(1, len(P)-1):
        a1 = math.atan2(P[k][1]-P[k-1][1], P[k][0]-P[k-1][0]); a2 = math.atan2(P[k+1][1]-P[k][1], P[k+1][0]-P[k][0])
        d = abs((a2 - a1 + math.pi) % (2*math.pi) - math.pi)
        giros.append(math.degrees(d))
    cortos = sum(1 for s in segs if s < 13)
    print("%s: %d puntos, %.0f yd; tramos < 13 yd: %d de %d; giros >= 40°: %d; mediana tramo %.1f yd" % (
        nombre, len(P), yd, cortos, len(segs), sum(1 for g in giros if g >= 40), sorted(segs)[len(segs)//2]))
