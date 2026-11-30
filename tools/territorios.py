"""Alfa - Mundo: las máscaras del territorio de cada zona, de los mapas que Alfa midió (1.5.0).

Uso (después de /alfa mapas en el juego y `.venv/Scripts/python -I tools/mapas.py`):
  python -I tools/territorios.py          escribe src/Alfa_Mundo/Media/Territorios/<zona>.tga
                                          y src/Alfa_Mundo/Territorios.lua (la lista)
  python -I tools/territorios.py --ver    solo dice qué haría
  python -I tools/territorios.py --medir [carpeta]   costuras y escalones de las máscaras
                                          (de fábrica, las de Media/Territorios)

El arte base de una zona es un rectángulo que se encima con sus vecinas. Para
pintarlo solo sobre su tierra («Más detalle al acercar el mapa», Lienzo.lua) hace
falta su forma: aquí sale de la rejilla que mide Alfa en el juego (tools/mapas.json:
de cada continente, qué zona dice el juego en cada una de sus 400 x 400 casillas;
C_Map.GetMapInfoAtPosition). Por zona (1.5.0, segunda ronda): la forma lisa de sus
casillas (forma: la rejilla suavizada y cortada un poco por fuera de su tierra, sin
escalones), difuminada en la orilla (BORDE) y desvanecida contra el borde de su
rectángulo donde del otro lado hay mar (orilla_rect: sin líneas rectas contra el agua).
`--medir` dice cuánta tierra queda a medias (costuras) y qué parte de la orilla va en
escalones. Blanco con alfa (y el mismo valor en el color). Todo es obra de Alfa: ni arte del
juego ni de nadie, solo lo que el juego contestó.

Las ciudades no van: su mapa se pinta con una orilla redonda propia
(Media/Borde/borde-ciudad.tga, tools/bordes.py).
Sin tools/mapas.json la lista queda vacía y el mapa de Alfa dibuja el arte de
siempre (el del continente entre zona y zona).
"""
from __future__ import annotations

import json
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
MAPAS = RAIZ / "tools" / "mapas.json"
DESTINO = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Territorios"
LISTA = RAIZ / "src" / "Alfa_Mundo" / "Territorios.lua"
REJILLA = RAIZ / "src" / "Alfa_Mundo" / "RejillaDatos.lua"
LADO = 256      # texeles de cada máscara
BORDE = 3.0     # texeles de difuminado (desenfoque de la orilla)
UMBRAL = 0.22   # dónde se corta la rejilla suavizada (forma): < 0,5 ensancha la tierra
SUAVE = 2.8     # casillas de la rejilla que se suaviza la orilla (forma)
SUPER = 4       # la forma se dibuja a SUPER x LADO y se reduce (antialias)
ORILLA = 18     # texeles en que la máscara se desvanece contra el borde de su rectángulo
TIERRA = 0.27   # hasta dónde es «tierra de la zona» (forma): contra el borde no se desvanece
CONTINENTE, ZONA = 2, 3
# Las ciudades no llevan máscara (Lienzo.lua las pinta con su orilla redonda antes de mirarla).
# Las seis capitales, por su uiMapID del cliente clásico (los números del juego, no datos de nadie):
# Ventormenta 1453, Orgrimmar 1454, Forjaz 1455, Cima del Trueno 1456, Darnassus 1457 y
# Entrañas 1458. Además, todo mapa que tools/mapas.json marque `ciudad = true` (el juego lo dice
# con C_Map.IsCityMap al medir con /alfa mapas): así salen solas las ciudades propias de Forever.
CIUDADES = {1453, 1454, 1455, 1456, 1457, 1458}
CABECERA = ("-- Alfa - Mundo: armado por tools/territorios.py con los mapas que Alfa midió en el juego\n"
            "-- (/alfa mapas). No se edita a mano. Las zonas con máscara de su territorio\n"
            "-- (Media/Territorios/<zona>.tga) para «Más detalle al acercar el mapa» (Lienzo.lua).\n"
            "local _, M = ...\n")


def filas_de(texto: str, lado: int) -> list:
    """Una fila «zona*veces,...» -> lista de lado zonas."""
    out = []
    for parte in texto.split(","):
        if "*" in parte:
            z, n = parte.split("*")
            out.extend([int(z)] * int(n))
    return (out + [0] * lado)[:lado]


