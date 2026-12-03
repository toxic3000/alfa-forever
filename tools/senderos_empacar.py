"""Empaca la red a pie de un continente para el juego (paquete Alfa_Senderos).

Alfa 1.5.0 (mapa a pie propio). toxic3000 / La Jauría. GPL-3.0.

Cada pedazo (64x64 celdas de 8,33 yd) va en un texto (base64) con:
  - 4096 bytes (en tramos repetidos) del nodo principal de cada celda (capa 0):
      bit 0 hay nodo · bit 1 abierta (se puede cortar camino en línea recta)
      bits 2-3 costo (0 suelo, 1 agua baja, 2 a nado, 3 camino: tierra, piedra o empedrado)
      · bits 4-7 lados E, S, SE, SO
      con la capa 0 de la celda vecina (los otros cuatro los dice la vecina)
  - un registro por celda con más de un nodo o con lados que no son de capa 0 a capa 0:
      celda (varint, diferencia con el registro anterior)
      cabecera: bits 0-2 nodos de más · bit 3 la capa 0 es de edificio u objeto
                bit 4 la capa 0 tiene lados de otras capas · bit 5 va la altura
      altura de la capa 0 (2 bytes, z + 32768) si hay nodos de más
      lados de la capa 0 (si el bit 4): cuántos (1 byte) y cada uno en 6 bits (dirección | capa vecina << 3)
      por cada nodo de más: banderas (bit 1 abierta, bits 2-3 costo, bit 4 edificio/objeto),
      altura respecto a la capa 0 (+128, ±127 yd) y sus lados (igual que los de la capa 0)
  - (v5, 1.5.2) las zonas unidas (componentes) del pedazo, al final:
      cuántas (varint) y el número de cada una en todo el mapa (varint; 1 = la más grande);
      con más de una: la de cada nodo de capa 0 en orden de celda (tramos: largo varint, índice
      1 byte) y luego la de cada nodo de más, en el orden de los registros (igual, en tramos).
      Con una sola, todo el pedazo es de esa zona (casi todos: no cuesta nada).
      Dos nodos de zonas distintas no se unen por ningún lado (ni por elevador): el juego dice
      «sin camino» al instante, sin buscar.
  - (1.5.8) los atributos de cada nodo, tras las zonas: 1 byte de marca (0xA6: el primer byte del pedazo sigue en 5
      y el lector de antes no los lee), 1 byte «qué se sabe» (bit 0 pendiente, bit 1 de adentro, bit 2 áreas) y:
      con bit 0 o 1, tramos (varint largo, 1 byte valor) en el mismo orden de nodos que las zonas: bits 0-1 la clase
      de pendiente (tools/senderos_pendiente.py), bit 2 de adentro (el grupo del edificio trae la bandera «interior»
      del motor del juego, MOGP 0x2000: ver el contrato, no siempre es IsIndoors()); con bit 2, cuántas áreas (varint), cada una (varint, ids de AreaTable del juego) y,
      con más de una, tramos (varint largo, 1 byte índice) en el mismo orden.
      Con bit 3, las alturas exactas de los nodos de más cuya diferencia con la capa 0 no cabe en ±127 yd (arriba
      quedó cortada: Forjaz bajo su montaña, cuevas hondas): cuántas (varint) y cada una (varint, la diferencia con el
      índice anterior en el orden de nodos, empezando en -1; 2 bytes, z + 32768).
      Las zonas escondidas (tools/senderos_escondidas.py) no van.
Direcciones: 0 E, 1 S, 2 SE, 3 SO, 4 O, 5 N, 6 NO, 7 NE (S = fila + 1, E = columna + 1).
"""
import base64
import os
import pickle

M = 64
VERSION = 5            # 1.5.2: + zonas unidas (el lector del juego sigue entendiendo la 4)
MARCA = 0xA6           # 1.5.8: la sección de atributos tras las zonas (el primer byte sigue en 5)
FORMATO = 6            # 1.5.8: el formato del conjunto (AlfaSenderos.FORMATO): 5 con atributos
MIN_COMP = 200         # nodos (~14 000 yd²): componentes más chicas no van (techos, copas de árbol, rocas)
CAPAS = 8
CAMINO_MIN = 100       # de 255: la celda es camino si al menos ~40 % de su suelo lo es

