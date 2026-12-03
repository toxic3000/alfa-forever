"""1.5.8 «anterior»: el mismo camino (de Senderos), dos seguidores de flecha.

  hoy:   el núcleo de porCamino (motor/Alfa/Viaje/Seguir.lua): apunta al punto i del camino; avanza cuando estás a
         alcance() yd (1,4 s de tu velocidad, 8-20 yd) o «lo vas pasando» (proyección > 0 sobre el tramo que sigue
         y a <= 22,5 yd de él). Portado a Python tal cual (unas 20 líneas).
  1.4.6: Follow.Step de Polestar (upstream/.../Polestar/Nav/Follow.lua) corrido en Lua (lupa), sin Path.Sight
         (sight = nil), con join = 50 (afuera) y hill = true: proyección con ventana de 60 yd e histéresis de 4 yd,
         la mira se desliza por el camino hasta 35 yd de ti y 45 yd adelante, dentro de un pasillo de 20 yd,
         con suavizado 1-2-1 en tramos cortos y alto en las esquinas de verdad.
Un jugador ideal camina SOBRE el camino a 7 yd/s y la flecha se mira 20 veces por segundo (como el juego cerca).
Mide: cuántas veces la mira salta más de 30° de una muestra a la siguiente, el error medio contra la dirección en que
de verdad hay que ir (la del camino 10 yd adelante) y el peor. Solo mide; no toca nada de Alfa.
"""
import math, pathlib, sys
RAIZ = pathlib.Path(__file__).resolve().parents[3]
UP = RAIZ / "upstream" / "polestar-0.3.7.2"
sys.path.insert(0, str(RAIZ / "tools"))
import senderos
import lupa.lua51 as lua51

TRAMOS = [("SW posada -> cocina", (-8867.79, 673.67), (-8610.90, 364.64, 99.71)),
          ("Villadorada -> Villanorte", (-9462.66, 16.19), (-8902.59, -162.61, 82.02)),
          ("Villadorada -> Colina del Centinela", (-9462.66, 16.19), (-10508.8, 1045.23, 60.70)),
          ("Villadorada -> Villa Oscura", (-9462.66, 16.19), (-10516.0, -1161.21, 28.12))]

S = senderos.Lua((0,))
sendero = S.lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")

F = lua51.LuaRuntime(unpack_returned_tuples=True)
F.execute("ns = { Nav = {} }")
F.eval("function(src) return assert(loadstring(src, 'Follow.lua')) end")((UP / "Polestar" / "Nav" / "Follow.lua").read_text(encoding="utf-8"))("Polestar", F.eval("ns"))
F.execute("""
  function armar(flat)
    xs, ys, zs, left = {}, {}, {}, {}
    local n = #flat / 2
    for i = 1, n do xs[i], ys[i], zs[i] = flat[2*i-1], flat[2*i], false end
    left[n] = 0
    for i = n - 1, 1, -1 do left[i] = left[i+1] + math.sqrt((xs[i+1]-xs[i])^2 + (ys[i+1]-ys[i])^2) end
    N = n
    St = {}
    ns.Nav.follow.Reset(St)
  end
  function paso(px, py) return ns.Nav.follow.Step(xs, ys, zs, left, N, St, px, py, nil, 50, nil, true) end
""")

def hoy_factory(P):
    st = {"i": 1}
    def alTramo(px, py, b, a):
        vx, vy = a[0] - b[0], a[1] - b[1]; l2 = vx*vx + vy*vy
        if l2 <= 0: return math.hypot(px - a[0], py - a[1])
        t = max(0, min(1, ((px - b[0]) * vx + (py - b[1]) * vy) / l2))
        return math.hypot(b[0] + vx*t - px, b[1] + vy*t - py)
    def pasando(px, py, a, b):
        vx, vy = b[0] - a[0], b[1] - a[1]; l2 = vx*vx + vy*vy
        if l2 <= 0: return True
        k = ((px - a[0]) * vx + (py - a[1]) * vy) / l2
        if k <= 0: return False
        return alTramo(px, py, a, b) <= 45 * 0.5
    llega = max(8, min(20, 7 * 1.4))
    def paso(px, py):
        i = st["i"]
        while i < len(P) - 1:
            d = math.hypot(px - P[i][0], py - P[i][1])
            if d > llega and not pasando(px, py, P[i], P[i + 1]): break
            i += 1
        st["i"] = i
        return P[i]
    return paso

def punto_en(P, cum, s):
    for k in range(len(P) - 1):
        if cum[k + 1] >= s:
            t = (s - cum[k]) / max(1e-9, cum[k + 1] - cum[k])
            return (P[k][0] + (P[k+1][0]-P[k][0]) * t, P[k][1] + (P[k+1][1]-P[k][1]) * t)
    return P[-1]

def angulo(a, b): return math.atan2(b[1] - a[1], b[0] - a[0])
def dif(a, b): return abs((a - b + math.pi) % (2 * math.pi) - math.pi)

for nombre, a, b in TRAMOS:
    r = sendero(0, a[0], a[1], b[0], b[1], b[2])
    flat = [r[0][k] for k in range(1, len(r[0]) + 1)]
    P = [(flat[k], flat[k + 1]) for k in range(0, len(flat), 2)]
    cum = [0.0]
    for k in range(len(P) - 1): cum.append(cum[-1] + math.hypot(P[k+1][0]-P[k][0], P[k+1][1]-P[k][1]))
    total = cum[-1]
    F.eval("armar")(F.table_from(flat))
    hoy = hoy_factory(P)
    res = {}
    for quien, f in (("hoy", hoy), ("1.4.6", lambda x, y: F.eval("paso")(x, y))):
        saltos, errs, prev = 0, [], None
        s = 0.0
        while s < total - 15:
            pos = punto_en(P, cum, s)
            aim = f(pos[0], pos[1])
            if aim is None or aim[0] is None: break
            ang = angulo(pos, aim)
            want = angulo(pos, punto_en(P, cum, min(total, s + 10)))
            errs.append(math.degrees(dif(ang, want)))
            if prev is not None and math.degrees(dif(ang, prev)) > 30: saltos += 1
            prev = ang
            s += 7 * 0.05
        errs.sort()
        res[quien] = (saltos, sum(errs) / max(1, len(errs)), errs[int(len(errs) * 0.95)] if errs else 0, errs[-1] if errs else 0, len(errs))
    print("%s (%.0f yd, %d puntos): hoy saltos>30° %d, error medio %.1f°, p95 %.0f°, peor %.0f° | 1.4.6 saltos %d, medio %.1f°, p95 %.0f°, peor %.0f° (%d muestras)" % (
        nombre, total, len(P), res["hoy"][0], res["hoy"][1], res["hoy"][2], res["hoy"][3],
        res["1.4.6"][0], res["1.4.6"][1], res["1.4.6"][2], res["1.4.6"][3], res["hoy"][4]))