def huerfanas_de(grid, lado: int, rects: dict) -> list:
    """(1.5.0, tercera ronda) Las casillas de tierra que el arte de su propia zona no cubre:
    las de una zona fuera de su rectángulo (el juego da a cada zona un área un poco más
    grande que su dibujo), las de una ciudad (su mapa solo sale muy de cerca) y las de un
    mapa sin máscara. Sin dueño, ahí se veía el agua (en el banco fiel, un tercio de la
    tierra alrededor de Elwynn). Se las queda cada zona cuyo rectángulo las cubre (forma).
    rects: zona -> (gx0, gx1, gy0, gy1) en casillas. -> lista de filas de bool."""
    out = []
    for gy in range(lado):
        fila, o = grid[gy], []
        for gx in range(lado):
            v = fila[gx]
            r = rects.get(v)
            o.append(v != 0 and (r is None or not (r[0] <= gx + 0.5 < r[1] and r[2] <= gy + 0.5 < r[3])))
        out.append(o)
    return out


def forma(grid, lado: int, z: int, x0: float, x1: float, y0: float, y1: float, umbral: float = None, huerfanas=None):
    """La tierra de la zona `z` en su rectángulo (x0..x1, y0..y1 del continente), a
    LADO x LADO, con la orilla lisa y sin dientes, un poco más ancha que su tierra
    (umbral: dónde se corta; de fábrica UMBRAL). -> imagen «L» (0/255 con antialias) o
    None si casi nada es suyo.

    1.5.0 (mapa, segunda ronda): la rejilla del juego es gruesa (400 x 400 por
    continente: una casilla son 3 a 8 texeles de la máscara) y copiarla tal cual dejaba
    la orilla en escalones. Aquí la forma es la curva de nivel 0,5 de la rejilla
    suavizada (gaussiana de SUAVE casillas), dibujada a SUPER veces y reducida: como
    trazar el contorno y suavizarlo, pero sin perder islas ni huecos. Dos vecinas suman
    1 en su frontera (sus curvas de 0,5 caen en la misma línea); cortando en UMBRAL
    (0,22) cada una pasa un poco la frontera, también donde se juntan tres, y se
    cosen sin hueco. El ensanche es redondo: no vuelve a hacer esquinas."""
    from PIL import Image, ImageFilter
    gx0, gx1, gy0, gy1 = x0 * lado, x1 * lado, y0 * lado, y1 * lado
    sigma = SUAVE  # en casillas
    pad = int(sigma * 3) + 2
    ix0, iy0 = int(gx0) - pad, int(gy0) - pad
    ix1, iy1 = int(gx1 + 0.999) + pad, int(gy1 + 0.999) + pad
    cw, ch = ix1 - ix0, iy1 - iy0
    datos, suyas = [], 0
    for gy in range(iy0, iy1):
        fila = grid[gy] if 0 <= gy < lado else None
        for gx in range(ix0, ix1):
            si = fila is not None and 0 <= gx < lado and fila[gx] == z
            adentro = gx0 <= gx + 0.5 < gx1 and gy0 <= gy + 0.5 < gy1
            if si and adentro:
                suyas += 1
            # la tierra sin dueño dentro de su rectángulo (huerfanas_de) también es suya
            if not si and adentro and huerfanas is not None and 0 <= gy < lado and 0 <= gx < lado and huerfanas[gy][gx]:
                si = True
            datos.append(255 if si else 0)
    if suyas < (gx1 - gx0) * (gy1 - gy0) * 0.05:
        return None
    celdas = Image.new("L", (cw, ch), 0)
    celdas.putdata(datos)
    # Texeles finos por casilla: la zona entera queda a ~SUPER x LADO.
    s = max(2, min(64, round(SUPER * LADO / max(1.0, min(gx1 - gx0, gy1 - gy0)))))
    fino = celdas.resize((cw * s, ch * s), Image.BILINEAR)
    fino = fino.filter(ImageFilter.GaussianBlur(sigma * s))
    corte = int((UMBRAL if umbral is None else umbral) * 255)
    fino = fino.point(lambda v: 255 if v >= corte else 0)
    caja = ((gx0 - ix0) * s, (gy0 - iy0) * s, (gx1 - ix0) * s, (gy1 - iy0) * s)
    return fino.resize((LADO, LADO), Image.BOX, box=caja)


