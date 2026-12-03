"""Mide el buscador 1.5.8 (equipo 2) contra la tabla de analisis-caminos.md:

  calidad: los pares de caminos/calidad.json (900 + casos), de una vez: largo contra lo mejor conocido (Senderos sin
           tope de la 1.5.7), fallos, búsquedas por niveles / planas, nodos y ms de CPU.
  tiempos: los 52 pares de caminos/tiempos.py, cuadro a cuadro (60 y 30 c/s, el jugador quieto, a pie 7 yd/s y montado
           11,2 yd/s, con 0 y 6 ms de otros en N.Tarea): segundos hasta la forma y hasta el camino fino, peor cuadro.

  .venv/Scripts/python -I docs/notas-1.5.8/buscador/medir.py calidad [n]
  .venv/Scripts/python -I docs/notas-1.5.8/buscador/medir.py tiempos [fps]
Necesita el grafo de puertas en el caché (arnes_b.py: armar_grafo). Escribe buscador/<calidad|tiempos>.json.
"""
import json
import math
import multiprocessing as mp
import os
import statistics
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.insert(0, os.path.join(AQUI, "..", "caminos"))


def pct(l, p):
    if not l:
        return None
    l = sorted(l)
    return l[min(len(l) - 1, int(round(p * (len(l) - 1))))]


_A = {}


def arnes(c):
    from arnes_b import Arnes
    if c not in _A:
        _A[c] = Arnes(mapas=(c,), grafo=True)
    return _A[c]


def trabajo_calidad(t):
    c, filas = t
    A = arnes(c)
    out = []
    for f in filas:
        o, d = f["o"], f["d"]
        r = A.buscar(c, o[2], o[3], d[2], d[3])
        mejor = min(x for x in (f.get("sinTope"), f.get("red")) if x) if (f.get("sinTope") or f.get("red")) else None
        out.append({"c": c, "bin": f["bin"], "recto": f["recto"], "estado": r["estado"], "motivo": r.get("motivo"),
                    "yd": r.get("yd"), "mejor": mejor, "sinTope": f.get("sinTope"), "antes": f.get("yd"),
                    "ms": r["ms"], "nodos": r["nodos"], "porNivel": r["porNivel"], "par": "%s>%s" % (o[1], d[1])})
    return out


