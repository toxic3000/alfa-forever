"""Lee archivos del juego instalado (almacén CASC local de Blizzard), solo para leer.

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Alfa no copia ni empaqueta archivos del juego: de aquí solo salen los datos que
las herramientas de Alfa derivan del terreno (dónde se puede caminar), igual que
el juego lo sabe al mover a tu personaje. Código propio, escrito desde la
descripción pública del formato.

    from casc import Casc
    c = Casc()                       # el producto «wowf» (WoW Forever)
    datos = c.leer_id(775971)        # un archivo por su FileDataID
    fid = c.id_de_nombre("world/maps/azeroth/azeroth.wdt")

Uso suelto:  python -I tools/casc.py [id|ruta]   (dice el tamaño y los primeros bytes)
             python -I tools/casc.py mapa 0 1 2991   (el WDT de cada mapa, de Map.db2; 1.5.2)
             python -I tools/casc.py tablas [--buscar] [TaxiPathNode ...]   (1.5.3: las DB2 por su
                 nombre: la raíz no trae nombres, pero cada DB2 guarda el hash del suyo)
"""
import os
import struct
import sys
import zlib

JUEGO = os.environ.get("ALFA_JUEGO_RAIZ", r"C:\Program Files (x86)\World of Warcraft")
PRODUCTO = "wowf"

# Banderas de contenido del índice raíz.
SIN_NOMBRES = 0x10000000
# Idiomas: se acepta cualquiera que incluya enUS o «todos».
ENUS = 0x2


def _hash_lookup3(datos, pc=0, pb=0):
    """hashlittle2 de Bob Jenkins (lookup3.c): -> (pc, pb), enteros de 32 bits."""
    def rot(x, k):
        return ((x << k) | (x >> (32 - k))) & 0xFFFFFFFF
    n = len(datos)
    a = b = c = (0xDEADBEEF + n + pc) & 0xFFFFFFFF
    c = (c + pb) & 0xFFFFFFFF
    i = 0
    while n > 12:
        a = (a + struct.unpack_from("<I", datos, i)[0]) & 0xFFFFFFFF
        b = (b + struct.unpack_from("<I", datos, i + 4)[0]) & 0xFFFFFFFF
        c = (c + struct.unpack_from("<I", datos, i + 8)[0]) & 0xFFFFFFFF
        a = (a - c) & 0xFFFFFFFF; a ^= rot(c, 4); c = (c + b) & 0xFFFFFFFF
        b = (b - a) & 0xFFFFFFFF; b ^= rot(a, 6); a = (a + c) & 0xFFFFFFFF
        c = (c - b) & 0xFFFFFFFF; c ^= rot(b, 8); b = (b + a) & 0xFFFFFFFF
        a = (a - c) & 0xFFFFFFFF; a ^= rot(c, 16); c = (c + b) & 0xFFFFFFFF
        b = (b - a) & 0xFFFFFFFF; b ^= rot(a, 19); a = (a + c) & 0xFFFFFFFF
        c = (c - b) & 0xFFFFFFFF; c ^= rot(b, 4); b = (b + a) & 0xFFFFFFFF
        n -= 12
        i += 12
    if n == 0:
        return c, b
    resto = datos[i:] + b"\0" * (12 - n)
    a = (a + struct.unpack_from("<I", resto, 0)[0]) & 0xFFFFFFFF
    b = (b + struct.unpack_from("<I", resto, 4)[0]) & 0xFFFFFFFF
    c = (c + struct.unpack_from("<I", resto, 8)[0]) & 0xFFFFFFFF
    c ^= b; c = (c - rot(b, 14)) & 0xFFFFFFFF
    a ^= c; a = (a - rot(c, 11)) & 0xFFFFFFFF
    b ^= a; b = (b - rot(a, 25)) & 0xFFFFFFFF
    c ^= b; c = (c - rot(b, 16)) & 0xFFFFFFFF
    a ^= c; a = (a - rot(c, 4)) & 0xFFFFFFFF
    b ^= a; b = (b - rot(a, 14)) & 0xFFFFFFFF
    c ^= b; c = (c - rot(b, 24)) & 0xFFFFFFFF
    return c, b


