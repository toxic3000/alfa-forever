"""El suelo de cada pedazo del mapa (ADT) para el mapa a pie de Alfa.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Lee del juego instalado (tools/casc.py) el terreno de un pedazo de 533,33 yd:
alturas, huecos (cuevas, entradas), agua y lava, y los edificios y objetos que
hay encima (sus colocaciones; la forma la lee tools/senderos_modelos.py). Nada de
esto se empaqueta: tools/senderos.py lo convierte en el mapa a pie de Alfa.

Coordenadas: las del mundo del juego (UnitPosition): x al norte, y al oeste.
Un pedazo (A, B) del continente va de x = (32 - B) * T hacia el sur y de
y = (32 - A) * T hacia el este, con T = 533,333 yd.
"""
import math
import struct

T = 1600.0 / 3.0          # yardas por pedazo
CH = T / 16.0             # yardas por trozo (MCNK)
U = CH / 8.0              # yardas por cuadro del terreno (4,1667)

WDT = {0: 775971, 1: 782779, 2991: 7198644}   # Reinos del Este, Kalimdor, Isla Zephras (1.5.2)
# (Isla Zephras no tiene nombre en la raíz del juego: su WDT sale de Map.db2, campo
# WdtFileDataID; `python -I tools/casc.py mapa 2991` lo vuelve a leer. Otro mapa: wdt().)


def wdt(casc, mapa):
    """El FileDataID del WDT de un mapa (la lista de arriba o, si no está, Map.db2)."""
    return WDT.get(mapa) or casc.wdt_de_mapa(mapa)

# Tipos de líquido (LiquidType): lava y légamo matan; el resto se nada.
MORTAL = {3, 4, 7, 8, 19, 20, 21}
OCEANO = {2, 6, 10, 14}


def trozos(b, p=0, fin=None):
    fin = len(b) if fin is None else fin
    while p + 8 <= fin:
        tag = b[p:p + 4][::-1]
        n = struct.unpack_from("<I", b, p + 4)[0]
        yield tag, p + 8, n
        p += 8 + n


