"""Alfa - Mundo: las máscaras que funden las orillas del mapa de Alfa con lo de abajo.

  borde-continente.tga  el arte de un continente (1.2.2): su rectángulo trae su
                        propio mar y, al acercar, se pegaba sobre el mapa del
                        mundo con la orilla recta. Se funde por los cuatro lados,
                        angosto (casi todo su borde es mar).
  fondo-mar.tga         (1.5.0) el agua del mapa de Alfa de cerca, donde ninguna
                        zona dibuja: a color (la paleta de Alfa), se repite.
  borde-ciudad.tga      (1.5.0) el mapa de una ciudad sobre su zona: un óvalo
                        suave, lleno en el centro y que se desvanece hacia sus
                        cuatro lados (antes, una textura de otro addon).
  borde-<n>.tga         (1.2.1; de vuelta en la 1.5.0 con el terreno) un mosaico
                        del minimapa que da a un hueco (no hay mosaico al lado)
                        se funde hacia ese lado: n es la suma de los lados que dan
                        a un hueco (N = 1, E = 2, S = 4, O = 8), del 1 al 15.
                        Lienzo.lua (Lz.Bordes) elige cuál. 1.5.0: más ancho y con
                        una curva más suave (abajo está el agua de Alfa, no el arte
                        del juego), y la esquina entre dos lados abiertos redonda
                        (antes, en punta). 1.5.8: muestreada de orilla a orilla
                        (ver «De orilla a orilla»).

Blanco con alfa (y el mismo valor en el color, por si el cliente lee otro
canal). Lienzo.lua las usa como máscara (CLAMPTOBLACKADDITIVE).

Y (1.5.0) los trazos de tu camino en el mapa de Alfa (Trayecto.lua), en
Media/Ruta/: punto.tga (un punto suave), aro.tga (el aro del destino) y
linea-suave.tga (el contorno difuminado de una línea, a lo ancho).

    python -I tools/bordes.py

La costa del terreno (1.5.8, «mira cómo se ve el borde»)
--------------------------------------------------------
El minimapa del juego pinta el mar hondo casi negro (el canal más claro en 4-7) y el
agua de la orilla como el fondo del mar oscurecido. Un 28 % de los mosaicos de los dos
continentes es puro mar negro, y los de la costa traen su mar negro hasta su orilla: sobre
el agua de Alfa se veían como bloques negros en escalones de 533 yardas. Aquí, con los
mosaicos del juego instalado (tools/casc.py; Alfa no guarda las imágenes, solo dónde hay mar):

  - mar abierto: un mosaico cuya máscara no pasa de COSTA_NADA no se carga (ahí ya se ve el
    agua de Alfa; menos texturas al abrir y mover el mapa);
  - costa: una máscara de COSTA_LADO x COSTA_LADO por mosaico, Media/Costa/<mapa>_<col>_<fila>.tga:
    opaca en la tierra, transparente en el mar hondo y a medias en el agua de la orilla (el
    canal más claro de COSTA_OSCURO a COSTA_CLARO, con la curva de Perlin). El fondo del agua
    solo se ve cerca de la tierra (COSTA_CERCA ± COSTA_DIFUSO, mirando también a sus ocho
    vecinos): el minimapa pinta a veces un fondo claro hasta la orilla de un mosaico cuyo vecino
    es mar negro, y eso dejaba una raya recta de 533 yardas en el agua. La tierra se ensancha
    COSTA_TIERRA píxeles antes de achicar (la orilla nunca se come la tierra), y los lados que
    dan a un hueco, a un mosaico de mar abierto o a uno fuera del rectángulo del continente (que
    Lienzo.lua recorta) se funden en ANCHO_COSTA;
  - tierra: la máscara de siempre (borde-<n>.tga, si da a un hueco).
Lo escribe en src/Alfa_Mundo/CostaDatos.lua (M.COSTA, con el fileID de cada mosaico: si el
cliente cambia un mosaico, ese se pinta como antes) y deja en fuentes/terreno (fuera de git) una
vista de cada mosaico para el banco (<fileID>.jpg; render.py la usa si está) y su canal más claro
(claro/<fileID>.png: la siguiente vez no se lee el juego).

    python -I tools/bordes.py costa       (la primera vez lee el juego instalado, ~3 min)
    python -I tools/bordes.py --revisar   (sin el juego: CostaDatos.lua, TerrenoDatos.lua y
                                           las máscaras de acuerdo)
    python -I tools/bordes.py --revisar --vistas   (además, con las vistas de `costa`: ningún mar
                                           hondo a la vista y ninguna tierra a medias)

De orilla a orilla (1.5.8): con CLAMPTOBLACKADDITIVE, el filtro mezcla con negro la última
mitad de texel de una máscara: estirada sobre un mosaico, su orilla quedaba a medias (una raya
donde dos mosaicos con máscara se tocan, a 4-8 píxeles de cerca). Las máscaras del terreno se
muestrean con el texel i en i / (lado - 1) del mosaico (la orilla en el centro del primer y del
último texel) y Lienzo.lua las coloca medio texel más allá de cada lado (Lz.RectMascara).
"""
import io
import math
import pathlib
import re
import sys

