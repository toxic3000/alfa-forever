"""El grafo de «puertas» del mapa a pie: buscar por niveles (HPA*).

Alfa 1.5.8 (navegación de raíz). toxic3000 / La Jauría. GPL-3.0.

La idea es la de HPA* (Botea, Müller y Schaeffer, 2004: buscar por niveles sobre una rejilla partida en grupos),
escrita aquí desde su descripción para nuestro mapa a pie. El pedazo del mapa (533 yd, 64x64 celdas) es el grupo.
Las «puertas» son nodos finos en el borde de un pedazo que pasan al pedazo de al lado; entre las puertas de un mismo
pedazo se guarda el costo del camino más barato sin salir de él. Con eso el juego busca la forma de la ruta en todo el
continente sin leer el mapa fino, y luego completa el camino fino pedazo por pedazo.

Se arma desde los pedazos tal como los lee el juego (tools/senderos_leer.py), con los mismos costos (COSTO por clase
de suelo y PENDIENTE por clase de pendiente). Formato: docs/notas-1.5.8/senderos.md, «Contrato», punto 4.

    python -I tools/senderos_puertas.py revisar [0|1|2991] [--pares N]    conectividad y calidad sobre los paquetes de src/
"""
import base64
import heapq
import math
import multiprocessing as mp
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)

import senderos_leer as SL  # noqa: E402

VERSION = 1
TRAMO = 16            # celdas: un tramo de borde más largo que esto lleva otra puerta
CAPAS = SL.CAPAS
RECTO = (0, 1, 4, 5)


def _varint(n, out):
    n = int(n)
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return


def _q(costo):
    """El costo en cuartos (entero) como se guarda."""
    return int(round(costo * 4))


