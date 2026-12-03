"""¿Cuánto se parece el oráculo (oraculo.py, la red de puntos de paso) a Senderos? Sobre las caminatas
de hoy (tramos_pie.json) medidas con Senderos (caminos_pie.json). Sin transportes (como Senderos).
Uso: python -I validar_oraculo.py
"""
import json
import math
import pathlib
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
from oraculo import Oraculo  # noqa: E402

R = json.loads((AQUI / "tramos_pie.json").read_text(encoding="utf-8"))
CM = json.loads((AQUI / "caminos_pie.json").read_text(encoding="utf-8"))
O = Oraculo()
pares = []
vistos = set()
for r in R.values():
    for p in r["piernas"]:
        a, b = p["a"], p["b"]
        if a[0] != b[0] or a[0] not in (0, 1):
            continue
        k = ",".join(str(x) for x in (a[0], round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))
        if k in vistos:
            continue
        vistos.add(k)
        d = math.hypot(a[1] - b[1], a[2] - b[2])
        v = CM.get(k)
        if d < 60 or not v or v[0] is None:
            continue
        o = O.yardas(tuple(a), tuple(b))
        pares.append((d, max(d, v[0]), o))
err = sorted(o / s for d, s, o in pares)
n = len(err)
print(f"{n} caminatas distintas: oráculo/Senderos mediana {err[n // 2]:.2f}, p10 {err[n // 10]:.2f}, p90 {err[9 * n // 10]:.2f}")
for lo, hi in ((60, 400), (400, 1500), (1500, 4000), (4000, 1e9)):
    l = [(d, s, o) for d, s, o in pares if lo <= d < hi]
    if not l:
        continue
    e = sorted(o / s for d, s, o in l)
    print(f"  recta {lo:.0f}-{hi:.0f} yd: {len(l)}; recta/Senderos {sum(d for d, _, _ in l) / sum(s for _, s, _ in l):.2f}, "
          f"oráculo/Senderos {sum(o for _, _, o in l) / sum(s for _, s, _ in l):.2f} (mediana {e[len(e) // 2]:.2f}, p10 {e[len(e) // 10]:.2f}, p90 {e[9 * len(e) // 10]:.2f})")
tot_s = sum(s for _, s, _ in pares)
print(f"suma: recta {sum(d for d, _, _ in pares) / tot_s:.3f} de Senderos, oráculo {sum(o for _, _, o in pares) / tot_s:.3f}")
# ¿el oráculo ordena igual que Senderos? (lo que importa para elegir): pares de caminatas desde el mismo punto