def orilla_rect(grid, lado: int, z: int, x0: float, x1: float, y0: float, y1: float):
    """Una máscara que se desvanece en las ORILLA texeles de cada lado del rectángulo de
    la zona, solo donde del otro lado no sigue la tierra de otra zona (el mar, en la
    rejilla un 0). Ahí el arte de la zona termina: sin esto, se veía una línea recta
    contra el agua de Alfa. Donde sigue otra zona no se desvanece (la vecina se encima y
    no queda costura)."""
    from PIL import Image, ImageFilter
    gx0, gx1, gy0, gy1 = x0 * lado, x1 * lado, y0 * lado, y1 * lado

    def tierra(gx, gy):
        gx, gy = int(gx), int(gy)
        if not (0 <= gx < lado and 0 <= gy < lado):
            return False
        v = grid[gy][gx]
        return v != 0  # (tierra de otra zona o suya sin dibujo: la cubre otra, huerfanas_de)

    def sigue(fuera):
        # fuera(t) -> las casillas (x, y) de 1 a 3 más allá del borde, en t (0..1) a lo largo
        linea = Image.new("L", (LADO, 1))
        px = linea.load()
        for i in range(LADO):
            px[i, 0] = 255 if any(tierra(*c) for c in fuera((i + 0.5) / LADO)) else 0
        linea = linea.filter(ImageFilter.BoxBlur(ORILLA))
        return [px_ / 255 for px_ in linea.getdata()]

    izq = sigue(lambda t: [(gx0 - k, gy0 + t * (gy1 - gy0)) for k in (1, 2, 3)])
    der = sigue(lambda t: [(gx1 + k - 1, gy0 + t * (gy1 - gy0)) for k in (1, 2, 3)])
    arr = sigue(lambda t: [(gx0 + t * (gx1 - gx0), gy0 - k) for k in (1, 2, 3)])
    aba = sigue(lambda t: [(gx0 + t * (gx1 - gx0), gy1 + k - 1) for k in (1, 2, 3)])

    def suave(d):
        t = max(0.0, min(1.0, d / ORILLA))
        return t * t * (3 - 2 * t)

    im = Image.new("L", (LADO, LADO))
    px = im.load()
    for j in range(LADO):
        for i in range(LADO):
            f = 1.0
            f *= izq[j] + (1 - izq[j]) * suave(i + 0.5)
            f *= der[j] + (1 - der[j]) * suave(LADO - i - 0.5)
            f *= arr[i] + (1 - arr[i]) * suave(j + 0.5)
            f *= aba[i] + (1 - aba[i]) * suave(LADO - j - 0.5)
            px[i, j] = round(255 * f)
    return im


def medir(carpeta: pathlib.Path, d: dict) -> tuple:
    """-> (área a medias, total, dientes, orilla, costuras, total adentro): cuánta del área de las zonas queda con
    menos de 0,9 de arte (todas las máscaras juntas, en una de cada 2 casillas de la
    rejilla; y solo tierra adentro, sin mar cerca: las costuras) y qué parte de la orilla
    (alfa 0,25 a 0,75, lejos del borde del rectángulo) va recta en un eje (a menos de 5
    grados de horizontal o vertical: los escalones). Una elipse lisa da ~11 %; la rejilla
    copiada tal cual (hasta la 1.5.0, primera ronda), ~75 %."""
    from PIL import Image
    import math
    marcos = {int(k): v for k, v in d["marcos"].items()}
    lado = int(d.get("lado") or 400)
    ids = [int(p.stem) for p in carpeta.glob("*.tga") if p.stem.isdigit()]
    alfas = {z: Image.open(carpeta / f"{z}.tga").split()[3] for z in ids}
    malas = total = malas_d = total_d = 0
    for cont, filas in (d.get("rejilla") or {}).items():
        mc = marcos.get(int(cont))
        if not mc:
            continue
        grid = [filas_de(filas[j] if j < len(filas) else "", lado) for j in range(lado)]
        ac, alc = mc["left"] - mc["right"], mc["top"] - mc["bottom"]
        mas = []
        for z in ids:
            m = marcos.get(z)
            if not m or m.get("padre") != int(cont):
                continue
            mas.append(((mc["left"] - m["left"]) / ac, (mc["left"] - m["right"]) / ac,
                        (mc["top"] - m["top"]) / alc, (mc["top"] - m["bottom"]) / alc, alfas[z].load()))
        for gy in range(0, lado, 2):
            for gx in range(0, lado, 2):
                if grid[gy][gx] not in alfas:
                    continue
                u, v = (gx + 0.5) / lado, (gy + 0.5) / lado
                vacio = 1.0
                for x0, x1, y0, y1, px in mas:
                    if x0 <= u < x1 and y0 <= v < y1:
                        vacio *= 1 - px[min(LADO - 1, int((u - x0) / (x1 - x0) * LADO)), min(LADO - 1, int((v - y0) / (y1 - y0) * LADO))] / 255
                total += 1
                malas += (1 - vacio) < 0.9
                # tierra adentro: sin mar (0) a 4 casillas; ahí un hueco es una costura
                adentro = all(0 <= gy + dy < lado and 0 <= gx + dx < lado and grid[gy + dy][gx + dx] != 0
                              for dy in (-4, 0, 4) for dx in (-4, 0, 4))
                if adentro:
                    total_d += 1
                    malas_d += (1 - vacio) < 0.9
    dientes = orilla = 0
    # (sin la franja del borde del rectángulo: ahí el desvanecido contra el mar va recto a
    # propósito, suave, y no es un escalón de la rejilla)
    m = int(ORILLA + BORDE) + 2
    for z, im in alfas.items():
        px = im.load()
        for j in range(m, LADO - m):
            for i in range(m, LADO - m):
                a = px[i, j]
                if not 64 <= a <= 191:
                    continue
                dx = px[i + 1, j] - px[i - 1, j]
                dy = px[i, j + 1] - px[i, j - 1]
                if dx == 0 and dy == 0:
                    continue
                ang = math.degrees(math.atan2(abs(dy), abs(dx)))
                orilla += 1
                dientes += ang < 5 or ang > 85
    return malas, total, dientes, orilla, malas_d, total_d


