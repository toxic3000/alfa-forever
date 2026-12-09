"""Dónde se puede pisar en un pedazo del mapa: los «pisos» de cada columna.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

El pedazo (533,33 yd) se parte en 512x512 columnas de 1,04 yd (una escalera
sube de un paso por columna y una puerta de 2 yd queda abierta). En cada columna
se juntan los sólidos (el terreno como una capa delgada y los triángulos de
colisión de edificios y objetos, recortados a la columna) y se buscan sus
tapas: una tapa es un piso si se puede pisar (no muy empinada), cabe tu
personaje encima (ALTO) y no está bajo lava. El agua honda deja un piso «a
nado» en su superficie. Al final cada piso sabe con cuáles de las cuatro
columnas vecinas se une (escalón o pendiente que se puede subir).

Resultado de pisos_de_pedazo():
  {"pisos": [(columna, z, techo, tipo)], "lados": [(i, j)], "borde": {...}}
  tipo: 0 suelo, 1 agua baja (se camina), 2 a nado, 3 objeto/edificio
"""
import math

import senderos_terreno as AT
import senderos_modelos as AM

N = 512                       # columnas por lado
F = N // 128                  # columnas por cuadro del terreno
CS = AT.T / N                 # 1,0417 yd
ALTO = 2.0                    # yd: lo que necesita tu personaje encima
ESCALON = 1.5                 # yd: lo que se sube de un paso (edificios, objetos)
PEND_MAX = 50.0               # grados: más empinado no se camina
PEND_TERRENO = CS * math.tan(math.radians(PEND_MAX)) + 0.35  # yd entre columnas de terreno
NADO = 1.6                    # yd de agua sobre el suelo: ya se nada
SALIR_AGUA = 1.6              # yd: lo que se sube para salir del agua
DELGADO = 0.5                 # yd: grosor del terreno (es una cáscara, no un bloque)
UNIR = 0.6                    # yd: sólidos más juntos que esto son uno
BAJO = 0.9                    # yd: un estorbo así de bajo sobre el suelo se pisa (raíces, banquetas)

SUELO, BAJA, NADO_T, OBJETO = 0, 1, 2, 3


def _normal_z(t, k):
    ax, ay, az = t[k], t[k + 1], t[k + 2]
    ux, uy, uz = t[k + 3] - ax, t[k + 4] - ay, t[k + 5] - az
    vx, vy, vz = t[k + 6] - ax, t[k + 7] - ay, t[k + 8] - az
    nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    l = math.sqrt(nx * nx + ny * ny + nz * nz)
    return abs(nz) / l if l else 0.0


COS_MAX = math.cos(math.radians(PEND_MAX))


def _recortar(poli, eje, valor, menor):
    """Sutherland-Hodgman contra un plano x|y = valor (se queda el lado menor/mayor)."""
    out = []
    n = len(poli)
    if n == 0:
        return out
    for i in range(n):
        p, q = poli[i], poli[(i + 1) % n]
        dp, dq = p[eje] - valor, q[eje] - valor
        if menor:
            dp, dq = -dp, -dq
        ip, iq = dp >= 0, dq >= 0
        if ip:
            out.append(p)
        if ip != iq:
            s = dp / (dp - dq)
            out.append((p[0] + (q[0] - p[0]) * s, p[1] + (q[1] - p[1]) * s, p[2] + (q[2] - p[2]) * s))
    return out


