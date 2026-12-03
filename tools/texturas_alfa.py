"""Las texturas del motor, dibujadas por Alfa (1.5.0, oleada 3).

Uso:  python -I tools/texturas_alfa.py              escribe motor/Alfa/Media/{Map,Nav,UI}/*.tga
      python -I tools/texturas_alfa.py --revisar    falla si alguna falta o no es la que sale de aquí
      python -I tools/texturas_alfa.py --hoja X.png deja una hoja para verlas sobre el fondo nocturno

Hasta la 1.4.9 estas texturas venían de Polestar (Media/Map, Media/Nav y
Media/UI). Alfa sin Polestar las dibuja todas aquí, de cero, con el lápiz y el
trazo de sus propios íconos (tools/iconos.py) y los transportes de
tools/bandos.py: ningún pixel sale de otro addon. Mismo nombre, misma ruta y
mismo tamaño que antes, para que el código de Alfa las use igual:

  - Blancas con transparencia donde el código las tiñe (SetVertexColor): los
    glifos de 32 px, los aros, los brillos, los pines, la flecha plana, el
    dardo y su orilla, el reloj de arena.
  - Blancas con un contorno oscuro (de la paleta de Alfa) donde van sobre el
    mapa o sobre un objeto y deben leerse en cualquier fondo: los íconos del
    mapa (Map/icon-*, 64 px), la flecha de llegada, qol-coin/-upgrade/-fly-*.
  - A color: las medallas del mapa (medallion-*), el dardo de oro y el emblema
    del fundador.
  - Hojas: Nav/arrow3d (1024 px, 100 cuadros de 102 px en 10 columnas, el
    cuadro i = la flecha girada i * 3.6 grados a la izquierda, como
    Arrow.HojaCoords) y su brillo Nav/arrow3d-spec (512 px, la misma rejilla
    a la mitad).
  - Las de nueve partes guardan sus cortes: UI/shadow (el centro 24 de 64,
    nada hasta el texel 9, la mitad en el 20, lleno desde el 31) y
    UI/veil-soft (orilla de 24 de 64).

Se dibuja a 8x (4x las grandes) y se reduce: orillas limpias. Determinista:
la misma entrada da siempre los mismos archivos (sin azar).
UI/discord ya no es el logo de una marca: es un glifo de charla neutro.
"""
import io
import math
import pathlib
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import bandos  # noqa: E402  (los transportes: barco, zepelín, tranvía, portal, grifo, elevador)
import iconos  # noqa: E402  (el lápiz, el trazo y los íconos propios de Alfa)
import sangrado  # noqa: E402  (las orillas limpias)

RAIZ = pathlib.Path(__file__).resolve().parent.parent
MEDIA = RAIZ / "motor" / "Alfa" / "Media"
NADA = (0, 0, 0, 0)
BLANCO = (255, 255, 255, 255)
# El contorno: el grafito de la interfaz de Alfa (tools/interfaz.py), un poco más hondo.
OSCURO = (13, 15, 13)
F = iconos.F
TRAZO = iconos.TRAZO


# ---------------------------------------------------------------------------
# El lápiz
# ---------------------------------------------------------------------------

class Pluma(iconos.Lapiz):
    """El lápiz de los íconos con un margen: la rejilla de 32 unidades queda en
    el centro de un lienzo de 32 + 2 * margen (para el contorno del mapa)."""

    def __init__(self, im, escala, margen=0.0):
        super().__init__(im, escala)
        self.m = margen

    def p(self, x, y):
        return ((x + self.m) * self.f, (y + self.m) * self.f)


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def lienzo(lado):
    return Image.new("RGBA", (lado, lado), NADA)


def _pluma(im, f, margen=0.0, escala=1.0):
    """La pluma con el glifo agrandado `escala` veces desde el centro (16, 16)."""
    return Pluma(im, f * escala, (16 + margen) / escala - 16)


def glifo(fn, tam=32, escala=1.0):
    """Un glifo de la rejilla de 32, blanco, a tam px (como iconos.icono)."""
    im = lienzo(32 * F)
    fn(_pluma(im, F, 0.0, escala))
    return im.resize((tam, tam), Image.LANCZOS)


def espejo(fn):
    def dibujar(l):
        im = lienzo(l.im.size[0])
        fn(Pluma(im, l.f, l.m))
        l.im.alpha_composite(ImageOps.mirror(im))
    return dibujar


def con_contorno(fn, tam, borde=2.2, margen=2.5, escala=1.0):
    """El glifo blanco con un contorno oscuro de `borde` px (a tam), sobre la
    rejilla de 32 con `margen` unidades libres alrededor."""
    grande = 256
    im = lienzo(grande)
    fn(_pluma(im, grande / (32 + 2 * margen), margen, escala))
    medio = tam * 2
    blanco = im.resize((medio, medio), Image.LANCZOS)
    a = blanco.getchannel("A")
    radio = max(1, round(borde * 2))
    borde_a = a.filter(ImageFilter.MaxFilter(2 * radio + 1)).filter(ImageFilter.GaussianBlur(0.8))
    borde_a = ImageChops.lighter(borde_a, a)
    fondo = Image.new("RGBA", (medio, medio), OSCURO + (255,))
    fondo.putalpha(borde_a)
    arriba = Image.new("RGBA", (medio, medio), BLANCO)
    arriba.putalpha(a)
    fondo.alpha_composite(arriba)
    return fondo.resize((tam, tam), Image.LANCZOS)


def por_pixel(tam, fn, ancho=None):
    """Blanco con el alfa fn(x, y) (x, y de 0 a 1, al centro de cada pixel)."""
    ancho = ancho or tam
    im = Image.new("RGBA", (ancho, tam))
    px = im.load()
    for j in range(tam):
        for i in range(ancho):
            v = round(255 * max(0.0, min(1.0, fn((i + 0.5) / ancho, (j + 0.5) / tam))))
            px[i, j] = (255, 255, 255, v)
    return im


def en_pixeles(tam, fn, ss=F):
    """fn(l) dibuja en pixeles del tamaño final (l.p multiplica por ss)."""
    im = lienzo(tam * ss)
    fn(Pluma(im, ss))
    return im.resize((tam, tam), Image.LANCZOS)


def estrella(cx, cy, r, r2, puntas=5, giro=-90.0):
    pts = []
    for k in range(puntas * 2):
        a = math.radians(giro + k * 180.0 / puntas)
        rr = r if k % 2 == 0 else r2
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def punta(l, x, y, dx, dy, s=3.6):
    """Una punta de flecha llena en (x, y) que mira hacia (dx, dy)."""
    n = math.hypot(dx, dy)
    dx, dy = dx / n, dy / n
    px_, py_ = -dy, dx
    l.lleno((x + dx * s, y + dy * s), (x - dx * s * 0.35 + px_ * s, y - dy * s * 0.35 + py_ * s),
            (x - dx * s * 0.35 - px_ * s, y - dy * s * 0.35 - py_ * s))


