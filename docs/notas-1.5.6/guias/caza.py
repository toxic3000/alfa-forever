import json, math, pathlib
from collections import defaultdict
RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
d = json.loads((RAIZ / "fuentes/datos/alfa_datos.json").read_text(encoding="utf-8"))
R = json.loads(pathlib.Path("rutas_anotadas.json").read_text(encoding="utf-8"))
info = {int(k): v for k, v in d["pnj_info"].items()}
rej = defaultdict(list)
for k, pts in d["pnj"].items():
    i = info.get(int(k))
    if not i or (i[0] or 0) != 0 or (i[3] or 0) != 0:   # normales sin banderas (ni vendedores ni guardias que hablan)
        continue
    lo, hi = int(i[1] or 0), int(i[2] or 0)
    for c, x, y in pts:
        if c in (0, 1):
            rej[(c, int(x // 500), int(y // 500))].append((x, y, lo, hi, int(k)))
def cerca(c, x, y, L, radio=1500):
    gx, gy = int(x // 500), int(y // 500); n = 0; tipos = set(); mejor = None
    for i in range(gx - 3, gx + 4):
        for j in range(gy - 3, gy + 4):
            for px, py, lo, hi, npc in rej.get((c, i, j), ()):
                dd = math.hypot(px - x, py - y)
                if dd <= radio and lo <= L + 2 and hi >= L - 1:
                    n += 1; tipos.add(npc)
                    if mejor is None or dd < mejor: mejor = dd
    return n, len(tipos), mejor
for k in ["A/humano", "A/elfo", "H/orco", "H/nomuerto"]:
    acc = R[k]["acciones"]
    s = [a for a in acc if a["tipo"] == "S"]
    caza = R[k]["caza"]
    horas = sum(dt for L, dt in caza) / 3600
    con, dist = 0, []
    filas = []
    for a in s:
        p = a["pos"]
        n, t, m = cerca(p[0], p[1], p[2], a["nivel"])
        if n >= 15: con += 1
        dist.append(m)
        filas.append((a["nivel"], a["num"], n, t, round(m) if m else None))
    print(f"{k}: {len(s)} pasos «Llega a nivel», {horas:.1f} h de caza planificada; con 15+ criaturas de tu nivel a 1500 yd: {con}/{len(s)}")
    print("    (nivel, hasta, criaturas a 1500 yd, tipos, la más cercana yd):", filas)
