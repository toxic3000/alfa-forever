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
                        (antes, en punta).

Blanco con alfa (y el mismo valor en el color, por si el cliente lee otro
canal). Lienzo.lua las usa como máscara (CLAMPTOBLACKADDITIVE).

Y (1.5.0) los trazos de tu camino en el mapa de Alfa (Trayecto.lua), en
Media/Ruta/: punto.tga (un punto suave), aro.tga (el aro del destino) y
linea-suave.tga (el contorno difuminado de una línea, a lo ancho).

    python -I tools/bordes.py
"""
import math
import pathlib

from PIL import Image

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Borde"
RUTA = RAIZ / "src" / "Alfa_Mundo" / "Media" / "Ruta"
LADO_CONT = 256
ANCHO_CONT = 0.07
LADO_CIUDAD = 128
LLENO_CIUDAD = 0.72   # radio (de 0 a 1 desde el centro) que queda lleno (1.5.0: era 0,58)
FIN_CIUDAD = 0.99     # radio donde ya no se ve nada
LADO_TERRENO = 64     # texeles de la máscara de un mosaico (potencia de dos)
ANCHO_TERRENO = 0.3   # parte del mosaico que ocupa el difuminado de cada lado (1.4.6: 0,22)


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def mas_suave(t):
    """La curva de Perlin (6t^5 - 15t^4 + 10t^3): sin escalón visible al empezar ni al terminar."""
    t = max(0.0, min(1.0, t))
    return t * t * t * (t * (t * 6 - 15) + 10)


def terreno(x, y, n):
    """Un mosaico del terreno con los lados n (N = 1, E = 2, S = 4, O = 8) abiertos al agua.
    x, y: el centro del texel en 0..1, y hacia abajo. Cada lado abierto se funde a lo largo
    de ANCHO_TERRENO; donde se juntan dos lados abiertos, la esquina se redondea (la
    distancia a las dos orillas, no su producto: antes la esquina salía en punta)."""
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
        a = min(a, mas_suave(dist / ANCHO_TERRENO))
    for v, h in (("n", "e"), ("e", "s"), ("s", "o"), ("o", "n")):
        if v in d and h in d:
            dv, dh = d[v] / ANCHO_TERRENO, d[h] / ANCHO_TERRENO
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


def guardar(nombre, lado, fn, carpeta=None):
    im = Image.new("RGBA", (lado, lado))
    px = im.load()
    for j in range(lado):
        for i in range(lado):
            v = round(255 * fn((i + 0.5) / lado, (j + 0.5) / lado))
            px[i, j] = (v, v, v, v)
    im.save((carpeta or DESTINO) / nombre)


def main():
    DESTINO.mkdir(parents=True, exist_ok=True)
    guardar("borde-continente.tga", LADO_CONT, continente)
    guardar("borde-ciudad.tga", LADO_CIUDAD, ciudad)
    mar()
    # Las orillas de los mosaicos del terreno (1.5.0: de vuelta).
    for n in range(1, 16):
        guardar(f"borde-{n}.tga", LADO_TERRENO, lambda x, y, n=n: terreno(x, y, n))
    RUTA.mkdir(parents=True, exist_ok=True)
    guardar("punto.tga", 32, punto, RUTA)
    guardar("aro.tga", 64, aro, RUTA)
    guardar("linea-suave.tga", 16, linea, RUTA)
    print(f"OK {DESTINO.relative_to(RAIZ)}: la del continente, la de las ciudades y las 15 del terreno; "
          f"{RUTA.relative_to(RAIZ)}: los trazos")


if __name__ == "__main__":
    main()
