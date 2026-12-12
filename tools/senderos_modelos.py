"""La forma con la que choca tu personaje: edificios (WMO) y objetos (M2).

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Solo se leen los triángulos de colisión (los que el juego usa para que no
atravieses paredes ni caigas por los pisos), en el espacio del modelo, y se
llevan al mundo con su colocación. Se guardan ya leídos en
fuentes/senderos/modelos/ (fuera de git) para no volver a abrirlos.
"""
import math
import os
import pickle
import struct

from senderos_terreno import trozos, ORIGEN

CACHE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "fuentes", "senderos", "modelos")

# Banderas de los triángulos de un WMO (MOPY).
F_DETALLE, F_COLISION, F_DIBUJO = 0x04, 0x08, 0x20


def _cache(tipo, fid):
    return os.path.join(CACHE, "%s-%d.pkl" % (tipo, fid))


_OTRA_VEZ = set()


def _guardado(tipo, fid, fn):
    ruta = _cache(tipo, fid)
    if os.path.exists(ruta):
        with open(ruta, "rb") as f:
            v = pickle.load(f)
        # 1.7.2: «sin forma» también quedaba guardado cuando el juego aún no había bajado el archivo (lo baja poco a
        # poco): 99 objetos se quedaron fuera de los Senderos. Lo vacío se vuelve a leer una vez por corrida.
        if v is not None or (tipo, fid) in _OTRA_VEZ:
            return v
        _OTRA_VEZ.add((tipo, fid))
        v = fn()
        if v is None:
            return None
    else:
        v = fn()
    os.makedirs(CACHE, exist_ok=True)
    tmp = ruta + ".tmp%d" % os.getpid()
    with open(tmp, "wb") as f:
        pickle.dump(v, f, protocol=pickle.HIGHEST_PROTOCOL)
    try:
        os.replace(tmp, ruta)
    except PermissionError:
        # (otro proceso lo está escribiendo o leyendo en Windows: ya quedó o quedará igual)
        try:
            os.remove(tmp)
        except OSError:
            pass
    return v


# 1.5.8: los grupos de un edificio. Banderas del grupo (MOGP): «interior» (0x2000) y «exterior» (0x8) del motor del juego
# (ningún grupo trae las dos). Ojo: las calles de Ventormenta son grupos «interior» (docs/notas-1.5.8/senderos.md).
G_EXTERIOR, G_INTERIOR = 0x8, 0x2000