def hash_nombre(ruta):
    """El hash de nombre del índice raíz: lookup3 de la ruta en mayúsculas con «\\»."""
    s = ruta.replace("/", "\\").upper().encode("ascii")
    pc, pb = _hash_lookup3(s)
    return (pc << 32) | pb


def blte(datos, cifrado_ceros=False):
    """Desempaca un bloque BLTE (N = tal cual, Z = zlib). -> bytes
    cifrado_ceros: un trozo cifrado (contenido que el juego aún no abre) sale en ceros en vez
    de fallar (las tablas DB2 traen así sus secciones escondidas; el resto se lee)."""
    if datos[:4] != b"BLTE":
        raise ValueError("no es BLTE")
    tam_cab = struct.unpack_from(">I", datos, 4)[0]
    if tam_cab == 0:
        return _trozo(datos[8:])
    cuenta = struct.unpack_from(">I", datos, 8)[0] & 0x00FFFFFF
    trozos = []
    p = 12
    for _ in range(cuenta):
        comp, desc = struct.unpack_from(">II", datos, p)
        trozos.append((comp, desc))
        p += 24
    p = tam_cab
    salida = []
    for comp, desc in trozos:
        t = datos[p:p + comp]
        if cifrado_ceros and t[:1] == b"E":
            salida.append(bytes(desc))
        else:
            salida.append(_trozo(t))
        p += comp
    return b"".join(salida)


def _trozo(t):
    modo = t[:1]
    if modo == b"N":
        return t[1:]
    if modo == b"Z":
        return zlib.decompress(t[1:])
    if modo == b"F":
        return blte(t[1:])
    if modo == b"E":
        raise PermissionError("trozo cifrado")
    raise ValueError("modo BLTE desconocido: %r" % modo)