from PIL import Image, ImageChops, ImageFilter

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Borde"
RUTA = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Ruta"
COSTA = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Costa"
COSTA_DATOS = RAIZ / "src" / "Alfa_Mundo" / "CostaDatos.lua"
VISTAS = RAIZ / "fuentes" / "terreno"
LADO_CONT = 256
ANCHO_CONT = 0.07
LADO_CIUDAD = 128
LLENO_CIUDAD = 0.72   # radio (de 0 a 1 desde el centro) que queda lleno (1.5.0: era 0,58)
FIN_CIUDAD = 0.99     # radio donde ya no se ve nada
LADO_TERRENO = 64     # texeles de la máscara de un mosaico (potencia de dos)
ANCHO_TERRENO = 0.3   # parte del mosaico que ocupa el difuminado de cada lado (1.4.6: 0,22)
# La costa (1.5.8)
COSTA_LADO = 32       # texeles de la máscara de costa de un mosaico (4 KB; de cerca, 16 px de pantalla por texel)
COSTA_OSCURO = 8      # canal más claro del minimapa: hasta aquí, mar hondo (transparente)
COSTA_CLARO = 40      # ... desde aquí, tierra (opaca); en medio, el agua de la orilla a medias
COSTA_TIERRA = 2      # píxeles (de 128 por mosaico) que la tierra se ensancha antes de achicar
COSTA_NADA = 2        # una máscara que no pasa de esto (de 255): mar abierto, el mosaico no se carga
COSTA_LLENO = 160     # ... que no baja de esto: tierra (a lo más, sombras de roca o un charco: sobre el agua
                      # de Alfa, igual de oscura, no cambiaría nada), sin máscara propia
ANCHO_COSTA = 0.4     # el fundido de un lado de costa que da a un hueco, a un mosaico de mar abierto o a lo de fuera
                      # (ancho: el minimapa corta en recto el fondo claro de una bahía contra el mar negro, Theramore)
COSTA_NUCLEO = 40     # canal más claro desde el que es tierra (de la que se mide lo cerca). Con 60 se iba el fondo
                      # claro de las bahías, pero también la tierra llana y oscura (el norte de las Tierras de la Peste)
COSTA_CERCA = 4       # texeles (de 64 por mosaico, 8,3 yardas) de esa tierra en que el fondo del agua de la orilla
COSTA_DIFUSO = 3      # ... se sigue viendo (± este difuminado): más lejos de la tierra, el agua de Alfa
CLARO_LADO = 256      # el canal más claro de cada mosaico, guardado en fuentes/terreno/claro (fuera de git)
VISTA_LADO = 256      # la vista de cada mosaico para el banco (fuentes/terreno, fuera de git)
CONTINENTES = {1414: "Kalimdor", 1415: "Reinos del Este"}


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def mas_suave(t):
    """La curva de Perlin (6t^5 - 15t^4 + 10t^3): sin escalón visible al empezar ni al terminar."""
    t = max(0.0, min(1.0, t))
    return t * t * t * (t * (t * 6 - 15) + 10)


def terreno(x, y, n, ancho=ANCHO_TERRENO):
    """Un mosaico del terreno con los lados n (N = 1, E = 2, S = 4, O = 8) abiertos al agua.
    x, y: el punto en 0..1 del mosaico, y hacia abajo. Cada lado abierto se funde a lo largo
    de `ancho`; donde se juntan dos lados abiertos, la esquina se redondea (la distancia a
    las dos orillas, no su producto: antes la esquina salía en punta)."""
    d = {}
    if n & 1:
        d["n"] = y
    if n & 2:
        d["e"] = 1 - x
    if n & 4:
        d["s"] = 1 - y
    if n & 8:
        d["o"] = x
    a = 1.0
    for dist in d.values():
        a = min(a, mas_suave(dist / ancho))
    for v, h in (("n", "e"), ("e", "s"), ("s", "o"), ("o", "n")):
        if v in d and h in d:
            dv, dh = d[v] / ancho, d[h] / ancho
            if dv < 1 and dh < 1:
                # dentro del cuadro de la esquina: un arco (siempre por debajo de los dos lados)
                a = min(a, mas_suave(1 - math.hypot(1 - dv, 1 - dh)))
    return a


