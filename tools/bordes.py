"""Alfa - Mundo: las máscaras que funden las orillas del mapa de Alfa con lo de abajo.

  borde-continente.tga  el arte de un continente (1.2.2): su rectángulo trae su
                        propio mar y, al acercar, se pegaba sobre el mapa del
                        mundo con la orilla recta. Se funde por los cuatro lados,
                        angosto (casi todo su borde es mar).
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
LLENO_CIUDAD = 0.58   # radio (de 0 a 1 desde el centro) que queda lleno
FIN_CIUDAD = 0.98     # radio donde ya no se ve nada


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
    r = (dx ** 3 + dy ** 3) ** (1 / 3)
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