class Casc:
    def __init__(self, raiz=JUEGO, producto=PRODUCTO):
        self.raiz = raiz
        self.datos = os.path.join(raiz, "Data")
        clave = self._clave_build(producto)
        self.config = self._config(clave)
        self.indice = {}
        self._leer_indices()
        self._archivos = {}
        ck, ek = self.config["encoding"].split()[:2]
        self.codif = {}
        self._leer_encoding(self.leer_ekey(bytes.fromhex(ek)))
        raiz_ck = bytes.fromhex(self.config["root"].split()[0])
        self.por_id = {}
        self.otras = {}  # [fid] = otras ckeys del mismo archivo (otro idioma), por si la primera no está en disco
        self.por_nombre = {}
        self._leer_raiz(self.leer_ckey(raiz_ck))

    # -- configuración --------------------------------------------------
    def _clave_build(self, producto):
        with open(os.path.join(self.raiz, ".build.info"), encoding="utf-8") as f:
            lineas = [l.rstrip("\n") for l in f if l.strip()]
        cab = [c.split("!")[0] for c in lineas[0].split("|")]
        for l in lineas[1:]:
            fila = dict(zip(cab, l.split("|")))
            if fila.get("Product") == producto:
                self.version = fila.get("Version")
                return fila["Build Key"]
        raise SystemExit("no encontré el producto %s en .build.info" % producto)

    def _config(self, clave):
        ruta = os.path.join(self.datos, "config", clave[0:2], clave[2:4], clave)
        out = {}
        with open(ruta, encoding="utf-8") as f:
            for l in f:
                if "=" in l and not l.startswith("#"):
                    k, v = l.split("=", 1)
                    out[k.strip()] = v.strip()
        return out

    # -- índices locales ------------------------------------------------
    def _leer_indices(self):
        carpeta = os.path.join(self.datos, "data")
        mejores = {}
        for nombre in os.listdir(carpeta):
            if nombre.endswith(".idx") and len(nombre) == 14:
                cubo, ver = int(nombre[0:2], 16), int(nombre[2:10], 16)
                if cubo not in mejores or ver > mejores[cubo][0]:
                    mejores[cubo] = (ver, nombre)
        for _, nombre in mejores.values():
            with open(os.path.join(carpeta, nombre), "rb") as f:
                b = f.read()
            tam_cab = struct.unpack_from("<I", b, 0)[0]
            p = (8 + tam_cab + 0x0F) & ~0x0F
            tam = struct.unpack_from("<I", b, p)[0]
            p += 8
            fin = p + tam
            while p + 18 <= fin:
                ek = b[p:p + 9]
                v = int.from_bytes(b[p + 9:p + 14], "big")
                largo = struct.unpack_from("<I", b, p + 14)[0]
                if ek not in self.indice:
                    self.indice[ek] = (v >> 30, v & 0x3FFFFFFF, largo)
                p += 18

    def _archivo(self, n):
        f = self._archivos.get(n)
        if f is None:
            f = open(os.path.join(self.datos, "data", "data.%03d" % n), "rb")
            self._archivos[n] = f
        return f

    def leer_ekey(self, ekey, cifrado_ceros=False):
        e = self.indice.get(ekey[:9])
        if not e:
            raise KeyError("ekey no está en los índices locales: " + ekey.hex())
        n, off, largo = e
        f = self._archivo(n)
        f.seek(off + 30)
        return blte(f.read(largo - 30), cifrado_ceros)

    # -- encoding y raíz -------------------------------------------------
    def _leer_encoding(self, b):
        if b[:2] != b"EN":
            raise ValueError("encoding sin firma")
        ckl, ekl = b[3], b[4]
        cepag = struct.unpack_from(">H", b, 5)[0] * 1024
        cecuenta = struct.unpack_from(">I", b, 9)[0]
        espec = struct.unpack_from(">I", b, 18)[0]
        p = 22 + espec + cecuenta * (ckl + 16)
        for _ in range(cecuenta):
            fin = p + cepag
            q = p
            while q + 6 + ckl <= fin:
                k = b[q]
                if k == 0:
                    break
                ck = b[q + 6:q + 6 + ckl]
                ek = b[q + 6 + ckl:q + 6 + ckl + ekl]
                self.codif[ck] = ek
                q += 6 + ckl + ekl * k
            p = fin

    def leer_ckey(self, ckey, cifrado_ceros=False):
        ek = self.codif.get(ckey)
        if ek is None:
            raise KeyError("ckey sin ekey: " + ckey.hex())
        return self.leer_ekey(ek, cifrado_ceros)

    def _en_disco(self, ck):
        ek = self.codif.get(ck)
        return ek is not None and ek[:9] in self.indice

    def _leer_raiz(self, b):
        if b[:4] != b"TSFM":
            raise ValueError("raíz en formato viejo (no MFST)")
        a, c = struct.unpack_from("<II", b, 4)
        if a in (0x18, 0x14) and c in (1, 2):
            tam_cab, ver = a, c
            p = tam_cab
        else:
            ver, p = 0, 12
        while p < len(b):
            n = struct.unpack_from("<I", b, p)[0]
            if ver >= 2:
                idioma, f1, f2 = struct.unpack_from("<III", b, p + 4)
                f3 = b[p + 16]
                contenido = f1 | f2 | (f3 << 17)
                p += 17
            else:
                contenido, idioma = struct.unpack_from("<II", b, p + 4)
                p += 12
            ids = struct.unpack_from("<%di" % n, b, p)
            p += 4 * n
            cks = [b[p + 16 * i:p + 16 * i + 16] for i in range(n)]
            p += 16 * n
            nombres = None
            if not (contenido & SIN_NOMBRES):
                nombres = struct.unpack_from("<%dQ" % n, b, p)
                p += 8 * n
            vale = (idioma & ENUS) or idioma == 0xFFFFFFFF or idioma == 0
            fid = -1
            for i in range(n):
                fid += ids[i] + 1
                if vale and fid not in self.por_id:
                    self.por_id[fid] = cks[i]
                else:
                    # (1.5.2: el juego instalado solo baja su idioma: Map.db2 en enUS no está en
                    # disco, pero sí en esMX; se guarda para leer el que haya)
                    self.otras.setdefault(fid, []).append(cks[i])
                if nombres is not None and vale:
                    self.por_nombre.setdefault(nombres[i], fid)

    # -- lo que usan las herramientas -------------------------------------
    def leer_id(self, fid, cifrado_ceros=False):
        ck = self.por_id.get(fid)
        if ck is None or not self._en_disco(ck):
            ck = next((o for o in self.otras.get(fid, ()) if self._en_disco(o)), ck)
        if ck is None:
            raise KeyError("FileDataID %d no está en la raíz" % fid)
        return self.leer_ckey(ck, cifrado_ceros)

    def id_de_nombre(self, ruta):
        return self.por_nombre.get(hash_nombre(ruta))

    def tiene(self, fid):
        ck = self.por_id.get(fid)
        return (ck is not None and self._en_disco(ck)) or any(self._en_disco(o) for o in self.otras.get(fid, ()))

    # -- tablas del juego (DB2) -------------------------------------------
    def tabla(self, fid):
        """Una tabla DB2 (WDC5) del juego por su FileDataID -> {id: [valor de cada campo]}.
        Los textos quedan como su posición (no se leen); las secciones cifradas, fuera."""
        return leer_wdc5(self.leer_id(fid, cifrado_ceros=True))

    def wdt_de_mapa(self, mapa):
        """El FileDataID del WDT de un mapa, de Map.db2 (campo WdtFileDataID). Los mapas nuevos de
        Forever (Isla Zephras, 2991) no tienen nombre en la raíz: así se encuentran."""
        fila = self.tabla(MAP_DB2).get(mapa)
        return fila[MAP_WDT] if fila else None

    # -- tablas por su nombre (1.5.3) ----------------------------------------
    def hash_de(self, fid):
        """El hash del nombre de la tabla que guarda la cabecera de una DB2 (WDC5) | None."""
        cab = self._cabeza(fid)
        if cab and cab[:4] == b"WDC5" and len(cab) >= 156:
            return struct.unpack_from("<I", cab, 136 + 16)[0]
        return None

    def _cabeza(self, fid, n=200):
        """Los primeros bytes de un archivo, sin desempacarlo entero (solo el primer trozo)."""
        cks = [self.por_id.get(fid)] + self.otras.get(fid, [])
        for ck in cks:
            ek = ck is not None and self.codif.get(ck)
            e = ek and self.indice.get(ek[:9])
            if not e:
                continue
            a, off, largo = e
            f = self._archivo(a)
            f.seek(off + 30)
            d = f.read(min(largo - 30, 8192))
            if d[:4] != b"BLTE":
                return None
            tc = struct.unpack_from(">I", d, 4)[0]
            t = d[8:] if tc == 0 else d[tc:]
            if t[:1] == b"N":
                return t[1:1 + n]
            if t[:1] == b"Z":
                try:
                    return zlib.decompressobj().decompress(t[1:], n)
                except zlib.error:
                    return None
            return None
        return None

    def buscar_tabla(self, nombre):
        """Recorre la raíz entera (~2 min) buscando la DB2 cuyo hash de nombre es el de `nombre`."""
        h = hash_tabla(nombre)
        for fid in sorted(set(self.por_id) | set(self.otras)):
            if self.hash_de(fid) == h:
                return fid
        return None

    def tabla_por_nombre(self, nombre):
        """Una tabla del juego por su nombre («TaxiPathNode»): la raíz no trae nombres de archivo, pero
        cada DB2 guarda el hash de su nombre (SStrHash). TABLAS da el FileDataID de este cliente
        (encontrado así, con `casc.py tablas --buscar`); se confirma con su hash y, si una
        actualización del juego lo movió, se busca otra vez. -> {id: [valores]}"""
        fid = TABLAS.get(nombre)
        if fid is None or self.hash_de(fid) != hash_tabla(nombre):
            fid = self.buscar_tabla(nombre)
            if fid is None:
                raise KeyError("el juego no trae la tabla %s" % nombre)
            TABLAS[nombre] = fid
        return self.tabla(fid)