def continente(x, y):
    a = 1.0
    for d in (y, 1 - x, 1 - y, x):
        a *= suave(d / ANCHO_CONT)
    return a


def ciudad(x, y):
    # Un óvalo del tamaño del cuadro, un poco cuadrado (superelipse) para que no
    # se coma las esquinas de la ciudad.
    dx, dy = abs(x - 0.5) * 2, abs(y - 0.5) * 2
    # (1.5.0, tercera ronda: más cuadrada y llena hasta más lejos; la ciudad puede salir del
    # dibujo de su zona y esa orilla solo la cubre ella)
    r = (dx ** 4 + dy ** 4) ** (1 / 4)
    return 1 - suave((r - LLENO_CIUDAD) / (FIN_CIUDAD - LLENO_CIUDAD))


def punto(x, y):
    r = math.hypot(x - 0.5, y - 0.5) * 2
    return 1 - suave((r - 0.62) / 0.36)


def aro(x, y):
    r = math.hypot(x - 0.5, y - 0.5) * 2
    return (1 - suave(abs(r - 0.8) / 0.16))


def linea(x, y):
    # A lo ancho (y): lleno al centro y difuminado hacia las dos orillas.
    return 1 - suave((abs(y - 0.5) * 2 - 0.35) / 0.6)


MAR_LADO = 256
MAR_HONDO = (17, 29, 34)    # el agua, entre el fondo de la ventana (0d110f) y el panel
MAR_CLARO = (31, 49, 56)    # las olas, apenas más claras


def mar():
    """(1.5.0) El agua del mapa de Alfa: donde, de cerca, ninguna zona dibuja (el mar y
    lo que el juego no pinta). Un tono quieto de la paleta de Alfa con olas finas y un
    grano suave; se repite sin costura (todas las ondas dan vueltas enteras en el lado)."""
    im = Image.new("RGBA", (MAR_LADO, MAR_LADO))
    px = im.load()
    dos_pi = 2 * math.pi
    for j in range(MAR_LADO):
        y = j / MAR_LADO
        for i in range(MAR_LADO):
            x = i / MAR_LADO
            # olas: franjas finas inclinadas que se mecen (frecuencias enteras: sin costura)
            fase = dos_pi * (3 * x + 2 * y) + 0.9 * math.sin(dos_pi * (2 * y - x)) + 0.5 * math.sin(dos_pi * (5 * x + y))
            ola = max(0.0, math.cos(fase)) ** 14
            # grano: unas pocas ondas cruzadas, muy suave
            grano = (math.sin(dos_pi * (7 * x + 3 * y)) * math.sin(dos_pi * (4 * y - 5 * x))
                     + 0.6 * math.sin(dos_pi * (11 * x - 9 * y))) / 1.6
            t = max(0.0, min(1.0, 0.18 + 0.12 * grano + 0.55 * ola))
            px[i, j] = tuple(round(a + (b - a) * t) for a, b in zip(MAR_HONDO, MAR_CLARO)) + (255,)
    im.save(DESTINO / "fondo-mar.tga")


def guardar(nombre, lado, fn, carpeta=None, orilla=False):
    """orilla: muestreada de orilla a orilla (texel i en i / (lado - 1)); si no, en el centro
    de cada texel ((i + 0.5) / lado)."""
    im = Image.new("RGBA", (lado, lado))
    px = im.load()
    for j in range(lado):
        for i in range(lado):
            if orilla:
                x, y = i / (lado - 1), j / (lado - 1)
            else:
                x, y = (i + 0.5) / lado, (j + 0.5) / lado
            v = round(255 * fn(x, y))
            px[i, j] = (v, v, v, v)
    im.save((carpeta or DESTINO) / nombre)