def calidad(n=None):
    d = json.load(open(os.path.join(AQUI, "..", "caminos", "calidad.json"), encoding="utf-8"))
    if n:
        d = [f for f in d if f["bin"] == "caso"] + [f for i, f in enumerate(d) if f["bin"] != "caso" and i % max(1, len(d) // n) == 0]
    tareas = []
    for c in (0, 1):
        l = [f for f in d if f["c"] == c]
        for k in range(4):
            if l[k::4]:
                tareas.append((c, l[k::4]))
    filas = []
    t0 = time.time()
    with mp.Pool(3) as pool:
        for r in pool.imap_unordered(trabajo_calidad, tareas):
            filas += r
            print("  %d filas, %.0f s" % (len(filas), time.time() - t0), flush=True)
    json.dump(filas, open(os.path.join(AQUI, "calidad.json"), "w", encoding="utf-8"), ensure_ascii=False)
    resumen_calidad(filas)


def resumen_calidad(filas):
    print("\nFranja       pares  listo  fallo  exceso p50/p95/máx (contra lo mejor)  ms p50/p90/máx   por niveles")
    for b in ("caso", "100-400", "400-1000", "1000-2000", "2000-3500", "3500-6000"):
        l = [f for f in filas if f["bin"] == b]
        if not l:
            continue
        ok = [f for f in l if f["estado"] == "listo"]
        ex = [f["yd"] / f["mejor"] for f in ok if f.get("mejor")]
        ms = [f["ms"] for f in l]
        print("%-12s %5d %6d %6d   %.3f / %.3f / %.3f            %5.0f/%5.0f/%5.0f   %d" % (
            b, len(l), len(ok), len(l) - len(ok), pct(ex, .5) or 0, pct(ex, .95) or 0, max(ex) if ex else 0,
            pct(ms, .5), pct(ms, .9), max(ms), sum(1 for f in l if f["porNivel"])))
    malos = [f for f in filas if f["estado"] != "listo"]
    for f in malos[:20]:
        print("  FALLO", f["c"], f["bin"], f["par"][:60], f["motivo"], "antes:", f.get("antes"))


CASOS_T = None


def trabajo_tiempos(t):
    c, pares, fps = t
    A = arnes(c)
    out = []
    for (nombre, x1, y1, x2, y2) in pares:
        for vel in (0.0, 7.0, 11.2):
            for otros in ((0.0, 6.0) if vel == 7.0 else (0.0,)):
                r = A.simular(c, x1, y1, x2, y2, fps=fps, otros=otros, vel=vel, max_s=60)
                r.update({"c": c, "par": nombre, "fps": fps, "vel": vel, "otros": otros, "recto": math.hypot(x2 - x1, y2 - y1)})
                out.append(r)
    return out


def tiempos(fps=60):
    from tiempos import pares_de_calidad
    pares = pares_de_calidad(6)
    tareas = []
    for c in (0, 1):
        l = pares[c]
        for k in range(4):
            if l[k::4]:
                tareas.append((c, l[k::4], fps))
    filas = []
    t0 = time.time()
    with mp.Pool(3) as pool:
        for r in pool.imap_unordered(trabajo_tiempos, tareas):
            filas += r
            print("  %d filas, %.0f s" % (len(filas), time.time() - t0), flush=True)
    ruta = os.path.join(AQUI, "tiempos.json")
    viejo = []
    if os.path.exists(ruta):
        viejo = [f for f in json.load(open(ruta, encoding="utf-8")) if f.get("fps") != fps]
    json.dump(viejo + filas, open(ruta, "w", encoding="utf-8"), ensure_ascii=False)
    resumen_tiempos(viejo + filas)


def resumen_tiempos(filas):
    antes = json.load(open(os.path.join(AQUI, "..", "caminos", "tiempos.json"), encoding="utf-8"))
    print("\nHasta el camino fino (s): mediana / p90 / máx · hasta la forma · peor cuadro (ms) med/máx · sin camino en 60 s")
    for fps in (60, 30):
        for vel in (0.0, 7.0, 11.2):
            for otros in (0.0, 6.0):
                l = [f for f in filas if f["fps"] == fps and f["vel"] == vel and f["otros"] == otros]
                if not l:
                    continue
                s = [f["listo"] for f in l if f["listo"] is not None]
                fo = [f["forma"] or f["listo"] for f in l if (f["forma"] or f["listo"]) is not None]
                pe = [f["peor"] for f in l]
                print("1.5.8 %2d c/s vel %4.1f otros %d ms: %5.2f / %5.2f / %5.2f · forma %5.2f / %5.2f · peor %5.2f / %5.2f · nunca %d de %d" % (
                    fps, vel, otros, pct(s, .5) or -1, pct(s, .9) or -1, max(s) if s else -1, pct(fo, .5) or -1, pct(fo, .9) or -1,
                    statistics.median(pe), max(pe), len(l) - len(s), len(l)))
    for v in ("1.5.7", "1.4.6"):
        for fps in (60, 30):
            l = [f for f in antes if f.get("v") == v and f.get("fps") == fps and (f.get("otros") or 0) == 0]
            s = [f["seg"] for f in l if f.get("seg") is not None]
            if s:
                print("%s %2d c/s quieto (de caminos/tiempos.json): %5.2f / %5.2f / %5.2f · nunca %d de %d" % (
                    v, fps, pct(s, .5), pct(s, .9), max(s), len(l) - len(s), len(l)))


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "calidad"
    if que == "calidad":
        calidad(int(sys.argv[2]) if len(sys.argv) > 2 else None)
    elif que == "tiempos":
        tiempos(int(sys.argv[2]) if len(sys.argv) > 2 else 60)
    elif que == "resumen":
        resumen_calidad(json.load(open(os.path.join(AQUI, "calidad.json"), encoding="utf-8")))
        resumen_tiempos(json.load(open(os.path.join(AQUI, "tiempos.json"), encoding="utf-8")))