def escribir_rejilla(d: dict, marcos: dict, rejillas: dict) -> None:
    """(1.5.0, paridad) La rejilla de cada continente del mapa del mundo, tal como la midió
    /alfa mapas (filas «zona*veces,...»), para Geo.Cadena (Datos.lua) cuando el juego no
    contesta qué zona hay en un punto. Solo números (~27 KB)."""
    lado = int(d.get("lado") or 400)
    partes = []
    for cont in sorted(rejillas):
        m = marcos.get(cont) or {}
        filas = rejillas[cont]
        if m.get("tipo") != CONTINENTE or m.get("padre") != 947 or not any(any(c != "0" for c in f.replace("*", ",").split(",")[::2]) for f in filas):
            continue
        cuerpo = ",\n".join('\t\t"' + f + '"' for f in filas)
        partes.append(f"\t[{cont}] = {{ lado = {lado},\n{cuerpo},\n\t}}")
    cabecera = ("-- Alfa - Mundo: armado por tools/territorios.py con los mapas que Alfa midió en el juego\n"
                "-- (/alfa mapas). No se edita a mano. La rejilla de zonas de cada continente (qué zona\n"
                "-- contestó el juego en cada casilla), para Geo.Cadena (Datos.lua). Solo números.\n"
                "local _, M = ...\n")
    texto = cabecera + "M.REJILLA = {\n" + ",\n".join(partes) + ",\n}\n"
    REJILLA.write_bytes(texto.encode("utf-8"))


def escribir_lista(ids) -> None:
    cuerpo = ", ".join(str(i) for i in sorted(ids))
    LISTA.write_bytes((CABECERA + "M.TERRITORIOS = { " + cuerpo + (" " if cuerpo else "") + "}\n").encode("utf-8"))


