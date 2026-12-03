"""Portales y posadas de src/Alfa_Viajes (de VMaNGOS) contra la tabla AreaTrigger del juego instalado
(solo leer): mismo id, ¿mismo lugar?"""
import sys, re, math, pathlib, struct
RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
from casc import Casc, flotante
c = Casc()
t = c.tabla_por_nombre("AreaTrigger")
k0 = sorted(t)[:2]
for k in k0: print("forma", k, t[k])
def fila(k):
    f = t.get(k)
    if not f: return None
    pos = f[0] if isinstance(f[0], (tuple, list)) else None
    if pos is None:
        for v in f:
            if isinstance(v, (tuple, list)) and len(v) == 3: pos = v; break
    x, y, z = (flotante(v) for v in pos)
    return x, y, z, f
def leer(nombre):
    out = {}
    for l in (RAIZ / f"src/Alfa_Viajes/{nombre}.lua").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^(\d+)\t(\d+),([-\d.]+),([-\d.]+)", l)
        if m: out[int(m.group(1))] = (int(m.group(2)), float(m.group(3)), float(m.group(4)))
    return out
for nombre in ("Portales", "Posadas"):
    d = leer(nombre)
    ds, falta, lejos = [], [], []
    for i, (cc, x, y) in d.items():
        r = fila(i)
        if not r: falta.append(i); continue
        dd = math.hypot(r[0] - x, r[1] - y)
        ds.append(dd)
        if dd > 15: lejos.append((round(dd), i, (x, y), (round(r[0], 1), round(r[1], 1))))
    ds.sort()
    print(f"{nombre}: {len(d)}; en el juego {len(ds)}; faltan {len(falta)} {falta[:10]}; mediana {ds[len(ds)//2]:.1f} yd; >15 yd: {len(lejos)}")
    for e in sorted(lejos, reverse=True)[:10]: print("   ", e)
