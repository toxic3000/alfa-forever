"""Lee los pedazos del mapa a pie tal como los lee el juego (motor/Alfa/Viaje/Senderos.lua, `leer`).

Alfa 1.5.8 (navegación de raíz). toxic3000 / La Jauría. GPL-3.0.

Es el espejo en Python del lector de Lua: sirve para armar el grafo de puertas (tools/senderos_puertas.py) con
exactamente lo que ve el juego, para revisar el formato y como referencia del formato con atributos (1.5.8: pendiente,
interior y área de cada nodo). Formato: cabecera de tools/senderos_empacar.py.

    fino = Fino.de_salida(mapa, salida)        # {(A, B): texto base64} (lo que da empacar)
    fino = Fino.de_archivos(mapa)              # los Mapa*.lua de src/ (las franjas)
    fino.capas(R, C) -> [capa, ...]            fino.vecinos(R, C, capa) -> [(R2, C2, capa2, d), ...]
    fino.costo(R, C, capa) -> float            fino.zona(R, C, capa) / fino.atributo(...) / fino.area(...)
"""
import base64
import re

M = 64
CAPAS = 8
CEL = 1600.0 / 3.0 / 64.0
DIAG = CEL * 1.41421356
DR = (0, 1, 1, 1, 0, -1, -1, -1)
DC = (1, 0, 1, -1, -1, 0, -1, 1)
ATRAS = {4: 0, 5: 1, 6: 2, 7: 3}
COSTO = {0: 1.0, 1: 1.3, 2: 3.0, 3: 0.8}
VERSIONES = (4, 5)
MARCA = 0xA6      # 1.5.8: la sección de atributos (pendiente, interior, área) tras las zonas


