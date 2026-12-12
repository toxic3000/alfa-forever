"""Las piezas del mapa que el juego tapa hasta que las exploras, de TODAS las zonas (1.7.2, 31).

toxic3000 / La Jauría. GPL-3.0.

«Zonas sin descubrir: Reveladas» solo enseñaba lo que algún personaje de la cuenta ya había pisado: el juego
(C_MapExplorationInfo) no dice nada de lo que falta. La lista completa está en las tablas del juego instalado
(tools/casc.py, solo leer):

    UiMapXMapArt            qué arte usa cada mapa
    WorldMapOverlay         cada pieza de un arte: su ancho, su alto y su lugar
    WorldMapOverlayTile     los archivos que la dibujan (fila, columna y número de archivo)

    python -I tools/revelar.py                      escribe src/Alfa_Mundo/RevelarDatos.lua
    python -I tools/revelar.py --revisar            ¿el archivo sigue igual que el juego instalado? (no escribe)
    python -I tools/revelar.py --cuenta RUTA        compara con las piezas que aprendió una cuenta (su Alfa_Nucleo.lua
                                                    guardado de antes de la 1.7.2; solo lee)

En el paquete solo van números (ids de archivos que el juego de cada jugador ya tiene, anchos, altos y lugares):
ninguna imagen ni ningún nombre. Lo lee src/Alfa_Mundo/Exploracion.lua, un mapa a la vez y solo al hacer falta.
"""
import collections
import os
import pathlib
import re
import struct
import sys

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
RAIZ = AQUI.parent
SALIDA = RAIZ / "src" / "Alfa_Mundo" / "RevelarDatos.lua"

LADO = 256        # lo que mide cada archivo de una pieza (los de la orilla, menos)
LADO_MIN = 32     # ningún archivo de este cliente es más chico (se comprueba con todos: medidas())
# WorldMapOverlay: [id, arte, ancho, alto, x, y, recuadro del ratón (4), condición, banderas, áreas (4), relación]
ARTE, ANCHO, ALTO, X, Y, CONDICION, BANDERAS = 1, 2, 3, 4, 5, 10, 11
# Las banderas que se han visto en este cliente: todas las piezas se pintan igual (C_MapExplorationInfo da
# isShownByMouseOver e isDrawOnTopLayer en falso en las 179 que aprendió la cuenta de Toxic, con 0 y con 4).
# Si una versión trae otra, aquí se detiene: hay que ver en el juego qué hace.
BANDERAS_CONOCIDAS = {0, 4}


class Raro(SystemExit):
    pass


def lado_archivo(n: int) -> int:
    """Lo que mide de verdad el archivo de un trozo de n puntos: la potencia de 2 que lo cubre."""
    f = LADO_MIN
    while f < n:
        f *= 2
    return f