def base():
    DESTINO.mkdir(parents=True, exist_ok=True)
    guardar("borde-continente.tga", LADO_CONT, continente)
    guardar("borde-ciudad.tga", LADO_CIUDAD, ciudad)
    mar()
    # Las orillas de los mosaicos del terreno (1.5.0: de vuelta; 1.5.8: de orilla a orilla).
    for n in range(1, 16):
        guardar(f"borde-{n}.tga", LADO_TERRENO, lambda x, y, n=n: terreno(x, y, n), orilla=True)
    RUTA.mkdir(parents=True, exist_ok=True)
    guardar("punto.tga", 32, punto, RUTA)
    guardar("aro.tga", 64, aro, RUTA)
    guardar("linea-suave.tga", 16, linea, RUTA)
    print(f"OK {DESTINO.relative_to(RAIZ)}: la del continente, la de las ciudades y las 15 del terreno; "
          f"{RUTA.relative_to(RAIZ)}: los trazos")


###########################################################################
# La costa del terreno (1.5.8)
###########################################################################
LUT_COSTA = [round(255 * mas_suave((v - COSTA_OSCURO) / (COSTA_CLARO - COSTA_OSCURO))) for v in range(256)]
LUT_TIERRA = [255 if v >= COSTA_NUCLEO else 0 for v in range(256)]


def claro_de(im):
    """Un mosaico del minimapa (cualquier modo) -> su canal más claro (L, CLARO_LADO)."""
    r, g, b = im.convert("RGB").split()
    claro = ImageChops.lighter(ImageChops.lighter(r, g), b)
    return claro.resize((CLARO_LADO, CLARO_LADO), Image.BOX)


def medir(claro):
    """El canal más claro de un mosaico -> (opacidad L 128 x 128, tierra L 64 x 64): la tierra
    opaca, el mar hondo transparente y el agua de la orilla a medias; y dónde hay tierra."""
    return (claro.point(LUT_COSTA).resize((128, 128), Image.BOX),
            claro.point(LUT_TIERRA).resize((64, 64), Image.BOX))


def cerca_de_tierra(tierras, cont, col, fila):
    """-> L 128 x 128: 1 hasta COSTA_CERCA - COSTA_DIFUSO texeles (de 64 por mosaico) de la tierra,
    0 desde COSTA_CERCA + COSTA_DIFUSO; mirada con sus ocho vecinos (sin costura en sus lados)."""
    ctx = Image.new("L", (192, 192), 0)
    for dc in (-1, 0, 1):
        for df in (-1, 0, 1):
            t = tierras.get((cont, col + dc, fila + df))
            if t is not None:
                ctx.paste(t, (64 * (dc + 1), 64 * (df + 1)))
    ctx = ctx.point(lambda v: 255 if v >= 96 else 0)
    cerca = ctx.filter(ImageFilter.MaxFilter(2 * COSTA_CERCA + 1)).filter(ImageFilter.BoxBlur(COSTA_DIFUSO))
    return cerca.crop((64, 64, 128, 128)).resize((128, 128), Image.BILINEAR)


def opacidad(op, cerca):
    """La opacidad (128) por lo cerca que queda la tierra -> L 64 x 64, lista para muestrear."""
    a = ImageChops.multiply(op, cerca)
    if COSTA_TIERRA:
        # la tierra se ensancha un poco: al achicar, la orilla se funde en el agua, no en la tierra
        a = a.filter(ImageFilter.MaxFilter(2 * COSTA_TIERRA + 1))
    return a.resize((64, 64), Image.BOX)


def muestra(img, x, y):
    """El valor (0..255) de una imagen L en x, y (0..1, de orilla a orilla), bilineal."""
    w, h = img.size
    px = img.load()
    fx = min(max(x * w - 0.5, 0.0), w - 1.0)
    fy = min(max(y * h - 0.5, 0.0), h - 1.0)
    i0, j0 = int(fx), int(fy)
    i1, j1 = min(i0 + 1, w - 1), min(j0 + 1, h - 1)
    tx, ty = fx - i0, fy - j0
    arriba = px[i0, j0] * (1 - tx) + px[i1, j0] * tx
    abajo = px[i0, j1] * (1 - tx) + px[i1, j1] * tx
    return arriba * (1 - ty) + abajo * ty


