"""Tiempo hasta tener camino (1.5.8, área caminos): la búsqueda de la flecha cuadro a cuadro, con el reloj de
verdad para su presupuesto, en tres versiones:

  * 1.5.7 (hoy): Senderos con N.Tarea (el cuadro de todo Alfa, 8 ms; la búsqueda toma lo que queda, hasta 3 ms y
    nunca menos de 1), con 0, 5 y 7 ms ya gastados por otros en cada cuadro (Rutas, Comercio, el mapa...);
  * 1.5.6: Senderos con su propio presupuesto (3 ms) y su paquete de entonces (git show v1.5.6);
  * 1.4.6: Polestar_Nav (upstream/polestar-0.3.7.2, lo que viajaba en Alfa_Nav) con su presupuesto (3 ms).

Mientras tanto la flecha apunta derecho («preparando») y el mapa dibuja la red de antes (V.Trazos, op.leer).
  .venv/Scripts/python -I docs/notas-1.5.8/caminos/tiempos.py [--fps 60] [--n 12]
Escribe docs/notas-1.5.8/caminos/tiempos.json.
"""
import json
import math
import multiprocessing as mp
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arnes import Arnes  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "tiempos.json")

PASO_LUA = r"""
return function(c, x1, y1, x2, y2)
	local V = AlfaViaje
	local pts, info = V.Camino(c, x1, y1, x2, y2)
	return pts ~= nil, info, V.FuenteCamino()
end
"""
ESTADO_LUA = r"""
return function()
	local Se = AlfaViaje._p.Senderos
	local b = Se._busqueda and Se._busqueda()
	if not b then return nil end
	return b.hecha and true or false, b.motivo, b.puntos ~= nil, b.yardas, b.corredor and true or false, b._vistos
end
"""


def simular(A, c, x1, y1, x2, y2, fps=60, otros=0.0, max_s=180, tarea=True):
    L = A.lua
    A.sincrono(False)
    A.olvidar()
    L.execute("AlfaNucleo = %s" % ("{ Tarea = ARNES.Tarea }" if tarea else "nil"))
    A.A.otros = otros
    A.A.c, A.A.x, A.A.y = c, x1, y1
    A.A.ahora = A.A.ahora + 1000
    t_ini = A.A.ahora
    A.A.cola = L.table()
    pedir = L.execute(PASO_LUA)
    estado = L.execute(ESTADO_LUA)
    # La flecha pregunta al empezar, cada RECAMINO (2 s) mientras no tiene camino, y en cuanto una búsqueda
    # termina (alTerminar). Termina cuando tiene puntos: de Senderos, o de la red de antes si Senderos falló.
    cuadros, cpu, peor, preguntas = 0, 0.0, 0.0, 0
    res = None
    prox = t_ini
    vista = None
    while res is None and A.A.ahora - t_ini < max_s:
        e = estado()
        termino = e is not None and e[0] and (e[2] or e[1] is not None) and vista is not e
        if termino or A.A.ahora >= prox:
            if termino:
                vista = e
            preguntas += 1
            ok, info, fuente = pedir(c, x1, y1, x2, y2)
            prox = A.A.ahora + 2
            if ok:
                e = estado()
                res = {"seg": A.A.ahora - t_ini, "fuente": fuente}
                if e is not None:
                    res.update({"motivo": e[1], "corredor": e[4], "yd": e[3], "vistos": e[5]})
                break
        cuadros += 1
        A.A.ahora = A.A.ahora + 1.0 / fps
        q = A.A.cola
        A.A.cola = L.table()
        fs = [q[k] for k in range(1, len(q) + 1)]
        t0 = time.perf_counter()
        for f in fs:
            f()
        dt = (time.perf_counter() - t0) * 1000
        cpu += dt
        peor = max(peor, dt)
    if res is None:
        res = {"seg": None, "motivo": "sinTerminar"}
    res.update({"cuadros": cuadros, "cpu": round(cpu, 1), "peor": round(peor, 2), "preguntas": preguntas})
    return res


_A = {}


def trabajo(t):
    version, c, pares, fps = t
    out = []
    if version == "1.4.6":
        from polestar_arnes import Polestar
        P = _A.get("ps") or Polestar(mapas=(c,))
        _A["ps"] = P
        for (nombre, x1, y1, x2, y2) in pares:
            r = P.cuadros(c, x1, y1, x2, y2, fps=fps, coarse=False)
            # (deja la cola limpia para la siguiente: lo que sobre corre ahora, sin contar)
            for _ in range(2000):
                q = P.PS[b"cola"]
                if len(q) == 0:
                    break
                P.PS[b"cola"] = P.lua.table()
                for k in range(1, len(q) + 1):
                    q[k]()
            out.append({"v": version, "c": c, "par": nombre, "fps": fps, **{k: (v.decode() if isinstance(v, bytes) else v) for k, v in r.items()}})
        return out
    clave = (version, c)
    if clave not in _A:
        _A[clave] = Arnes(mapas=(c,), rev="v1.5.6" if version == "1.5.6" else None)
    A = _A[clave]
    for (nombre, x1, y1, x2, y2) in pares:
        for otros in ((0.0, 5.0, 7.0) if version == "1.5.7" else (0.0,)):
            r = simular(A, c, x1, y1, x2, y2, fps=fps, otros=otros, tarea=(version == "1.5.7"))
            r.update({"v": version, "c": c, "par": nombre, "otros": otros, "fps": fps, "recto": math.hypot(x2 - x1, y2 - y1)})
            out.append(r)
    return out


def pares_de_calidad(n):
    d = json.load(open(os.path.join(AQUI, "calidad.json"), encoding="utf-8"))
    out = {0: [], 1: []}
    for f in d:
        if f["bin"] == "caso":
            out[f["c"]].append(("%s -> %s" % (f["o"][1], f["d"][1]), f["o"][2], f["o"][3], f["d"][2], f["d"][3]))
    for b in ("1000-2000", "2000-3500", "3500-6000"):
        for c in (0, 1):
            l = [f for f in d if f["bin"] == b and f["c"] == c][:n]
            for f in l:
                out[c].append(("%s %s:%s -> %s:%s" % (b, f["o"][0], f["o"][1], f["d"][0], f["d"][1]),
                               f["o"][2], f["o"][3], f["d"][2], f["d"][3]))
    return out


if __name__ == "__main__":
    fps = 60
    n = 6
    for k, a in enumerate(sys.argv):
        if a == "--fps":
            fps = int(sys.argv[k + 1])
        if a == "--n":
            n = int(sys.argv[k + 1])
    pares = pares_de_calidad(n)
    tareas = []
    for v in ("1.5.7", "1.5.6", "1.4.6"):
        for c in (0, 1):
            l = pares[c]
            for k in range(3):
                sub = l[k::3]
                if sub:
                    tareas.append((v, c, sub, fps))
    t0 = time.time()
    filas = []
    with mp.Pool(min(len(tareas), 12)) as pool:
        for r in pool.imap_unordered(trabajo, tareas):
            filas += r
            print("  %d filas, %.0f s" % (len(filas), time.time() - t0), flush=True)
    viejo = []
    if os.path.exists(SALIDA):
        viejo = [f for f in json.load(open(SALIDA, encoding="utf-8")) if f.get("fps") != fps]
    json.dump(viejo + filas, open(SALIDA, "w", encoding="utf-8"), ensure_ascii=False)
    print("listo: %d en %.0f s" % (len(filas), time.time() - t0))