MAP_DB2 = 1349477   # DBFilesClient/Map.db2
MAP_WDT = 21        # su campo WdtFileDataID (Azeroth 775971, Kalimdor 782779: `casc.py mapa 0 1` lo confirma)

# 1.5.3: las tablas que leen las herramientas de Alfa, con su FileDataID en el cliente 1.60.1 de
# Forever. Salieron de recorrer la raíz y comparar el hash de nombre de cada DB2 con hash_tabla();
# tabla_por_nombre() lo confirma cada vez (y busca de nuevo si no coincide).
TABLAS = {
    "Map": 1349477,
    "TaxiNodes": 1068100,
    "TaxiPath": 1067802,
    "TaxiPathNode": 1000437,
    "AreaTrigger": 1354401,
    "AreaTable": 1353545,
    "UiMap": 1957206,
    "GameObjects": 841620,
}

_SSTR = (0x486E26EE, 0xDCAA16B3, 0xE1918EEF, 0x202DAFDB, 0x341C7DC7, 0x1C365303, 0x40EF2D37, 0x65FD5E49,
         0xD6057177, 0x904ECE93, 0x1C38024F, 0x98FD323B, 0xE3061AE7, 0xA39B0FA1, 0x9797F25F, 0xE4444563)


def hash_tabla(nombre):
    """El hash de nombre que guarda cada DB2 en su cabecera (SStrHash: mayúsculas, semilla 0x7FED7FED).
    Comprobado contra el juego: «Map» da el de Map.db2 (bd84cd62)."""
    semilla, corre = 0x7FED7FED, 0xEEEEEEEE
    for ch in nombre.upper().replace("/", "\\").encode("ascii"):
        semilla = ((_SSTR[ch >> 4] - _SSTR[ch & 0xF]) & 0xFFFFFFFF) ^ ((corre + semilla) & 0xFFFFFFFF)
        corre = (ch + semilla + 33 * corre + 3) & 0xFFFFFFFF
    return semilla or 1