class _Lector:
    __slots__ = ("b", "i")

    def __init__(self, b):
        self.b = b
        self.i = 0

    def sig(self):
        if self.i >= len(self.b):
            return None
        v = self.b[self.i]
        self.i += 1
        return v

    def varint(self):
        v, f = 0, 1
        while True:
            x = self.b[self.i]
            self.i += 1
            v += (x & 0x7F) * f
            if x < 128:
                return v
            f *= 128

    def lados(self):
        n = self.sig()
        out = []
        bits, nb = 0, 0
        for _ in range(n):
            if nb < 6:
                bits |= self.sig() << nb
                nb += 8
            e = bits & 63
            bits >>= 6
            nb -= 6
            out.append((e % 8, e // 8))
        return out


def _tramos(L, total):
    """Tramos (varint largo, byte valor) hasta cubrir `total` valores -> lista."""
    out = []
    while len(out) < total:
        n = L.varint()
        v = L.sig()
        out.extend([v] * n)
    return out[:total]


def leer_pedazo(texto):
    """Un pedazo (texto base64) -> dict:
       ver, l0 (bytes 4096), x {cel*8+k: (banderas, objeto, z|None)}, l {cel*8+k: [(d, capa2)]},
       orden [(cel, capa)] (el de las zonas y atributos), zona {cel*8+k: zona}, attr {...}, area {...}, sabe (bits)."""
    b = base64.b64decode(texto)
    L = _Lector(b)
    ver = L.sig()
    if ver not in VERSIONES:
        return None
    fila = bytearray()
    while len(fila) < M * M:
        n = L.varint()
        v = L.sig()
        fila.extend([v] * n)
    l0 = bytes(fila[:M * M])
    x, l = {}, {}
    extras = []
    nr = L.varint()
    cel = -1
    for _ in range(nr):
        cel += L.varint()
        cab = L.sig()
        extra = cab % 8
        obj0 = (cab >> 3) & 1
        base = cel * CAPAS
        z0 = None
        if (cab >> 5) & 1:
            lo, hi = L.sig(), L.sig()
            z0 = lo + hi * 256 - 32768
        if z0 is not None or obj0:
            x[base] = (l0[cel], obj0, z0)
        if (cab >> 4) & 1:
            l[base] = L.lados()
        for k in range(1, extra + 1):
            fl = L.sig()
            dz = L.sig() - 128
            x[base + k] = (fl, (fl >> 4) & 1, (z0 + dz) if z0 is not None else None)
            l[base + k] = L.lados()
            extras.append(base + k)
    orden = [c * CAPAS for c in range(M * M) if l0[c] & 1] + extras
    p = {"ver": ver, "l0": l0, "x": x, "l": l, "orden": orden, "zona": {}, "attr": {}, "area": {}, "sabe": 0}
    if ver >= 5:
        nz = L.varint()
        zs = [L.varint() for _ in range(nz)]
        if nz == 1:
            p["zona"] = {k: zs[0] for k in orden}
        elif nz > 1:
            idx = _tramos(L, len(orden))
            p["zona"] = {k: zs[i] for k, i in zip(orden, idx)}
    # 1.5.8: los atributos van tras las zonas con su marca (el primer byte sigue en 5: el lector de antes no los lee)
    if ver >= 5 and L.i < len(b) and b[L.i] == MARCA:
        L.i += 1
        sabe = L.sig()
        p["sabe"] = sabe
        if sabe & 3:
            vals = _tramos(L, len(orden))
            p["attr"] = dict(zip(orden, vals))
        if sabe & 4:
            na = L.varint()
            areas = [L.varint() for _ in range(na)]
            if na == 1:
                p["area"] = {k: areas[0] for k in orden}
            elif na > 1:
                idx = _tramos(L, len(orden))
                p["area"] = {k: areas[i] for k, i in zip(orden, idx)}
        if sabe & 8:
            # (las alturas exactas de los nodos de más que no cabían en ±127 yd de la capa 0)
            k = -1
            for _ in range(L.varint()):
                k += L.varint()
                lo, hi = L.sig(), L.sig()
                nodo = orden[k]
                fl, ob, _z = p["x"][nodo]
                p["x"][nodo] = (fl, ob, lo + hi * 256 - 32768)
    # (el relleno del base64 puede dejar ceros al final)
    p["fin"] = L.i == len(b) or not any(b[L.i:])
    return p


class Fino:
    """Los pedazos de un mapa, leídos como en el juego."""

    def __init__(self, mapa, textos, pendiente=None):
        self.mapa = mapa
        self.textos = textos          # {clave: texto}
        self.ped = {}
        self.pendiente = pendiente or {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0}

    @classmethod
    def de_salida(cls, mapa, salida, pendiente=None):
        return cls(mapa, {B * 64 + A: t for (A, B), t in salida.items()}, pendiente)

    @classmethod
    def de_archivos(cls, mapa, archivos=None, pendiente=None):
        if archivos is None:
            import senderos as SD
            archivos = SD.archivos_lua(mapa)
        textos = {}
        for ruta in archivos:
            with open(ruta, encoding="utf-8") as f:
                for m in re.finditer(r'\[(\d+)\]="([^"]*)"', f.read()):
                    textos[int(m.group(1))] = m.group(2)
        return cls(mapa, textos, pendiente)

    def pedazo(self, clave):
        p = self.ped.get(clave)
        if p is None and clave not in self.ped:
            t = self.textos.get(clave)
            p = leer_pedazo(t) if t else None
            self.ped[clave] = p
        return p

    def _de(self, R, C):
        if R < 0 or C < 0 or R > 4095 or C > 4095:
            return None, 0
        return self.pedazo((R // 64) * 64 + C // 64), (R % 64) * 64 + (C % 64)

    def cero(self, R, C):
        p, cel = self._de(R, C)
        return p["l0"][cel] if p else 0

    def bandera(self, R, C, capa):
        if capa == 0:
            b = self.cero(R, C)
            return b if b & 1 else None
        p, cel = self._de(R, C)
        v = p and p["x"].get(cel * CAPAS + capa)
        return v[0] if v else None

    def capas(self, R, C):
        p, cel = self._de(R, C)
        if not p:
            return []
        out = [0] if p["l0"][cel] & 1 else []
        for k in range(1, CAPAS):
            if cel * CAPAS + k in p["x"]:
                out.append(k)
        return out

    def vecinos(self, R, C, capa):
        p, cel = self._de(R, C)
        if not p:
            return []
        out = []
        if capa == 0:
            b = p["l0"][cel]
            for d in range(4):
                if b >> (4 + d) & 1:
                    out.append((R + DR[d], C + DC[d], 0, d))
            for d in range(4, 8):
                R2, C2 = R + DR[d], C + DC[d]
                b2 = self.cero(R2, C2)
                if b2 & 1 and b2 >> (4 + ATRAS[d]) & 1:
                    out.append((R2, C2, 0, d))
        for d, k2 in p["l"].get(cel * CAPAS + capa, ()):
            out.append((R + DR[d], C + DC[d], k2, d))
        return out

    def info(self, R, C, capa):
        """(z | None, objeto) del nodo (la altura solo en celdas con varios pisos)."""
        p, cel = self._de(R, C)
        if not p:
            return None, 0
        v = p["x"].get(cel * CAPAS + capa)
        if not v:
            return None, 0
        return v[2], v[1]

    def zona(self, R, C, capa):
        p, cel = self._de(R, C)
        return p["zona"].get(cel * CAPAS + capa) if p else None

    def atributo(self, R, C, capa):
        p, cel = self._de(R, C)
        return p["attr"].get(cel * CAPAS + capa, 0) if p else 0

    def area(self, R, C, capa):
        p, cel = self._de(R, C)
        return p["area"].get(cel * CAPAS + capa) if p else None

    def costo(self, R, C, capa):
        fl = self.bandera(R, C, capa)
        if fl is None:
            return None
        return COSTO[(fl >> 2) & 3] * self.pendiente[self.atributo(R, C, capa) & 3]

    def paso(self, R, C, capa, R2, C2, capa2, d):
        a, b = self.costo(R, C, capa), self.costo(R2, C2, capa2)
        return (DIAG if d in (2, 3, 6, 7) else CEL) * (a + b) * 0.5

    def nodos_de(self, clave):
        """Los nodos (R, C, capa) de un pedazo."""
        p = self.pedazo(clave)
        if not p:
            return []
        B, A = clave // 64, clave % 64
        return [(B * 64 + k // CAPAS // 64, A * 64 + (k // CAPAS) % 64, k % CAPAS) for k in p["orden"]]


def celda(x, y):
    import math
    return int(math.floor(2048 - x / CEL)), int(math.floor(2048 - y / CEL))


def centro(R, C):
    return (2048 - R - 0.5) * CEL, (2048 - C - 0.5) * CEL