def mascara_costa(op, abiertos):
    """-> lista de COSTA_LADO² valores (0..255), de orilla a orilla, con los lados `abiertos`
    (N = 1, E = 2, S = 4, O = 8) fundidos en ANCHO_COSTA."""
    lado = COSTA_LADO
    out = []
    for j in range(lado):
        y = j / (lado - 1)
        for i in range(lado):
            x = i / (lado - 1)
            v = muestra(op, x, y) / 255
            if abiertos:
                v *= terreno(x, y, abiertos, ANCHO_COSTA)
            out.append(max(0, min(255, round(255 * v))))
    return out


def escribir_mascara(ruta, valores):
    lado = COSTA_LADO
    im = Image.new("RGBA", (lado, lado))
    im.putdata([(v, v, v, v) for v in valores])
    im.save(ruta)


def tabla_terreno():
    sys.path.insert(0, str(RAIZ / "tools"))
    import terreno as tr
    return tr.leer_lua((RAIZ / "src" / "Alfa_Mundo" / "TerrenoDatos.lua").read_bytes().decode("utf-8"))


VECINOS = ((0, -1, 1), (1, 0, 2), (0, 1, 4), (-1, 0, 8))  # N, E, S, O (columna a la derecha, fila hacia abajo)
YARDAS = 1600 / 3     # el lado de un mosaico


def rectangulos():
    """El rectángulo de cada continente en mosaicos (lo que midió /alfa mapas, tools/mapas.json):
    Lienzo.lua recorta ahí el terreno. -> {cont: (col0, col1, fila0, fila1)}"""
    import json
    marcos = json.loads((RAIZ / "tools" / "mapas.json").read_bytes().decode("utf-8")).get("marcos", {})
    out = {}
    for cont in CONTINENTES:
        m = marcos.get(str(cont))
        if m:
            out[cont] = (32 - m["left"] / YARDAS, 32 - m["right"] / YARDAS, 32 - m["top"] / YARDAS, 32 - m["bottom"] / YARDAS)
    return out


def dentro(rects, cont, col, fila):
    """-> "si", "no" (fuera del rectángulo del continente: Lienzo.lua no lo pinta) o "parte"."""
    r = rects.get(cont)
    if not r:
        return "si"
    c0, c1, f0, f1 = r
    e = 1e-3
    if col + 1 <= c0 + e or col >= c1 - e or fila + 1 <= f0 + e or fila >= f1 - e:
        return "no"
    if col < c0 - e or col + 1 > c1 + e or fila < f0 - e or fila + 1 > f1 + e:
        return "parte"
    return "si"


