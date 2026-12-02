"""¿Cuánto se equivoca el planificador al medir en línea recta? Toma las caminatas largas de las
rutas anotadas (sin grifo, barco ni piedra en medio) y las mide con el buscador del juego (Senderos)."""
import json
import math
import pathlib
import random
import sys
import time

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
sys.path.insert(0, str(RAIZ / "tools"))
import senderos as SD  # noqa: E402

AQUI = pathlib.Path(__file__).resolve().parent
R = json.loads((AQUI / "rutas_anotadas.json").read_text(encoding="utf-8"))
razas = sys.argv[1].split(",") if len(sys.argv) > 1 else ["A/humano", "A/enano", "A/elfo", "H/orco", "H/nomuerto", "H/tauren"]
cuantos = int(sys.argv[2]) if len(sys.argv) > 2 else 40
MIN_YD = float(sys.argv[3]) if len(sys.argv) > 3 else 500

tramos = []
for k in razas:
    acc = R[k]["acciones"]
    prev = None
    for a in acc:
        if a["tipo"] in ("V", "B", "P"):
            prev = None if a["tipo"] != "P" or a["num"] != 1 else prev
            if a["tipo"] in ("V", "B", "P") and a.get("pos") and a["tipo"] != "P":
                prev = a["pos"]
            continue
        p = a.get("pos")
        if not p or a.get("opcional"):
            continue
        if prev and prev[0] == p[0] and p[0] in (0, 1):
            d = math.hypot(p[1] - prev[1], p[2] - prev[2])
            if d >= MIN_YD and a["nivel"] <= 40:
                tramos.append((k, a["nivel"], prev, p, d))
        prev = p
random.Random(7).shuffle(tramos)
tramos = tramos[:cuantos]
L = SD.Lua((0, 1))
res = []
t0 = time.time()
for k, nivel, a, b, d in tramos:
    pts, info = L.camino(a[0], a[1], a[2], b[1], b[2])
    if not pts:
        res.append((k, nivel, a, b, d, None, info))
        continue
    largo = sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))
    res.append((k, nivel, a, b, d, largo, info))
print(f"{len(res)} caminatas de >= {MIN_YD:.0f} yd medidas en {time.time() - t0:.0f} s")
ok = sorted([r for r in res if r[5]], key=lambda r: r[5] / r[4])
sin = [r for r in res if not r[5]]
if ok:
    rz = [r[5] / r[4] for r in ok]
    n = len(rz)
    print(f"camino/recta: mediana {rz[n // 2]:.2f}, p75 {rz[int(n * .75)]:.2f}, p90 {rz[int(n * .9)]:.2f}, máx {rz[-1]:.2f}; suma recta {sum(r[4] for r in ok):.0f} yd, suma camino {sum(r[5] for r in ok):.0f} yd")
    for r in ok[-8:][::-1]:
        print(f"   {r[5] / r[4]:.2f}x {r[0]} nivel {r[1]}: {r[2]} -> {r[3]}  recta {r[4]:.0f} yd, camino {r[5]:.0f} yd")
print(f"sin camino: {len(sin)}")
for r in sin[:10]:
    print(f"   {r[0]} nivel {r[1]}: {r[2]} -> {r[3]} recta {r[4]:.0f} yd ({r[6]})")
