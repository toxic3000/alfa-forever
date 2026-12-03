"""¿El mapa a pie deja pasar por donde se sabe que se camina?

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

La red a pie de CMaNGOS que ya viaja en Alfa_Viajes (Caminos.lua) son caminos
que bots del servidor recorrieron de verdad. Cada tramo de esa red tiene que
quedar dentro de una sola zona conectada del mapa a pie: si un tramo empieza en
una parte y termina en otra, el mapa a pie tiene un corte que no existe en el
juego (un túnel, una puerta, un puente). Esto dice dónde.

    python -I tools/senderos_revisar.py [0|1] [--todos]
    python -I tools/senderos_revisar.py [0|1] --comparar [--python|--puertas]
        400 tramos de los bots con el buscador del juego (Senderos.lua en lupa) o, 1.5.8, con el A* fino sin tope
        (--python) o el HPA* sobre el grafo de puertas (--puertas), en Python sobre los paquetes de src/
"""
import math
import os
import pickle
import re
import sys
from collections import Counter

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)

import senderos as SD  # noqa: E402


def red_cmangos():
    t = open(os.path.join(RAIZ, "src", "Alfa_Viajes", "Caminos.lua"), encoding="utf-8").read()
    bloques = dict(re.findall(r'V\.Agregar\("(\w+)", \[\[\n(.*?)\]\]\)', t, re.S))
    pts = {}
    for l in bloques["puntos"].splitlines():
        i, r = l.split("\t")
        c, x, y = r.split(",")
        pts[int(i)] = (int(c), float(x), float(y))
    lados = set()
    for l in bloques["lados"].splitlines():
        i, r = l.split("\t")
        f = r.split(",")
        for k in range(0, len(f), 2):
            a, b = int(i), int(f[k])
            lados.add((min(a, b), max(a, b)))
    vueltas = {}
    for l in bloques.get("vueltas", "").splitlines():
        ab, r = l.split("\t")
        a, b = map(int, ab.split(">"))
        v = list(map(float, re.findall(r"-?\d+(?:\.\d+)?", r)))
        vueltas[(a, b)] = [(v[k], v[k + 1]) for k in range(0, len(v) - 1, 2)]
    return pts, lados, vueltas


def revisar(mapa, todos=False):
    red = SD.Red(mapa)
    pts, lados, vueltas = red_cmangos()
    principal = max(red.tam, key=lambda k: red.tam[k])

    def comp_en(x, y):
        c = red.cerca(x, y, radio=16)
        return red.comp[c[0]] if c else None

    malos = []
    total = 0
    for a, b in sorted(lados):
        if pts[a][0] != mapa or pts[b][0] != mapa:
            continue
        total += 1
        camino = [pts[a][1:]] + (vueltas.get((a, b)) or list(reversed(vueltas.get((b, a)) or []))) + [pts[b][1:]]
        comps = [comp_en(x, y) for x, y in camino]
        conocidos = [c for c in comps if c is not None]
        if len(set(conocidos)) > 1 or (todos and None in comps):
            # dónde cambia
            for k in range(1, len(camino)):
                if comps[k] != comps[k - 1]:
                    x, y = camino[k]
                    malos.append((a, b, x, y, comps[k - 1] == principal, comps[k] == principal))
                    break
    print("mapa %d: %d tramos de la red de CMaNGOS, %d cruzan un corte del mapa a pie" % (mapa, total, len(malos)))
    # juntar por lugar (celdas de 200 yd)
    lugares = Counter((round(x / 200) * 200, round(y / 200) * 200) for _, _, x, y, _, _ in malos)
    for (x, y), n in lugares.most_common(40):
        print("   %6d %6d  x%d" % (x, y, n))
    return malos