# ---------------------------------------------------------------------------
# Glifos de 32 unidades (los nuevos; los demás son los íconos de Alfa)
# ---------------------------------------------------------------------------

def g_check(l):
    l.linea((7, 16.5), (13, 22.5), (25, 9.5), w=3)


def g_chev_abajo(l):
    l.linea((9, 12.5), (16, 19.5), (23, 12.5), w=3)


def g_chev_arriba(l):
    l.linea((9, 19.5), (16, 12.5), (23, 19.5), w=3)


def g_chev_izq(l):
    l.linea((19.5, 9), (12.5, 16), (19.5, 23), w=3)


def g_chev_der(l):
    l.linea((12.5, 9), (19.5, 16), (12.5, 23), w=3)


def g_circulo(l):
    l.punto(16, 16, 15)


def g_compacto(l):
    l.linea((6, 10), (26, 10))
    l.linea((6, 16), (26, 16))
    l.linea((6, 22), (18, 22))


def g_menu(l):
    for x in (8, 16, 24):
        l.punto(x, 16, 2.6)


def g_rayo(l):
    l.lleno((19, 3), (7, 18), (15, 18), (12.5, 29), (25, 13), (17, 13), (21, 3))


def g_bicho(l):
    l.ovalo(10, 11, 22, 27.5, w=2.4)
    l.punto(16, 8, 3)
    l.linea((16, 14), (16, 25), w=2)
    for y0, y1 in ((15, 13), (19.5, 20), (24, 27)):
        l.linea((10, y0), (5, y1), w=2)
        l.linea((22, y0), (27, y1), w=2)
    l.linea((14, 6), (11.5, 3), w=1.8)
    l.linea((18, 6), (20.5, 3), w=1.8)


def g_bandera(l):
    l.linea((8, 4), (8, 28))
    l.lleno((9, 5), (25, 5), (21, 10.5), (25, 16), (9, 16))


def g_casa(l):
    l.linea((4.5, 15), (16, 5), (27.5, 15))
    l.linea((8, 13), (8, 27), (24, 27), (24, 13))
    l.linea((14, 27), (14, 20.5), (18, 20.5), (18, 27), w=2)


def g_casa_llena(l):
    l.lleno((3.5, 15.5), (16, 4), (28.5, 15.5), (25, 15.5), (25, 28), (7, 28), (7, 15.5))
    l.borrar((13.5, 28.5), (13.5, 20), (18.5, 20), (18.5, 28.5))


def g_estrella(l):
    l.lleno(*estrella(16, 17, 13, 5.5))


def g_saltar(l):
    l.lleno((7, 7), (20, 16), (7, 25))
    l.linea((24, 7), (24, 25), w=3)


def g_recargar(l):
    l.arco(16, 16, 10, -60, 230)
    a = math.radians(230)
    punta(l, 16 + 10 * math.cos(a), 16 + 10 * math.sin(a), -math.sin(a), math.cos(a), 4.2)


def g_estirar(l):
    l.linea((27, 13), (13, 27), w=2.4)
    l.linea((27, 20.5), (20.5, 27), w=2.4)


def g_charla(l):
    # (en lugar de un logo de marca) dos globos de charla, el de adelante lleno.
    l.ovalo(13, 4, 29, 16, w=2.2)
    l.ovalo(3, 10, 22, 25, lleno=True)
    l.lleno((7, 22), (5.5, 29), (13, 24))
    for x in (8, 12.5, 17):
        l.borrar_punto(x, 17.5, 1.6)


def g_hablar(l):
    l.ovalo(4, 5, 28, 22, w=TRAZO)
    l.lleno((9, 20), (8, 28), (15, 21.5))
    for x in (11, 16, 21):
        l.punto(x, 13.5, 1.8)


def g_exclama(l):
    l.lleno((13.3, 4), (18.7, 4), (17.6, 19), (14.4, 19))
    l.punto(16, 24.8, 2.7)


def g_pregunta(l):
    l.arco(16, 11, 6, 180, 420, w=3.2)
    l.linea((19, 16.2), (16, 18.4), (16, 20), w=3.2)
    l.punto(16, 25.5, 2.4)


def g_trofeo(l):
    l.lleno((9, 5), (23, 5), (22.5, 12), (19, 17), (13, 17), (9.5, 12))
    l.arco(9, 9.5, 4, 90, 270, w=2)
    l.arco(23, 9.5, 4, -90, 90, w=2)
    l.linea((16, 17), (16, 22.5), w=2.6)
    l.lleno((10, 24.5), (22, 24.5), (22, 28), (10, 28))


def g_puente(l):
    l.linea((3, 12), (29, 12))
    l.arco(16, 27, 9.5, 180, 360)
    l.linea((6.5, 12), (6.5, 27))
    l.linea((25.5, 12), (25.5, 27))
    l.linea((3, 7), (29, 7), w=1.8)


def g_carrito(l):
    l.linea((3, 6), (7, 6), (10.5, 20), (25, 20), (28, 10), (8.2, 10), w=2.4)
    l.punto(12.5, 25.5, 2.5)
    l.punto(23, 25.5, 2.5)


def g_cueva(l):
    l.lleno((2, 28), (12, 7), (17, 13.5), (21, 9), (30, 28))
    l.borrar_punto(16, 23, 5)
    l.borrar((11, 23), (21, 23), (21, 29), (11, 29))


def g_saco(l):
    l.ovalo(6.5, 11, 25.5, 29, lleno=True)
    l.lleno((11.5, 6), (20.5, 6), (18.5, 12), (13.5, 12))
    l.borrar((11, 11), (21, 11), (21, 12.8), (11, 12.8))


def g_saco_oro(l):
    g_saco(l)
    l.borrar_punto(16, 20.5, 4.6)
    l.punto(16, 20.5, 2.6)


def g_yunque(l):
    l.lleno((3, 9), (26, 9), (26, 13), (21, 16), (19, 16), (19, 21), (24, 27), (8, 27), (13, 21), (13, 16), (9, 15), (3, 11.5))
    l.lleno((26, 9), (30, 9.5), (26, 12))


def g_calavera(l):
    l.ovalo(6, 4, 26, 22, lleno=True)
    l.lleno((10, 17), (22, 17), (21, 27), (11, 27))
    l.borrar_punto(11.6, 13, 3.1)
    l.borrar_punto(20.4, 13, 3.1)
    l.borrar((16, 16.5), (18, 20.2), (14, 20.2))
    l.borrar((13.4, 23), (14.6, 23), (14.6, 27.5), (13.4, 27.5))
    l.borrar((17.4, 23), (18.6, 23), (18.6, 27.5), (17.4, 27.5))


def g_espada(l):
    l.lleno((24.5, 4), (28, 4), (28, 7.5), (13, 22), (10, 19))
    l.linea((6.5, 17), (15, 25.5), w=2.6)
    l.linea((9.5, 22.5), (5.5, 26.5), w=3)
    l.punto(4.8, 27.2, 2.2)


def g_espadas(l):
    g_espada(l)
    espejo(g_espada)(l)