def main() -> int:
    ver = "--ver" in sys.argv
    if not MAPAS.exists():
        print("Falta tools/mapas.json: en el juego escribe /alfa mapas, sal (o /reload) y corre "
              ".venv/Scripts/python -I tools/mapas.py. La lista queda vacía (el mapa sigue completo).")
        if not ver and not LISTA.exists():
            escribir_lista([])
        return 1
    from PIL import Image, ImageChops, ImageFilter
    d = json.loads(MAPAS.read_text(encoding="utf-8"))
    if "--medir" in sys.argv:
        resto = sys.argv[sys.argv.index("--medir") + 1:]
        carpeta = pathlib.Path(resto[0]) if resto else DESTINO
        malas, total, dientes, orilla, malas_d, total_d = medir(carpeta, d)
        print(f"costuras (tierra adentro, sin mar a 4 casillas, < 0,9 de arte): {malas_d} de {total_d} ({100 * malas_d / max(1, total_d):.1f} %)")
        print(f"área de las zonas a medias (con su agua de la costa, < 0,9 de arte): {malas} de {total} ({100 * malas / max(1, total):.1f} %)")
        print(f"orilla en escalones (a menos de 5 grados de un eje): {dientes} de {orilla} ({100 * dientes / max(1, orilla):.1f} %)")
        return 0
    marcos = {int(k): v for k, v in d["marcos"].items()}
    rejillas = {int(k): v for k, v in (d.get("rejilla") or {}).items()}
    lado = int(d.get("lado") or 400)
    hechas = []
    for cont, filas in rejillas.items():
        mc = marcos.get(cont)
        if not mc:
            continue
        grid = [filas_de(filas[j] if j < len(filas) else "", lado) for j in range(lado)]
        ancho_c, alto_c = mc["left"] - mc["right"], mc["top"] - mc["bottom"]
        # El rectángulo (en casillas) de cada zona con máscara de este continente, para saber
        # qué tierra queda sin dueño (huerfanas_de).
        rects = {}
        for z, m in marcos.items():
            if m.get("tipo") == ZONA and m.get("padre") == cont and m.get("c") == mc.get("c") and z not in CIUDADES and m.get("ciudad") is not True:
                rx0, rx1 = (mc["left"] - m["left"]) / ancho_c, (mc["left"] - m["right"]) / ancho_c
                ry0, ry1 = (mc["top"] - m["top"]) / alto_c, (mc["top"] - m["bottom"]) / alto_c
                rects[z] = (rx0 * lado, rx1 * lado, ry0 * lado, ry1 * lado)
        huerfanas = huerfanas_de(grid, lado, rects)
        for z, m in marcos.items():
            if m.get("tipo") != ZONA or m.get("padre") != cont or m.get("c") != mc.get("c"):
                continue
            if z in CIUDADES or m.get("ciudad") is True:
                continue
            # El rectángulo de la zona en el continente (0..1).
            x0, x1 = (mc["left"] - m["left"]) / ancho_c, (mc["left"] - m["right"]) / ancho_c
            y0, y1 = (mc["top"] - m["top"]) / alto_c, (mc["top"] - m["bottom"]) / alto_c
            if not (0 <= x0 < x1 <= 1.001 and 0 <= y0 < y1 <= 1.001):
                continue
            im = forma(grid, lado, z, x0, x1, y0, y1, huerfanas=huerfanas)
            if im is None:
                continue  # casi nada suyo (una ciudad, un mapa raro): sin máscara
            # 1.5.0 (mapa): la orilla ya viene ensanchada (forma corta la rejilla suavizada
            # en UMBRAL, menos de la mitad): cada zona pasa un poco su frontera y se funde
            # sobre la de al lado. Sin eso, en la frontera las dos vecinas quedaban a medias
            # (~50 % cada una) y entre zona y zona se veía el fondo: costuras oscuras.
            im = im.filter(ImageFilter.GaussianBlur(BORDE))
            # Contra el borde del rectángulo, donde del otro lado no hay otra zona (el mar),
            # el arte se desvanece: el área de una zona incluye el agua de su costa y ahí el
            # dibujo del juego termina en una línea recta. Lo que es tierra de la zona (cortada
            # en TIERRA, apenas ensanchada) no se desvanece: ahí nadie más la dibuja.
            suya = forma(grid, lado, z, x0, x1, y0, y1, TIERRA, huerfanas).filter(ImageFilter.GaussianBlur(BORDE))
            im = ImageChops.lighter(ImageChops.multiply(im, orilla_rect(grid, lado, z, x0, x1, y0, y1)), ImageChops.darker(im, suya))
            hechas.append(z)
            if not ver:
                DESTINO.mkdir(parents=True, exist_ok=True)
                rgba = Image.merge("RGBA", (im, im, im, im))
                rgba.save(DESTINO / f"{z}.tga")
    print(f"{len(hechas)} zonas con su máscara de territorio")
    if not ver and DESTINO.is_dir():
        for viejo in DESTINO.glob("*.tga"):
            if viejo.stem.isdigit() and int(viejo.stem) not in hechas:
                viejo.unlink()
                print(f"Quitada {viejo.name} (ya no lleva máscara)")
    if not ver:
        escribir_lista(hechas)
        escribir_rejilla(d, marcos, rejillas)
        print(f"Escrito {LISTA.relative_to(RAIZ).as_posix()}, {REJILLA.relative_to(RAIZ).as_posix()} y {DESTINO.relative_to(RAIZ).as_posix()}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
