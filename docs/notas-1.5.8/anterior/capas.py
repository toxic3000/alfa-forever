"""1.5.8 «anterior»: ¿en qué capa van las celdas del camino y cuántas alisa `alisar`? (Senderos.lua en memoria con
una línea de más que guarda la cadena de celdas; no se toca el archivo)."""
import io, math, pathlib, sys, builtins
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import senderos
orig = (RAIZ / "motor" / "Alfa" / "Viaje" / "Senderos.lua").read_text(encoding="utf-8")
a = "\tlocal idx = alisar(b.mapa, celdas, IDX_)"
assert a in orig
parche = orig.replace(a, "\tSe._cadena = {} for k = 1, #celdas do local R, C, capa = deId(celdas[k]) Se._cadena[k] = capa end\n" + a, 1)
_open = open
builtins.open = lambda p, *x, **k: io.StringIO(parche) if str(p).endswith("Senderos.lua") else _open(p, *x, **k)
L = senderos.Lua((0,))
builtins.open = _open
f = L.lua.eval("function(m, a, b, c, d, z) local p, y = AlfaViaje.Sendero(m, a, b, c, d, nil, nil, z) return p, y end")
for nombre, s, g in [("SW posada -> cocina", (-8867.79, 673.67), (-8610.90, 364.64, 99.71)),
                     ("SW grifos -> Villadorada", (-8835.76, 490.08), (-9462.66, 16.19, 57.05)),
                     ("Villadorada -> Villanorte", (-9462.66, 16.19), (-8902.59, -162.61, 82.02))]:
    L.lua.execute("AlfaViaje._p.Senderos.Olvidar(true)")
    r = f(0, s[0], s[1], g[0], g[1], g[2])
    cad = L.lua.eval("AlfaViaje._p.Senderos._cadena")
    capas = [cad[k] for k in range(1, len(cad) + 1)]
    n = len(r[0]) // 2
    print("%s: %d celdas en la cadena, %d en capa 0 y %d en capas de arriba; quedan %d puntos tras alisar" % (
        nombre, len(capas), sum(1 for c in capas if c == 0), sum(1 for c in capas if c != 0), n))