def g_ave(l):
    l.linea((3, 14), (8, 11.5), (13, 12.5), (16, 17.5), (19, 12.5), (24, 11.5), (29, 14), w=2.8)


def g_ave_mas(l):
    l.linea((2, 19), (6.5, 16.5), (11, 17.5), (13.5, 22), (16, 17.5), (20.5, 16.5), (25, 19), w=2.6)
    l.linea((24, 3.5), (24, 12.5), w=2.4)
    l.linea((19.5, 8), (28.5, 8), w=2.4)


def g_piedra(l):
    l.ovalo(6, 4, 26, 28, w=TRAZO)
    l.arco(16, 16, 5, 0, 270, w=2.2)
    l.punto(16, 16, 1.8)


def g_cursor(l):
    l.lleno((8, 4), (8, 24), (12.8, 19.6), (16.8, 28), (20.4, 26.4), (16.4, 18.2), (23, 18))


def g_pergamino(l):
    l.caja(8, 5, 24, 27, corte=3)
    l.linea((5.5, 5), (26.5, 5))
    l.linea((12, 11), (20, 11), w=2)
    l.linea((12, 16), (20, 16), w=2)
    l.linea((12, 21), (17.5, 21), w=2)


def g_herradura(l):
    l.arco(16, 14, 9, 140, 400, w=4.4)
    for a in (180, 270, 360):
        r = math.radians(a)
        l.borrar_punto(16 + 9 * math.cos(r), 14 + 9 * math.sin(r), 0.9)


def g_nota(l):
    l.linea((7, 4), (19, 4), (25, 10), (25, 28), (7, 28), cerrada=True)
    l.linea((19, 4), (19, 10), (25, 10), w=2)
    l.linea((11, 16), (21, 16), w=2)
    l.linea((11, 21.5), (21, 21.5), w=2)


def g_paso(l):
    l.lleno((2, 27), (10, 8), (15, 19), (15, 27))
    l.lleno((17, 27), (17, 19), (22, 8), (30, 27))
    for y in (25, 21, 17.5):
        l.punto(16, y, 1.1)


def g_cofre(l):
    l.caja(5, 15, 27, 27, corte=2, lleno=True)
    l.lleno((5, 14), (5, 11), (8, 7), (24, 7), (27, 11), (27, 14))
    l.borrar((4, 13.6), (28, 13.6), (28, 15.6), (4, 15.6))
    l.borrar_punto(16, 17.5, 2.6)
    l.punto(16, 17.5, 1.2)


def g_chispa(l):
    l.lleno(*estrella(14, 17, 11.5, 3, puntas=4))
    l.lleno(*estrella(24.5, 7, 4.5, 1.3, puntas=4))


def g_pad_circulo(l):
    l.aro(16, 16, 9, w=3)


def g_pad_cruz(l):
    l.linea((9.5, 9.5), (22.5, 22.5), w=3)
    l.linea((22.5, 9.5), (9.5, 22.5), w=3)


def g_pad_cuadro(l):
    l.linea((8.5, 8.5), (23.5, 8.5), (23.5, 23.5), (8.5, 23.5), w=3, cerrada=True)


def g_pad_triangulo(l):
    l.linea((16, 7.5), (25, 23.5), (7, 23.5), w=3, cerrada=True)


def g_aro_fino(l):
    l.aro(16, 16, 13, w=2.4)


def g_interruptores(l):
    l.ovalo(4, 5, 28, 14, w=2.2)
    l.punto(22.5, 9.5, 2.9)
    l.ovalo(4, 18, 28, 27, w=2.2)
    l.punto(9.5, 22.5, 2.9)


def g_moneda(l):
    l.aro(16, 16, 10.5, w=3.2)
    l.lleno((16, 10.5), (21.5, 16), (16, 21.5), (10.5, 16))


def g_subir(l):
    l.lleno((16, 3.5), (27.5, 16), (20.5, 16), (20.5, 28.5), (11.5, 28.5), (11.5, 16), (4.5, 16))


def g_bajar(l):
    l.lleno((16, 28.5), (27.5, 16), (20.5, 16), (20.5, 3.5), (11.5, 3.5), (11.5, 16), (4.5, 16))


def g_aro_grueso(l):
    l.aro(16, 16, 10, w=5)


def g_ankh(l):
    l.ovalo(11, 3, 21, 14.5, w=3)
    l.linea((16, 14.5), (16, 29), w=3)
    l.linea((8, 17.5), (24, 17.5), w=3)


def g_banco(l):
    l.lleno((16, 3), (29.5, 11), (2.5, 11))
    for x in (7.5, 13, 19, 24.5):
        l.linea((x, 14), (x, 23), w=2.8)
    l.lleno((3, 25), (29, 25), (29, 28.5), (3, 28.5))


def g_lapida(l):
    l.ovalo(8, 4, 24, 20, lleno=True)
    l.lleno((8, 12), (24, 12), (24, 28), (8, 28))
    l.borrar((15, 8), (17, 8), (17, 22), (15, 22))
    l.borrar((11.5, 12), (20.5, 12), (20.5, 14), (11.5, 14))


def g_botin(l):
    l.linea((4, 19), (4, 27.5), (28, 27.5), (28, 19))
    l.lleno((16, 22), (23, 14), (19, 14), (19, 4), (13, 4), (13, 14), (9, 14))


def g_sobre(l):
    l.linea((4, 8), (28, 8), (28, 25), (4, 25), cerrada=True)
    l.linea((4, 8), (16, 18), (28, 8))


def g_pin(l):
    l.punto(16, 12, 9.5)
    l.lleno((8, 17), (24, 17), (16, 29.5))
    l.borrar_punto(16, 12, 3.6)


def g_pin_chico(l):
    # Tan alto como el pin, pero más delgado (antes salía de dos tercios).
    l.punto(16, 11.5, 9.2)
    l.lleno((8.4, 15.6), (23.6, 15.6), (16, 29.5))
    l.borrar_punto(16, 11.5, 2.6)


def g_pin_alto(l):
    l.punto(16, 12, 9.5)
    l.lleno((8, 17), (24, 17), (16, 29.5))
    l.borrar((11.5, 10.5), (20.5, 10.5), (20.5, 13.5), (11.5, 13.5))


def g_pin_estrella(l):
    l.punto(16, 12, 9.5)
    l.lleno((8, 17), (24, 17), (16, 29.5))
    l.borrar(*estrella(16, 12, 6, 1.7, puntas=4))


def g_pico(l):
    # El pico del oficio: el mango en diagonal y la cabeza curva, de punta a punta.
    l.linea((8, 28), (20.5, 11.5), w=3.6)
    l.lleno((4.5, 7), (10, 5.2), (16.5, 5.4), (22.5, 8.2), (27.2, 12.4), (29.8, 18), (28.6, 22.4),
            (25.6, 17.2), (21.2, 13.2), (16, 10.6), (10.4, 9.6))


