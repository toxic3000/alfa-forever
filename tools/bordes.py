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

Blanco con alfa (y el mismo valor en el color, por si el cliente lee otro
canal). Lienzo.lua las usa como máscara (CLAMPTOBLACKADDITIVE). 1.5.0: ya no
hay terreno por mosaicos del minimapa, así que las 15 de sus orillas se fueron.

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


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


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
    # Las de los mosaicos del terreno (borde-1..15) ya no se usan.
    for n in range(1, 16):
        viejo = DESTINO / f"borde-{n}.tga"
        if viejo.exists():
            viejo.unlink()
    RUTA.mkdir(parents=True, exist_ok=True)
    guardar("punto.tga", 32, punto, RUTA)
    guardar("aro.tga", 64, aro, RUTA)
    guardar("linea-suave.tga", 16, linea, RUTA)
    print(f"OK {DESTINO.relative_to(RAIZ)}: la del continente y la de las ciudades; {RUTA.relative_to(RAIZ)}: los trazos")


if __name__ == "__main__":
    main()