def wmo(casc, fid):
    """-> {"tris": [x,y,z, x,y,z, x,y,z, ...] (espacio del modelo),
           "agua": [(xmin, ymin, xmax, ymax, z, tipo)],
           1.5.8: "grupo": [índice de grupo de cada triángulo], "grupos": [(banderas, número del grupo)],
           "wmoid": el número del edificio (MOHD; con el del grupo y el juego de nombres da su área)} | None"""
    def leer():
        try:
            raiz = casc.leer_id(fid)
        except Exception:  # noqa: BLE001 (cifrado o ausente: sin forma)
            return None
        t = {}
        for tag, p, n in trozos(raiz):
            t.setdefault(tag, (p, n))
        if b"MOHD" not in t:
            return None
        p, n = t[b"MOHD"]
        ngrupos = struct.unpack_from("<I", raiz, p + 4)[0]
        wmoid = struct.unpack_from("<I", raiz, p + 32)[0] if n >= 36 else 0
        gfid = []
        if b"GFID" in t:
            p, n = t[b"GFID"]
            gfid = list(struct.unpack_from("<%dI" % (n // 4), raiz, p))[:ngrupos]
        tris = []
        agua = []
        grupo = []
        grupos = []
        for g in gfid:
            if not g:
                continue
            try:
                d = casc.leer_id(g)
            except Exception:  # noqa: BLE001
                continue
            _grupo(d, tris, agua, grupo, grupos)
        return {"tris": tris, "agua": agua, "grupo": grupo, "grupos": grupos, "wmoid": wmoid}
    # (1.5.8: «wmo2»: los de antes no traían los grupos; se vuelven a leer una vez)
    return _guardado("wmo2", fid, leer)


def _grupo(d, tris, agua, grupo=None, grupos=None):
    for tag, p, n in trozos(d):
        if tag != b"MOGP":
            continue
        gi = 0
        if grupos is not None:
            # (cabecera MOGP: banderas en +8, el número del grupo —el de WMOAreaTable— en +56)
            fl_g = struct.unpack_from("<I", d, p + 8)[0]
            num = struct.unpack_from("<I", d, p + 56)[0] if n >= 60 else 0
            gi = len(grupos)
            grupos.append((fl_g, num))
        sub = {}
        for stag, sp, sn in trozos(d, p + 0x44, p + n):
            sub.setdefault(stag, (sp, sn))
        if b"MOVT" not in sub or not (b"MOPY" in sub or b"MPY2" in sub):
            return
        vp, vn = sub[b"MOVT"]
        v = struct.unpack_from("<%df" % (vn // 4), d, vp)
        # MOPY: 2 bytes por triángulo (banderas, material); MPY2 (clientes nuevos): 4 (banderas u16, material u16)
        if b"MOPY" in sub:
            pp, pn = sub[b"MOPY"]
            paso = 2
        else:
            pp, pn = sub[b"MPY2"]
            paso = 4
            pn = pn // 2
        if b"MOVI" in sub:
            ip, inn = sub[b"MOVI"]
            idx = struct.unpack_from("<%dH" % (inn // 2), d, ip)
        elif b"MOVX" in sub:
            ip, inn = sub[b"MOVX"]
            idx = struct.unpack_from("<%dI" % (inn // 4), d, ip)
        else:
            return
        ntri = min(pn // 2, len(idx) // 3)
        for i in range(ntri):
            fl = d[pp + paso * i]
            dibujo = (fl & F_DIBUJO) and not (fl & F_DETALLE)
            if not (fl & F_COLISION or dibujo):
                continue
            a, b, c = idx[3 * i], idx[3 * i + 1], idx[3 * i + 2]
            tris.extend((v[3 * a], v[3 * a + 1], v[3 * a + 2],
                         v[3 * b], v[3 * b + 1], v[3 * b + 2],
                         v[3 * c], v[3 * c + 1], v[3 * c + 2]))
            if grupo is not None:
                grupo.append(gi)
        if b"MLIQ" in sub:
            lp, ln = sub[b"MLIQ"]
            xv, yv, xt, yt = struct.unpack_from("<4I", d, lp)
            bx, by, bz = struct.unpack_from("<3f", d, lp + 16)
            mat = struct.unpack_from("<H", d, lp + 28)[0]
            # alturas: (xv*yv) de 8 bytes (4 datos + altura)
            alts = [struct.unpack_from("<f", d, lp + 30 + k * 8 + 4)[0] for k in range(xv * yv)]
            flags_p = lp + 30 + xv * yv * 8
            CEL = 4.1666667
            for ty in range(yt):
                for tx in range(xt):
                    f = d[flags_p + ty * xt + tx]
                    if f & 0x0F == 0x0F:
                        continue  # sin líquido
                    z = (alts[ty * xv + tx] + alts[ty * xv + tx + 1] +
                         alts[(ty + 1) * xv + tx] + alts[(ty + 1) * xv + tx + 1]) / 4.0
                    agua.append((bx + tx * CEL, by + ty * CEL, bx + (tx + 1) * CEL, by + (ty + 1) * CEL, z, f & 0x0F, mat))
        return


# 1.5.8: el área (subzona) de cada grupo de edificio sale de la tabla WMOAreaTable del juego: (número del edificio,
# juego de nombres, número del grupo) -> AreaTable. Solo números. FileDataID del cliente 1.60.1 (encontrado con
# `casc.py tablas --buscar WMOAreaTable`; tabla_completa lo confirma con su hash y lo busca de nuevo si cambia).
WMOAREA_FID = 1355528
_AREAS = None


def areas_wmo(casc):
    """-> {(wmoid, nameset, grupo): área} (grupo -1: todo el edificio). Se guarda en fuentes/senderos/modelos/."""
    global _AREAS
    if _AREAS is not None:
        return _AREAS

    def leer():
        import casc as K
        K.TABLAS.setdefault("WMOAreaTable", WMOAREA_FID)
        t = K.tabla_completa(casc, "WMOAreaTable")
        out = {}
        for fila in t.values():
            # (campos: 2 edificio, 3 juego de nombres, 4 grupo —con signo, -1 todo—, 13 área)
            wmoid, nset, grupo, area = fila[2], fila[3], fila[4], fila[13]
            if area:
                out[(wmoid, nset, grupo)] = area
        return out
    _AREAS = _guardado("wmoarea", WMOAREA_FID, leer)
    return _AREAS


def atributo_grupo(areas, wmoid, nset, banderas, grupo):
    """El atributo de los pisos de un grupo de edificio: área * 2 + 1 si es «de adentro» (área 0: no se sabe)."""
    area = (areas.get((wmoid, nset, grupo)) or areas.get((wmoid, nset, -1))
            or areas.get((wmoid, 0, grupo)) or areas.get((wmoid, 0, -1)) or 0)
    return area * 2 + (1 if banderas & G_INTERIOR else 0)


def m2(casc, fid):
    """-> {"tris": [...] (espacio del modelo)} | None (sin colisión)"""
    def leer():
        try:
            d = casc.leer_id(fid)
        except Exception:  # noqa: BLE001
            return None
        base = 0
        if d[:4] == b"MD21":
            base = 8
        elif d[:4] != b"MD20":
            return None
        if d[base:base + 4] != b"MD20":
            return None
        ni, oi = struct.unpack_from("<II", d, base + 0xD8)
        nv, ov = struct.unpack_from("<II", d, base + 0xE0)
        if not ni or not nv:
            return None
        idx = struct.unpack_from("<%dH" % ni, d, base + oi)
        v = struct.unpack_from("<%df" % (nv * 3), d, base + ov)
        tris = []
        for i in range(ni // 3):
            a, b, c = idx[3 * i], idx[3 * i + 1], idx[3 * i + 2]
            if max(a, b, c) >= nv:
                continue
            tris.extend((v[3 * a], v[3 * a + 1], v[3 * a + 2],
                         v[3 * b], v[3 * b + 1], v[3 * b + 2],
                         v[3 * c], v[3 * c + 1], v[3 * c + 2]))
        return {"tris": tris}
    return _guardado("m2", fid, leer)


def matriz(rot):
    """La rotación de una colocación (grados del archivo) como matriz 3x3, en el
    espacio de dentro (xi = ORIGEN - x del mundo, yi = ORIGEN - y, z): Rz(ry) Ry(rx) Rx(rz)."""
    a, b, c = (math.radians(rot[1]), math.radians(rot[0]), math.radians(rot[2]))
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    rz = ((ca, -sa, 0), (sa, ca, 0), (0, 0, 1))
    ry = ((cb, 0, sb), (0, 1, 0), (-sb, 0, cb))
    rx = ((1, 0, 0), (0, cc, -sc), (0, sc, cc))

    def mul(m, n):
        return tuple(tuple(sum(m[i][k] * n[k][j] for k in range(3)) for j in range(3)) for i in range(3))
    return mul(mul(rz, ry), rx)


def al_mundo(tris, pos, rot, esc):
    """Los triángulos del modelo al mundo (x norte, y oeste, z arriba)."""
    m = matriz(rot)
    xi0, yi0, z0 = ORIGEN - pos[0], ORIGEN - pos[1], pos[2]
    (a, b, c), (d, e, f), (g, h, i) = m
    out = [0.0] * len(tris)
    for k in range(0, len(tris), 3):
        x, y, z = tris[k] * esc, tris[k + 1] * esc, tris[k + 2] * esc
        xi = a * x + b * y + c * z + xi0
        yi = d * x + e * y + f * z + yi0
        out[k] = ORIGEN - xi
        out[k + 1] = ORIGEN - yi
        out[k + 2] = g * x + h * y + i * z + z0
    return out
