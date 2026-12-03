"""Análisis 1.5.7 (guías, idea D): los «pueblos» (puntos de paso) del planificador y su red de
caminos reales.

1. Junta todos los puntos a los que puede ir el planificador (quién da y recibe cada misión, los
   objetivos, los maestros de vuelo, los muelles y los lugares de caza) de todas las rutas, y los
   agrupa en puntos de paso (RADIO yd).
2. Une cada punto de paso con sus VECINOS más cercanos (hasta MAX_YD en recta) y mide cada unión
   con el buscador del juego (Senderos.lua, como medir_caminos.py). Lo que Senderos no une, no se une.
Escribe pueblos.json: {"hubs": {c: [[x, y], ...]}, "lados": {c: [[i, j, yardas], ...]}}

Uso: .venv no sirve para guias.py (usa el Python del sistema); se corre en dos partes:
  python -I pueblos.py puntos            -> pueblos_puntos.json (Python del sistema)
  .venv/Scripts/python -I pueblos.py lados [procesos]   -> pueblos.json
"""
import json
import math
import pathlib
import sys
import time

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
AQUI = pathlib.Path(__file__).resolve().parent
RADIO = 150      # yd: un punto de paso
VECINOS = 10     # uniones por punto de paso (los más cercanos en recta)
MAX_YD = 3000    # (en recta)
MIN_VECINOS_LEJOS = 3  # si tiene menos de esto a MAX_YD, se une con los 3 más cercanos aunque estén más lejos


def puntos():
    sys.path.insert(0, str(RAIZ / "tools"))
    import guias as G
    w = G.Mundo()
    pts = set()
    for rid, r, f, c, ini in [(rid, r, f, c, None) for rid, r, f, c in G.RAZAS] + list(G.SKYBORNE):
        plan = G.Plan(w, rid, r, f, ini)
        pts.add(tuple(plan.inicio))
        for mi in list(plan.misiones.values()) + list(plan.clase.values()):
            pts.add(tuple(mi.pdador))
            pts.add(tuple(mi.preceptor))
            for _, p in mi.partes:
                pts.add(tuple(p))
    for n, (c, x, y, lado) in w.nodos.items():
        pts.add((c, x, y))
    for t in w.transportes:
        pts.add(tuple(t[3]))
        pts.add(tuple(t[4]))
    # los lugares de caza que usa la ruta (de tramos_pie.json, si está)
    f = AQUI / "tramos_pie.json"
    if f.exists():
        R = json.loads(f.read_text(encoding="utf-8"))
        for r in R.values():
            for a in r["acciones"]:
                if a["tipo"] == "S" and a.get("pos"):
                    pts.add(tuple(a["pos"]))
    pts = sorted(p for p in pts if p[0] in (0, 1))
    # agrupar: voraz, por celdas
    hubs = {0: [], 1: []}
    for c in (0, 1):
        celdas = {}
        for _, x, y in (p for p in pts if p[0] == c):
            k = (int(x // RADIO), int(y // RADIO))
            hallado = None
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    for h in celdas.get((k[0] + i, k[1] + j), ()):
                        hx, hy, n = hubs[c][h]
                        if math.hypot(hx - x, hy - y) <= RADIO:
                            hallado = h
                            break
                    if hallado is not None:
                        break
                if hallado is not None:
                    break
            if hallado is None:
                hubs[c].append([x, y, 1])
                celdas.setdefault(k, []).append(len(hubs[c]) - 1)
            else:
                hubs[c][hallado][2] += 1
    (AQUI / "pueblos_puntos.json").write_text(json.dumps({str(c): [[round(h[0], 1), round(h[1], 1)] for h in v] for c, v in hubs.items()}), encoding="utf-8")
    print({c: len(v) for c, v in hubs.items()}, "puntos de paso de", len(pts), "puntos")


def pares(H):
    """Las uniones a medir: cada punto con sus VECINOS más cercanos (rejilla de 500 yd)."""
    out = set()
    for c, hs in H.items():
        rej = {}
        for i, (x, y) in enumerate(hs):
            rej.setdefault((int(x // 500), int(y // 500)), []).append(i)
        for i, (x, y) in enumerate(hs):
            gx, gy = int(x // 500), int(y // 500)
            cand = []
            r = MAX_YD // 500 + 1
            for a in range(gx - r, gx + r + 1):
                for b in range(gy - r, gy + r + 1):
                    for j in rej.get((a, b), ()):
                        if j != i:
                            d = math.hypot(hs[j][0] - x, hs[j][1] - y)
                            if d <= MAX_YD:
                                cand.append((d, j))
            cand.sort()
            # los 4 más cercanos y el más cercano de cada octante (así la red no deja huecos)
            elegidos = cand[:4]
            vistos = set()
            for d, j in cand:
                o = int(((math.atan2(hs[j][1] - y, hs[j][0] - x) + math.pi) / (2 * math.pi)) * 8) % 8
                if o not in vistos:
                    vistos.add(o)
                    elegidos.append((d, j))
            if len(elegidos) < MIN_VECINOS_LEJOS:
                todos = sorted((math.hypot(hs[j][0] - x, hs[j][1] - y), j) for j in range(len(hs)) if j != i)
                elegidos = todos[:MIN_VECINOS_LEJOS]
            for d, j in elegidos:
                out.add((int(c), min(i, j), max(i, j)))
    return sorted(out)


def lados(procs):
    sys.path.insert(0, str(AQUI))
    import multiprocessing as mp
    import medir_caminos as MC
    H = {int(c): v for c, v in json.loads((AQUI / "pueblos_puntos.json").read_text(encoding="utf-8")).items()}
    ps = pares(H)
    print(len(ps), "uniones por medir", flush=True)
    claves = [(c, H[c][i][0], H[c][i][1], H[c][j][0], H[c][j][1]) for c, i, j in ps]
    t0 = time.time()
    res = {}
    with mp.Pool(procs, initializer=MC._iniciar) as pool:
        for n, (k, largo, info) in enumerate(pool.imap_unordered(MC._uno, claves, chunksize=8), 1):
            res[k] = (largo, info)
            if n % 2000 == 0:
                print(f"  {n}/{len(claves)}  {time.time() - t0:.0f} s", flush=True)
    L = {0: [], 1: []}
    sin = 0
    for (c, i, j), k in zip(ps, claves):
        largo, info = res[k]
        if largo is None:
            sin += 1
            continue
        L[c].append([i, j, round(largo, 1)])
    (AQUI / "pueblos.json").write_text(json.dumps({"hubs": {str(c): v for c, v in H.items()}, "lados": {str(c): v for c, v in L.items()}}),
                                        encoding="utf-8")
    print("listo", round(time.time() - t0), "s;", sin, "sin camino")


if __name__ == "__main__":
    if sys.argv[1] == "puntos":
        puntos()
    else:
        lados(int(sys.argv[2]) if len(sys.argv) > 2 else 12)
