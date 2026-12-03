"""Análisis 1.5.7 (guías, idea D): el costo de caminar de verdad entre dos puntos, para el planificador,
desde la red de puntos de paso de pueblos.py (cada unión medida con Senderos). Python puro, sin
dependencias: lo que podría vivir en tools/guias.py.

  O = Oraculo(); O.yardas(a, b) -> yardas a pie de verdad (aprox.) entre (c, x, y) y (c, x, y)

Cómo: el punto de paso más cercano a cada punto (a menos de PEGAR yd), Dijkstra sobre la red desde el
de salida (guardado por punto de salida) y la recta de cada punto a su punto de paso. Nunca menos que
la recta. Cerca (CERCA yd) o sin punto de paso: la recta x FACTOR_CERCA / FACTOR_SIN.
"""
import heapq
import json
import math
import pathlib

AQUI = pathlib.Path(__file__).resolve().parent
PEGAR = 500
CERCA = 250
FACTOR_CERCA = 1.05
FACTOR_SIN = 1.45   # (la media medida en la 1.5.7: caminatas de las guías, camino/recta = 1,41-1,47)
AJUSTE = 0.94       # (la red de puntos de paso sale ~6,7 % más larga que Senderos: validar_oraculo.py)


class Oraculo:
    def __init__(self, archivo=AQUI / "pueblos.json", extra=()):
        """extra: [(c, (x1, y1), (x2, y2), yardas)] uniones de más (barcos, zepelines y el tranvía que
        van y vienen en el mismo continente: su tiempo pasado a yardas a pie)."""
        d = json.loads(pathlib.Path(archivo).read_text(encoding="utf-8"))
        self.hubs = {int(c): [tuple(h) for h in v] for c, v in d["hubs"].items()}
        self.vec = {}
        for c, l in d["lados"].items():
            c = int(c)
            v = [[] for _ in self.hubs[c]]
            for i, j, yd in l:
                v[i].append((j, yd))
                v[j].append((i, yd))
            self.vec[c] = v
        self.rej = {}
        for c, hs in self.hubs.items():
            for i, (x, y) in enumerate(hs):
                self.rej.setdefault((c, int(x // PEGAR), int(y // PEGAR)), []).append(i)
        self._hub = {}
        for c, p1, p2, yd in extra:
            h1, h2 = self.hub((c, p1[0], p1[1])), self.hub((c, p2[0], p2[1]))
            if h1 and h2 and h1[1] != h2[1]:
                self.vec[c][h1[1]].append((h2[1], yd + h1[0] + h2[0]))
                self.vec[c][h2[1]].append((h1[1], yd + h1[0] + h2[0]))
        self._dij = {}
        self.consultas = 0
        self.dijkstras = 0

    def hub(self, p):
        if p in self._hub:
            return self._hub[p]
        c, x, y = p[0], p[1], p[2]
        gx, gy = int(x // PEGAR), int(y // PEGAR)
        mejor = None
        for a in (gx - 1, gx, gx + 1):
            for b in (gy - 1, gy, gy + 1):
                for i in self.rej.get((c, a, b), ()):
                    hx, hy = self.hubs[c][i]
                    d = math.hypot(hx - x, hy - y)
                    if d <= PEGAR and (mejor is None or d < mejor[0]):
                        mejor = (d, i)
        self._hub[p] = mejor
        return mejor

    def dijkstra(self, c, i):
        k = (c, i)
        if k in self._dij:
            return self._dij[k]
        self.dijkstras += 1
        v = self.vec[c]
        g = {i: 0.0}
        cola = [(0.0, i)]
        while cola:
            d, u = heapq.heappop(cola)
            if d > g.get(u, 1e18):
                continue
            for w, yd in v[u]:
                nd = d + yd
                if nd < g.get(w, 1e18):
                    g[w] = nd
                    heapq.heappush(cola, (nd, w))
        self._dij[k] = g
        return g

    def yardas(self, a, b):
        self.consultas += 1
        if a[0] != b[0]:
            return None
        d = math.hypot(a[1] - b[1], a[2] - b[2])
        if d <= CERCA:
            return d * FACTOR_CERCA
        if a[0] not in self.hubs:
            return d * FACTOR_SIN
        ha, hb = self.hub(a), self.hub(b)
        if not ha or not hb:
            return d * FACTOR_SIN
        if ha[1] == hb[1]:
            return d * FACTOR_CERCA
        g = self.dijkstra(a[0], ha[1])
        D = g.get(hb[1])
        if D is None:
            return d * FACTOR_SIN
        return max(d, (ha[0] + D + hb[0]) * AJUSTE)