def pedazos(casc, mapa):
    """-> { (A, B): (raiz, obj0, obj1, tex0, ...) } de los pedazos que existen."""
    b = casc.leer_id(wdt(casc, mapa))
    t = {tag: (p, n) for tag, p, n in trozos(b)}
    p, n = t[b"MAIN"]
    flags = struct.unpack_from("<%dI" % 8192, b, p)
    p2, n2 = t[b"MAID"]
    maid = struct.unpack_from("<%dI" % (n2 // 4), b, p2)
    por = n2 // 4 // 4096
    out = {}
    for B in range(64):
        for A in range(64):
            i = B * 64 + A
            if flags[i * 2] & 1:
                out[(A, B)] = maid[i * por:(i + 1) * por]
    return out


def esquina(A, B):
    """El punto norte-oeste del pedazo: (x, y) del mundo."""
    return (32 - B) * T, (32 - A) * T


def _pendiente(p1, p2, p3):
    """El ángulo (grados) de un triángulo con la horizontal."""
    ux, uy, uz = p2[0] - p1[0], p2[1] - p1[1], p2[2] - p1[2]
    vx, vy, vz = p3[0] - p1[0], p3[1] - p1[1], p3[2] - p1[2]
    nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    l = math.sqrt(nx * nx + ny * ny + nz * nz)
    if l == 0:
        return 90.0
    return math.degrees(math.acos(min(1.0, abs(nz) / l)))


def leer_raiz(datos):
    """El terreno de un pedazo.

    -> dict con:
      alto[r][c]   altura de los 129x129 vértices de afuera (r al sur, c al este)
      centro[r][c] altura de los 128x128 centros de cuadro
      hueco[r][c]  True donde el cuadro es un hueco (sin suelo)
      agua[r][c]   None | (altura, tipo, profundo)   por cuadro
      area[r][c]   el área del juego de cada trozo (16x16)
    """
    alto = [[None] * 129 for _ in range(129)]
    centro = [[0.0] * 128 for _ in range(128)]
    hueco = [[False] * 128 for _ in range(128)]
    agua = [[None] * 128 for _ in range(128)]
    area = [[0] * 16 for _ in range(16)]
    mh2o = None
    for tag, p, n in trozos(datos):
        if tag == b"MH2O":
            mh2o = (p, n)
        elif tag == b"MCNK":
            h = datos[p:p + 128]
            flags = struct.unpack_from("<I", h, 0)[0]
            ix, iy = struct.unpack_from("<II", h, 4)
            area[iy][ix] = struct.unpack_from("<I", h, 0x34)[0]
            z0 = struct.unpack_from("<f", h, 0x70)[0]
            if flags & 0x10000:
                hh = struct.unpack_from("<Q", h, 0x14)[0]
                for qr in range(8):
                    for qc in range(8):
                        if (hh >> (qr * 8 + qc)) & 1:
                            hueco[iy * 8 + qr][ix * 8 + qc] = True
            else:
                hl = struct.unpack_from("<H", h, 0x3C)[0]
                if hl:
                    for qr in range(8):
                        for qc in range(8):
                            if (hl >> ((qr // 2) * 4 + qc // 2)) & 1:
                                hueco[iy * 8 + qr][ix * 8 + qc] = True
            for stag, sp, sn in trozos(datos, p + 128, p + n):
                if stag == b"MCVT":
                    v = struct.unpack_from("<145f", datos, sp)
                    k = 0
                    for r in range(17):
                        if r % 2 == 0:
                            for c in range(9):
                                alto[iy * 8 + r // 2][ix * 8 + c] = z0 + v[k]
                                k += 1
                        else:
                            for c in range(8):
                                centro[iy * 8 + r // 2][ix * 8 + c] = z0 + v[k]
                                k += 1
    for r in range(129):
        for c in range(129):
            if alto[r][c] is None:
                alto[r][c] = 0.0
    if mh2o:
        _leer_agua(datos, mh2o[0], agua)
    return {"alto": alto, "centro": centro, "hueco": hueco, "agua": agua, "area": area}


def _leer_agua(d, base, agua):
    for k in range(256):
        oi, capas, oa = struct.unpack_from("<III", d, base + k * 12)
        if not capas or not oi:
            continue
        iy, ix = k // 16, k % 16
        profundo = 0
        if oa:
            profundo = struct.unpack_from("<Q", d, base + oa + 8)[0]
        for capa in range(capas):
            q = base + oi + capa * 24
            tipo, lvf = struct.unpack_from("<HH", d, q)
            hmin, hmax = struct.unpack_from("<ff", d, q + 4)
            xo, yo, w, hh = struct.unpack_from("<BBBB", d, q + 12)
            oe, ov = struct.unpack_from("<II", d, q + 16)
            mapa = None
            if oe:
                nb = (w * hh + 7) // 8
                mapa = int.from_bytes(d[base + oe:base + oe + nb], "little")
            alturas = None
            if ov and lvf in (0, 1, 3) and hmax - hmin > 0.001:
                nv = (w + 1) * (hh + 1)
                alturas = struct.unpack_from("<%df" % nv, d, base + ov)
            for yy in range(hh):
                for xx in range(w):
                    i = yy * w + xx
                    if mapa is not None and not (mapa >> i) & 1:
                        continue
                    if alturas:
                        a = alturas[yy * (w + 1) + xx]
                        b = alturas[yy * (w + 1) + xx + 1]
                        c = alturas[(yy + 1) * (w + 1) + xx]
                        e = alturas[(yy + 1) * (w + 1) + xx + 1]
                        z = (a + b + c + e) / 4.0
                    else:
                        z = hmax
                    qr, qc = yo + yy, xo + xx
                    if qr > 7 or qc > 7:
                        continue
                    hondo = bool((profundo >> (qr * 8 + qc)) & 1)
                    viejo = agua[iy * 8 + qr][ix * 8 + qc]
                    if viejo is None or z > viejo[0]:
                        agua[iy * 8 + qr][ix * 8 + qc] = (z, tipo, hondo)


def suelo_fino(t, F=2):
    """El suelo del terreno en celdas finas (F por cuadro: 256x256 con F=2).

    -> lista de filas; cada celda: (altura, pendiente_max) | None (hueco)
    La celda fina toma la altura en su centro (sobre los triángulos del cuadro:
    cuatro, del centro a cada lado) y la pendiente del triángulo donde cae ese
    centro (_pend_celda).
    """
    alto, centro, hueco = t["alto"], t["centro"], t["hueco"]
    n = 128 * F
    out = [[None] * n for _ in range(n)]
    for qr in range(128):
        for qc in range(128):
            if hueco[qr][qc]:
                continue
            a = (0.0, 0.0, alto[qr][qc])
            b = (0.0, U, alto[qr][qc + 1])
            c = (U, 0.0, alto[qr + 1][qc])
            d = (U, U, alto[qr + 1][qc + 1])
            m = (U / 2, U / 2, centro[qr][qc])
            # triángulos: norte (a,b,m), este (b,d,m), sur (d,c,m), oeste (c,a,m)
            pn = _pendiente(a, b, m)
            pe = _pendiente(b, d, m)
            ps = _pendiente(d, c, m)
            po = _pendiente(c, a, m)
            for fr in range(F):
                for fc in range(F):
                    u = (fr + 0.5) / F   # hacia el sur, 0..1
                    v = (fc + 0.5) / F   # hacia el este, 0..1
                    z = _altura_cuadro(a[2], b[2], c[2], d[2], m[2], u, v)
                    pend = _pend_celda(pn, pe, ps, po, u, v)
                    out[qr * F + fr][qc * F + fc] = (z, pend)
    return out


def _pend_celda(pn, pe, ps, po, u, v):
    """La pendiente de la celda fina: la del triángulo donde cae su centro.

    1.5.5: antes era la más fuerte de los dos triángulos más cerca, y un sendero
    angosto tallado en un risco (un triángulo suave junto a dos empinados) salía
    sin piso. Si el centro cae justo en la diagonal entre dos triángulos (la
    mitad de la celda en cada uno), cuenta el promedio de los dos.
    """
    e = 1e-9
    if abs(u - v) < e:             # diagonal de a(0,0) a d(1,1)
        return (pn + po) / 2 if u < 0.5 else (ps + pe) / 2
    if abs(u - (1 - v)) < e:       # diagonal de b(0,1) a c(1,0)
        return (pn + pe) / 2 if u < 0.5 else (ps + po) / 2
    if u <= v and u <= 1 - v:
        return pn
    if u >= v and u >= 1 - v:
        return ps
    return po if v < u else pe


def _altura_cuadro(za, zb, zc, zd, zm, u, v):
    """La altura en (u al sur, v al este) de un cuadro de cuatro triángulos."""
    # ¿En qué triángulo cae? Por las diagonales del cuadro.
    if u <= v and u <= 1 - v:      # norte: a(0,0) b(0,1) m(.5,.5)
        p1, p2 = (0.0, 0.0, za), (0.0, 1.0, zb)
    elif u >= v and u >= 1 - v:    # sur: c(1,0) d(1,1)
        p1, p2 = (1.0, 0.0, zc), (1.0, 1.0, zd)
    elif v < u:                    # oeste: a c
        p1, p2 = (0.0, 0.0, za), (1.0, 0.0, zc)
    else:                          # este: b d
        p1, p2 = (0.0, 1.0, zb), (1.0, 1.0, zd)
    p3 = (0.5, 0.5, zm)
    # baricéntricas
    x1, y1, z1 = p1
    x2, y2, z2 = p2
    x3, y3, z3 = p3
    det = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3)
    if det == 0:
        return zm
    l1 = ((y2 - y3) * (u - x3) + (x3 - x2) * (v - y3)) / det
    l2 = ((y3 - y1) * (u - x3) + (x1 - x3) * (v - y3)) / det
    l3 = 1 - l1 - l2
    return l1 * z1 + l2 * z2 + l3 * z3


def leer_obj(datos):
    """Lo que hay encima del terreno: -> (wmos, m2s)

    wmos: [(fid, uid, pos(x,y,z del mundo), rot(grados), escala, flags, doodadset, nameset)]
    m2s:  [(fid, uid, pos, rot, escala, flags)]
    Las colocaciones vienen en el sistema del archivo; aquí ya van al del mundo.
    """
    wmos, m2s = [], []
    nombres_m2 = None
    for tag, p, n in trozos(datos):
        if tag == b"MDDF":
            for k in range(n // 36):
                q = p + k * 36
                nid, uid = struct.unpack_from("<II", datos, q)
                px, py, pz = struct.unpack_from("<3f", datos, q + 8)
                rx, ry, rz = struct.unpack_from("<3f", datos, q + 20)
                esc, fl = struct.unpack_from("<HH", datos, q + 32)
                if not fl & 0x40:
                    continue  # por nombre (MMDX): no pasa en clientes de ahora
                m2s.append((nid, uid, _mundo(px, py, pz), (rx, ry, rz), esc / 1024.0, fl))
        elif tag == b"MODF":
            for k in range(n // 64):
                q = p + k * 64
                nid, uid = struct.unpack_from("<II", datos, q)
                px, py, pz = struct.unpack_from("<3f", datos, q + 8)
                rx, ry, rz = struct.unpack_from("<3f", datos, q + 20)
                fl, dset, nset, esc = struct.unpack_from("<HHHH", datos, q + 56)
                if not fl & 0x8:
                    continue
                # (1.5.8: + el juego de nombres, nset: con el número del edificio y el del grupo da el área)
                wmos.append((nid, uid, _mundo(px, py, pz), (rx, ry, rz),
                             (esc / 1024.0) if fl & 0x4 else 1.0, fl, dset, nset))
    return wmos, m2s


ORIGEN = 32 * T


def _mundo(px, py, pz):
    """Del sistema de colocación (ADT) al del mundo: x norte, y oeste, z arriba."""
    return ORIGEN - pz, ORIGEN - px, py