def costa():
    """Lee cada mosaico del juego instalado y escribe las máscaras de costa y CostaDatos.lua."""
    import time
    t0 = time.time()
    tablas = tabla_terreno()
    c = None
    (VISTAS / "claro").mkdir(parents=True, exist_ok=True)
    COSTA.mkdir(parents=True, exist_ok=True)
    ops, tierras, tipo = {}, {}, {}
    leidos, fuera, partes = 0, 0, []
    rects = rectangulos()
    for cont, mos in sorted(tablas.items()):
        for (col, fila), fid in sorted(mos.items()):
            # (lo que queda fuera del rectángulo del continente ni se pinta: cuenta como hueco)
            donde = dentro(rects, cont, col, fila)
            if donde == "no":
                fuera += 1
                continue
            if donde == "parte":
                partes.append(f"{cont}_{col}_{fila}")
            vista, cache = VISTAS / f"{fid}.jpg", VISTAS / "claro" / f"{fid}.png"
            if cache.exists() and vista.exists():
                claro = Image.open(cache).convert("L")
            else:
                if c is None:
                    sys.path.insert(0, str(RAIZ / "tools"))
                    from casc import Casc
                    c = Casc()
                im = Image.open(io.BytesIO(c.leer_id(fid)))
                im.load()
                leidos += 1
                im.convert("RGB").resize((VISTA_LADO, VISTA_LADO), Image.LANCZOS).save(vista, quality=90)
                claro = claro_de(im)
                claro.save(cache)
            ops[(cont, col, fila)], tierras[(cont, col, fila)] = medir(claro)
    for (cont, col, fila), op in ops.items():
        op = opacidad(op, cerca_de_tierra(tierras, cont, col, fila))
        ops[(cont, col, fila)] = op
        # (la clasificación, con la máscara ya achicada: lo mismo que se verá)
        m = mascara_costa(op, 0)
        if max(m) <= COSTA_NADA:
            tipo[(cont, col, fila)] = "mar"
        elif min(m) >= COSTA_LLENO:
            tipo[(cont, col, fila)] = "tierra"
        else:
            tipo[(cont, col, fila)] = "costa"
    # Los lados que dan a un hueco (sin mosaico) o a un mosaico de mar abierto (que no se carga).
    escritas, datos, cuenta = set(), {}, {}
    tierra_junto_mar = 0
    for (cont, col, fila), t in sorted(tipo.items()):
        if t == "mar":
            datos.setdefault(cont, {"mar": [], "costa": []})["mar"].append((col * 64 + fila, tablas[cont][(col, fila)]))
            continue
        abiertos, junto_mar = 0, False
        for dc, df, bit in VECINOS:
            v = tipo.get((cont, col + dc, fila + df))
            if v is None or v == "mar":
                abiertos |= bit
                junto_mar = junto_mar or v == "mar"
        if t == "tierra":
            if not junto_mar:
                continue  # la máscara de siempre (borde-<n>.tga), si da a un hueco
            tierra_junto_mar += 1
        nombre = f"{cont}_{col}_{fila}.tga"
        escribir_mascara(COSTA / nombre, mascara_costa(ops[(cont, col, fila)], abiertos))
        escritas.add(nombre)
        datos.setdefault(cont, {"mar": [], "costa": []})["costa"].append((col * 64 + fila, tablas[cont][(col, fila)]))
    for viejo in COSTA.glob("*.tga"):
        if viejo.name not in escritas:
            viejo.unlink()
    COSTA_DATOS.write_bytes(escribir_datos(datos, tablas).encode("utf-8"))
    for cont in sorted(datos):
        cuenta[cont] = (len(datos[cont]["mar"]), len(datos[cont]["costa"]), len(tablas[cont]))
    print("COSTA: " + "; ".join(f"{CONTINENTES.get(k, k)}: {m} de mar abierto (no se cargan), {cs} con costa, de {n}"
                                 for k, (m, cs, n) in sorted(cuenta.items()))
          + f"; {fuera} fuera del rectángulo de su continente; {tierra_junto_mar} de tierra junto a mar abierto; "
          f"{len(escritas)} máscaras en {COSTA.relative_to(RAIZ)}; {leidos} mosaicos leídos del juego (los demás, "
          f"de {VISTAS.relative_to(RAIZ)}) ({time.time() - t0:.0f} s)")
    if partes:
        print(f"COSTA: AVISO: {len(partes)} mosaicos cortados por el rectángulo de su continente (su tierra se "
              f"vería cortada en recto): {', '.join(partes[:8])}")
    return 0


CABECERA_DATOS = (
    "-- Alfa - Mundo: la costa del terreno del mapa de Alfa (datos). toxic3000 / La Jauría. GPL-3.0.\n"
    "-- GENERADO por tools/bordes.py costa (1.5.8): Alfa midió en los mosaicos del minimapa del\n"
    "-- juego instalado dónde hay mar hondo (no guarda las imágenes, solo eso). Las claves\n"
    "-- (col * 64 + fila) y los fileID son los de TerrenoDatos.lua (ver su crédito). No se edita\n"
    "-- a mano.\n"
    "--\n"
    "-- M.COSTA[uiMapID del continente] = {\n"
    "--   mar = \"clave:fileID:n ...\"    puro mar hondo: no se carga (ahí se ve el agua de Alfa)\n"
    "--   costa = \"clave:fileID:n ...\"  con mar o junto a mar abierto: su máscara\n"
    "--                                Media/Costa/<uiMapID>_<col>_<fila> (COSTA_LADO texeles,\n"
    "--                                de orilla a orilla: Lienzo.lua, Lz.RectMascara)\n"
    "-- }\n"
    "-- En rachas, como TerrenoDatos.lua: n mosaicos seguidos de una columna desde la clave, con\n"
    "-- fileID seguidos. En texto, no en tablas: al entrar pesa 3 KB y Lienzo.lua lo lee al armar el\n"
    "-- terreno.\n"
    "-- Un mosaico cuyo fileID ya no es el de TerrenoDatos.lua (otro cliente) se pinta como antes.\n"
    "local _, M = ...\n"
    "\n"
)
POR_LINEA = 10