def flotante(v):
    """Un campo de 32 bits leído como número con decimales (las posiciones de las DB2)."""
    return struct.unpack("<f", struct.pack("<I", v & 0xFFFFFFFF))[0]


def leer_wdc5(d):
    """Lector mínimo de tablas WDC5 (de la descripción pública del formato): campos en línea,
    empacados en bits, comunes y de paleta (también listas de paleta). -> {id: [valores]}"""
    if d[:4] != b"WDC5":
        raise ValueError("no es WDC5: %r" % d[:4])
    p = 136  # firma, versión y el texto del esquema (128)
    _nrec, nfield, recsize, _ss, _th, _lh, _mn, _mx, _loc = struct.unpack_from("<9I", d, p)
    p += 36
    _flags, idindex = struct.unpack_from("<2H", d, p)
    p += 4
    _tot, _bp, _look, _fsi, commonsize, palletsize, nsec = struct.unpack_from("<7I", d, p)
    p += 28
    secs = []
    for _ in range(nsec):
        secs.append(struct.unpack_from("<Q8I", d, p))
        p += 40
    p += 4 * nfield  # (tamaño y posición de cada campo: lo repite su información de guardado)
    fsi = [struct.unpack_from("<HHIIIII", d, p + 24 * i) for i in range(nfield)]
    p += 24 * nfield
    pallet = d[p:p + palletsize]
    p += palletsize
    common = d[p:p + commonsize]
    comunes, q = [], 0
    for f in fsi:
        m = {}
        if f[3] == 2:
            for _ in range(f[2] // 8):
                rid, v = struct.unpack_from("<II", common, q)
                q += 8
                m[rid] = v
        comunes.append(m)
    palofs, q = [], 0
    for f in fsi:
        palofs.append(q)
        q += f[2] if f[3] in (3, 4) else 0
    filas = {}
    for (_tact, off, n, ssize, _fin, idlist, _rel, _om, copias) in secs:
        recs = d[off:off + n * recsize]
        q = off + n * recsize + ssize
        ids = struct.unpack_from("<%dI" % (idlist // 4), d, q) if idlist else None
        q += idlist
        for r in range(n):
            rec = recs[r * recsize:(r + 1) * recsize]
            if not any(rec):
                continue  # (sección cifrada: en ceros)
            val = int.from_bytes(rec, "little")
            fila = []
            for i, (offb, bits, _add, st, _a1, _a2, a3) in enumerate(fsi):
                x = (val >> offb) & ((1 << bits) - 1) if bits else 0
                if st == 3:
                    x = struct.unpack_from("<I", pallet, palofs[i] + 4 * x)[0]
                elif st == 4:
                    x = struct.unpack_from("<%dI" % a3, pallet, palofs[i] + 4 * a3 * x)
                elif st == 2:
                    x = None
                elif st == 0 and bits > 32 and bits % 32 == 0:
                    # 1.5.3: un arreglo en línea (Pos[3] de TaxiNodes y TaxiPathNode): cada valor aparte
                    x = tuple((x >> (32 * k)) & 0xFFFFFFFF for k in range(bits // 32))
                fila.append(x)
            rid = ids[r] if ids else fila[idindex]
            for i, f in enumerate(fsi):
                if f[3] == 2:
                    fila[i] = comunes[i].get(rid, f[4])
            filas[rid] = fila
        for k in range(copias):
            nuevo, viejo = struct.unpack_from("<II", d, q + 8 * k)
            if viejo in filas:
                filas[nuevo] = filas[viejo]
    return filas


# 1.5.6 (F2): las tablas de misiones del cliente de Forever que lee tools/datos.py (las líneas de
# historia y las zonas de objetivo de cada misión), con su FileDataID de este cliente (encontrados
# con `casc.py tablas --buscar QuestLine QuestLineXQuest QuestPOIBlob QuestPOIPoint`).
TABLAS.update({
    "QuestLine": 973430,
    "QuestLineXQuest": 973441,
    "QuestPOIBlob": 1251882,
    "QuestPOIPoint": 1251883,
})


# 1.5.7 (equipo 1, H4/H6): los encuentros de jefe del cliente (el número que da ENCOUNTER_START, su
# mapa, dificultad y orden) que lee tools/datos.py. FileDataID del cliente 1.60.1 (docs/notas-1.5.7/
# analisis-mapa.md); tabla_por_nombre/tabla_completa lo confirman con su hash.
TABLAS.update({
    "DungeonEncounter": 1347279,
})

# 1.7.2 (31): las piezas del mapa que se tapan hasta explorarlas, que lee tools/revelar.py (FileDataID del cliente
# 1.60.1.71346, encontrados recorriendo la raíz por el hash de su nombre).
TABLAS.update({
    "UiMapXMapArt": 1957217,
    "WorldMapOverlay": 1134579,
    "WorldMapOverlayTile": 1957212,
})


def _cabecera_wdc5(d):
    """1.5.6 (F2): lo que leer_wdc5 lee de la cabecera -> (tamaño de registro, campo del id,
    información de cada campo, secciones)."""
    if d[:4] != b"WDC5":
        raise ValueError("no es WDC5: %r" % d[:4])
    p = 136
    _nrec, nfield, recsize, _ss, _th, _lh, _mn, _mx, _loc = struct.unpack_from("<9I", d, p)
    p += 36
    _flags, idindex = struct.unpack_from("<2H", d, p)
    p += 4
    _tot, _bp, _look, _fsi, _commonsize, _palletsize, nsec = struct.unpack_from("<7I", d, p)
    p += 28
    secs = []
    for _ in range(nsec):
        secs.append(struct.unpack_from("<Q8I", d, p))
        p += 40
    p += 4 * nfield
    fsi = [struct.unpack_from("<HHIIIII", d, p + 24 * i) for i in range(nfield)]
    return recsize, idindex, fsi, secs


def con_signo_wdc5(d, filas):
    """1.5.6 (F2): leer_wdc5 deja como números sin signo los campos empacados CON signo (su tipo de
    guardado 5): aquí vuelven a tener su signo (las X, Y, Z de QuestPOIPoint: de 15, 13 y 12 bits;
    sin esto, una X de -10 636 sale 22 132). -> filas nuevas {id: [valores]}"""
    _recsize, _idindex, fsi, _secs = _cabecera_wdc5(d)
    con = [(i, f[1]) for i, f in enumerate(fsi) if f[3] == 5 and 0 < f[1] < 32]
    out = {}
    for rid, fila in filas.items():
        fila = list(fila)
        for i, bits in con:
            x = fila[i]
            if isinstance(x, int) and x >= 1 << (bits - 1):
                fila[i] = x - (1 << bits)
        out[rid] = fila
    return out


def relaciones_wdc5(d):
    """1.5.6 (F2): la columna de relación de cada fila (el campo que no viaja en el registro sino en
    el mapa de relaciones de su sección: el QuestPOIBlob de cada QuestPOIPoint, la QuestLine de cada
    QuestLineXQuest). Leída de la descripción pública del formato. -> {id: id ajeno}"""
    recsize, idindex, fsi, secs = _cabecera_wdc5(d)
    offb, bits = fsi[idindex][0], fsi[idindex][1]
    out = {}
    for (_tact, off, n, ssize, _fin, idlist, rel, om, copias) in secs:
        q = off + n * recsize + ssize
        ids = list(struct.unpack_from("<%dI" % (idlist // 4), d, q)) if idlist else None
        if ids is None:
            # (sin lista de ids: el id va dentro de cada registro, en su campo)
            ids = [(int.from_bytes(d[off + r * recsize: off + (r + 1) * recsize], "little") >> offb) & ((1 << bits) - 1)
                   for r in range(n)]
        q += idlist + copias * 8 + om * 6
        if rel:
            num = struct.unpack_from("<I", d, q)[0]
            q += 12  # (cuántas, el id menor y el mayor)
            for k in range(num):
                ajeno, indice = struct.unpack_from("<2I", d, q + 8 * k)
                if indice < len(ids):
                    out[ids[indice]] = ajeno
    return out


def tabla_completa(c, nombre):
    """1.5.6 (F2): una tabla del juego por su nombre (como Casc.tabla_por_nombre) con los campos con
    signo ya corregidos y su relación al final de cada fila (None si no tiene). -> {id: [valores]}"""
    fid = TABLAS.get(nombre)
    if fid is None or c.hash_de(fid) != hash_tabla(nombre):
        fid = c.buscar_tabla(nombre)
        if fid is None:
            raise KeyError("el juego no trae la tabla %s" % nombre)
        TABLAS[nombre] = fid
    d = c.leer_id(fid, cifrado_ceros=True)
    filas = con_signo_wdc5(d, leer_wdc5(d))
    rel = relaciones_wdc5(d)
    return {rid: fila + [rel.get(rid)] for rid, fila in filas.items()}


def main():
    c = Casc()
    print("versión", c.version, "| índice", len(c.indice), "| encoding", len(c.codif),
          "| raíz", len(c.por_id), "ids,", len(c.por_nombre), "con nombre")
    if sys.argv[1:2] == ["tablas"]:
        # python -I tools/casc.py tablas [--buscar] [Nombre ...]  -> el FileDataID de cada tabla (1.5.3)
        buscar = "--buscar" in sys.argv
        for n in [a for a in sys.argv[2:] if a != "--buscar"] or sorted(TABLAS):
            fid = c.buscar_tabla(n) if buscar else TABLAS.get(n)
            bien = fid is not None and c.hash_de(fid) == hash_tabla(n)
            print("%-14s %08x -> %s %s" % (n, hash_tabla(n), fid, "(confirmada)" if bien else "(no coincide: --buscar)"))
        return
    if sys.argv[1:2] == ["mapa"]:
        # python -I tools/casc.py mapa 0 1 2991  -> el WDT de cada mapa (de Map.db2)
        for m in sys.argv[2:]:
            fid = c.wdt_de_mapa(int(m))
            print("mapa", m, "-> WDT", fid, "(en disco)" if fid and c.tiene(fid) else "(no está)")
        return
    for arg in sys.argv[1:]:
        fid = int(arg) if arg.isdigit() else c.id_de_nombre(arg)
        if fid is None:
            print(arg, "-> sin id")
            continue
        try:
            d = c.leer_id(fid)
            print(arg, "->", fid, len(d), "bytes", d[:16])
        except Exception as e:  # noqa: BLE001 (herramienta suelta: decir y seguir)
            print(arg, "->", fid, "error:", e)


if __name__ == "__main__":
    main()
