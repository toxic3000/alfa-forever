"""Dibuja el aro de la brújula de la mazmorra (1.4.5, mejora 8). toxic3000 / La Jauría.

Uso:  python -I tools/brujula.py      ->  src/Alfa_Mazmorras/Media/brujula-aro.tga y brillo.tga

Dibujo propio (nada del arte de Blizzard ni de otros addons), como tools/bandos.py:
  brujula-aro   un aro blanco con transparencia (el juego lo tiñe) con cuatro
                huecos en N, O, S y E para las letras (que van aparte, como
                texto del Kit, para que salgan en cada idioma), marcas cortas
                en las diagonales y un disco interior muy tenue. 128 px.
El aro gira con SetRotation cuando el juego da tu rumbo: por eso los huecos
van en los cuatro puntos y las letras se acomodan desde Brujula.lua
(placa.Rosa). El radio de las letras (RADIO_LETRAS) debe coincidir con
Bj.RADIO_LETRAS.
  brillo        (1.7.8, mapa) un resplandor blanco redondo que se desvanece hacia la orilla, para
                el brillo de los jefes, de tu lugar y de tus marcas en el plano de la mazmorra
                (MapaDentro.lua, Md.Brillo: el juego lo tiñe y lo suma con ADD). 64 px.
Se dibuja a 4x y se reduce: bordes suaves. TGA de 32 bits.
"""
import math
import pathlib

from PIL import Image, ImageDraw

SALIDA = pathlib.Path(__file__).resolve().parent.parent / "src" / "Alfa_Mazmorras" / "Media"
TAM = 128
F = 4
RADIO = 0.80          # el centro del trazo del aro (fracción del medio lado)
GRUESO = 0.075        # el grueso del trazo
HUECO = 17            # grados libres a cada lado de N, O, S y E (para la letra)
RADIO_LETRAS = RADIO  # las letras van sobre el aro, en sus huecos
DISCO = 0.70          # el disco interior
BLANCO = (255, 255, 255, 255)


def aro():
    lado = TAM * F
    im = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = lado / 2
    medio = lado / 2
    # El disco interior, apenas visible (fondo de la rosa).
    r = DISCO * medio
    d.ellipse((c - r, c - r, c + r, c + r), fill=(255, 255, 255, 34))
    # El aro en cuatro arcos, con huecos en los puntos cardinales.
    r = RADIO * medio
    g = int(GRUESO * medio)
    caja = (c - r, c - r, c + r, c + r)
    for centro in (45, 135, 225, 315):  # (PIL: 0° = este, crece en sentido horario)
        d.arc(caja, centro - 45 + HUECO, centro + 45 - HUECO, fill=BLANCO, width=g)
    # Puntas redondas en cada extremo de los arcos.
    for centro in (45, 135, 225, 315):
        for a in (centro - 45 + HUECO, centro + 45 - HUECO):
            t = math.radians(a)
            x, y = c + math.cos(t) * (r - g / 2), c + math.sin(t) * (r - g / 2)
            d.ellipse((x - g / 2, y - g / 2, x + g / 2, y + g / 2), fill=BLANCO)
    # Marcas en las diagonales (hacia dentro).
    for a in (45, 135, 225, 315):
        t = math.radians(a)
        r1, r2 = (RADIO - 0.20) * medio, (RADIO - GRUESO) * medio
        d.line((c + math.cos(t) * r1, c + math.sin(t) * r1, c + math.cos(t) * r2, c + math.sin(t) * r2),
               fill=(255, 255, 255, 200), width=int(g * 0.6))
    return im.resize((TAM, TAM), Image.LANCZOS)


def brillo(tam=64):
    """Blanco con el alfa en campana: lleno en el centro, nada en la orilla (sin corte)."""
    im = Image.new("RGBA", (tam, tam), (255, 255, 255, 0))
    px = im.load()
    c = (tam - 1) / 2
    for y in range(tam):
        for x in range(tam):
            r = math.hypot(x - c, y - c) / (tam / 2)
            a = 0.0 if r >= 1 else (1 - r) ** 1.6
            px[x, y] = (255, 255, 255, int(round(255 * a)))
    return im


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    aro().save(SALIDA / "brujula-aro.tga")
    print("OK", SALIDA / "brujula-aro.tga")
    brillo().save(SALIDA / "brillo.tga")
    print("OK", SALIDA / "brillo.tga")


if __name__ == "__main__":
    main()