def escribir_datos(datos, tablas):
    texto = CABECERA_DATOS + f"M.COSTA_LADO = {COSTA_LADO}\nM.COSTA = {{\n"
    for cont in sorted(datos):
        d = datos[cont]
        texto += (f"\t[{cont}] = {{ -- {CONTINENTES.get(cont, cont)}: {len(d['mar'])} de mar abierto y "
                  f"{len(d['costa'])} con costa, de {len(tablas[cont])}\n")
        for campo in ("mar", "costa"):
            texto += f"\t\t{campo} = [[\n"
            rachas = []
            for k, fid in sorted(d[campo]):
                if rachas:
                    k0, f0, n = rachas[-1]
                    if k == k0 + n and fid == f0 + n and k // 64 == k0 // 64:
                        rachas[-1] = (k0, f0, n + 1)
                        continue
                rachas.append((k, fid, 1))
            for i in range(0, len(rachas), POR_LINEA):
                texto += " ".join(f"{k}:{fid}:{n}" for k, fid, n in rachas[i:i + POR_LINEA]) + "\n"
            texto += "]],\n"
        texto += "\t},\n"
    return texto + "}\n"


def leer_datos(texto):
    """CostaDatos.lua -> (lado, {cont: {"mar": [(clave, fid)], "costa": [...]}})"""
    m = re.search(r"M\.COSTA_LADO\s*=\s*(\d+)", texto)
    lado = int(m.group(1)) if m else None
    out = {}
    for mc in re.finditer(r"\[(\d+)\]\s*=\s*\{[^\n]*\n(.*?)\n\t\},", texto, re.S):
        cont = int(mc.group(1))
        d = {}
        for mm in re.finditer(r"(mar|costa)\s*=\s*\[\[(.*?)\]\]", mc.group(2), re.S):
            d[mm.group(1)] = [(int(a) + j, int(b) + j) for a, b, n in re.findall(r"(\d+):(\d+):(\d+)", mm.group(2))
                              for j in range(int(n))]
        out[cont] = d
    return lado, out


def revisar():
    """CostaDatos.lua de acuerdo con TerrenoDatos.lua y con Media/Costa (sin el juego). -> problemas"""
    malos = []
    if not COSTA_DATOS.exists():
        return [f"falta {COSTA_DATOS.relative_to(RAIZ)} (python -I tools/bordes.py costa)"]
    lado, datos = leer_datos(COSTA_DATOS.read_bytes().decode("utf-8"))
    if lado != COSTA_LADO:
        malos.append(f"CostaDatos.lua dice COSTA_LADO = {lado} (bordes.py: {COSTA_LADO})")
    tablas = tabla_terreno()
    esperadas = set()
    for cont, d in sorted(datos.items()):
        mos = tablas.get(cont) or {}
        vistos = set()
        for campo in ("mar", "costa"):
            for k, fid in d.get(campo, []):
                col, fila = divmod(k, 64)
                if k in vistos:
                    malos.append(f"{cont}: el mosaico {col}_{fila} está dos veces")
                vistos.add(k)
                if mos.get((col, fila)) != fid:
                    malos.append(f"{cont}: el mosaico {col}_{fila} ({campo}) tiene el fileID {fid}; TerrenoDatos.lua dice "
                                 f"{mos.get((col, fila))} (¿otro cliente? python -I tools/bordes.py costa)")
                if campo == "costa":
                    esperadas.add(f"{cont}_{col}_{fila}.tga")
    hay = {p.name for p in COSTA.glob("*.tga")} if COSTA.is_dir() else set()
    for f in sorted(esperadas - hay):
        malos.append(f"falta la máscara Media/Costa/{f}")
    for f in sorted(hay - esperadas):
        malos.append(f"sobra la máscara Media/Costa/{f} (no está en CostaDatos.lua)")
    for f in sorted(esperadas & hay):
        cab = (COSTA / f).read_bytes()[:18]
        ancho, alto = int.from_bytes(cab[12:14], "little"), int.from_bytes(cab[14:16], "little")
        if cab[2] != 2 or cab[16] != 32 or ancho != COSTA_LADO or alto != COSTA_LADO:
            malos.append(f"Media/Costa/{f}: no es una TGA de 32 bits sin comprimir de {COSTA_LADO} x {COSTA_LADO}")
    return malos