def g_castillo(l):
    l.lleno((5, 28), (5, 7), (9, 7), (9, 10.5), (12.5, 10.5), (12.5, 7), (19.5, 7), (19.5, 10.5), (23, 10.5), (23, 7), (27, 7), (27, 28))
    l.borrar((13, 29), (13, 21), (19, 21), (19, 29))
    l.borrar_punto(16, 21, 3)


def g_subir_bajar(l):
    # El elevador de un tramo: subir y bajar (se lee a 16 px; el del mapa es la cabina).
    l.lleno((16, 3), (23.5, 11.5), (8.5, 11.5))
    l.lleno((16, 29), (23.5, 20.5), (8.5, 20.5))
    l.linea((6, 16), (26, 16), w=2.4)


def g_tren(l):
    bandos.v_tranvia(l)


# ---------------------------------------------------------------------------
# Las tablas: nombre -> glifo
# ---------------------------------------------------------------------------

UI_GLIFOS = {
    "bolt": g_rayo, "bug": g_bicho, "check": g_check,
    "chevron-down": g_chev_abajo, "chevron-left": g_chev_izq, "chevron-right": g_chev_der, "chevron-up": g_chev_arriba,
    "circle": g_circulo, "close": iconos.i_cerrar, "compact": g_compacto,
    "cross": lambda l: (l.linea((8.5, 8.5), (23.5, 23.5), w=3.2), l.linea((23.5, 8.5), (8.5, 23.5), w=3.2)),
    "discord": g_charla, "flag": g_bandera, "gamepad": iconos.i_mando, "gear": iconos.i_ajustes,
    "guides": iconos.i_enciclopedia, "house": g_casa,
    "icon-accept": g_exclama, "icon-achieve": g_trofeo, "icon-boat": bandos.v_barco, "icon-bridge": g_puente,
    "icon-buy": g_carrito, "icon-cave": g_cueva, "icon-collect": g_saco, "icon-complete": g_bandera,
    "icon-craft": g_yunque, "icon-dungeon": iconos.i_mazmorra, "icon-elite": g_calavera,
    "icon-explore": iconos.i_aventura, "icon-fly": g_ave, "icon-gate": bandos.v_portal, "icon-getfp": g_ave_mas,
    "icon-goto": iconos.i_cerca, "icon-hearth": g_piedra, "icon-interact": g_cursor, "icon-kill": g_espada,
    "icon-learn": g_pergamino, "icon-level": iconos.i_nivel, "icon-lift": g_subir_bajar,
    "icon-mount": g_herradura, "icon-note": g_nota, "icon-pass": g_paso, "icon-rep": iconos.i_personaje,
    "icon-sethome": g_casa_llena, "icon-skill": iconos.i_talentos, "icon-talk": g_hablar,
    "icon-train": iconos.i_enciclopedia, "icon-treasure": g_cofre, "icon-turnin": g_pregunta,
    "icon-use": g_chispa, "icon-vendor": g_saco_oro,
    # 1.5.7 (plano, H9): la calavera de los jefes en el plano de la mazmorra (antes la mira de ic-raros).
    "ic-jefe": g_calavera,
    "info": iconos.i_info, "layers": iconos.i_capas, "lock": iconos.i_candado, "menu": g_menu,
    "pad-circle": g_pad_circulo, "pad-cross": g_pad_cruz, "pad-square": g_pad_cuadro, "pad-triangle": g_pad_triangulo,
    "palette": iconos.i_apariencia, "plug": iconos.i_conexiones, "plus": iconos.i_mas,
    "qol-ring": g_aro_fino, "qol-target": iconos.i_raros, "qol-toggles": g_interruptores,
    "record": iconos.i_grabar, "reload": g_recargar, "reset": espejo(g_recargar), "resize": g_estirar,
    "search": iconos.i_buscar, "skip": g_saltar, "sliders": iconos.i_comodidades, "star": g_estrella,
    "window": iconos.i_ventana,
}
# Sobre un objeto o una tarjeta: blancas con su contorno oscuro (32 px).
UI_CONTORNO = {"qol-coin": g_moneda, "qol-upgrade": g_subir, "qol-fly-arrow": g_bajar, "qol-fly-ring": g_aro_grueso}
# Los íconos del mapa (64 px, con contorno): Pines.lua los pide como "icon-" .. marca.
MAPA_GLIFOS = {
    "icon-ankh": g_ankh, "icon-auction": iconos.i_oficios, "icon-bank": g_banco, "icon-battlemaster": g_bandera,
    "icon-boat": bandos.v_barco, "icon-bridge": g_puente, "icon-cave": g_cueva, "icon-corpse": g_lapida,
    "icon-dungeon": iconos.i_mazmorra, "icon-elevator": bandos.v_elevador, "icon-explore": iconos.i_aventura,
    "icon-flightmaster": bandos.v_grifo, "icon-inn": g_casa_llena, "icon-kill": g_calavera, "icon-loot": g_botin,
    "icon-mailbox": g_sobre, "icon-pass": g_paso, "icon-pin-small": g_pin_chico, "icon-pin": g_pin,
    "icon-portal": bandos.v_portal, "icon-quest-available": g_exclama, "icon-quest-turnin": g_pregunta,
    "icon-raid": g_castillo, "icon-rare": iconos.i_raros, "icon-repair": g_yunque, "icon-stable": g_herradura,
    "icon-stop": g_pin_alto, "icon-target": g_pin_estrella, "icon-trainer-class": iconos.i_enciclopedia,
    "icon-trainer-profession": g_pico, "icon-trainer-weapon": g_espadas, "icon-tram": g_tren,
    "icon-treasure": g_cofre, "icon-use": g_chispa, "icon-vendor": g_saco_oro, "icon-zeppelin": bandos.v_zepelin,
}


# ---------------------------------------------------------------------------
# Brillos, aros, pines y piezas de nueve partes
# ---------------------------------------------------------------------------

def brillo(maximo):
    def fn(x, y):
        r = math.hypot(x - 0.5, y - 0.5) * 2
        return maximo * math.exp(-3.2 * r * r) * (1 - suave((r - 0.7) / 0.3))
    return por_pixel(64, fn)


def sombra(x, y):
    # Por eje: nada hasta el texel 9, la mitad en el 20, lleno desde el 31 (Theme.softBox).
    def eje(t):
        d = min(t, 1 - t) * 64
        return suave((d - 9) / 22)
    return eje(x) * eje(y)


def velo(x, y):
    def eje(t):
        return suave(min(t, 1 - t) * 64 / 24)
    return eje(x) * eje(y)


def linea_suave(x, y):
    return 1 - suave((abs(y - 0.5) * 2 - 0.35) / 0.6)


def aro_px(tam, r, w, alfa=255):
    def fn(l):
        l.aro(tam / 2, tam / 2, r - w / 2, w=w, color=(255, 255, 255, alfa))
    return en_pixeles(tam, fn)


def aro_rayado():
    def fn(l):
        for k in range(24):
            a0 = k * 15
            l.d.arc([l.p(32 - 29.5, 32 - 29.5), l.p(32 + 29.5, 32 + 29.5)], a0, a0 + 8,
                    fill=(255, 255, 255, 128), width=round(2.5 * l.f))
    return en_pixeles(64, fn)


