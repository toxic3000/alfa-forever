"""De los pisos finos (1,04 yd) a las celdas del mapa a pie (8,33 yd).

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Cada pedazo (533,33 yd) queda en 64x64 celdas. En una celda puede haber más
de un «nodo»: los pisos que se unen dentro de la celda (el suelo y el puente
de arriba, dos pisos de una torre, arriba y abajo de un risco). Dos nodos de
celdas vecinas se unen si algún piso fino de uno pasa a uno del otro, así que
una puerta angosta o un puente no se pierden aunque la celda sea grande.

Antes se tapan los estorbos chicos (troncos, postes, barriles): tu personaje
los rodea solo y la flecha no tiene por qué esquivarlos uno por uno.
"""
import senderos_suelo as S

N = S.N               # columnas finas por lado (512)
K = N // 64           # columnas finas por celda (8)
M = N // K            # celdas por lado (64)
TAPAR_MAX = 36        # columnas (1 yd²): un estorbo así de chico se tapa
TAPAR_LADO = 6        # columnas: ni más ancho ni más largo que esto (~6 yd)
TAPAR_DZ = 2.5        # yd: el suelo alrededor no varía más que esto


def _uf(n):
    padre = list(range(n))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    def unir(a, b):
        a, b = raiz(a), raiz(b)
        if a != b:
            padre[a] = b
    return raiz, unir