def revisar_vistas():
    """(--vistas, con fuentes/terreno/claro de `costa`) Lo que se verá contra los mosaicos del juego:
    ningún mar hondo (a 3 texeles o más de lo que no es mar hondo) a la vista y ninguna tierra (a 3
    texeles o más del agua, fuera de los lados fundidos) a medias. -> problemas"""
    cache = VISTAS / "claro"
    if not cache.is_dir():
        return ["faltan las vistas del juego (python -I tools/bordes.py costa)"]
    tablas = tabla_terreno()
    rects = rectangulos()
    _, datos = leer_datos(COSTA_DATOS.read_bytes().decode("utf-8"))
    malos, mar_visto, tierra_perdida, revisados = [], 0, 0, 0
    peor_mar, peor_tierra = (0, None), (0, None)
    for cont, mos in sorted(tablas.items()):
        mar = {k for k, _ in datos.get(cont, {}).get("mar", [])}
        costa = {k for k, _ in datos.get(cont, {}).get("costa", [])}
        for (col, fila), fid in sorted(mos.items()):
            ruta = cache / f"{fid}.png"
            if not ruta.exists():
                continue
            revisados += 1
            k = col * 64 + fila
            claro = Image.open(ruta).convert("L").resize((64, 64), Image.BOX)
            hondo = claro.point(lambda v: 255 if v <= COSTA_OSCURO else 0).filter(ImageFilter.MinFilter(7))
            tierra = claro.point(lambda v: 255 if v >= COSTA_CLARO else 0).filter(ImageFilter.MinFilter(7))
            if k in mar:
                alfa = Image.new("L", (64, 64), 0)
            elif k in costa:
                mk = Image.open(COSTA / f"{cont}_{col}_{fila}.tga").split()[3]
                alfa = mk.transform((64, 64), Image.EXTENT, (0.5, 0.5, COSTA_LADO - 0.5, COSTA_LADO - 0.5), Image.BILINEAR)
            else:
                alfa = Image.new("L", (64, 64), 255)
            # (los lados que dan a un hueco o a mar abierto se funden: ahí la tierra puede ir a medias)
            if dentro(rects, cont, col, fila) == "no":
                continue
            abiertos = 0
            for dc, df, bit in VECINOS:
                kk = (col + dc) * 64 + fila + df
                if (col + dc, fila + df) not in mos or kk in mar or dentro(rects, cont, col + dc, fila + df) == "no":
                    abiertos |= bit
            orilla = int(64 * max(ANCHO_COSTA, ANCHO_TERRENO))
            pa, ph, pt = alfa.load(), hondo.load(), tierra.load()
            n_mar = n_tierra = 0
            for j in range(64):
                for i in range(64):
                    if ph[i, j] and pa[i, j] > 26:
                        n_mar += 1
                    if pt[i, j] and pa[i, j] < 230:
                        cerca_abierto = ((abiertos & 1 and j < orilla) or (abiertos & 2 and i >= 64 - orilla)
                                         or (abiertos & 4 and j >= 64 - orilla) or (abiertos & 8 and i < orilla))
                        if not cerca_abierto:
                            n_tierra += 1
            mar_visto += n_mar
            tierra_perdida += n_tierra
            if n_mar > peor_mar[0]:
                peor_mar = (n_mar, f"{cont}_{col}_{fila}")
            if n_tierra > peor_tierra[0]:
                peor_tierra = (n_tierra, f"{cont}_{col}_{fila}")
    print(f"COSTA (vistas): {revisados} mosaicos; mar hondo a la vista: {mar_visto} texeles (peor {peor_mar[1]}: "
          f"{peor_mar[0]}); tierra a medias: {tierra_perdida} texeles (peor {peor_tierra[1]}: {peor_tierra[0]})")
    if mar_visto > 0:
        malos.append(f"{mar_visto} texeles de mar hondo se verían sobre el agua de Alfa (peor: {peor_mar[1]})")
    if tierra_perdida > revisados:  # (alguno suelto, de una sombra: menos de uno por mosaico)
        malos.append(f"{tierra_perdida} texeles de tierra se verían a medias (peor: {peor_tierra[1]})")
    return malos


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = sys.argv[1:]
    if "--revisar" in args:
        malos = revisar()
        if "--vistas" in args:
            malos += revisar_vistas()
        for m in malos[:40]:
            print("COSTA", m)
        lado, datos = leer_datos(COSTA_DATOS.read_bytes().decode("utf-8")) if COSTA_DATOS.exists() else (None, {})
        print(f"COSTA: {sum(len(d.get('mar', [])) for d in datos.values())} de mar abierto, "
              f"{sum(len(d.get('costa', [])) for d in datos.values())} con costa; {len(malos)} problemas")
        return 1 if malos else 0
    base()
    if "costa" in args:
        return costa()
    return 0


if __name__ == "__main__":
    sys.exit(main())