DIRS = [(0, 1), (1, 0), (1, 1), (1, -1), (0, -1), (-1, 0), (-1, -1), (-1, 1)]
DIR_DE = {d: k for k, d in enumerate(DIRS)}


def _varint(n, out):
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return


def _lados(extra, datos):
    """Los lados de un nodo: cuántos (1 byte) y cada uno en 6 bits, dirección y
    capa vecina (empacados de abajo arriba). Una dirección puede tener dos o más
    (la celda vecina con dos pisos que se unen con este)."""
    extra = sorted(set(extra))[:255]
    datos.append(len(extra))
    bits, n = 0, 0
    for d, kj in extra:
        bits |= (d | (kj << 3)) << n
        n += 6
    for _ in range((n + 7) // 8):
        datos.append(bits & 0xFF)
        bits >>= 8


def global_rc(nodo):
    A, B, r, c = nodo[0], nodo[1], nodo[2], nodo[3]
    return B * M + r, A * M + c


def capas_de(red, min_comp=MIN_COMP, fuera=None):
    """La capa de cada nodo que va en el paquete: -> (capa {índice: capa}, por_celda {(R, C): [índices por capa]}).
    fuera: índices que no van (1.5.8: las zonas escondidas)."""
    nodos, comp, tam = red["nodos"], red["comp"], red["tam"]
    por_celda = {}
    for i, n in enumerate(nodos):
        if tam[comp[i]] >= min_comp and not (fuera and i in fuera):
            por_celda.setdefault(global_rc(n), []).append(i)
    capa = {}
    for k, lst in por_celda.items():
        # capa 0: la de más pisos finos que no sea a nado (si hay), luego por altura
        lst.sort(key=lambda i: (nodos[i][5], -nodos[i][8]))
        cero = lst[0]
        resto = sorted(lst[1:], key=lambda i: nodos[i][4])[:CAPAS - 1]
        capa[cero] = 0
        for k2, i in enumerate(resto):
            capa[i] = k2 + 1
        por_celda[k] = [cero] + resto
    return capa, por_celda


def _tramos(seq, datos):
    i = 0
    while i < len(seq):
        j = i
        while j < len(seq) and seq[j] == seq[i]:
            j += 1
        _varint(j - i, datos)
        datos.append(seq[i])
        i = j


def empacar(red, min_comp=MIN_COMP, caminos=None, fuera=None, pend=None):
    """caminos: {(A, B): 4096 bytes} lo que es camino en cada celda (tools/senderos_caminos.py).
    1.5.8: fuera = índices de nodos que no van (zonas escondidas, cierres); pend = la clase de pendiente de cada nodo."""
    caminos = caminos or {}
    nodos = red["nodos"]
    capa, por_celda = capas_de(red, min_comp, fuera)
    con_interior = bool(nodos) and len(nodos[0]) > 10
    con_area = bool(nodos) and len(nodos[0]) > 11

    def atributo(i):
        v = (pend[i] if pend is not None else 0) & 3
        if con_interior and nodos[i][10]:
            v |= 4
        return v
    vec = {}
    for i, j in red["lados"]:
        if i in capa and j in capa:
            vec.setdefault(i, set()).add(j)
            vec.setdefault(j, set()).add(i)
    # en diagonal: solo si se llega por los dos lados rectos (sin cortar esquinas)
    diag = {}
    for g in capa:
        R, C = global_rc(nodos[g])
        vg = vec.get(g, ())
        for dr, dc in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            for h in por_celda.get((R + dr, C + dc), ()):
                vh = vec.get(h, ())
                e_ok = any(e in vh for e in vg if global_rc(nodos[e]) == (R, C + dc))
                s_ok = any(s in vh for s in vg if global_rc(nodos[s]) == (R + dr, C))
                if e_ok and s_ok:
                    diag.setdefault(g, set()).add(h)
    # (1.5.2) las zonas unidas, con los mismos lados que lee el juego (los de capa a capa que se
    # empacan; las diagonales solo van donde ya se une por los dos lados rectos: no unen más)
    padre = {i: i for i in capa}

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    for i, js in vec.items():
        for j in js:
            a, c = raiz(i), raiz(j)
            if a != c:
                padre[a] = c
    cuenta = {}
    for i in capa:
        r = raiz(i)
        cuenta[r] = cuenta.get(r, 0) + 1
    numero = {r: k + 1 for k, r in enumerate(sorted(cuenta, key=lambda r: (-cuenta[r], r)))}
    zona = {i: numero[raiz(i)] for i in capa}
    pedazos = {}
    for (R, C), lst in por_celda.items():
        A, B = C // M, R // M
        pedazos.setdefault((A, B), []).append((R, C))
    salida = {}
    stats = {"pedazos": 0, "bytes": 0, "extra_nodos": 0, "registros": 0, "zonas": len(numero),
             "pedazos_varias_zonas": 0, "bytes_zonas": 0}
    for (A, B), celdas_ in pedazos.items():
        l0 = [0] * (M * M)
        zc0 = [0] * (M * M)   # zona del nodo de capa 0 de cada celda
        ic0 = [0] * (M * M)   # 1.5.8: y su índice en la red (para sus atributos)
        cortadas = {}         # 1.5.8: {índice en la red: z} de los nodos de más con la altura cortada a ±127
        registros = []
        for (R, C) in celdas_:
            r, c = R - B * M, C - A * M
            cel = r * M + c
            lst = por_celda[(R, C)]
            capas_ = []
            for i in lst:
                n = nodos[i]
                k = capa[i]
                fr = caminos.get((A, B))
                camino = (not n[9]) and fr is not None and fr[cel] >= CAMINO_MIN
                costo = 2 if n[5] else (1 if n[6] else (3 if camino else 0))
                abierta = 1 if (n[7] and len(lst) == 1) else 0
                dirs = []
                for j in list(vec.get(i, ())) + list(diag.get(i, ())):
                    R2, C2 = global_rc(nodos[j])
                    d = DIR_DE.get((R2 - R, C2 - C))
                    if d is not None:
                        dirs.append((d, capa[j]))
                b0 = 0
                extra = []
                for d, kj in dirs:
                    if k == 0 and kj == 0:
                        if d < 4:
                            b0 |= 1 << (4 + d)
                    else:
                        extra.append((d, kj))
                if k == 0:
                    l0[cel] = 1 | (abierta << 1) | (costo << 2) | b0
                    zc0[cel] = zona[i]
                    ic0[cel] = i
                capas_.append((k, n, abierta, costo, extra, zona[i], i))
            capas_.sort(key=lambda t: t[0])
            cero = capas_[0]
            if len(capas_) > 1 or cero[4]:
                registros.append((cel, capas_))
        datos = bytearray([VERSION])
        # tramos: (largo, valor)
        i = 0
        while i < M * M:
            v = l0[i]
            j = i
            while j < M * M and l0[j] == v:
                j += 1
            _varint(j - i, datos)
            datos.append(v)
            i = j
        _varint(len(registros), datos)
        previa = -1
        for cel, capas_ in sorted(registros, key=lambda t: t[0]):
            _varint(cel - previa, datos)
            previa = cel
            cero = capas_[0]
            n_extra = len(capas_) - 1
            con_z = n_extra > 0
            cab = n_extra | ((1 if cero[1][9] else 0) << 3) | ((1 if cero[4] else 0) << 4) | ((1 if con_z else 0) << 5)
            datos.append(cab)
            z0 = int(round(cero[1][4]))
            if con_z:
                zz = max(0, min(65535, z0 + 32768))
                datos += bytes((zz & 0xFF, zz >> 8))
            if cero[4]:
                _lados(cero[4], datos)
            for (k, n, abierta, costo, extra, _zona, _i) in capas_[1:]:
                fl = (abierta << 1) | (costo << 2) | ((1 if n[9] else 0) << 4)
                dz0 = int(round(n[4])) - z0
                if abs(dz0) > 127:
                    cortadas[_i] = int(round(n[4]))  # (1.5.8: va exacta en los atributos)
                dz = max(-127, min(127, dz0)) + 128
                datos.append(fl)
                datos.append(dz)
                _lados(extra, datos)
            stats["extra_nodos"] += n_extra
        stats["registros"] += len(registros)
        # (v5) las zonas del pedazo: la más común primero
        antes = len(datos)
        extras = [t[5] for _, capas_ in sorted(registros, key=lambda t: t[0]) for t in capas_[1:]]
        frec = {}
        for v in [v for v in zc0 if v] + extras:
            frec[v] = frec.get(v, 0) + 1
        zonas_ = sorted(frec, key=lambda v: (-frec[v], v))
        if len(zonas_) > 255:
            raise SystemExit("pedazo %d,%d con más de 255 zonas" % (A, B))
        indice = {v: k for k, v in enumerate(zonas_)}
        _varint(len(zonas_), datos)
        for v in zonas_:
            _varint(v, datos)
        if len(zonas_) > 1:
            stats["pedazos_varias_zonas"] += 1
            for seq in ([indice[zc0[c]] for c in range(M * M) if l0[c]], [indice[v] for v in extras]):
                i = 0
                while i < len(seq):
                    j = i
                    while j < len(seq) and seq[j] == seq[i]:
                        j += 1
                    _varint(j - i, datos)
                    datos.append(seq[i])
                    i = j
        stats["bytes_zonas"] += len(datos) - antes
        # (1.5.8) los atributos, en el mismo orden que las zonas
        antes = len(datos)
        orden = [ic0[c] for c in range(M * M) if l0[c]] +             [t[6] for _, capas_ in sorted(registros, key=lambda t: t[0]) for t in capas_[1:]]
        sabe = 1 | (2 if con_interior else 0) | (4 if con_area else 0) | (8 if cortadas else 0)
        datos.append(MARCA)
        datos.append(sabe)
        _tramos([atributo(i) for i in orden], datos)
        if con_area:
            areas = [nodos[i][11] or 0 for i in orden]
            fa = {}
            for a in areas:
                fa[a] = fa.get(a, 0) + 1
            lista = sorted(fa, key=lambda a: (-fa[a], a))
            if len(lista) > 255:
                raise SystemExit("pedazo %d,%d con más de 255 áreas" % (A, B))
            ia = {a: k for k, a in enumerate(lista)}
            _varint(len(lista), datos)
            for a in lista:
                _varint(a, datos)
            if len(lista) > 1:
                _tramos([ia[a] for a in areas], datos)
        if cortadas:
            pos = [(k, cortadas[i]) for k, i in enumerate(orden) if i in cortadas]
            _varint(len(pos), datos)
            previo = -1
            for k, z in pos:
                _varint(k - previo, datos)
                previo = k
                zz = max(0, min(65535, z + 32768))
                datos += bytes((zz & 0xFF, zz >> 8))
            stats["alturas_exactas"] = stats.get("alturas_exactas", 0) + len(pos)
        stats["bytes_atributos"] = stats.get("bytes_atributos", 0) + len(datos) - antes
        texto = base64.b64encode(bytes(datos)).decode("ascii")
        salida[(A, B)] = texto
        stats["pedazos"] += 1
        stats["bytes"] += len(texto)
    return salida, stats


CABECERA = (
    "-- Alfa - Senderos: el mapa a pie de Alfa (mapa {mapa}). Lo arma tools/senderos.py desde el\n"
    "-- terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu\n"
    "-- personaje). No se edita a mano. Formato: tools/senderos_empacar.py. GPL-3.0.\n"
    "local S = AlfaSenderos if not (S and S.Agregar) then return end\n"
)

# 1.5.7 (H1, rendimiento): cada continente va en franjas de filas de pedazos (533 yd de alto), una
# por paquete a pedido: el juego carga solo la de donde estás y las que una búsqueda pide (antes, el
# continente entero en un cuadro: 24-31 ms y 5 MB). ~1,25 MB por franja: ~6 ms al cargarla.
PARTE_MAX = 1250000


def _linea(salida, A, B):
    return '[%d]="%s",\n' % (B * 64 + A, salida[(A, B)])


def partir(salida, tope=PARTE_MAX):
    """Las franjas de filas (B) de un mapa, parejas: la menor cantidad de franjas de `tope` bytes o
    menos (una fila nunca se parte) y, con esa cantidad, la franja más grande lo más chica posible.
    -> [(fila_desde, fila_hasta, [(A, B), ...]), ...] en orden de fila."""
    filas = {}
    for (A, B) in salida:
        filas.setdefault(B, []).append((A, B))
    orden = sorted(filas)
    tam = [sum(len(_linea(salida, A, B)) for (A, B) in filas[f]) for f in orden]
    total = sum(tam)
    if not orden:
        return []
    n = max(1, -(-total // tope))

    def cortes(limite):
        grupos, actual, suma = [], [], 0
        for i, t in enumerate(tam):
            if actual and suma + t > limite:
                grupos.append(actual)
                actual, suma = [], 0
            actual.append(i)
            suma += t
        if actual:
            grupos.append(actual)
        return grupos
    # (el menor límite con el que caben en n franjas: búsqueda binaria; si ni así cabe en el tope,
    # una franja más)
    while True:
        lo, hi = max(tam), total
        while lo < hi:
            mid = (lo + hi) // 2
            if len(cortes(mid)) <= n:
                hi = mid
            else:
                lo = mid + 1
        if lo <= tope or n >= len(tam):
            break
        n += 1
    out = []
    for g in cortes(lo):
        fs = [orden[i] for i in g]
        claves = [k for f in fs for k in sorted(filas[f], key=lambda k: k[0])]
        out.append((fs[0], fs[-1], claves))
    return out


def escribir(mapa, salida, carpeta, por_archivo=1500000, claves=None, parte=None, partes=None):
    """Los archivos Lua del paquete: Mapa<mapa>_<n>.lua, ~1,5 MB cada uno.
    1.5.7: con `claves` (las de una franja), `parte` (su número) y `partes` (cuántas tiene el mapa),
    un solo archivo Mapa<mapa>_<parte>.lua que le dice a S.Agregar de qué franja es y cuántas hay."""
    os.makedirs(carpeta, exist_ok=True)
    if parte is not None:
        nombre = "Mapa%d_%d.lua" % (mapa, parte)
        with open(os.path.join(carpeta, nombre), "w", encoding="utf-8", newline="\n") as f:
            f.write(CABECERA.format(mapa=mapa))
            f.write("S.Agregar(%d, {\n" % mapa)
            f.writelines(_linea(salida, A, B) for (A, B) in claves)
            f.write("}, %d, %d)\n" % (parte, partes or parte))
        return [nombre]
    archivos = []
    actual, tam, n = [], 0, 1
    for (A, B) in sorted(salida, key=lambda k: (k[1], k[0])):
        linea = _linea(salida, A, B)
        if actual and tam + len(linea) > por_archivo:
            archivos.append(actual)
            actual, tam = [], 0
        actual.append(linea)
        tam += len(linea)
    if actual:
        archivos.append(actual)
    nombres = []
    for k, lineas in enumerate(archivos, 1):
        nombre = "Mapa%d_%d.lua" % (mapa, k)
        with open(os.path.join(carpeta, nombre), "w", encoding="utf-8", newline="\n") as f:
            f.write(CABECERA.format(mapa=mapa))
            f.write("S.Agregar(%d, {\n" % mapa)
            f.writelines(lineas)
            f.write("})\n")
        nombres.append(nombre)
    return nombres


if __name__ == "__main__":
    import sys
    RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for mapa in [int(a) for a in sys.argv[1:]] or [0, 1]:
        with open(os.path.join(RAIZ, "fuentes", "senderos", str(mapa), "red.pkl"), "rb") as f:
            red = pickle.load(f)
        salida, stats = empacar(red)
        print(mapa, stats)