def pin_relleno():
    return en_pixeles(64, lambda l: l.punto(32, 32, 21.5))


def pin_nav():
    def fn(l):
        l.aro(32, 32, 21.5, w=3.4, color=OSCURO + (235,))
        l.aro(32, 32, 17.2, w=3.6)
        # la estrella con su sombra, para que se lea sobre un relleno claro
        l.lleno(*estrella(32, 32, 11.2, 4.4, puntas=4), color=OSCURO + (170,))
        l.lleno(*estrella(32, 32, 9, 2.6, puntas=4))
    return en_pixeles(64, fn)


def area():
    def fn(l):
        l.punto(64, 64, 61, color=(255, 255, 255, 92))
        l.aro(64, 64, 59, w=4)
    return en_pixeles(128, fn, ss=4)


def chispa_nav():
    halo = por_pixel(64, lambda x, y: 0.32 * math.exp(-14 * ((x - 0.5) ** 2 + (y - 0.5) ** 2)))
    im = lienzo(64 * F)
    l = Pluma(im, F)
    l.lleno(*estrella(32, 32, 30, 2.2, puntas=4))
    l.lleno(*estrella(32, 32, 13, 1.6, puntas=4, giro=-45))
    l.punto(32, 32, 3.4)
    halo.alpha_composite(im.resize((64, 64), Image.LANCZOS))
    return halo


def pildora():
    im = Image.new("RGBA", (32 * F, 16 * F), NADA)
    ImageDraw.Draw(im).rounded_rectangle([F * 1, F * 1, F * 31, F * 15], radius=7 * F, fill=BLANCO)
    return im.resize((32, 16), Image.LANCZOS)


def triangulo():
    return en_pixeles(32, lambda l: l.lleno((16, 3), (29.5, 28), (2.5, 28)))


def blanco8():
    return Image.new("RGBA", (8, 8), BLANCO)


# ---------------------------------------------------------------------------
# La flecha: plana, sus facetas y brillo, la hoja 3D y su brillo especular
# ---------------------------------------------------------------------------

# La flecha en unidades del dial de 64 (centro 0,0; la punta arriba).
PUNTA, ALA_D, MUESCA, ALA_I = (0, -26), (18.5, 21), (0, 10.5), (-18.5, 21)


def _flecha(escala, cx, cy, giro=0.0):
    a = math.radians(giro)
    c, s = math.cos(a), math.sin(a)
    # giro a la izquierda en pantalla (y hacia abajo): x' = x c + y s, y' = -x s + y c
    return [(cx + (x * c + y * s) * escala, cy + (-x * s + y * c) * escala) for x, y in (PUNTA, ALA_D, MUESCA, ALA_I)]


def flecha_plana():
    """Nav/arrow (128 = el dial de 64): blanca, con su contorno oscuro."""
    ss = 4
    im = lienzo(128 * ss)
    d = ImageDraw.Draw(im)
    pts = _flecha(2 * ss, 64 * ss, 64 * ss)
    d.polygon(pts, fill=OSCURO + (255,))
    d.line(pts + [pts[0]], fill=OSCURO + (255,), width=round(5 * ss), joint="curve")
    for q in pts:
        d.ellipse([q[0] - 2.5 * ss, q[1] - 2.5 * ss, q[0] + 2.5 * ss, q[1] + 2.5 * ss], fill=OSCURO + (255,))
    adentro = lienzo(128 * ss)
    ImageDraw.Draw(adentro).polygon(_flecha(2 * ss * 0.9, 64 * ss, 64 * ss + 1.2 * ss), fill=BLANCO)
    im.alpha_composite(adentro)
    return im.resize((128, 128), Image.LANCZOS)


def flecha_faceta():
    """Nav/arrow-facet: la mitad derecha en sombra y una luz fina junto a la arista."""
    ss = 4
    im = lienzo(128 * ss)
    d = ImageDraw.Draw(im)
    p, ad, m, ai = _flecha(2 * ss * 0.9, 64 * ss, 64 * ss + 1.2 * ss)
    d.polygon([p, ad, m], fill=(0, 0, 0, 105))
    d.polygon([p, m, (m[0] - 3 * ss, m[1] - 2 * ss), (p[0] - 0.8 * ss, p[1] + 8 * ss)], fill=(255, 255, 255, 60))
    return im.resize((128, 128), Image.LANCZOS)


def flecha_brillo():
    ss = 2
    im = lienzo(128 * ss)
    ImageDraw.Draw(im).polygon(_flecha(2 * ss * 1.08, 64 * ss, 64 * ss), fill=(255, 255, 255, 255))
    im = im.filter(ImageFilter.GaussianBlur(9 * ss))
    return im.resize((128, 128), Image.LANCZOS)


def flecha_borde_mapa():
    """Nav/edge (64): la flechita del borde del mapa, blanca con contorno."""
    ss = 8
    im = lienzo(64 * ss)
    d = ImageDraw.Draw(im)
    pts = _flecha(ss * 1.0, 32 * ss, 32 * ss)
    d.polygon(pts, fill=OSCURO + (255,))
    d.line(pts + [pts[0]], fill=OSCURO + (255,), width=round(4.5 * ss), joint="curve")
    for q in pts:
        d.ellipse([q[0] - 2.25 * ss, q[1] - 2.25 * ss, q[0] + 2.25 * ss, q[1] + 2.25 * ss], fill=OSCURO + (255,))
    d.polygon(_flecha(ss * 0.86, 32 * ss, 32 * ss + 1.0 * ss), fill=BLANCO)
    return im.resize((64, 64), Image.LANCZOS)


# La hoja 3D: debe casar con Arrow.lua (FRAMES, COLS, CELL, SHEET = 100, 10, 102, 1024).
FRAMES, COLS, CELL, SHEET = 100, 10, 102, 1024
LUZ = (-0.42, -0.58, 0.70)


def _norm(v):
    n = math.sqrt(sum(c * c for c in v))
    return tuple(c / n for c in v)


def _girar_normal(n, giro):
    a = math.radians(giro)
    c, s = math.cos(a), math.sin(a)
    x, y, z = n
    return (x * c + y * s, -x * s + y * c, z)