def _rasterizar(tris, X0, Y0, solidos, attrs=None):
    """Los triángulos (mundo) a sólidos por columna: solidos[col] += [(zmin, zmax, pisable, atributo)].
    attrs (1.5.8): el atributo de cada triángulo (área * 2 + de adentro; -1: el del terreno de abajo).

    Columna (r, c): r al sur desde X0, c al este desde Y0. En coordenadas de
    columna u = (X0 - x) / CS, v = (Y0 - y) / CS.
    """
    for k in range(0, len(tris), 9):
        u = ((X0 - tris[k]) / CS, (Y0 - tris[k + 1]) / CS, tris[k + 2])
        v = ((X0 - tris[k + 3]) / CS, (Y0 - tris[k + 4]) / CS, tris[k + 5])
        w = ((X0 - tris[k + 6]) / CS, (Y0 - tris[k + 7]) / CS, tris[k + 8])
        r0 = int(math.floor(min(u[0], v[0], w[0])))
        r1 = int(math.floor(max(u[0], v[0], w[0])))
        c0 = int(math.floor(min(u[1], v[1], w[1])))
        c1 = int(math.floor(max(u[1], v[1], w[1])))
        if r1 < 0 or c1 < 0 or r0 >= N or c0 >= N:
            continue
        pisable = _normal_z(tris, k) >= COS_MAX
        at = attrs[k // 9] if attrs is not None else -1
        tri = [u, v, w]
        for r in range(max(0, r0), min(N - 1, r1) + 1):
            fila = _recortar(_recortar(tri, 0, r, False), 0, r + 1, True)
            if not fila:
                continue
            for c in range(max(0, c0), min(N - 1, c1) + 1):
                p = _recortar(_recortar(fila, 1, c, False), 1, c + 1, True)
                if not p:
                    continue
                zs = [q[2] for q in p]
                col = r * N + c
                lst = solidos.get(col)
                if lst is None:
                    lst = []
                    solidos[col] = lst
                lst.append((min(zs), max(zs), pisable, at))


def _tapas(lista):
    """Junta los sólidos de una columna -> [(zmin, zmax, pisable, atributo)] de abajo arriba.
    (1.5.8: el atributo de la tapa es el del sólido que da su altura de arriba)"""
    lista.sort(key=lambda t: (t[0], t[1], t[2]))
    out = []
    for a, b, p, at in lista:
        if out and a <= out[-1][1] + UNIR:
            pa, pb, pp, pat = out[-1]
            if b > pb + ESCALON / 2:
                # un estorbo bajo sobre suelo pisable (raíces, banquetas) se sube de un paso
                out[-1] = (pa, b, p or (pp and b - pb <= BAJO), at)
            elif b > pb:
                out[-1] = (pa, b, p or pp, at)
            else:
                out[-1] = (pa, pb, pp or (p and pb - b <= ESCALON / 2), pat)
        else:
            out.append((a, b, p, at))
    return out


def modelos_del_pedazo(casc, ped, A, B, cache_obj=None):
    """Los triángulos de colisión (mundo) de lo que toca este pedazo.

    Un edificio grande aparece en cada pedazo que toca (mismo uid): se usa una
    vez. Se miran los 3x3 pedazos alrededor (un objeto puede asomarse).
    -> (tris, agua_de_edificios, atributos) — atributos (1.5.8): uno por triángulo, área * 2 + 1 si el grupo del
    edificio es «interior» para el motor del juego (MOGP 0x2000), -1 en los objetos (se toma el del terreno de abajo)
    """
    vistos = set()
    tris = []
    agua = []
    attrs = []
    areas = AM.areas_wmo(casc)
    X0, Y0 = AT.esquina(A, B)
    margen = 4.0
    xmin, xmax = X0 - AT.T - margen, X0 + margen
    ymin, ymax = Y0 - AT.T - margen, Y0 + margen
    for dB in (-1, 0, 1):
        for dA in (-1, 0, 1):
            f = ped.get((A + dA, B + dB))
            if not f or not f[1]:
                continue
            clave = (A + dA, B + dB)
            obj = cache_obj.get(clave) if cache_obj is not None else None
            if obj is None:
                try:
                    obj = AT.leer_obj(casc.leer_id(f[1]))
                except Exception:  # noqa: BLE001
                    obj = ([], [])
                if cache_obj is not None:
                    cache_obj[clave] = obj
            wmos, m2s = obj
            for (fid, uid, pos, rot, esc, fl, ds, *resto) in wmos:
                if ("w", uid) in vistos:
                    continue
                vistos.add(("w", uid))
                w = AM.wmo(casc, fid)
                if not w:
                    continue
                t = AM.al_mundo(w["tris"], pos, rot, esc)
                nset = resto[0] if resto else 0
                por_grupo = [AM.atributo_grupo(areas, w.get("wmoid", 0), nset, fl_g, num) for fl_g, num in w.get("grupos", ())]
                ga = w.get("grupo")
                _dentro(t, xmin, xmax, ymin, ymax, tris, attrs,
                        (lambda k, ga=ga, pg=por_grupo: pg[ga[k]] if ga and k < len(ga) and ga[k] < len(pg) else -1))
                for (ax, ay, bx, by, z, f_, mat) in w["agua"]:
                    agua.append((AM.al_mundo([ax, ay, z, bx, by, z], pos, rot, esc), f_, mat))
            for (fid, uid, pos, rot, esc, fl) in m2s:
                if ("m", uid) in vistos:
                    continue
                vistos.add(("m", uid))
                if not (xmin - 60 <= pos[0] <= xmax + 60 and ymin - 60 <= pos[1] <= ymax + 60):
                    continue
                m = AM.m2(casc, fid)
                if not m:
                    continue
                t = AM.al_mundo(m["tris"], pos, rot, esc)
                _dentro(t, xmin, xmax, ymin, ymax, tris, attrs, None)
    return tris, agua, attrs


def _dentro(t, xmin, xmax, ymin, ymax, out, attrs=None, attr_de=None):
    for k in range(0, len(t), 9):
        xs = (t[k], t[k + 3], t[k + 6])
        ys = (t[k + 1], t[k + 4], t[k + 7])
        if max(xs) < xmin or min(xs) > xmax or max(ys) < ymin or min(ys) > ymax:
            continue
        out.extend(t[k:k + 9])
        if attrs is not None:
            attrs.append(attr_de(k // 9) if attr_de else -1)


def pisos_de_pedazo(casc, mapa, A, B, ped, cache_obj=None):
    X0, Y0 = AT.esquina(A, B)
    t = AT.leer_raiz(casc.leer_id(ped[(A, B)][0]))
    fino = AT.suelo_fino(t, F)
    tris, agua_wmo, attrs = modelos_del_pedazo(casc, ped, A, B, cache_obj)
    solidos = {}
    _rasterizar(tris, X0, Y0, solidos, attrs)
    area_ter = t["area"]  # (1.5.8: el área del juego de cada trozo de 33 yd: la de los pisos del terreno)
    # El agua de cada columna: la del terreno (por cuadro) y la de los edificios.
    agua = {}
    for qr in range(128):
        for qc in range(128):
            w = t["agua"][qr][qc]
            if w:
                for a in range(F):
                    for b in range(F):
                        agua[(qr * F + a) * N + qc * F + b] = w
    for (pts, f_, mat) in agua_wmo:
        xa, ya, z, xb, yb, _ = pts
        r0, r1 = sorted(((X0 - xa) / CS, (X0 - xb) / CS))
        c0, c1 = sorted(((Y0 - ya) / CS, (Y0 - yb) / CS))
        for r in range(max(0, int(r0)), min(N - 1, int(r1)) + 1):
            for c in range(max(0, int(c0)), min(N - 1, int(c1)) + 1):
                col = r * N + c
                viejo = agua.get(col)
                if viejo is None or z > viejo[0]:
                    mortal = mat in (3, 4) or f_ in (2, 3)  # (aprox.: magma y légamo de edificios)
                    agua[col] = (z, 3 if mortal else 1, False)
    pisos = []
    patr = []   # 1.5.8: el atributo de cada piso (área * 2 + de adentro), junto a `pisos`
    por_col = [None] * (N * N)
    tapas_col = [None] * (N * N)  # 1.5.10: los sólidos de cada columna (por dónde se puede caer: senderos_saltos.py)
    for r in range(N):
        for c in range(N):
            col = r * N + c
            lst = list(solidos.get(col, ()))
            ter = fino[r][c]
            at_ter = (area_ter[r * 16 // N][c * 16 // N] or 0) * 2
            if ter is not None:
                z, pend = ter
                lst.append((z - DELGADO, z, pend <= PEND_MAX, at_ter))
                ter_z = z
            else:
                ter_z = None
            if not lst:
                continue
            tapas = _tapas(lst)
            tapas_col[col] = tapas
            w = agua.get(col)
            mios = []
            for i, (a, b, pis, at) in enumerate(tapas):
                if at is None or at < 0 or (at >> 1) == 0:
                    # (objetos, o un grupo sin área propia: el área del terreno de ahí; de adentro si el grupo lo es)
                    at = at_ter | (at & 1 if at is not None and at > 0 else 0)
                techo = tapas[i + 1][0] if i + 1 < len(tapas) else 1e9
                if techo - b < ALTO:
                    continue
                es_ter = ter_z is not None and abs(b - ter_z) < 0.01
                tipo = SUELO if es_ter else OBJETO
                if w is not None and w[0] > b - 0.1 and (i + 1 >= len(tapas) or w[0] < tapas[i + 1][0]):
                    wz, wt, hondo = w
                    if wt in AT.MORTAL:
                        continue
                    if wz - b > NADO:
                        if hondo:
                            continue
                        if techo - wz < 0.5:
                            continue
                        mios.append((col, wz, techo, NADO_T, at))
                        continue
                    tipo = BAJA
                if not pis:
                    continue
                mios.append((col, b, techo, tipo, at))
            if mios:
                por_col[col] = list(range(len(pisos), len(pisos) + len(mios)))
                pisos.extend(m[:4] for m in mios)
                patr.extend(m[4] for m in mios)
    lados = []
    for r in range(N):
        for c in range(N):
            aqui = por_col[r * N + c]
            if not aqui:
                continue
            for dr, dc in ((0, 1), (1, 0)):
                rr, cc = r + dr, c + dc
                if rr >= N or cc >= N:
                    continue
                alla = por_col[rr * N + cc]
                if not alla:
                    continue
                for i in aqui:
                    for j in alla:
                        if unidos(pisos[i], pisos[j]):
                            lados.append((i, j))
    diagonales = _diagonales(pisos, por_col)
    return {"pisos": pisos, "lados": lados, "diagonales": diagonales, "por_col": por_col, "A": A, "B": B, "fino": fino,
            "atributos": patr, "tapas": tapas_col, "agua": agua}


def _diagonales(pisos, por_col):
    """Pasos en diagonal entre columnas que solo se tocan por la esquina (1.5.5).

    Una pared de verdad, aunque vaya en diagonal, tapa columnas que se tocan por el
    lado (cada columna que toca un triángulo queda ocupada), así que por la esquina
    no se cuela. Lo que sí pasa por la esquina es el hueco entre dos estorbos que
    solo se tocan en un punto (la puerta de Forjaz: una columna y una estatua):
    en el juego se camina entre ellos. Solo cuenta si ninguna de las dos columnas
    de en medio deja pasar ya por el lado (así no cambia nada donde no hacía falta).
    """
    out = []
    for r in range(N - 1):
        for c in range(N):
            aqui = por_col[r * N + c]
            if not aqui:
                continue
            for dc in (1, -1):
                cc = c + dc
                if cc < 0 or cc >= N:
                    continue
                alla = por_col[(r + 1) * N + cc]
                if not alla:
                    continue
                for i in aqui:
                    for j in alla:
                        if unidos(pisos[i], pisos[j]) and _esquina_libre(pisos, por_col, i, j, r, c, cc):
                            out.append((i, j))
    return out


def _esquina_libre(pisos, por_col, i, j, r, c, cc):
    """¿Hace falta el paso en diagonal? No, si por una de las dos columnas de en medio ya se pasa."""
    for col in ((r + 1) * N + c, r * N + cc):
        for k in por_col[col] or ():
            if unidos(pisos[i], pisos[k]) and unidos(pisos[k], pisos[j]):
                return False
    return True


def unidos(p, q):
    """¿Se pasa de un piso al de la columna vecina?"""
    _, z1, t1, k1 = p
    _, z2, t2, k2 = q
    if min(t1, t2) - max(z1, z2) < ALTO:
        return False
    dz = abs(z1 - z2)
    if k1 == NADO_T or k2 == NADO_T:
        if k1 == k2:
            return dz <= 1.0
        return dz <= SALIR_AGUA
    if k1 != OBJETO and k2 != OBJETO:
        return dz <= PEND_TERRENO
    return dz <= ESCALON
