"""Los caminos del juego (tierra, piedra, empedrado) para que la flecha los prefiera.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Sin nombres de archivos: cada textura del suelo (ADT tex0: MDID, y por trozo sus
capas MCLY y su mezcla MCAL) se reconoce como «camino» por su forma en todo el
continente. Un camino pinta manchas largas y angostas (más de ~80 yd de punta a
punta y menos de ~10 de ancho); el pasto, la tierra de fondo o la nieve pintan
manchas anchas, y los detalles (charcos, flores), manchas cortas. Una textura es
camino si al menos la mitad de lo que pinta está en manchas así.

    python -I tools/senderos_caminos.py [0|1]            -> fuentes/senderos/<mapa>/caminos.pkl
    python -I tools/senderos_caminos.py ver MAPA A0 A1 B0 B1 png   (para revisar a ojo)
"""
import os
import pickle
import struct
import sys
from collections import defaultdict

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
RAIZ = os.path.dirname(AQUI)

import senderos_terreno as AT  # noqa: E402

TX = 256           # texeles por lado de pedazo que se usan (de 1024; 2,08 yd cada uno)
R_BANDA = 8        # texeles (~17 yd): media ventana para ver si un punto está en una banda
ALARGADA = 3.0     # la banda: su eje largo al menos así de largo que el corto (varianzas)
LLENA_MAX = 0.6    # y no llena más de esto de la ventana (una mancha ancha no es banda)
SCORE_MIN = 0.30   # una textura «de camino»: al menos esta parte de sus puntos está en banda
MUESTRAS_MIN = 250  # y bastantes muestras en el continente (no un detalle)
CAMINO_CELDA = 0.4  # una celda es camino si al menos esta parte de su suelo lo es
TRAMO_MIN = 14     # celdas (~115 yd) de punta a punta: un tramo de camino más corto no cuenta


def _alfa(datos, p, comprimido, grande, n_cal):
    """Un mapa de mezcla de 64x64 -> lista de 4096 valores 0-255."""
    if comprimido:
        out = []
        while len(out) < 4096:
            b = datos[p]
            p += 1
            cuenta = b & 0x7F
            if b & 0x80:
                out.extend([datos[p]] * cuenta)
                p += 1
            else:
                out.extend(datos[p:p + cuenta])
                p += cuenta
        return out[:4096]
    if grande:
        return list(datos[p:p + 4096])
    out = []
    for b in datos[p:p + 2048]:
        out.append((b & 0x0F) * 17)
        out.append((b >> 4) * 17)
    return out