def trozos(w: int, h: int) -> list:
    """[(fila, columna, ancho, alto)] de una pieza, como los pone el juego."""
    cols, filas = -(-w // LADO), -(-h // LADO)
    return [(f, c, LADO if c < cols - 1 else w - LADO * (cols - 1), LADO if f < filas - 1 else h - LADO * (filas - 1))
            for f in range(filas) for c in range(cols)]


def leer(c) -> tuple:
    """-> ({mapa: (arte, [(ancho, alto, x, y, [archivos])])}, piezas sin dibujo que se saltaron)"""
    import casc
    artes = casc.tabla_completa(c, "UiMapXMapArt")
    piezas = casc.tabla_completa(c, "WorldMapOverlay")
    archivos = casc.tabla_completa(c, "WorldMapOverlayTile")
    de_mapa = collections.defaultdict(list)
    for fase, arte, mapa in artes.values():
        de_mapa[mapa].append((fase, arte))
    de_pieza = collections.defaultdict(list)
    for fila, col, capa, archivo, pieza in archivos.values():
        de_pieza[pieza].append((capa, fila, col, archivo))
    de_arte = collections.defaultdict(list)
    for p in piezas.values():
        de_arte[p[ARTE]].append(p)
    out, saltadas = {}, 0
    for mapa in sorted(de_mapa):
        if len(de_mapa[mapa]) != 1 or de_mapa[mapa][0][0]:
            raise Raro("el mapa %d tiene varias versiones de su arte (%s): hay que decidir cuál se enseña" % (mapa, de_mapa[mapa]))
        arte = de_mapa[mapa][0][1]
        lista = []
        for p in de_arte.get(arte, ()):
            suyos = sorted(de_pieza.get(p[0], ()))
            if p[CONDICION] or p[BANDERAS] not in BANDERAS_CONOCIDAS:
                raise Raro("la pieza %d (mapa %d) trae una condición o banderas que no se conocen: %s" % (p[0], mapa, p))
            if not p[ANCHO] or not p[ALTO] or not suyos:
                saltadas += 1  # (solo un recuadro para el ratón: nada que pintar)
                continue
            if [(f, k) for _, f, k, _ in suyos] != [(f, k) for f, k, _, _ in trozos(p[ANCHO], p[ALTO])] or any(s[0] for s in suyos):
                raise Raro("la pieza %d (mapa %d) no trae los archivos que pide su tamaño: %s %s" % (p[0], mapa, p, suyos))
            lista.append((p[ANCHO], p[ALTO], p[X], p[Y], [s[3] for s in suyos]))
        if lista:
            lista.sort(key=lambda q: "%d:%d:%d:%d" % q[:4])
            if len({q[:4] for q in lista}) != len(lista):
                raise Raro("el mapa %d tiene dos piezas del mismo tamaño en el mismo lugar" % mapa)
            out[mapa] = (arte, lista)
    return out, saltadas


def medidas(c, datos) -> list:
    """Los archivos cuya medida de verdad no es la que supone Exploracion.lua (Ex.Mosaicos)."""
    mal = []
    for mapa, (_, lista) in datos.items():
        for w, h, _, _, ids in lista:
            for (_, _, an, al), fid in zip(trozos(w, h), ids):
                cab = c._cabeza(fid, 32)
                if not cab or cab[:4] != b"BLP2":
                    mal.append((mapa, fid, "no se pudo leer"))
                elif struct.unpack_from("<II", cab, 12) != (lado_archivo(an), lado_archivo(al)):
                    mal.append((mapa, fid, (an, al), struct.unpack_from("<II", cab, 12)))
    return mal


def en_texto(datos, version: str) -> str:
    n = sum(len(l) for _, l in datos.values())
    na = sum(len(q[4]) for _, l in datos.values() for q in l)
    s = [
        "-- Alfa - Mundo: las piezas del mapa de cada zona (datos). toxic3000 / La Jauría. GPL-3.0.",
        "-- GENERADO por tools/revelar.py (1.7.2) del juego instalado: %d piezas de %d mapas (%d archivos)." % (n, len(datos), na),
        "-- Solo números: el tamaño y el lugar de cada pieza y los archivos del propio juego que la dibujan.",
        "-- No se edita a mano. Cómo se lee: Exploracion.lua (un mapa a la vez, solo al hacer falta).",
        "--",
        "-- M.PIEZAS[uiMapID] = \"arte;ancho,alto,x,y,archivo;...\"",
        "--   arte     el uiMapArtID del que salieron: si el juego ya usa otro (C_Map.GetMapArtID), no se usan",
        "--   archivo  el primero; los demás de la pieza son los que le siguen. Si no son seguidos, van todos",
        "local _, M = ...",
        "",
        "M.PIEZAS_JUEGO = \"%s\"" % version,
        "M.PIEZAS = {",
    ]
    for mapa, (arte, lista) in sorted(datos.items()):
        partes = []
        for w, h, x, y, ids in lista:
            seguidos = ids == list(range(ids[0], ids[0] + len(ids)))
            partes.append(",".join(map(str, [w, h, x, y] + (ids[:1] if seguidos else ids))))
        s.append("\t[%d] = \"%d;%s\"," % (mapa, arte, ";".join(partes)))
    s.append("}")
    return "\n".join(s) + "\n"


def de_texto(texto: str) -> dict:
    """Al revés de en_texto (para comparar sin importar el orden ni la versión)."""
    out = {}
    for mapa, cuerpo in re.findall(r'^\t\[(\d+)\] = "([^"]+)",$', texto, re.M):
        arte, *partes = cuerpo.split(";")
        lista = set()
        for p in partes:
            w, h, x, y, *ids = map(int, p.split(","))
            if len(ids) == 1:
                ids = list(range(ids[0], ids[0] + len(trozos(w, h))))
            lista.add((w, h, x, y, tuple(ids)))
        out[int(mapa)] = (int(arte), lista)
    return out


def diferencias(antes: dict, ahora: dict) -> list:
    out = []
    for mapa in sorted(set(antes) | set(ahora)):
        a, b = antes.get(mapa), ahora.get(mapa)
        if a is None or b is None:
            out.append("mapa %d: %s" % (mapa, "nuevo" if a is None else "ya no está"))
            continue
        if a[0] != b[0]:
            out.append("mapa %d: cambió de arte (%d -> %d)" % (mapa, a[0], b[0]))
        for q in sorted(a[1] - b[1]):
            out.append("mapa %d: ya no está la pieza %s" % (mapa, q))
        for q in sorted(b[1] - a[1]):
            out.append("mapa %d: pieza nueva %s" % (mapa, q))
    return out


def de_cuenta(ruta: str) -> dict:
    """Lo que aprendió una cuenta (AlfaNucleoDB.mundo.piezas, hasta la 1.7.1) -> {mapa: {pieza}}"""
    out, mapa = {}, None
    with open(ruta, encoding="utf-8", errors="replace") as f:
        dentro = False
        for l in f:
            l = l.strip()
            if not dentro:
                dentro = l == '["piezas"] = {'
                continue
            m = re.match(r"\[(\d+)\] = \{", l)
            if m:
                mapa = int(m.group(1))
                out[mapa] = set()
            elif l.startswith("}"):
                if mapa is None:
                    break
                mapa = None
            else:
                m = re.match(r'\["[\d:-]+"\] = "([\d,-]+)"', l)
                if m and mapa is not None:
                    v = list(map(int, m.group(1).split(",")))
                    out[mapa].add((v[0], v[1], v[2], v[3], v[4], tuple(v[5:])))
    return out


def main() -> int:
    args = sys.argv[1:]
    from casc import Casc, JUEGO
    if not os.path.isdir(os.path.join(JUEGO, "Data")):
        print("REVELAR: sin el juego instalado no hay con qué comparar")
        return 0 if "--revisar" in args else 1
    c = Casc()
    datos, saltadas = leer(c)
    texto = en_texto(datos, c.version)
    n = sum(len(l) for _, l in datos.values())
    if "--cuenta" in args:
        mias = de_cuenta(args[args.index("--cuenta") + 1])
        bien = mal = 0
        for mapa, ps in sorted(mias.items()):
            juego = {(w, h, x, y, 0, tuple(ids)) for w, h, x, y, ids in datos.get(mapa, (0, []))[1]}
            bien += len(ps & juego)
            for p in sorted(ps - juego):
                mal += 1
                print("  el mapa %d aprendió una pieza que no está en las tablas: %s" % (mapa, p))
        print("REVELAR: de %d piezas que aprendió la cuenta en %d mapas, %d iguales (tamaño, lugar y archivos) y %d no" % (bien + mal, len(mias), bien, mal))
        return 1 if mal else 0
    raros = medidas(c, datos)
    for r in raros[:20]:
        print("  archivo con otra medida:", r)
    if "--revisar" in args:
        antes = SALIDA.read_text(encoding="utf-8") if SALIDA.exists() else ""
        dif = diferencias(de_texto(antes), de_texto(texto))
        for d in dif[:40]:
            print("  ", d)
        print("REVELAR: %d piezas de %d mapas en el juego %s; %d diferencias con %s, %d archivos con otra medida" % (
            n, len(datos), c.version, len(dif), SALIDA.name, len(raros)))
        return 1 if dif or raros else 0
    if raros:
        print("REVELAR: hay archivos con otra medida: se verían deformes. No se escribió nada.")
        return 1
    SALIDA.write_bytes(texto.encode("utf-8"))
    print("REVELAR: %d piezas de %d mapas (juego %s), %.1f KB en %s; %d sin dibujo, fuera" % (
        n, len(datos), c.version, len(texto.encode("utf-8")) / 1024, SALIDA.relative_to(RAIZ), saltadas))
    return 0


if __name__ == "__main__":
    sys.exit(main())