def comparar(mapa, cuantos=400, semilla=7, peores=12, modo="lua"):
    """El camino del buscador del juego (Senderos.lua) contra el que recorrieron los bots, tramo
    por tramo: cuántos encuentra y qué tanto más largo (o corto) sale. -> dict con las cifras."""
    import random
    import senderos as SD2
    pts, lados, vueltas = red_cmangos()
    # 1.5.8 (--python / --puertas): el A* fino sin tope o el HPA* sobre el grafo de puertas, en Python sobre los
    # paquetes de src/ (tools/senderos_puertas.py), sin el buscador del juego
    py, L = None, None
    if modo in ("python", "puertas"):
        import senderos_leer as SL
        import senderos_puertas as SP
        f = SL.Fino.de_archivos(mapa, pendiente=SP.pendiente_del_indice())
        G = SP.Grafo(SP.textos_puertas(mapa)) if modo == "puertas" else None

        def py(x1, y1, x2, y2):
            ini = dict(SP.cercanos(f, x1, y1, 4))
            fin = dict(SP.cercanos(f, x2, y2, 6))
            if not ini or not fin:
                return None, "sinDatos", 0
            c, cad, vistos = SP.hpa(f, G, ini, fin) if G else SP.fino_astar(f, ini, fin)
            if not cad:
                return None, "sinCamino", vistos
            pts_ = [SL.centro(*SP._de_id(i)[:2]) for i in cad]
            yd = math.hypot(pts_[0][0] - x1, pts_[0][1] - y1) + SP.yardas(cad) + math.hypot(pts_[-1][0] - x2, pts_[-1][1] - y2)
            return cad, yd, vistos
    else:
        L = SD2.Lua((mapa,))
    tramos = []
    for a, b in sorted(lados):
        if pts[a][0] != mapa or pts[b][0] != mapa:
            continue
        camino = [pts[a][1:]] + (vueltas.get((a, b)) or list(reversed(vueltas.get((b, a)) or []))) + [pts[b][1:]]
        largo = sum(math.hypot(camino[k + 1][0] - camino[k][0], camino[k + 1][1] - camino[k][1]) for k in range(len(camino) - 1))
        if math.hypot(camino[-1][0] - camino[0][0], camino[-1][1] - camino[0][1]) >= 120:
            tramos.append((a, b, camino, largo))
    random.Random(semilla).shuffle(tramos)
    tramos = tramos[:cuantos]
    razones, sin, nodos = [], [], []
    medidas = L.lua.eval("AlfaViaje.SenderosMedidas") if L else None
    for a, b, camino, largo in tramos:
        (x1, y1), (x2, y2) = camino[0], camino[-1]
        if py:
            r, info, vistos = py(x1, y1, x2, y2)
            nodos.append(vistos)
            if not r:
                sin.append((a, b, info, x1, y1, x2, y2))
                continue
            razones.append((info / largo, a, b, x1, y1, x2, y2, info, largo))
            continue
        antes = medidas()["nodos"]
        r, info = L.camino(mapa, x1, y1, x2, y2)
        nodos.append(medidas()["nodos"] - antes)
        if not r:
            sin.append((a, b, info, x1, y1, x2, y2))
            continue
        razones.append((info / largo, a, b, x1, y1, x2, y2, info, largo))
    razones.sort()
    n = len(razones)
    med = razones[n // 2][0] if n else 0
    p90 = razones[int(n * 0.9)][0] if n else 0
    nodos.sort()
    print("[%s] " % modo, end="")
    print("mapa %d: %d tramos de bots; Alfa encuentra %d (%.0f %%); largo Alfa/bots: mediana %.2f, p90 %.2f; nodos: mediana %d, p90 %d, máx %d" % (
        mapa, len(tramos), n, 100.0 * n / max(1, len(tramos)), med, p90, nodos[len(nodos) // 2], nodos[int(len(nodos) * 0.9)], nodos[-1]))
    for t in razones[-peores:][::-1]:
        print("   %.2fx  %d->%d  (%.0f, %.0f) -> (%.0f, %.0f)  Alfa %.0f yd, bots %.0f yd" % (t[0], t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8]))
    for s in sin[:peores]:
        print("   sin camino (%s)  %d->%d  (%.0f, %.0f) -> (%.0f, %.0f)" % (s[2], s[0], s[1], s[3], s[4], s[5], s[6]))
    return {"tramos": len(tramos), "hallados": n, "mediana": med, "p90": p90, "sin": len(sin)}


if __name__ == "__main__":
    for m in [int(a) for a in sys.argv[1:] if a.isdigit()] or [0]:
        if "--comparar" in sys.argv:
            comparar(m, modo="puertas" if "--puertas" in sys.argv else ("python" if "--python" in sys.argv else "lua"))
        else:
            revisar(m, "--todos" in sys.argv)