def tapar_estorbos(r, fino_z):
    """Tapa los estorbos chicos a ras del suelo. fino_z[col] = altura del terreno | None."""
    pisos, lados, por_col = r["pisos"], r["lados"], r["por_col"]
    vecinos = {}
    for i, j in lados:
        vecinos.setdefault(i, []).append(j)
        vecinos.setdefault(j, []).append(i)

    def a_ras(col):
        zt = fino_z[col]
        if zt is None:
            return None
        mejor, md = None, 1.6
        for i in por_col[col] or ():
            d = abs(pisos[i][1] - zt)
            if d < md and pisos[i][3] != S.NADO_T:
                mejor, md = i, d
        return mejor

    bloqueada = [False] * (N * N)
    for col in range(N * N):
        if fino_z[col] is not None and a_ras(col) is None:
            bloqueada[col] = True
    visto = [False] * (N * N)
    tapados = 0
    for col0 in range(N * N):
        if not bloqueada[col0] or visto[col0]:
            continue
        mancha, pila = [], [col0]
        visto[col0] = True
        grande = False
        while pila:
            col = pila.pop()
            mancha.append(col)
            if len(mancha) > TAPAR_MAX:
                grande = True
            rr, cc = divmod(col, N)
            for dr, dc in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                r2, c2 = rr + dr, cc + dc
                if 0 <= r2 < N and 0 <= c2 < N:
                    k = r2 * N + c2
                    if bloqueada[k] and not visto[k]:
                        visto[k] = True
                        pila.append(k)
        if grande:
            continue
        rs = [c // N for c in mancha]
        cs = [c % N for c in mancha]
        if max(rs) - min(rs) >= TAPAR_LADO or max(cs) - min(cs) >= TAPAR_LADO:
            continue
        if min(rs) == 0 or min(cs) == 0 or max(rs) == N - 1 or max(cs) == N - 1:
            continue
        dentro = set(mancha)
        anillo = {}
        for col in mancha:
            rr, cc = divmod(col, N)
            for dr in (-1, 0, 1):
                for dc in (-1, 0, 1):
                    k = (rr + dr) * N + (cc + dc)
                    if k in dentro or k in anillo:
                        continue
                    i = a_ras(k)
                    if i is None:
                        anillo = None
                        break
                    anillo[k] = i
                if anillo is None:
                    break
            if anillo is None:
                break
        if not anillo:
            continue
        zs = [pisos[i][1] for i in anillo.values()]
        if max(zs) - min(zs) > TAPAR_DZ:
            continue
        z = sum(zs) / len(zs)
        nuevos = {}
        patr = r.get("atributos")
        at = patr[next(iter(anillo.values()))] if patr else None
        for col in mancha:
            nuevos[col] = len(pisos)
            pisos.append((col, z, 1e9, S.SUELO))
            if patr is not None:
                patr.append(at)
            por_col[col] = (por_col[col] or []) + [nuevos[col]]
        for col, i in nuevos.items():
            rr, cc = divmod(col, N)
            for dr, dc in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                k = (rr + dr) * N + (cc + dc)
                if k in nuevos:
                    if k > col:
                        lados.append((i, nuevos[k]))
                elif k in anillo:
                    lados.append((i, anillo[k]))
        tapados += len(mancha)
    return tapados


def celdas(r):
    """Agrupa los pisos finos por celda. -> dict con nodos, lados y bordes del pedazo."""
    pisos, lados, por_col = r["pisos"], r["lados"], r["por_col"]
    raiz, unir = _uf(len(pisos))
    celda_de = [0] * len(pisos)
    for i, p in enumerate(pisos):
        rr, cc = divmod(p[0], N)
        celda_de[i] = (rr // K) * M + (cc // K)
    diagonales = r.get("diagonales", ())
    for i, j in list(lados) + list(diagonales):
        if celda_de[i] == celda_de[j]:
            unir(i, j)
    nodo_de = [0] * len(pisos)
    nodos = []          # (celda, n_finos, z_media, swim, baja, objeto, columnas, de adentro, {área: finos})
    idx = {}
    patr = r.get("atributos") or ()
    for i, p in enumerate(pisos):
        k = raiz(i)
        n = idx.get(k)
        if n is None:
            n = len(nodos)
            idx[k] = n
            nodos.append([celda_de[i], 0, 0.0, 0, 0, 0, set(), 0, {}])
        nd = nodos[n]
        nd[1] += 1
        nd[2] += p[1]
        if p[3] == S.NADO_T:
            nd[3] += 1
        elif p[3] == S.BAJA:
            nd[4] += 1
        elif p[3] == S.OBJETO:
            nd[5] += 1
        nd[6].add(p[0])
        if i < len(patr):
            # (1.5.8: de adentro y el área de cada piso fino; el nodo, lo que diga la mayoría)
            at = patr[i]
            if at & 1:
                nd[7] += 1
            nd[8][at >> 1] = nd[8].get(at >> 1, 0) + 1
        nodo_de[i] = n
    # lados entre nodos (de celdas vecinas) y lados finos dentro del nodo
    nl = set()
    dentro = [0] * len(nodos)
    for i, j in lados:
        a, b = nodo_de[i], nodo_de[j]
        if a != b:
            nl.add((min(a, b), max(a, b)))
        else:
            dentro[a] += 1
    for i, j in diagonales:  # 1.5.5: el paso por la esquina une nodos (no cuenta para «abierta»)
        a, b = nodo_de[i], nodo_de[j]
        if a != b:
            nl.add((min(a, b), max(a, b)))
    salida = []
    for n, nd in enumerate(nodos):
        celda, nf, zs, sw, bj, ob, cols, adentro, areas = nd
        # abierta: las 16 columnas, un piso cada una, los 24 lados de adentro y nadie más en la celda
        salida.append({"celda": celda, "n": nf, "z": zs / nf, "nado": sw * 2 > nf, "baja": bj * 2 > nf,
                       "objeto": ob * 2 > nf, "llena": nf == K * K and len(cols) == K * K and dentro[n] >= 2 * K * (K - 1),
                       "interior": adentro * 2 > nf,
                       "area": max(areas, key=lambda a: (areas[a], a)) if areas else 0})
    por_celda = {}
    for n, nd in enumerate(salida):
        por_celda.setdefault(nd["celda"], []).append(n)
    for n, nd in enumerate(salida):
        nd["abierta"] = nd["llena"] and len(por_celda[nd["celda"]]) == 1
    # bordes del pedazo (para unir con los vecinos): columna fina -> [(z, techo, tipo, nodo)]
    borde = {"E": {}, "O": {}, "S": {}, "N": {}}
    for i, p in enumerate(pisos):
        rr, cc = divmod(p[0], N)
        for lado, cond, k in (("E", cc == N - 1, rr), ("O", cc == 0, rr), ("S", rr == N - 1, cc), ("N", rr == 0, cc)):
            if cond:
                borde[lado].setdefault(k, []).append((p[1], p[2], p[3], nodo_de[i]))
    r["nodo_de"] = nodo_de  # (1.5.10: senderos_saltos.py)
    return {"nodos": salida, "lados": sorted(nl), "borde": borde}


def pedazo(casc, mapa, A, B, ped, cache_obj=None):
    r = S.pisos_de_pedazo(casc, mapa, A, B, ped, cache_obj)
    fino = r.pop("fino")
    fino_z = [None] * (N * N)
    for rr in range(N):
        for cc in range(N):
            c = fino[rr][cc]
            if c is not None:
                fino_z[rr * N + cc] = c[0]
    tapados = tapar_estorbos(r, fino_z)
    out = celdas(r)
    out.update({"A": A, "B": B, "mapa": mapa, "tapados": tapados, "finos": len(r["pisos"])})
    return out
