"""Recuento con Senderos (1.5.9, equipo 3, guías): como d1_contar.py de la 1.5.7. Corre el planificador de
tools/guias.py en memoria (con --set y lo que espera de D2 guardado por exp159.py --guardar-d2), mide con
Senderos (el buscador de la flecha, en lupa) cada caminata y cuenta las horas de verdad: cada caminata vale
lo que mide Senderos o, si con una nave/portal del continente sale mucho menos (la flecha los toma), eso.
Uso (desde la raíz): .venv/Scripts/python -I docs/notas-1.5.9/guias/contar159.py [--set N=V ...]
                     [--cargar-d2=ARCHIVO] [--procesos N] [--etiqueta TEXTO]
La caché de lo medido va a la carpeta temporal del sistema (guias159_senderos_piernas.json).
"""
import json
import math
import multiprocessing as mp
import pathlib
import sys
import tempfile
import time

AQUI = pathlib.Path(__file__).resolve().parent
RAIZ = AQUI.parents[2]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402
import guias_caminos as GC  # noqa: E402

CACHE = pathlib.Path(tempfile.gettempdir()) / "guias159_senderos_piernas.json"


def clave(a, b):
    return ",".join(str(x) for x in (int(a[0]), round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    procs, d2, etiqueta = 12, None, ""
    i = 0
    while i < len(args):
        if args[i] == "--set":
            k, v = args[i + 1].split("=", 1)
            setattr(G, k, (v in ('1', 'True', 'true')) if isinstance(getattr(G, k), bool) else type(getattr(G, k))(v))
            i += 1
        elif args[i] == "--procesos":
            procs = int(args[i + 1])
            i += 1
        elif args[i] == "--etiqueta":
            etiqueta = args[i + 1]
            i += 1
        elif args[i].startswith("--cargar-d2="):
            dd = json.loads(pathlib.Path(args[i].split("=", 1)[1]).read_bytes())
            d2 = {tuple(k.split("/")): ({tuple(x[0]): tuple(x[1]) for x in v}, None) for k, v in dd.items()}
        i += 1
    t0 = time.time()
    w = G.Mundo()
    solo = {"humano", "enano", "elfo", "orco", "tauren", "nomuerto", "celeste"}
    rs = G.rutas(w, solo, d2)
    juez = G.Caminos.cargar(G.CAMINOS)
    print(f"{etiqueta}: planificador {time.time() - t0:.0f} s", flush=True)
    cache = json.loads(CACHE.read_text(encoding="utf-8")) if CACHE.exists() else {}
    falta = set()
    for r in rs:
        for a, b, v in r["jugador"].piernas:
            if a[0] == b[0] and a[0] in GC.PAQUETES and G.dist(a, b) >= 60:
                if clave(a, b) not in cache:
                    falta.add((int(a[0]), round(a[1], 1), round(a[2], 1), round(b[1], 1), round(b[2], 1)))
    print(len(falta), "caminatas por medir", flush=True)
    if falta:
        src, datos, _ = GC.fuentes(None)
        falta = sorted(falta, key=lambda k: -math.hypot(k[1] - k[3], k[2] - k[4]))
        t1 = time.time()
        with mp.Pool(procs, initializer=GC._iniciar, initargs=(src, datos)) as pool:
            for n, (k, largo, info) in enumerate(pool.imap_unordered(GC._uno, falta, chunksize=4), 1):
                cache[",".join(str(x) for x in k)] = [largo, info]
                if n % 1000 == 0:
                    print(f"  {n}/{len(falta)} {time.time() - t1:.0f} s", flush=True)
        CACHE.write_text(json.dumps(cache), encoding="utf-8")
    print("ruta | horas plan | horas Senderos | dif % | caminata Senderos h | rodeos (Senderos) | vueltas | viaje vueltas h")
    filas = []
    for r in rs:
        j = r["jugador"]
        lado = j.p.lado
        delta = cam_h = 0.0
        rod = 0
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
                    ev = tr_s
                else:
                    walk = max(d, s[0]) / v
                    ev = min(walk, tr_s if tr_s < 0.8 * walk else 1e18)
                    if ev * v >= 2 * d and ev - d / v >= 180:
                        rod += 1
            delta += ev - plan_s
            cam_h += ev
        c = G.cifras(j)
        hp, hs = j.t / 3600, (j.t + delta) / 3600
        filas.append((f"{r['faccion']}/{r['corto']}", hp, hs, cam_h / 3600, rod, c["vueltas"], c["vueltas_s"] / 3600))
    for k, hp, hs, ch, rod, nv, vh in filas:
        print(f"{k} | {hp:.1f} | {hs:.1f} | {100 * (hp - hs) / hs:+.1f} % | {ch:.1f} | {rod} | {nv} | {vh:.1f}")
    n = len(filas)
    print(f"MEDIA {etiqueta} | {sum(f[1] for f in filas) / n:.1f} | {sum(f[2] for f in filas) / n:.1f} | "
          f"{100 * (sum(f[1] for f in filas) - sum(f[2] for f in filas)) / sum(f[2] for f in filas):+.1f} % | "
          f"{sum(f[3] for f in filas) / n:.1f} | {sum(f[4] for f in filas) / n:.1f} | {sum(f[5] for f in filas) / n:.0f} | "
          f"{sum(f[6] for f in filas) / n:.1f}")


if __name__ == "__main__":
    main()