def hoja_3d():
    """-> (arrow3d 1024, arrow3d-spec 512). Cada cuadro: la flecha como una
    pirámide baja de dos caras, la luz fija arriba a la izquierda, su sombra
    abajo y el contorno oscuro."""
    ss = 4
    lado = CELL * ss
    esc = CELL / 96 * ss  # el cuadro se ve a 1.5 x el dial de 64
    luz = _norm(LUZ)
    medio = _norm((luz[0], luz[1], luz[2] + 1))
    t = math.radians(34)
    hoja = lienzo(SHEET)
    brillo_ = lienzo(SHEET)
    for i in range(FRAMES):
        giro = i * 360.0 / FRAMES
        cuadro = lienzo(lado)
        spec = lienzo(lado)
        c = lado / 2
        # La sombra: abajo y un poco a la derecha, siempre igual en pantalla.
        sombra_ = lienzo(lado)
        ImageDraw.Draw(sombra_).polygon(_flecha(esc, c + 1.6 * esc, c + 3.6 * esc, giro), fill=(0, 0, 0, 120))
        sombra_ = sombra_.filter(ImageFilter.GaussianBlur(2.2 * esc))
        cuadro.alpha_composite(sombra_)
        d = ImageDraw.Draw(cuadro)
        p, ad, m, ai = _flecha(esc, c, c, giro)
        d.polygon([p, ad, m, ai], fill=OSCURO + (255,))
        d.line([p, ad, m, ai, p], fill=OSCURO + (255,), width=round(2.6 * esc), joint="curve")
        p2, ad2, m2, ai2 = _flecha(esc * 0.9, c, c + 0.9 * esc, giro)
        ds = ImageDraw.Draw(spec)
        for lado_cara, pts in ((-1, [p2, m2, ai2]), (1, [p2, ad2, m2])):
            n = _girar_normal((lado_cara * math.sin(t), -0.18, math.cos(t)), giro)
            n = _norm(n)
            luz_cara = max(0.0, sum(a * b for a, b in zip(n, luz)))
            v = round(255 * min(1.0, 0.34 + 0.72 * luz_cara))
            d.polygon(pts, fill=(v, v, v, 255))
            brillo_cara = max(0.0, sum(a * b for a, b in zip(n, medio))) ** 24
            if brillo_cara > 0.02:
                # una franja de luz junto a la arista, no la cara entera
                q = [pts[0], pts[1], ((pts[1][0] * 2 + pts[2][0]) / 3, (pts[1][1] * 2 + pts[2][1]) / 3)]
                ds.polygon(q, fill=(255, 255, 255, round(235 * min(1.0, brillo_cara))))
        # La arista del centro, un hilo claro.
        d.line([p2, m2], fill=(255, 255, 255, 140), width=max(1, round(0.7 * esc)))
        spec = spec.filter(ImageFilter.GaussianBlur(0.8 * esc))
        col, fila = i % COLS, i // COLS
        hoja.alpha_composite(cuadro.resize((CELL, CELL), Image.LANCZOS), (col * CELL, fila * CELL))
        brillo_.alpha_composite(spec.resize((CELL, CELL), Image.LANCZOS), (col * CELL, fila * CELL))
    return hoja, brillo_.resize((SHEET // 2, SHEET // 2), Image.LANCZOS)


def llegada():
    """Nav/arrived (128 = el dial): el aro y el punto del centro, con contorno."""
    def fn(l):
        l.aro(64, 64, 37, w=17, color=OSCURO + (255,))
        l.punto(64, 64, 15.5, color=OSCURO + (255,))
        l.aro(64, 64, 37, w=10)
        l.punto(64, 64, 11)
    return en_pixeles(128, fn, ss=4)


# ---------------------------------------------------------------------------
# El dardo de los aspectos, su aro de llegada y el reloj de arena
# ---------------------------------------------------------------------------

DARDO = [(64, 5), (101, 119), (64, 97), (27, 119)]


def _dardo_mascara(ss=4, encoger=0.0):
    im = Image.new("L", (128 * ss, 128 * ss), 0)
    cx, cy = 64, 74
    pts = [((x - cx) * (1 - encoger) + cx, (y - cy) * (1 - encoger) + cy) for x, y in DARDO]
    ImageDraw.Draw(im).polygon([(x * ss, y * ss) for x, y in pts], fill=255)
    return im


def dardo():
    a = _dardo_mascara().resize((128, 128), Image.LANCZOS)
    im = Image.new("RGBA", (128, 128), BLANCO)
    im.putalpha(a)
    return im


def dardo_orilla():
    ss = 4
    im = lienzo(128 * ss)
    d = ImageDraw.Draw(im)
    pts = [(x * ss, y * ss) for x, y in DARDO]
    d.line(pts + [pts[0], pts[1]], fill=BLANCO, width=round(5 * ss), joint="curve")
    return im.resize((128, 128), Image.LANCZOS)


def dardo_oro():
    """El dardo de oro de Hogar: el oro cálido de la flecha de Alfa, con la cara
    izquierda en luz y la derecha en sombra."""
    ss = 4
    lado = 128 * ss
    oro = Image.new("RGBA", (lado, lado))
    px = oro.load()
    claro, medio_, hondo = (250, 222, 150), (222, 172, 82), (150, 98, 30)
    for y in range(lado):
        t = y / lado
        if t < 0.5:
            c = tuple(round(claro[k] + (medio_[k] - claro[k]) * t * 2) for k in range(3))
        else:
            c = tuple(round(medio_[k] + (hondo[k] - medio_[k]) * (t - 0.5) * 2) for k in range(3))
        for x in range(lado):
            px[x, y] = c + (255,)
    sombra_ = Image.new("L", (lado, lado), 0)
    p, ad, m = DARDO[0], DARDO[1], DARDO[2]
    ImageDraw.Draw(sombra_).polygon([(x * ss, y * ss) for x, y in (p, ad, m)], fill=95)
    negro = Image.new("RGBA", (lado, lado), (60, 30, 0, 255))
    negro.putalpha(sombra_)
    oro.alpha_composite(negro)
    oro.putalpha(_dardo_mascara(ss))
    return oro.resize((128, 128), Image.LANCZOS)


def aro_aspecto():
    # 128 px = 60 unidades; el aro mide 48 (radio 24) con trazo de 3.
    u = 128 / 60
    return en_pixeles(128, lambda l: l.aro(64, 64, 24 * u - 1.5 * u, w=3 * u), ss=4)


def palomita_aspecto():
    u = 128 / 60
    return en_pixeles(128, lambda l: l.linea((64 - 11.5 * u, 64 + 0.5 * u), (64 - 3.5 * u, 64 + 8.5 * u), (64 + 12 * u, 64 - 8 * u),
                                             w=3.4 * u), ss=4)


def reloj():
    def fn(l):
        l.linea((34, 14), (94, 14), w=9)
        l.linea((34, 114), (94, 114), w=9)
        l.linea((42, 18), (42, 34), (60, 60), (60, 68), (42, 94), (42, 110), w=6)
        l.linea((86, 18), (86, 34), (68, 60), (68, 68), (86, 94), (86, 110), w=6)
    return en_pixeles(128, fn, ss=4)


def reloj_arena():
    def fn(l):
        l.lleno((50, 38), (78, 38), (64, 58))
        l.linea((64, 62), (64, 94), w=2.4)
        l.lleno((48, 106), (52, 96), (64, 91), (76, 96), (80, 106))
    return en_pixeles(128, fn, ss=4)


# ---------------------------------------------------------------------------
# A color: las medallas del mapa y el emblema del fundador
# ---------------------------------------------------------------------------

def _medalla(centro, orilla, canto_claro, canto_hondo, ancho_canto, filo=None, octagono=False):
    ss = 8
    lado = 64 * ss
    im = lienzo(lado)
    r = 31.5 * ss
    c = lado / 2
    # El canto: un degradado de arriba (claro) a abajo (hondo).
    canto = Image.new("RGBA", (lado, lado))
    px = canto.load()
    for y in range(lado):
        t = y / lado
        col = tuple(round(canto_claro[k] + (canto_hondo[k] - canto_claro[k]) * t) for k in range(3)) + (255,)
        for x in range(lado):
            px[x, y] = col
    mascara = Image.new("L", (lado, lado), 0)
    md = ImageDraw.Draw(mascara)
    if octagono:
        pts = [(c + r * math.cos(math.radians(22.5 + 45 * k)), c + r * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
        md.polygon(pts, fill=255)
    else:
        md.ellipse([c - r, c - r, c + r, c + r], fill=255)
    im.paste(canto, (0, 0), mascara)
    # El fondo: radial del centro a la orilla.
    ri = r - ancho_canto * ss
    fondo = Image.new("RGBA", (lado, lado))
    pf = fondo.load()
    for y in range(lado):
        for x in range(0, lado):
            t = min(1.0, math.hypot(x - c + 0.12 * ri, y - c + 0.18 * ri) / (ri * 1.15))
            pf[x, y] = tuple(round(centro[k] + (orilla[k] - centro[k]) * t) for k in range(3)) + (255,)
    m2 = Image.new("L", (lado, lado), 0)
    m2d = ImageDraw.Draw(m2)
    if octagono:
        pts = [(c + ri * math.cos(math.radians(22.5 + 45 * k)), c + ri * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
        m2d.polygon(pts, fill=255)
    else:
        m2d.ellipse([c - ri, c - ri, c + ri, c + ri], fill=255)
    im.paste(fondo, (0, 0), m2)
    if filo:
        d = ImageDraw.Draw(im)
        rf = ri - 0.2 * ss
        if octagono:
            pts = [(c + rf * math.cos(math.radians(22.5 + 45 * k)), c + rf * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
            d.line(pts + [pts[0]], fill=filo, width=round(1.1 * ss))
        else:
            d.ellipse([c - rf, c - rf, c + rf, c + rf], outline=filo, width=round(1.1 * ss))
    return im


def medalla_alfa():
    # La de siempre (pedido de Toxic): disco redondo azul noche con canto de oro,
    # dibujado aquí con el degradado y el filo de las medallas de Alfa.
    return _medalla((44, 58, 104), (12, 18, 40), (248, 214, 130), (150, 102, 34), 3.4,
                    filo=(8, 12, 28, 230)).resize((64, 64), Image.LANCZOS)


def medalla_halo():
    # Noche: casi negro, con un canto fino de plata.
    return _medalla((36, 34, 34), (8, 8, 9), (226, 226, 222), (120, 118, 116), 2.2,
                    filo=(0, 0, 0, 160)).resize((64, 64), Image.LANCZOS)


def medalla_hogar():
    # Hogar: madera tostada con canto de oro.
    return _medalla((92, 56, 28), (34, 18, 8), (244, 206, 120), (150, 98, 34), 4.0,
                    filo=(40, 22, 6, 220)).resize((64, 64), Image.LANCZOS)


def emblema_fundador():
    """El emblema del fundador (tarjeta de raros): la medalla de Hogar con el
    lobo de la marca en oro."""
    base = _medalla((92, 56, 28), (30, 16, 6), (250, 214, 128), (140, 88, 28), 4.6, filo=(40, 22, 6, 220))
    lobo = iconos.lobo_normal()  # 128 px, blanco con transparencia
    lado = base.size[0]
    lobo = lobo.resize((round(lado * 0.66), round(lado * 0.66)), Image.LANCZOS)
    oro = Image.new("RGBA", lobo.size, (246, 204, 110, 255))
    oro.putalpha(lobo.getchannel("A"))
    sombra_ = Image.new("RGBA", lobo.size, (20, 10, 0, 255))
    sombra_.putalpha(lobo.getchannel("A").filter(ImageFilter.GaussianBlur(6)))
    x = (lado - lobo.size[0]) // 2
    base.alpha_composite(sombra_, (x, x + 10))
    base.alpha_composite(oro, (x, x + 4))
    return base.resize((64, 64), Image.LANCZOS)


# ---------------------------------------------------------------------------
# Todo
# ---------------------------------------------------------------------------

# Las que no salen de una tabla de glifos (todo() las dibuja una por una).
FIJAS = ["UI/white", "UI/shadow", "UI/veil-soft", "UI/founder-emblem", "UI/dart", "UI/dart-edge", "UI/dart-gold",
         "UI/skin-ring", "UI/skin-check", "UI/hourglass", "UI/hourglass-sand", "Map/badge", "Map/edge", "Map/glow",
         "Map/ring", "Map/ring-dashed", "Map/medallion-alfa", "Map/medallion-halo", "Map/medallion-hearth", "Nav/glow",
         "Nav/ring", "Nav/pin-fill", "Nav/pin", "Nav/area", "Nav/sparkle", "Nav/edge", "Nav/line-soft", "Nav/arrived",
         "Nav/arrow", "Nav/arrow-facet", "Nav/arrow-glow", "Nav/arrow3d", "Nav/arrow3d-spec"]


# Las que el juego tiñe y no llevan contorno: blancas con alfa.
BLANCAS = {f"{n}.tga" for n in ("UI/white", "UI/shadow", "UI/veil-soft", "UI/dart", "UI/dart-edge", "UI/skin-ring",
                                "UI/skin-check", "UI/hourglass", "UI/hourglass-sand", "Map/badge", "Map/edge", "Map/glow",
                                "Map/ring", "Map/ring-dashed", "Nav/glow", "Nav/ring", "Nav/pin-fill", "Nav/area",
                                "Nav/sparkle", "Nav/line-soft", "Nav/arrow-glow", "Nav/arrow3d-spec")}


# Glifos que salían visiblemente más chicos que los de antes: se agrandan desde
# el centro (mismo lienzo). La escala visual de siempre, con el dibujo de Alfa.
ESCALA = {"Map/icon-raid": 1.2, "Map/icon-vendor": 1.15, "Map/icon-stable": 1.15, "Map/icon-corpse": 1.1,
          "Map/icon-battlemaster": 1.1, "Map/icon-inn": 1.08, "UI/icon-vendor": 1.1, "Map/icon-treasure": 1.1, "Map/icon-auction": 1.1,
          "UI/house": 1.12, "UI/icon-achieve": 1.15, "UI/icon-elite": 1.15, "UI/qol-coin": 1.15,
          "UI/qol-fly-arrow": 1.15}


def nombres() -> list:
    """Las rutas (relativas a motor/Alfa/Media) de todas, sin dibujarlas (tools/legal.py)."""
    out = [f"UI/{n}.tga" for n in list(UI_GLIFOS) + list(UI_CONTORNO)]
    out += [f"Map/{n}.tga" for n in MAPA_GLIFOS] + [f"{n}.tga" for n in FIJAS]
    return sorted(out)


def todo() -> dict:
    """{ruta relativa a motor/Alfa/Media: Image}"""
    out = {}
    for n, fn in UI_GLIFOS.items():
        out[f"UI/{n}.tga"] = glifo(fn, 32, ESCALA.get(f"UI/{n}", 1.0))
    for n, fn in UI_CONTORNO.items():
        out[f"UI/{n}.tga"] = con_contorno(fn, 32, borde=1.6, margen=3, escala=ESCALA.get(f"UI/{n}", 1.0))
    out.update({
        "UI/white.tga": blanco8(),
        "UI/shadow.tga": por_pixel(64, sombra),
        "UI/veil-soft.tga": por_pixel(64, velo),
        "UI/founder-emblem.tga": emblema_fundador(),
        "UI/dart.tga": dardo(),
        "UI/dart-edge.tga": dardo_orilla(),
        "UI/dart-gold.tga": dardo_oro(),
        "UI/skin-ring.tga": aro_aspecto(),
        "UI/skin-check.tga": palomita_aspecto(),
        "UI/hourglass.tga": reloj(),
        "UI/hourglass-sand.tga": reloj_arena(),
    })
    for n, fn in MAPA_GLIFOS.items():
        out[f"Map/{n}.tga"] = con_contorno(fn, 64, borde=2.4, margen=2.5, escala=ESCALA.get(f"Map/{n}", 1.0))
    out.update({
        "Map/badge.tga": pildora(),
        "Map/edge.tga": triangulo(),
        "Map/glow.tga": brillo(0.53),
        "Map/ring.tga": aro_px(64, 30, 3),
        "Map/ring-dashed.tga": aro_rayado(),
        "Map/medallion-alfa.tga": medalla_alfa(),
        "Map/medallion-halo.tga": medalla_halo(),
        "Map/medallion-hearth.tga": medalla_hogar(),
        "Nav/glow.tga": brillo(1.0),
        "Nav/ring.tga": aro_px(64, 28.5, 5.5),
        "Nav/pin-fill.tga": pin_relleno(),
        "Nav/pin.tga": pin_nav(),
        "Nav/area.tga": area(),
        "Nav/sparkle.tga": chispa_nav(),
        "Nav/edge.tga": flecha_borde_mapa(),
        "Nav/line-soft.tga": por_pixel(32, linea_suave),
        "Nav/arrived.tga": llegada(),
        "Nav/arrow.tga": flecha_plana(),
        "Nav/arrow-facet.tga": flecha_faceta(),
        "Nav/arrow-glow.tga": flecha_brillo(),
    })
    hoja, spec = hoja_3d()
    out["Nav/arrow3d.tga"] = hoja
    out["Nav/arrow3d-spec.tga"] = spec
    assert sorted(out) == nombres(), "texturas_alfa: FIJAS no dice lo mismo que todo()"
    for rel, im in out.items():
        if rel in BLANCAS or rel[3:-4] in UI_GLIFOS:
            # Solo alfa: el color es blanco en todos lados (el juego las tiñe), así
            # que un brillo o un filtro no deja orillas grises.
            blanco = Image.new("RGBA", im.size, BLANCO)
            blanco.putalpha(im.getchannel("A"))
            im = blanco
        else:
            # Ningún negro puro: las sombras y contornos van en el grafito de Alfa,
            # así el sangrado no deja orillas negras junto a lo claro.
            datos = [(OSCURO + (a,)) if r + g + b <= 30 else (r, g, b, a) for r, g, b, a in im.getdata()]
            im = Image.new("RGBA", im.size)
            im.putdata(datos)
        out[rel] = sangrado.limpiar(im) or im  # orillas limpias (tools/sangrado.py), como en el build
    return dict(sorted(out.items()))


def bytes_tga(im) -> bytes:
    b = io.BytesIO()
    im.save(b, format="TGA")
    return b.getvalue()


def hoja_vista(piezas: dict, destino: pathlib.Path):
    """Las texturas sobre el fondo nocturno de Alfa, tenidas como en el juego
    (las blancas en el texto claro; las de color, como son)."""
    celda, cols = 104, 10
    nombres = [n for n in piezas if n not in ("Nav/arrow3d.tga", "Nav/arrow3d-spec.tga")]
    filas = (len(nombres) + cols - 1) // cols
    out = Image.new("RGB", (cols * celda, filas * (celda + 14) + 520), (18, 22, 30))
    d = ImageDraw.Draw(out)
    for i, n in enumerate(nombres):
        im = piezas[n]
        x, y = (i % cols) * celda, (i // cols) * (celda + 14)
        d.rectangle([x + 3, y + 3, x + celda - 3, y + celda - 3], fill=(30, 36, 44))
        s = min(80 / im.size[0], 80 / im.size[1])
        g = im.resize((max(1, round(im.size[0] * s)), max(1, round(im.size[1] * s))), Image.LANCZOS)
        out.paste(g, (x + (celda - g.size[0]) // 2, y + (celda - g.size[1]) // 2), g)
        d.text((x + 4, y + celda - 1), n.split("/")[1][:-4][:17], fill=(200, 205, 190))
    hoja = piezas["Nav/arrow3d.tga"].resize((512, 512), Image.LANCZOS)
    tinte = Image.new("RGBA", hoja.size, (230, 186, 102, 255))
    fondo = Image.new("RGBA", hoja.size, (18, 22, 30, 255))
    hoja_t = ImageChops.multiply(hoja, tinte)
    fondo.alpha_composite(hoja_t)
    fondo.alpha_composite(piezas["Nav/arrow3d-spec.tga"])
    out.paste(fondo.convert("RGB"), (0, filas * (celda + 14) + 4))
    destino.parent.mkdir(parents=True, exist_ok=True)
    out.save(destino)
    print(f"hoja: {destino}")


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    piezas = todo()
    if "--revisar" in sys.argv:
        malas = []
        for rel, im in piezas.items():
            p = MEDIA / rel
            if not p.exists():
                malas.append(f"falta motor/Alfa/Media/{rel}")
            elif p.read_bytes() != bytes_tga(im):
                malas.append(f"motor/Alfa/Media/{rel} no es la que dibuja tools/texturas_alfa.py")
        for m in malas:
            print("TEXTURA PROPIA", m)
        print(f"TEXTURAS PROPIAS: {len(piezas) - len(malas)} de {len(piezas)} al día")
        return 1 if malas else 0
    cambiadas = 0
    for rel, im in piezas.items():
        p = MEDIA / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        nuevo = bytes_tga(im)
        if not p.exists() or p.read_bytes() != nuevo:
            p.write_bytes(nuevo)
            cambiadas += 1
    print(f"OK motor/Alfa/Media: {len(piezas)} texturas propias ({cambiadas} escritas)")
    if "--hoja" in sys.argv:
        i = sys.argv.index("--hoja")
        hoja_vista(piezas, pathlib.Path(sys.argv[i + 1]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