def dominante(casc, fids, grande):
    """La textura que más pinta en cada texel de un pedazo -> (lista TX*TX de índices, MDID)."""
    try:
        d = casc.leer_id(fids[3])
    except Exception:  # noqa: BLE001
        return None, []
    mdid = []
    trozos_ = []
    for tag, p, n in AT.trozos(d):
        if tag == b"MDID":
            mdid = list(struct.unpack_from("<%dI" % (n // 4), d, p))
        elif tag == b"MCNK":
            trozos_.append((p, n))
    if not trozos_:
        return None, mdid
    paso = 64 * 16 // TX          # texeles finos por texel usado (4)
    por = 64 // paso              # texeles usados por trozo (16)
    out = [0] * (TX * TX)
    for k, (p, n) in enumerate(trozos_):
        iy, ix = divmod(k, 16)
        capas, cal = [], None
        for stag, sp, sn in AT.trozos(d, p, p + n):
            if stag == b"MCLY":
                for q in range(sn // 16):
                    tid, fl, off, _ = struct.unpack_from("<IIIi", d, sp + q * 16)
                    capas.append((tid, fl, off))
            elif stag == b"MCAL":
                cal = (sp, sn)
        if not capas:
            continue
        alfas = [None]
        for tid, fl, off in capas[1:]:
            if cal and fl & 0x100:
                alfas.append(_alfa(d, cal[0] + off, fl & 0x200, grande, cal[1]))
            else:
                alfas.append(None)
        for ty in range(por):
            for tx in range(por):
                i = (ty * paso) * 64 + tx * paso
                pesos = [255.0]
                for a in alfas[1:]:
                    v = a[i] if a else 0
                    f = v / 255.0
                    pesos = [w * (1 - f) for w in pesos]
                    pesos.append(255.0 * f)
                mejor = max(range(len(pesos)), key=lambda j: pesos[j])
                tid = capas[mejor][0]
                out[(iy * por + ty) * TX + ix * por + tx] = tid
    return out, mdid


def en_banda(dom, r, c, n=TX, R=R_BANDA):
    """¿El texel (r, c) está en una banda de su textura? (forma de camino en una ventana de
    (2R+1)² texeles: los de su textura se alinean en un eje y no llenan la ventana)."""
    v = dom[r * n + c]
    sx = sy = sxx = syy = sxy = 0
    m = 0
    for a in range(max(-R, -r), min(R, n - 1 - r) + 1):
        base = (r + a) * n + c
        for b in range(max(-R, -c), min(R, n - 1 - c) + 1):
            if dom[base + b] == v:
                m += 1
                sx += a
                sy += b
                sxx += a * a
                syy += b * b
                sxy += a * b
    if m < 3 or m > LLENA_MAX * (2 * R + 1) ** 2:
        return False
    mx, my = sx / m, sy / m
    cxx, cyy, cxy = sxx / m - mx * mx, syy / m - my * my, sxy / m - mx * my
    t = cxx + cyy
    d = ((cxx - cyy) ** 2 / 4 + cxy * cxy) ** 0.5
    return (t / 2 + d) >= ALARGADA * max(t / 2 - d, 0.25)


def grande_de(casc, mapa):
    b = casc.leer_id(AT.wdt(casc, mapa))
    for tag, p, n in AT.trozos(b):
        if tag == b"MPHD":
            return bool(struct.unpack_from("<I", b, p)[0] & 0x4)
    return False


_C = _PED = _GRANDE = None


def _iniciar(mapa):
    global _C, _PED, _GRANDE
    from casc import Casc
    _C = Casc()
    _PED = AT.pedazos(_C, mapa)
    _GRANDE = grande_de(_C, mapa)


def _uno(AB):
    """Pasada 1: por textura (FileDataID), cuántas muestras y cuántas en banda."""
    dom, mdid = dominante(_C, _PED[AB], _GRANDE)
    if dom is None:
        return AB, {}
    out = {}
    for r in range(0, TX, 4):
        for c in range(0, TX, 4):
            t = dom[r * TX + c]
            fid = mdid[t] if t < len(mdid) else -1
            tot, lin = out.get(fid, (0, 0))
            out[fid] = (tot + 1, lin + (1 if en_banda(dom, r, c) else 0))
    return AB, out


def _celdas(args):
    """Pasada 2: qué parte de cada celda (8,33 yd) es camino -> 4096 bytes (0-255)."""
    AB, caminos = args
    dom, mdid = dominante(_C, _PED[AB], _GRANDE)
    if dom is None:
        return AB, None
    K = TX // 64
    marca = bytearray(TX * TX)
    for r in range(0, TX, 2):
        for c in range(0, TX, 2):
            t = dom[r * TX + c]
            if t < len(mdid) and mdid[t] in caminos and en_banda(dom, r, c):
                for a in range(2):
                    for b in range(2):
                        if r + a < TX and c + b < TX and dom[(r + a) * TX + c + b] == t:
                            marca[(r + a) * TX + c + b] = 1
    fr = bytearray(64 * 64)
    for R in range(64):
        for C in range(64):
            n = 0
            for a in range(K):
                base = (R * K + a) * TX + C * K
                n += sum(marca[base:base + K])
            fr[R * 64 + C] = n * 255 // (K * K)
    return AB, bytes(fr)


def analizar(mapa, procesos=12):
    import multiprocessing as mp
    from casc import Casc
    c = Casc()
    ped = AT.pedazos(c, mapa)
    tot = defaultdict(int)
    lin = defaultdict(int)
    with mp.Pool(procesos, initializer=_iniciar, initargs=(mapa,)) as pool:
        for k, (AB, por_fid) in enumerate(pool.imap_unordered(_uno, sorted(ped), chunksize=4)):
            for fid, (t, l) in por_fid.items():
                tot[fid] += t
                lin[fid] += l
            if k % 200 == 0:
                print("  1: %d/%d" % (k, len(ped)), flush=True)
        caminos = {fid for fid in tot if tot[fid] >= MUESTRAS_MIN and lin[fid] / tot[fid] >= SCORE_MIN}
        print("mapa %d: %d texturas, %d de camino" % (mapa, len(tot), len(caminos)), flush=True)
        for fid in sorted(caminos, key=lambda f: -tot[f])[:20]:
            print("   %8d  muestras %6d  en banda %.2f" % (fid, tot[fid], lin[fid] / tot[fid]), flush=True)
        celdas = {}
        for k, (AB, fr) in enumerate(pool.imap_unordered(_celdas, [(AB, caminos) for AB in sorted(ped)], chunksize=4)):
            if fr is not None:
                celdas[AB] = fr
            if k % 200 == 0:
                print("  2: %d/%d" % (k, len(ped)), flush=True)
    return caminos, celdas


def limpiar(celdas, umbral=int(0.25 * 255)):
    """En todo el continente: una celda es camino si al menos ~25 % de su suelo lo es; se
    rellenan los huecos (una celda entre dos de camino, de frente o en diagonal) y se quitan
    las sueltas (sin otra de camino alrededor). -> {(A, B): 4096 bytes: 255 camino, 0 no}"""
    es = set()
    for (A, B), fr in celdas.items():
        for k, v in enumerate(fr):
            if v >= umbral:
                r, c = divmod(k, 64)
                es.add((B * 64 + r, A * 64 + c))
    pares = ((0, 1), (1, 0), (1, 1), (1, -1))
    rellenos = set()
    for (R, C) in es:
        for dr, dc in pares:
            for paso in (2, 3):
                if (R + dr * paso, C + dc * paso) in es:
                    for q in range(1, paso):
                        rellenos.add((R + dr * q, C + dc * q))
                    break
    es |= rellenos
    # (los tramos cortos no son camino: un camino de verdad sigue; ~80 yd o más)
    vecinos = [(dr, dc) for dr in (-1, 0, 1) for dc in (-1, 0, 1) if dr or dc]
    quedan, visto = set(), set()
    for rc0 in es:
        if rc0 in visto:
            continue
        pila, grupo = [rc0], []
        visto.add(rc0)
        while pila:
            rc = pila.pop()
            grupo.append(rc)
            for dr, dc in vecinos:
                v = (rc[0] + dr, rc[1] + dc)
                if v in es and v not in visto:
                    visto.add(v)
                    pila.append(v)
        rs = [g[0] for g in grupo]
        cs = [g[1] for g in grupo]
        if max(max(rs) - min(rs), max(cs) - min(cs)) + 1 >= TRAMO_MIN:
            quedan.update(grupo)
    es = quedan
    out = {}
    for AB in celdas:
        out[AB] = bytearray(4096)
    for (R, C) in es:
        AB = (C // 64, R // 64)
        if AB in out:
            out[AB][(R % 64) * 64 + (C % 64)] = 255
    return {AB: bytes(v) for AB, v in out.items()}


if __name__ == "__main__":
    args = sys.argv[1:]
    if args and args[0] == "ver":
        mapa, A0, A1, B0, B1 = map(int, args[1:6])
        out = args[6]
        from casc import Casc
        from PIL import Image
        c = Casc()
        ped = AT.pedazos(c, mapa)
        grande = grande_de(c, mapa)
        img = Image.new("RGB", ((A1 - A0 + 1) * TX, (B1 - B0 + 1) * TX))
        px = img.load()
        ruta = os.path.join(RAIZ, "fuentes", "senderos", str(mapa), "caminos.pkl")
        caminos = pickle.load(open(ruta, "rb")) if os.path.exists(ruta) else set()
        for B in range(B0, B1 + 1):
            for A in range(A0, A1 + 1):
                if (A, B) not in ped:
                    continue
                dom, mdid = dominante(c, ped[(A, B)], grande)
                if dom is None:
                    continue
                for i, t in enumerate(dom):
                    r, cc = divmod(i, TX)
                    fid = mdid[t] if t < len(mdid) else 0
                    col = (230, 200, 60) if fid in caminos else ((fid * 2654435761) % 120 + 40,) * 3
                    px[(A - A0) * TX + cc, (B - B0) * TX + r] = col
        img.save(out)
    else:
        for m in [int(a) for a in args] or [0, 1]:
            caminos, celdas = analizar(m)
            celdas = limpiar(celdas)
            carpeta = os.path.join(RAIZ, "fuentes", "senderos", str(m))
            with open(os.path.join(carpeta, "caminos.pkl"), "wb") as f:
                pickle.dump(caminos, f)
            with open(os.path.join(carpeta, "caminos_celdas.pkl"), "wb") as f:
                pickle.dump(celdas, f)
            n = sum(1 for fr in celdas.values() for v in fr if v >= int(CAMINO_CELDA * 255))
            print("celdas de camino: %d (%.1f %% de las celdas)" % (n, 100.0 * n / max(1, 4096 * len(celdas))), flush=True)
