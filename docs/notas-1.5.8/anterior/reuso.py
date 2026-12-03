"""1.5.8 «anterior»: te sales 50 yd del camino cerca de donde se pidió: ¿qué camino da Senderos?
(hoy un camino hallado se reusa 120 s desde cualquier salida a <= 8 celdas = 66 yd de la de antes: desde() le pone
tu lugar delante y la flecha va primero a la salida VIEJA). En la 1.4.6 la re-pregunta buscaba desde ti."""
import math, pathlib, sys
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos
L = senderos.Lua((0,))
f = L.lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
def pts(r):
    l = [r[0][k] for k in range(1, len(r[0]) + 1)]
    return [(l[k], l[k + 1]) for k in range(0, len(l), 2)], r[1]
A, G = (-9462.66, 16.19), (-8902.59, -162.61, 82.02)   # Villadorada -> Villanorte
P, yd = pts(f(0, A[0], A[1], G[0], G[1], G[2]))
# 50 yd a la izquierda del camino, a ~20 yd de la salida
dx, dy = P[2][0] - P[0][0], P[2][1] - P[0][1]; l = math.hypot(dx, dy)
B = (P[0][0] + 20 * dx / l - 50 * dy / l, P[0][1] + 20 * dy / l + 50 * dx / l)
Q, yd2 = pts(f(0, B[0], B[1], G[0], G[1], G[2]))
print("camino 1: %d puntos, %.0f yd, empieza en (%.1f, %.1f)" % (len(P), yd, P[0][0], P[0][1]))
print("te saliste a (%.1f, %.1f): %.0f yd de la salida vieja" % (B[0], B[1], math.hypot(B[0]-A[0], B[1]-A[1])))
print("camino 2: %d puntos, %.0f yd; su punto 2 = (%.1f, %.1f) = ¿la salida vieja? %s" % (
    len(Q), yd2, Q[1][0], Q[1][1], abs(Q[1][0]-A[0]) < 0.01 and abs(Q[1][1]-A[1]) < 0.01))
nuevo = L.lua.eval("AlfaViaje.SenderosMedidas()")["buscadas"]
print("búsquedas hechas en total: %d (1 = la segunda pregunta no buscó)" % nuevo)
# Lo que la flecha de hoy hace con camino 2 (porCamino: i = 2.º punto; avanza si estás a <= 9,8 yd o lo vas pasando)
ang = math.degrees(math.atan2(Q[1][1]-B[1], Q[1][0]-B[0]) - math.atan2(G[1]-B[1], G[0]-B[0]))
ang = (ang + 180) % 360 - 180
print("la flecha apunta a la salida vieja: %.0f yd, %.0f° contra la dirección del destino" % (math.hypot(Q[1][0]-B[0], Q[1][1]-B[1]), ang))

# Caso 2: 35 yd adelante en la dirección del camino y 48 yd al lado (fuera del camino: > 45 yd)
L.lua.execute("AlfaViaje._p.Senderos.Olvidar(true)")
P, yd = pts(f(0, A[0], A[1], G[0], G[1], G[2]))
B = (P[0][0] + 35 * dx / l - 48 * dy / l, P[0][1] + 35 * dy / l + 48 * dx / l)
Q, yd2 = pts(f(0, B[0], B[1], G[0], G[1], G[2]))
ang = math.degrees(math.atan2(Q[1][1]-B[1], Q[1][0]-B[0]) - math.atan2(G[1]-B[1], G[0]-B[0]))
ang = (ang + 180) % 360 - 180
print("caso 2: a %.0f yd de la salida vieja; camino 2 punto 2 es la salida vieja: %s; la flecha: %.0f yd, %.0f° contra el destino" % (
    math.hypot(B[0]-A[0], B[1]-A[1]), abs(Q[1][0]-A[0]) < 0.01, math.hypot(Q[1][0]-B[0], Q[1][1]-B[1]), ang))
