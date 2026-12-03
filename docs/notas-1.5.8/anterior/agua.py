"""1.5.8 «anterior»: ¿el alisado de Senderos (derecho/alisar) cruza agua «a nado» que la búsqueda rodeó?
En la 1.4.6 (PathGrid.lua `smooth`/`sight`) una recta solo cruzaba agua donde el camino ya nadaba, y nunca por suelo más
caro que el más caro del tramo. Aquí: Senderos.lua cargado en memoria con dos líneas de más que exponen `cero` y
`bandera` (no se toca el archivo). Para cada tramo recto del camino final cuenta celdas «a nado» (costo 2) que cruza."""
import math, pathlib, sys
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos

class Lua2(senderos.Lua):
    pass

src_path = RAIZ / "motor" / "Alfa" / "Viaje" / "Senderos.lua"
orig = src_path.read_text(encoding="utf-8")
assert "Se.Derecho = derecho" in orig
parche = orig.replace("Se.Derecho = derecho", "Se.Derecho = derecho Se._cero = cero Se._bandera = bandera", 1)
_open = open
def abrir(p, *a, **k):
    if str(p).endswith("Senderos.lua"):
        import io
        return io.StringIO(parche)
    return _open(p, *a, **k)
import builtins
builtins.open = abrir
L = senderos.Lua((0,))
builtins.open = _open
lua = L.lua
f = lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
costo = lua.eval("""function(x, y) local Se = AlfaViaje._p.Senderos local R, C = Se.Celda(x, y)
  local b = Se._cero(0, R, C) if not b or b == 0 then return -1 end return math.floor(b / 4) % 4 end""")
PARES = [("Lakeshire -> Fortaleza de Piedra Vigía", (-9223.98, -2157.12), (-9370.0, -3040.0, 80.0)),
         ("Villadorada -> Lakeshire", (-9462.66, 16.19), (-9223.98, -2157.12, 64.02)),
         ("Villadorada -> Villa Oscura", (-9462.66, 16.19), (-10516.0, -1161.21, 28.12)),
         ("Villadorada -> Colina del Centinela", (-9462.66, 16.19), (-10508.8, 1045.23, 60.70)),
         ("Thelsamar -> Menethil", (-5377.91, -2973.91), (-3827.93, -831.90, 10.09))]
for nombre, a, b in PARES:
    lua.execute("AlfaViaje._p.Senderos.Olvidar(true)")
    r = f(0, a[0], a[1], b[0], b[1], b[2])
    if r[0] is None:
        print(nombre, "sin camino", r[1]); continue
    l = [r[0][k] for k in range(1, len(r[0]) + 1)]
    P = [(l[k], l[k + 1]) for k in range(0, len(l), 2)]
    peor, tramos_agua, total_agua = 0, 0, 0
    for k in range(len(P) - 1):
        L_ = math.hypot(P[k+1][0]-P[k][0], P[k+1][1]-P[k][1])
        n = max(1, int(L_ / 2))
        vistos, nado = set(), 0
        for t in range(n + 1):
            x = P[k][0] + (P[k+1][0]-P[k][0]) * t / n; y = P[k][1] + (P[k+1][1]-P[k][1]) * t / n
            key = (round(x / 8.333), round(y / 8.333))
            if key in vistos: continue
            vistos.add(key)
            if costo(x, y) == 2: nado += 1
        if nado:
            tramos_agua += 1; total_agua += nado; peor = max(peor, nado)
    print("%s: %d tramos, %d cruzan agua a nado (%d celdas; el peor %d celdas = %.0f yd)" % (nombre, len(P) - 1, tramos_agua, total_agua, peor, peor * 8.33))
