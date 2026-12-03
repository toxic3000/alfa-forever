"""Recuento con Senderos (equipo 9, 1.5.7, D1; docs/notas-1.5.7/guias.md): corre el planificador de tools/guias.py en memoria (una
variante), mide con Senderos cada caminata (cache en senderos_piernas.json, sembrada con el
caminos_pie.json del análisis) y cuenta las horas de verdad como contar_senderos.py del análisis:
cada caminata vale lo que mide Senderos o, si con una nave/portal del continente sale mucho menos
(la flecha los toma), eso.
Uso (desde la raíz): .venv/Scripts/python -I docs/notas-1.5.7/guias/d1_contar.py <variante> [procesos]
  recta (como la 1.5.6) | base (tools/guias.py tal cual) | sinportal (sin el portal de Darnassus)
La cache de lo medido va a la carpeta temporal del sistema (d1_senderos_piernas.json).
"""
import json
import math
import multiprocessing as mp
import pathlib
import sys
import time

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402
import guias_caminos as GC  # noqa: E402

import tempfile  # noqa: E402
CACHE = pathlib.Path(tempfile.gettempdir()) / "d1_senderos_piernas.json"


def clave(a, b):
    return ",".join(str(x) for x in (int(a[0]), round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))


def correr(variante):
    vs = set(variante.split("+"))
    _cargar = G.Caminos.cargar.__func__

    def cargar(cls, archivo):
        c = _cargar(cls, archivo)
        if c and "sinportal" in vs:
            for k, l in list(c.saltos.items()):
                c.saltos[k] = [x for x in l if x[1] > 10]
        return c
    G.Caminos.cargar = classmethod(cargar)
    w = G.Mundo(caminos="recta" not in vs)
    rs = G.rutas(w)
    juez = G.Caminos.cargar(G.CAMINOS)  # (el mundo de verdad: con naves y portal, como la flecha)
    if "sinportal" in vs:
        juez = _cargar(G.Caminos, G.CAMINOS)
    return w, rs, juez


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    variante = sys.argv[1]
    procs = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    t0 = time.time()
    w, rs, juez = correr(variante)
    print(f"{variante}: planificador {time.time() - t0:.0f} s", flush=True)
    cache = {}
    if CACHE.exists():
        cache = json.loads(CACHE.read_text(encoding="utf-8"))
    else:
        f = AQUI / "caminos_pie.json"
        if f.exists():
            cache = json.loads(f.read_text(encoding="utf-8"))
    falta = set()
    for r in rs:
        for a, b, v in r["jugador"].piernas:
            if a[0] == b[0] and a[0] in GC.PAQUETES and G.dist(a, b) >= 60:
                k = clave(a, b)
                if k not in cache:
                    falta.add((int(a[0]), round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))
    print(len(falta), "caminatas por medir", flush=True)
    if falta:
        src, datos, _ = GC.fuentes("HEAD")
        falta = sorted(falta, key=lambda k: -math.hypot(k[1] - k[3], k[2] - k[4]))
        t1 = time.time()
        with mp.Pool(procs, initializer=GC._iniciar, initargs=(src, datos)) as pool:
            for n, (k, largo, info) in enumerate(pool.imap_unordered(GC._uno, falta, chunksize=4), 1):
                cache[",".join(str(x) for x in k)] = [largo, info]
                if n % 1000 == 0:
                    print(f"  {n}/{len(falta)} {time.time() - t1:.0f} s", flush=True)
        CACHE.write_text(json.dumps(cache), encoding="utf-8")
    print("ruta | horas plan | horas Senderos | dif % | caminata Senderos h | rodeos (Senderos) | rodeos h")
    tot_p = tot_s = 0.0
    filas = []
    for r in rs:
        j = r["jugador"]
        lado = j.p.lado
        delta = cam_h = 0.0
        rod = 0
        rod_s = 0.0
        for a, b, v in j.piernas:
            if a[0] != b[0]:
                continue
            d = G.dist(a, b)
            plan_s = j.cam.segundos(a, b, v, lado) if j.cam else d / v
            if plan_s is None:
                plan_s = d / v
            tr_s = juez.segundos(a, b, v, lado) or d / v
            if d < 60:
                ev = plan_s
            else:
                s = cache.get(clave(a, b))
                if s is None or s[0] is None:
                    ev = tr_s  # (sin camino a pie: con la nave o lo que diga la red)
                else:
                    walk = max(d, s[0]) / v
                    ev = min(walk, tr_s if tr_s < 0.8 * walk else 1e18)
                    if ev * v >= 2 * d and ev - d / v >= 180:
                        rod += 1
                        rod_s += ev - d / v
            delta += ev - plan_s
            cam_h += ev
        hp, hs = j.t / 3600, (j.t + delta) / 3600
        tot_p += hp
        tot_s += hs
        filas.append((f"{r['faccion']}/{r['corto']}", hp, hs, cam_h / 3600, rod, rod_s / 3600))
    for k, hp, hs, ch, rod, rh in filas:
        print(f"{k} | {hp:.1f} | {hs:.1f} | {100 * (hp - hs) / hs:+.1f} % | {ch:.1f} | {rod} | {rh:.1f}")
    n = len(filas)
    print(f"MEDIA | {tot_p / n:.1f} | {tot_s / n:.1f} | {100 * (tot_p - tot_s) / tot_s:+.1f} % | {sum(f[3] for f in filas) / n:.1f} | "
          f"{sum(f[4] for f in filas) / n:.1f} | {sum(f[5] for f in filas) / n:.1f}")


if __name__ == "__main__":
    main()