def _clave(R, C):
    return (R // 64) * 64 + C // 64


def _id(R, C, capa):
    return (R * 4096 + C) * CAPAS + capa


def _de_id(i):
    capa = i % CAPAS
    rc = i // CAPAS
    return rc // 4096, rc % 4096, capa


# ---------------------------------------------------------------------------
# Fase A (por pedazo): grupos de adentro y pasos al pedazo de al lado
# ---------------------------------------------------------------------------
_FINO = None


def _iniciar(mapa, textos, pendiente):
    global _FINO
    _FINO = SL.Fino(mapa, textos, pendiente)


def _fase_a(clave):
    f = _FINO
    nodos = f.nodos_de(clave)
    if not nodos:
        return clave, {}, []
    ids = [_id(*n) for n in nodos]
    idx = {i: k for k, i in enumerate(ids)}
    padre = list(range(len(ids)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    cruces = []
    for k, (R, C, capa) in enumerate(nodos):
        for R2, C2, k2, d in f.vecinos(R, C, capa):
            if f.bandera(R2, C2, k2) is None:
                continue
            j = idx.get(_id(R2, C2, k2))
            if j is not None:
                a, b = raiz(k), raiz(j)
                if a != b:
                    padre[a] = b
            else:
                cruces.append((ids[k], _id(R2, C2, k2), d, _q(f.paso(R, C, capa, R2, C2, k2, d))))
    grupo = {}
    num = {}
    for k, i in enumerate(ids):
        r = raiz(k)
        g = num.get(r)
        if g is None:
            g = len(num)
            num[r] = g
        grupo[i] = g
    return clave, grupo, cruces


# ---------------------------------------------------------------------------
# Fase B (todo el mapa): escoger las puertas
# ---------------------------------------------------------------------------
def _pos(u, v):
    """El lugar del paso a lo largo de su borde (doble: un paso en diagonal queda en medio)."""
    R1, C1, _ = _de_id(u)
    R2, C2, _ = _de_id(v)
    p1, p2 = _clave(R1, C1), _clave(R2, C2)
    if p1 // 64 == p2 // 64:          # mismo renglón de pedazos: el borde es vertical, se recorre por filas
        return R1 + R2
    if p1 % 64 == p2 % 64:            # misma columna: borde horizontal, por columnas
        return C1 + C2
    return 0                          # por la esquina


def escoger(grupos, cruces, vecinos_de):
    """grupos: {clave: {id: g}}; cruces: [(u, v, d, costo)] (de los dos lados); vecinos_de(id) -> set de ids.
    -> puertas: [(u, v, d, costo)] (una por tramo de hasta TRAMO celdas, sin repetir el sentido)."""
    por = {}
    for u, v, d, c in cruces:
        Ru, Cu, _ = _de_id(u)
        Rv, Cv, _ = _de_id(v)
        pu, pv = _clave(Ru, Cu), _clave(Rv, Cv)
        if pu > pv:
            continue  # (cada paso se toma una vez: del pedazo de clave menor)
        gu, gv = grupos[pu][u], grupos[pv][v]
        por.setdefault((pu, gu, pv, gv), []).append((_pos(u, v), u, v, d, c))
    puertas = []
    for _, lst in por.items():
        lst.sort()
        n = len(lst)
        # tramos: pasos seguidos a lo largo del borde, por el mismo piso de cada lado
        padre = list(range(n))

        def raiz(i):
            while padre[i] != i:
                padre[i] = padre[padre[i]]
                i = padre[i]
            return i
        for i in range(n):
            pi, ui, vi = lst[i][0], lst[i][1], lst[i][2]
            nu, nv = None, None
            for j in range(i + 1, n):
                pj, uj, vj = lst[j][0], lst[j][1], lst[j][2]
                if pj - pi > 2:
                    break
                if nu is None:
                    nu, nv = vecinos_de(ui), vecinos_de(vi)
                if (uj == ui or uj in nu) and (vj == vi or vj in nv):
                    a, b = raiz(i), raiz(j)
                    if a != b:
                        padre[a] = b
        tramos = {}
        for i in range(n):
            tramos.setdefault(raiz(i), []).append(lst[i])
        for tr in tramos.values():
            tr.sort()
            # partir cada TRAMO celdas (las posiciones van dobles)
            pieza = []
            for e in tr + [None]:
                if e is not None and (not pieza or e[0] - pieza[0][0] < 2 * TRAMO):
                    pieza.append(e)
                    continue
                if pieza:
                    medio = (pieza[0][0] + pieza[-1][0]) / 2.0
                    mejor = min(pieza, key=lambda t: (abs(t[0] - medio) > 1, t[3] not in RECTO, abs(t[0] - medio), t[4], t[1], t[2]))
                    puertas.append((mejor[1], mejor[2], mejor[3], mejor[4]))
                pieza = [e] if e is not None else []
    return puertas


# ---------------------------------------------------------------------------
# Fase C (por pedazo): costos entre las puertas de cada grupo, sin salir del pedazo
# ---------------------------------------------------------------------------
def _fase_c(args):
    clave, por_grupo = args  # {g: [ids de puertas]}
    f = _FINO
    out = {}
    for g, puertas in por_grupo.items():
        k = len(puertas)
        costos = []
        for a in range(k - 1):
            metas = {puertas[b]: b for b in range(a + 1, k)}
            dist = {puertas[a]: 0.0}
            h = [(0.0, puertas[a])]
            hallados = {}
            while h and len(hallados) < len(metas):
                du, u = heapq.heappop(h)
                if du > dist.get(u, 1e18):
                    continue
                if u in metas and u not in hallados:
                    hallados[u] = du
                R, C, capa = _de_id(u)
                cu = f.costo(R, C, capa)
                for R2, C2, k2, d in f.vecinos(R, C, capa):
                    if _clave(R2, C2) != clave:
                        continue
                    c2 = f.costo(R2, C2, k2)
                    if c2 is None:
                        continue
                    v = _id(R2, C2, k2)
                    nd = du + (SL.DIAG if d in (2, 3, 6, 7) else SL.CEL) * (cu + c2) * 0.5
                    if nd < dist.get(v, 1e18) - 1e-9:
                        dist[v] = nd
                        heapq.heappush(h, (nd, v))
            for b in range(a + 1, k):
                c = hallados.get(puertas[b])
                if c is None:
                    raise RuntimeError("pedazo %d: puertas del mismo grupo sin camino adentro" % clave)
                costos.append(_q(c))
        out[g] = costos
    return clave, out


# ---------------------------------------------------------------------------
# Armar todo
# ---------------------------------------------------------------------------
def armar(mapa, textos, pendiente, procesos=None, avisar=print):
    """textos: {clave: texto del pedazo (v5/v6)}. -> ({clave: texto base64 del grafo}, stats, grafo)
    grafo = {"puertas": {clave: {g: [ids]}}, "cruces": {id: [(id2, d, costo4)]}, "costos": {clave: {g: [...]}}}"""
    procesos = procesos or max(1, min(14, (os.cpu_count() or 4) - 2))
    t0 = time.time()
    claves = sorted(textos)
    with mp.Pool(procesos, initializer=_iniciar, initargs=(mapa, textos, pendiente)) as pool:
        res = pool.map(_fase_a, claves, chunksize=8)
        grupos = {c: g for c, g, _ in res}
        cruces = [x for _, _, cr in res for x in cr]
        avisar("   grafo %d: fase A %.0f s, %d pasos entre pedazos" % (mapa, time.time() - t0, len(cruces)))
        fino = SL.Fino(mapa, textos, pendiente)
        cache = {}

        def vecinos_de(i):
            s = cache.get(i)
            if s is None:
                R, C, capa = _de_id(i)
                s = {_id(R2, C2, k2) for R2, C2, k2, _ in fino.vecinos(R, C, capa)}
                cache[i] = s
            return s
        puertas = escoger(grupos, cruces, vecinos_de)
        # nodos-puerta por pedazo y grupo; cruces de cada uno (de ida y de vuelta)
        por = {}
        lado = {}
        for u, v, d, c in puertas:
            for a, b, dd in ((u, v, d), (v, u, (d + 4) % 8)):
                R, C, _ = _de_id(a)
                cl = _clave(R, C)
                por.setdefault(cl, {}).setdefault(grupos[cl][a], set()).add(a)
                lado.setdefault(a, []).append((b, dd, c))
        por = {cl: {g: sorted(s) for g, s in gs.items()} for cl, gs in por.items()}
        avisar("   grafo %d: fase B %.0f s, %d puertas (%d nodos)" % (mapa, time.time() - t0, len(puertas), len(lado)))
        res = pool.map(_fase_c, sorted(por.items()), chunksize=4)
        costos = dict(res)
    avisar("   grafo %d: fase C %.0f s" % (mapa, time.time() - t0))
    salida = {}
    stats = {"puertas": len(puertas), "nodos": len(lado), "pares": 0, "pedazos": 0, "bytes": 0}
    for cl in sorted(por):
        datos = bytearray([VERSION])
        gs = por[cl]
        _varint(len(gs), datos)
        for g in sorted(gs):
            ids = gs[g]
            _varint(len(ids), datos)
            for i in ids:
                R, C, capa = _de_id(i)
                v = ((R % 64) * 64 + (C % 64)) * CAPAS + capa
                datos += bytes((v & 0xFF, v >> 8))
                cr = sorted(lado[i], key=lambda t: (t[1], t[0]))
                if len(cr) > 255:
                    raise SystemExit("puerta con más de 255 cruces")
                datos.append(len(cr))
                for (j, d, c) in cr:
                    _, _, k2 = _de_id(j)
                    datos.append(d + 8 * k2)
                    _varint(c, datos)
            for c in costos[cl][g]:
                _varint(c, datos)
            stats["pares"] += len(costos[cl][g])
        texto = base64.b64encode(bytes(datos)).decode("ascii")
        salida[cl] = texto
        stats["pedazos"] += 1
        stats["bytes"] += len(texto)
    return salida, stats, {"puertas": por, "lado": lado, "costos": costos}


def comprobar(mapa, textos, grafo, pendiente):
    """El grafo une lo mismo que el mapa fino: cada zona unida con puertas es una sola parte del grafo, y cada cruce
    está de ida y de vuelta con el mismo costo. Falla en voz alta si no."""
    f = SL.Fino(mapa, textos, pendiente)
    G = Grafo(grafo)
    malos = 0
    for i, lst in G.vec.items():
        for j, c in lst:
            if not any(k == i and abs(cc - c) < 1e-6 for k, cc in G.vec.get(j, ())):
                malos += 1
    padre = {}

    def raiz(i):
        while padre.setdefault(i, i) != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    for i, lst in G.vec.items():
        for j, _ in lst:
            a, b = raiz(i), raiz(j)
            if a != b:
                padre[a] = b
    por_zona = {}
    for i in G.vec:
        R, C, capa = _de_id(i)
        por_zona.setdefault(f.zona(R, C, capa), set()).add(raiz(i))
    partidas = [z for z, s in por_zona.items() if len(s) > 1]
    if malos or partidas:
        raise SystemExit("grafo de puertas del mapa %d: %d pasos sin su vuelta, %d zonas partidas %s" % (
            mapa, malos, len(partidas), partidas[:10]))
    print("   grafo %d: bien (%d zonas con puertas, ninguna partida; cruces de ida y vuelta)" % (mapa, len(por_zona)),
          flush=True)


# ---------------------------------------------------------------------------
# Leer el grafo (espejo del lector que hará el juego) y buscar en él
# ---------------------------------------------------------------------------
def leer_grafo(texto, clave):
    """-> {"grupos": [[ids]], "cruces": {id: [(id2, d, costo)]}, "costos": {(id1, id2): costo}} (costos en yardas-costo)"""
    b = base64.b64decode(texto)
    L = SL._Lector(b)
    ver = L.sig()
    if ver != VERSION:
        return None
    B, A = clave // 64, clave % 64
    grupos, cruces, costos = [], {}, {}
    for _ in range(L.varint()):
        k = L.varint()
        ids = []
        for _ in range(k):
            lo, hi = L.sig(), L.sig()
            v = lo + hi * 256
            capa = v % CAPAS
            cel = v // CAPAS
            R, C = B * 64 + cel // 64, A * 64 + cel % 64
            i = _id(R, C, capa)
            ids.append(i)
            lst = []
            for _ in range(L.sig()):
                e = L.sig()
                d, k2 = e % 8, e // 8
                c = L.varint() / 4.0
                lst.append((_id(R + SL.DR[d], C + SL.DC[d], k2), d, c))
            cruces[i] = lst
        for a in range(k - 1):
            for b2 in range(a + 1, k):
                c = L.varint() / 4.0
                costos[(ids[a], ids[b2])] = c
                costos[(ids[b2], ids[a])] = c
        grupos.append(ids)
    assert L.i == len(b), "grafo del pedazo %d: sobran bytes" % clave
    return {"grupos": grupos, "cruces": cruces, "costos": costos}


class Grafo:
    """El grafo de puertas de un mapa leído de sus textos (como lo leerá el juego)."""

    def __init__(self, textos):
        self.ped = {cl: leer_grafo(t, cl) for cl, t in textos.items()}
        self.vec = {}
        for cl, p in self.ped.items():
            for ids in p["grupos"]:
                for i in ids:
                    lst = self.vec.setdefault(i, [])
                    for j in ids:
                        if j != i:
                            lst.append((j, p["costos"][(i, j)]))
                    for j, _, c in p["cruces"][i]:
                        lst.append((j, c))

    def puertas_de(self, clave):
        p = self.ped.get(clave)
        return [i for ids in p["grupos"] for i in ids] if p else []


# ---------------------------------------------------------------------------
# Revisar: HPA* (en Python, como lo hará el juego) contra la búsqueda fina sin tope
# ---------------------------------------------------------------------------
MINIMO = 0.8   # el costo más bajo de un nodo (camino): la estimación nunca se pasa


def _octil(R, C, R2, C2):
    a, b = abs(R - R2), abs(C - C2)
    if a > b:
        a, b = b, a
    return a * SL.DIAG + (b - a) * SL.CEL


def cercanos(f, x, y, radio):
    """Los nodos cerca de un punto, como `cercanos` del juego sin altura: la celda o el primer anillo con nodos."""
    R0, C0 = SL.celda(x, y)
    out = []
    for d in range(radio + 1):
        for dr in range(-d, d + 1):
            for dc in range(-d, d + 1):
                if max(abs(dr), abs(dc)) != d:
                    continue
                R, C = R0 + dr, C0 + dc
                for k in f.capas(R, C):
                    cx, cy = SL.centro(R, C)
                    out.append((_id(R, C, k), math.hypot(cx - x, cy - y)))
        if out:
            return out
    return out


def _cadena(de, fin):
    out = [fin]
    while out[-1] in de:
        out.append(de[out[-1]])
    out.reverse()
    return out


def fino_astar(f, ini, fin, dentro=None, tope=None):
    """A* fino (estimación admisible) de varios nodos de salida {id: g} a varios de llegada {id: extra}.
    dentro: clave de pedazo (no salir de él). -> (costo, cadena de ids, vistos) | (None, None, vistos)"""
    metas = set(fin)
    RCs = [_de_id(i) for i in metas]

    def h(R, C):
        return MINIMO * min(_octil(R, C, R2, C2) for R2, C2, _ in RCs) if len(RCs) < 6 else 0.0
    g = dict(ini)
    de = {}
    heap = []
    for i, c in ini.items():
        R, C, _ = _de_id(i)
        heapq.heappush(heap, (c + h(R, C), c, i))
    vistos = 0
    while heap:
        fu, gu, u = heapq.heappop(heap)
        if gu > g.get(u, 1e18) + 1e-9:
            continue
        vistos += 1
        if u in metas:
            return gu + fin[u], _cadena(de, u), vistos
        if tope and vistos > tope:
            break
        R, C, capa = _de_id(u)
        cu = f.costo(R, C, capa)
        for R2, C2, k2, d in f.vecinos(R, C, capa):
            if dentro is not None and _clave(R2, C2) != dentro:
                continue
            c2 = f.costo(R2, C2, k2)
            if c2 is None:
                continue
            v = _id(R2, C2, k2)
            nd = gu + (SL.DIAG if d in (2, 3, 6, 7) else SL.CEL) * (cu + c2) * 0.5
            if nd < g.get(v, 1e18) - 1e-9:
                g[v] = nd
                de[v] = u
                heapq.heappush(heap, (nd + h(R2, C2), nd, v))
    return None, None, vistos


def _dijkstra_pedazo(f, ini, clave, metas):
    """Dijkstra fino dentro de un pedazo desde {id: g}: -> {meta: costo} de las metas que alcanza."""
    g = dict(ini)
    heap = [(c, i) for i, c in ini.items()]
    heapq.heapify(heap)
    out = {}
    while heap and len(out) < len(metas):
        gu, u = heapq.heappop(heap)
        if gu > g.get(u, 1e18) + 1e-9:
            continue
        if u in metas and u not in out:
            out[u] = gu
        R, C, capa = _de_id(u)
        cu = f.costo(R, C, capa)
        for R2, C2, k2, d in f.vecinos(R, C, capa):
            if _clave(R2, C2) != clave:
                continue
            c2 = f.costo(R2, C2, k2)
            if c2 is None:
                continue
            v = _id(R2, C2, k2)
            nd = gu + (SL.DIAG if d in (2, 3, 6, 7) else SL.CEL) * (cu + c2) * 0.5
            if nd < g.get(v, 1e18) - 1e-9:
                g[v] = nd
                heapq.heappush(heap, (nd, v))
    return out


def hpa(f, G, ini, fin):
    """HPA*: la salida y la llegada a las puertas de su pedazo, A* en el grafo de puertas y el camino fino por pedazos.
    -> (costo, cadena fina de ids, puertas vistas) | (None, None, vistas)"""
    R0, C0, _ = _de_id(next(iter(ini)))
    pi = _clave(R0, C0)
    R1, C1, _ = _de_id(next(iter(fin)))
    pf = _clave(R1, C1)
    a_ini = _dijkstra_pedazo(f, ini, pi, set(G.puertas_de(pi)))
    a_fin = _dijkstra_pedazo(f, fin, pf, set(G.puertas_de(pf)))
    mejor = None
    if pi == pf:
        c, cad, _ = fino_astar(f, ini, fin, dentro=pi)
        if c is not None:
            mejor = (c, None)
    gR, gC = R1, C1
    g = dict(a_ini)
    de = {}
    heap = []
    for i, c in a_ini.items():
        R, C, _ = _de_id(i)
        heapq.heappush(heap, (c + MINIMO * _octil(R, C, gR, gC), c, i))
    vistas = 0
    while heap:
        fu, gu, u = heapq.heappop(heap)
        if gu > g.get(u, 1e18) + 1e-9:
            continue
        if mejor is not None and fu >= mejor[0]:
            break
        vistas += 1
        if u in a_fin:
            tot = gu + a_fin[u]
            if mejor is None or tot < mejor[0]:
                mejor = (tot, _cadena(de, u))
        for v, c in G.vec.get(u, ()):
            nd = gu + c
            if nd < g.get(v, 1e18) - 1e-9:
                g[v] = nd
                de[v] = u
                R, C, _ = _de_id(v)
                heapq.heappush(heap, (nd + MINIMO * _octil(R, C, gR, gC), nd, v))
    if mejor is None:
        return None, None, vistas
    costo, puertas = mejor
    if puertas is None:
        _, cad, _ = fino_astar(f, ini, fin, dentro=pi)
        return costo, cad, vistas
    # el camino fino: de la salida a la primera puerta, de puerta en puerta (dentro de su pedazo o el cruce) y a la llegada
    cad = []
    _, c1, _ = fino_astar(f, ini, {puertas[0]: 0.0}, dentro=pi)
    cad.extend(c1)
    for a, b in zip(puertas, puertas[1:]):
        Ra, Ca, _ = _de_id(a)
        Rb, Cb, _ = _de_id(b)
        if _clave(Ra, Ca) != _clave(Rb, Cb):
            cad.append(b)
            continue
        _, c2, _ = fino_astar(f, {a: 0.0}, {b: 0.0}, dentro=_clave(Ra, Ca))
        cad.extend(c2[1:])
    _, c3, _ = fino_astar(f, {puertas[-1]: 0.0}, fin, dentro=pf)
    cad.extend(c3[1:])
    return costo, cad, vistas


def yardas(cad):
    pts = [SL.centro(*_de_id(i)[:2]) for i in cad]
    return sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))


_REV = None


def _iniciar_rev(mapa, textos, pendiente, grafo):
    global _REV, _FINO
    _FINO = SL.Fino(mapa, textos, pendiente)
    _REV = Grafo(grafo)


def _medir(par):
    f, G = _FINO, _REV
    (x1, y1, x2, y2, etiqueta) = par
    ini = dict(cercanos(f, x1, y1, 4))
    fin = dict(cercanos(f, x2, y2, 6))
    if not ini or not fin:
        return etiqueta, "sinDatos", None
    t0 = time.time()
    c0, cad0, v0 = fino_astar(f, ini, fin)
    t1 = time.time()
    c1, cad1, v1 = hpa(f, G, ini, fin)
    t2 = time.time()
    if c0 is None and c1 is None:
        return etiqueta, "sinCamino", None
    if c0 is None or c1 is None:
        return etiqueta, "distinto", (c0, c1)
    return etiqueta, "ok", {"fino": c0, "hpa": c1, "yfino": yardas(cad0), "yhpa": yardas(cad1), "vistos": v0, "vistas": v1,
                            "sfino": t1 - t0, "shpa": t2 - t1, "recto": math.hypot(x2 - x1, y2 - y1)}


def pares_calidad(mapa):
    import json
    ruta = os.path.join(RAIZ, "docs", "notas-1.5.8", "caminos", "calidad.json")
    with open(ruta, encoding="utf-8") as fh:
        d = json.load(fh)
    return [(p["o"][2], p["o"][3], p["d"][2], p["d"][3], p.get("bin", "?")) for p in d if p["c"] == mapa]


def revisar(mapa, textos, pendiente, grafo, pares, procesos=None, avisar=print):
    """Conectividad y calidad del grafo. -> dict con lo medido."""
    procesos = procesos or max(1, min(14, (os.cpu_count() or 4) - 2))
    with mp.Pool(procesos, initializer=_iniciar_rev, initargs=(mapa, textos, pendiente, grafo)) as pool:
        res = pool.map(_medir, pares, chunksize=1)
    por = {}
    malos = []
    for etiqueta, estado, d in res:
        b = por.setdefault(etiqueta, {"n": 0, "ok": 0, "sin": 0, "dist": 0, "r": [], "ry": [], "vistas": [], "vistos": []})
        b["n"] += 1
        if estado == "ok":
            b["ok"] += 1
            r = d["hpa"] / d["fino"] if d["fino"] > 0 else 1.0
            b["r"].append(r)
            b["ry"].append(d["yhpa"] / d["yfino"] if d["yfino"] > 0 else 1.0)
            b["vistas"].append(d["vistas"])
            b["vistos"].append(d["vistos"])
            if r < 1 - 1e-3:
                malos.append(("más barato que el fino", etiqueta, d))
        elif estado == "distinto":
            b["dist"] += 1
            malos.append(("uno sí y otro no", etiqueta, d))
        else:
            b["sin"] += 1

    def pct(l, q):
        if not l:
            return float("nan")
        l = sorted(l)
        return l[min(len(l) - 1, int(q * len(l)))]
    for et in sorted(por):
        b = por[et]
        avisar("   %-10s %3d pares: %3d con camino, %2d sin, %d distintos | costo hpa/fino mediana %.3f p95 %.3f máx %.3f |"
               " yardas p95 %.3f | puertas vistas mediana %d p90 %d (fino: %d)" % (
                   et, b["n"], b["ok"], b["sin"], b["dist"], pct(b["r"], .5), pct(b["r"], .95), max(b["r"] or [float("nan")]),
                   pct(b["ry"], .95), pct(b["vistas"], .5), pct(b["vistas"], .9), pct(b["vistos"], .5)))
    for m in malos[:10]:
        avisar("   OJO: %s %s %s" % m)
    return {"por": por, "malos": malos}


# ---------------------------------------------------------------------------
def textos_puertas(mapa):
    """Los textos del grafo de un mapa desde su paquete de src/ (Puertas<m>.lua) | None."""
    import re
    import senderos as SD
    ruta = os.path.join(RAIZ, "src", SD.PAQUETES[mapa][0] + "_Puertas", "Puertas%d.lua" % mapa)
    if not os.path.exists(ruta):
        return None
    with open(ruta, encoding="utf-8") as fh:
        return {int(m.group(1)): m.group(2) for m in re.finditer(r'\[(\d+)\]="([^"]*)"', fh.read())}


def pendiente_del_indice():
    """AlfaSenderos.PENDIENTE del índice (motor/Alfa/Viaje/SenderosPartes.lua) | todo 1 (antes de la 1.5.8)."""
    import re
    import senderos as SD
    with open(SD.INDICE, encoding="utf-8") as fh:
        m = re.search(r"AlfaSenderos\.PENDIENTE = \{([^}]*)\}", fh.read())
    out = {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0}
    if m:
        for k, v in re.findall(r"\[(\d)\] = ([\d.]+)", m.group(1)):
            out[int(k)] = float(v)
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args or args[0] != "revisar":
        print(__doc__)
        return
    n = next((int(a.split("=", 1)[1]) for a in sys.argv if a.startswith("--pares=")), 0)
    for mapa in [int(a) for a in args[1:]] or [0, 1]:
        f = SL.Fino.de_archivos(mapa)
        pend = pendiente_del_indice()
        grafo = textos_puertas(mapa)
        if grafo is None:
            print("mapa %d: sin paquete de puertas; lo armo en memoria" % mapa)
            grafo, stats, _ = armar(mapa, f.textos, pend)
            print("  ", stats)
        pares = pares_calidad(mapa)
        if n:
            pares = pares[:n]
        print("mapa %d: %d pares" % (mapa, len(pares)), flush=True)
        t0 = time.time()
        revisar(mapa, f.textos, pend, grafo, pares)
        print("   %.0f s" % (time.time() - t0))


if __name__ == "__main__":
    main()
