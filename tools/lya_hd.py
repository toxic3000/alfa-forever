"""Lya con el doble de detalle y la flecha de la misma familia: la hoja de opciones de la 1.8.0
(toxic3000 / La Jauría). GPL-3.0.

Uso (desde la raíz del proyecto):
  .venv/Scripts/python -I tools/lya_hd.py --juego [carpeta]  (1.8.0: las hojas que carga el juego, en B)
  .venv/Scripts/python -I tools/lya_hd.py --poses [carpeta]  (1.8.1: bostezo y rascarse, para verlas antes;
                                                               de fábrica docs/notas-1.8.1/lya-poses; no toca src/)
  .venv/Scripts/python -I tools/lya_hd.py [carpeta [ABC]]  (de fábrica: docs/notas-1.8.0/opciones, las tres)
  .venv/Scripts/python -I tools/lya_hd.py carpeta --prueba (solo las ocho poses de las tres, en prueba.png)

Con --juego escribe lo que carga el juego (Toxic eligió B, la ilustración lisa, el 16/12): en
src/Alfa_Lya/Media, lya-cuerpo.tga y lya-cuerpo-borde.tga (todas las poses de ORDEN de Lya.lua,
cuadros de 120 x 108 cada 128 texeles en hojas de 1024 x 1024) y la colita del globo
(lya-colita.tga y lya-colita-borde.tga); con una carpeta, también lya-juego-hoja.png para revisar.
Se niega a escribir si ORDEN no cuadra con Lya.lua o si algún cuadro se sale de su celda. La flecha
en dardo la escribe tools/flecha_dardo.py.

Sin --juego no toca src/ ni motor/: dibuja las propuestas para que Toxic elija (docs/PLAN-1.8.0.md,
frente 3, puntos 9, 10 y 13). Escribe en la carpeta A.png, B.png, C.png y resumen.png.

Es la misma Lya de tools/lya_cuerpo.py (negra con brillos azulados, ojos ámbar y su pañoleta
verde #8be04e con el rombo): de ahí salen las poses, la geometría y los colores. Lo que cambia
es el acabado. Cada cuadro se dibuja al doble (120 x 108 pixeles de textura, T = 2 por cada
pixel del dibujo de hoy), con la cara, la pañoleta y las patas dibujadas de nuevo con más
detalle (iris, párpado, cejas, nariz con brillo, dedos, pelo de los cachetes y del pecho, el
nudo con dos puntas y el rombo facetado), y tres maneras de pintarlo:

  A  Pixel fino      pixel art sin suavizado, seis tonos por color y contorno de un pixel. Se ve
                     nítida a tamaño 128 (un pixel de textura = 1 px de pantalla); a 64 el juego
                     la reduce a la mitad y se ve suave.
  B  Ilustración     degradados suaves, luz de borde azulada y contorno fino; se dibuja a 4x y se
                     reduce, así que se ve limpia a cualquier tamaño del deslizador.
  C  Pegatina        sombras planas (dos tonos y un brillo), contorno grueso y el borde verde
                     más ancho: se lee sobre cualquier fondo.

La flecha: dos formas (el dardo con la huella de Lya y el rombo de su pañoleta), cada una con el
acabado de su propuesta. Van en dos texturas como hoy (128 x 128; 64 x 64 en el pixel fino): lo
fijo (la huella, el rombo claro, el contorno) y lo que el juego tiñe con el color de lejos o de
llegada (el dardo o el rombo y su halo).

El globo de Lya lleva colita hacia ella, con la caja, la línea y el acento del Kit.
"""
import math
import pathlib
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageMath

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import lya_cuerpo as LC  # noqa: E402  (la Lya de hoy: poses, geometría y colores)

MEDIA_LYA = RAIZ / "src" / "Alfa_Lya" / "Media"
MEDIA_NAV = RAIZ / "motor" / "Alfa" / "Media" / "Nav"
LETRAS = RAIZ / "motor" / "Alfa" / "Media" / "Fonts"
FONDOS = RAIZ / "marca" / "fondos"
SALIDA = RAIZ / "docs" / "notas-1.8.0" / "opciones"

T = 2                       # pixeles de textura por pixel del dibujo de hoy
SS = 4                      # sobremuestreo para los acabados suaves
F = T * SS                  # pixeles del lienzo grande por pixel del dibujo de hoy
CW, CH = LC.W * T, LC.H * T  # el cuadro nuevo: 120 x 108

# Las capas de lya_cuerpo (de lejos a cerca) y dos más: la lengua y lo que ella sostiene.
LEJANA, CUERPO, COLA, PATA, FRENTE, TELA, CABEZA = LC.LEJANA, LC.CUERPO, LC.COLA, LC.PATA, LC.FRENTE, LC.CAPA_TELA, LC.CABEZA
OREJA_C, LENGUA, OBJETO = 7.5, 8, 9     # la oreja de este lado va delante del cráneo
BOCADO = 6.5                            # lo que muerde: detrás del hocico (comer)
PATA_ALTA = 6.7                         # 1.8.1: la pata de atrás que rasca: delante de la pañoleta
GRUPO = {LEJANA: "lejos", CUERPO: "piel", PATA: "piel", COLA: "piel", FRENTE: "piel", CABEZA: "piel",
         OREJA_C: "piel", TELA: "tela", LENGUA: "lengua", OBJETO: "salchicha", BOCADO: "salchicha",
         PATA_ALTA: "piel"}
# Entre estas no hay orilla: las patas de este lado salen del cuerpo.
SIN_ORILLA = {(CUERPO, PATA)}
# Cuánto se redondea cada capa al unir sus piezas (en pixeles del dibujo de hoy): el cuerpo son
# tres elipses y un cuello, y sin esto se le ven los bultos.
SUAVE = {CUERPO: 1.15, COLA: 0.3, LEJANA: 0.45, PATA: 0.4, FRENTE: 0.4, CABEZA: 0.55, PATA_ALTA: 0.4}
# Cada volumen se sombrea entero (el cuerpo con sus patas de este lado; lo demás, cada capa).
VOLUMEN = {CUERPO: CUERPO, PATA: CUERPO}

# ---------------------------------------------------------------------------
# Colores (los de hoy, con más escalones)
# ---------------------------------------------------------------------------
VERDE = LC.VERDE
CONTORNO = LC.CONTORNO
PARPADO = LC.PARPADO
OREJA = LC.OREJA
OREJA_HONDO = (70, 42, 60)
BOCA = LC.BOCA
DIENTE = (236, 232, 220)
LAGRIMA = (150, 205, 255)

# Cada paleta: (valor de luz 0-255, color). La luz sale del sombreado: 0 la orilla de abajo a
# la derecha, 255 el brillo de arriba a la izquierda.
PALETAS_SUAVES = {
    "piel": [(0, (9, 10, 15)), (55, (15, 17, 24)), (105, (25, 28, 38)), (150, (35, 40, 56)),
             (200, (58, 72, 104)), (245, (96, 122, 172))],
    "lejos": [(0, (8, 9, 13)), (80, (15, 16, 22)), (150, (21, 24, 32)), (230, (36, 42, 58))],
    "tela": [(0, (36, 74, 22)), (60, (70, 136, 36)), (120, (120, 204, 64)), (165, (139, 224, 78)),
             (215, (168, 236, 112)), (250, (214, 250, 176))],
    "lengua": [(0, (150, 56, 80)), (110, (206, 92, 116)), (170, (238, 118, 140)), (240, (255, 170, 186))],
    "salchicha": [(0, (110, 40, 22)), (90, (160, 70, 42)), (160, (198, 94, 58)), (215, (228, 132, 86)),
                  (250, (255, 196, 150))],
}
# Pixel fino: escalones duros (seis en el pelaje, con el brillo hacia el azul).
PALETAS_PIXEL = {
    "piel": [(0, (11, 12, 18)), (70, (18, 20, 28)), (112, (26, 29, 39)), (150, (36, 41, 57)),
             (192, (54, 66, 95)), (232, (86, 108, 154))],
    "lejos": [(0, (10, 11, 15)), (95, (16, 18, 25)), (160, (22, 25, 34)), (220, (32, 37, 51))],
    "tela": [(0, (36, 74, 22)), (75, (78, 150, 40)), (125, (118, 200, 62)), (168, (139, 224, 78)),
             (212, (176, 240, 122)), (240, (220, 252, 186))],
    "lengua": [(0, (172, 66, 92)), (120, (238, 118, 140)), (205, (255, 168, 184))],
    "salchicha": [(0, (140, 58, 36)), (110, (188, 86, 52)), (175, (214, 112, 70)), (225, (240, 152, 102))],
}
# Pegatina: dos tonos y un brillo, sin degradado.
PALETAS_PLANAS = {
    "piel": [(0, (16, 18, 26)), (118, (30, 34, 47)), (214, (66, 82, 120)), (246, (110, 138, 192))],
    "lejos": [(0, (12, 13, 19)), (150, (21, 24, 33))],
    "tela": [(0, (82, 158, 44)), (120, (139, 224, 78)), (215, (196, 246, 150))],
    "lengua": [(0, (206, 92, 116)), (150, (246, 132, 154))],
    "salchicha": [(0, (170, 76, 46)), (140, (214, 112, 70)), (225, (246, 168, 120))],
}

ACABADOS = {
    "A": {"nombre": "Pixel fino", "aa": False, "paletas": PALETAS_PIXEL, "escalones": True,
          "contorno": 1, "borde": 1, "linea": 1, "luz_borde": True, "brillo_interno": 1, "brillo_fuerza": 1.0, "pelaje": 2.6, "luz": {"kdir": 1.8, "kdomo": 0.22}},
    "B": {"nombre": "Ilustración lisa", "aa": True, "paletas": PALETAS_SUAVES, "escalones": False,
          "contorno": 5, "borde": 5, "linea": 3.5, "luz_borde": True, "brillo_interno": 3.5, "brillo_fuerza": 0.5, "pelaje": 2.2, "luz": {"kdir": 1.6, "kdomo": 0.18}},
    "C": {"nombre": "Pegatina", "aa": True, "paletas": PALETAS_PLANAS, "escalones": True,
          "contorno": 9, "borde": 10, "linea": 5, "luz_borde": False, "brillo_interno": 3.5, "brillo_fuerza": 0.75,
          "luz": {"kdir": 2.1, "kdomo": 0.0, "r1": 1.1, "d": 1.0}},
}


def lut(paleta, escalones):
    """La tabla de 256 colores (tres canales) de una paleta: degradado o escalones."""
    out = []
    for v in range(256):
        if escalones:
            col = paleta[0][1]
            for umbral, c in paleta:
                if v >= umbral:
                    col = c
        else:
            col = paleta[-1][1]
            for (v0, c0), (v1, c1) in zip(paleta, paleta[1:]):
                if v0 <= v <= v1:
                    t = (v - v0) / max(1, v1 - v0)
                    col = tuple(round(a + (b - a) * t) for a, b in zip(c0, c1))
                    break
            if v < paleta[0][0]:
                col = paleta[0][1]
        out.append(col)
    return [c[0] for c in out] + [c[1] for c in out] + [c[2] for c in out]


def colorear(luz, paleta, escalones):
    """Una imagen L de luz -> RGB con la paleta."""
    return Image.merge("RGB", (luz, luz, luz)).point(lut(paleta, escalones))


# ---------------------------------------------------------------------------
# Máscaras
# ---------------------------------------------------------------------------
def nueva(w, h, v=0):
    return Image.new("L", (w, h), v)


def umbral(m, t=128):
    return m.point(lambda v: 255 if v >= t else 0)


def suavizar(m, r):
    """Redondea las esquinas de una máscara (desenfoque y corte a la mitad)."""
    return umbral(m.filter(ImageFilter.GaussianBlur(r))) if r else m


def dilatar(m, r, suave=True):
    """Engrosa una máscara r pixeles (redondo, con el desenfoque) o en cruz si r es 1 y no es suave."""
    if r <= 0:
        return m
    if not suave:
        out = m
        for _ in range(int(r)):
            cruz = m
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                cruz = ImageChops.lighter(cruz, ImageChops.offset(m, dx, dy))
            m = out = cruz
        return out
    return m.filter(ImageFilter.GaussianBlur(r / 2)).point(lambda v: 255 if v > 6 else 0)


def menos(a, b):
    return ImageChops.subtract(a, b)


def y_(a, b):
    return ImageChops.multiply(a, b)


def o_(a, b):
    return ImageChops.lighter(a, b)


def desplazar(m, dx, dy):
    """Mueve una máscara (sin dar la vuelta por la orilla)."""
    out = nueva(*m.size)
    out.paste(m, (int(round(dx)), int(round(dy))))
    return out


def reducir(im, k):
    """Reduce k veces promediando (con el alfa premultiplicado)."""
    if k == 1:
        return im
    if im.mode == "RGBA":
        return im.convert("RGBa").reduce(k).convert("RGBA")
    return im.reduce(k)


def sombreado(m, escala, r1=0.75, r2=2.2, luz=(-1, -1.15), d=0.75, kdir=1.8, kdomo=0.35):
    """La luz de una forma: clara arriba a la izquierda, oscura abajo a la derecha y hacia las
    orillas (un volumen redondeado). r1, r2 y d en pixeles del dibujo de hoy; escala = pixeles
    del lienzo por cada uno."""
    b1 = m.filter(ImageFilter.GaussianBlur(r1 * escala))
    b2 = m.filter(ImageFilter.GaussianBlur(r2 * escala))
    n = math.hypot(*luz)
    dx, dy = -luz[0] / n * d * escala, -luz[1] / n * d * escala
    hacia = desplazar(b1, dx, dy)              # b1 un poco hacia la luz: b1(x + luz)
    return ImageMath.lambda_eval(
        lambda a: (a["b1"] - a["h"]) * kdir + (a["b2"] - 200) * kdomo + 100,
        b1=b1, h=hacia, b2=b2).convert("L")


# ---------------------------------------------------------------------------
# Grabar la geometría de lya_cuerpo (sus poses) sin pintarla
# ---------------------------------------------------------------------------
class Grabador(LC.Lienzo):
    """Como el Lienzo de lya_cuerpo, pero guarda los polígonos (en pixeles del dibujo de hoy)
    con su capa, y lo que va encima: caras, pañoletas, patitas y adornos."""

    def __init__(self, w=LC.W, h=LC.H):
        super().__init__(w, h)
        self.ops = []
        self.caras = []
        self.panos = []
        self.patas = []
        self.colas = []
        self.elips = []
        self.adornos = []      # funciones (dibujo, escala, aa) que pintan en el borde que se tiñe
        self.encima_de_todo = []  # funciones (dibujo, escala, aa) para detalles de color

    def poli(self, pts, capa):
        self.ops.append(([(float(x), float(y)) for x, y in pts], capa))

    def elipse(self, cx, cy, rx, ry, capa, ang=0.0):
        self.elips.append((cx, cy, rx, ry, capa, ang))
        self.poli(LC.elipse_pts(cx, cy, rx, ry, ang, n=40), capa)

    def punto(self, *a, **k):
        pass

    def relleno(self, *a, **k):
        pass

    def dibujo(self, *a, **k):
        pass

    # Las de lya_cuerpo que pintan sobre el mapa de pixeles (de espaldas y de frente), con los
    # polígonos: el espejo copia lo dibujado al otro lado del eje (x' = eje2 - x, el mismo que
    # Lienzo.espejar con los pixeles) y lo de encima o debajo lo decide la capa al pintar.
    def espejar(self, eje2):
        self.ops += [([(eje2 - x, y) for x, y in pts], capa) for pts, capa in list(self.ops)]

    def encima(self, dibujar):
        dibujar()

    def debajo(self, dibujar):
        dibujar()


OREJAS_HD = dict(LC.OREJAS)
OREJAS_HD["caidas"] = ([(-4.0, -2.6), (0.4, -4.8), (-9.0, -6.6)], [(-3.4, -3.2), (-0.6, -4.6), (-7.2, -6.0)])
# El pelo de los cachetes, en picos hacia atrás (antes era uno).
GOLA = [[(-4.2, -0.8), (-8.4, 2.2), (-4.6, 2.2)], [(-4.8, 1.4), (-9.6, 5.4), (-3.6, 4.6)],
        [(-2.6, 3.6), (-6.6, 7.8), (-0.8, 5.6)]]
# Cuánto abre la quijada cada boca abierta (grados). 1.8.1: el bostezo en dos tiempos (medio y
# grande); "bostezo" es el de estirarse (el de hoy, sin cambios).
ABRE = {"aullido": 32, "bostezo": 36, "bostezo-medio": 18, "bostezo-grande": 54}


def cabeza_hd(lo, cx, cy, giro=0.0, ojos="abiertos", boca="cerrada", orejas="arriba", espejo=False):
    """La cabeza de lya_cuerpo.cabeza (mismas medidas), con la gola en picos; la cara se pinta
    después (caras), con la escala de cada acabado."""
    sx = -1 if espejo else 1

    def t(pts):
        return [(cx + sx * x, cy + y) for x, y in LC.girar(pts, giro)]

    oreja, dentro = OREJAS_HD[orejas]
    lo.poli(t([(x + 3.2, y + 0.8) for x, y in oreja]), LEJANA)
    lo.poli(t(LC.elipse_pts(0, 0, 6.4, 5.4, n=40)), CABEZA)
    lo.poli(t(LC.elipse_pts(-0.6, 2.4, 5.8, 3.8, n=40)), CABEZA)
    for tri in GOLA:
        lo.poli(t(tri), CUERPO)
    abierta = boca in ABRE
    if abierta:
        ang = ABRE[boca]
        bis = (3.6, 3.0)
        lo.poli(t([(3.0, -2.6), (10.6, -0.6), (11.8, 0.9), (10.8, 2.0), (3.8, 2.4)]), CABEZA)
        quij = LC.girar([(3.4, 2.6), (9.8, 2.4), (10.2, 3.4), (9.0, 4.4), (3.8, 5.0)], ang, *bis)
        lo.poli(t(quij), CABEZA)
        lo.poli(t([(3.6, 2.2), (10.4, 1.8), quij[1], (3.4, 3.2)]), CABEZA)
    else:
        lo.poli(t([(3.0, -2.6), (10.6, -0.6), (11.8, 1.2), (10.8, 3.0), (3.8, 4.8)]), CABEZA)
    lo.poli(t(oreja), OREJA_C)
    if boca in ("lengua",):
        lo.poli(t([(6.0, 3.9), (8.6, 3.6), (9.0, 5.4), (8.2, 6.9), (6.9, 7.0), (6.1, 5.6)]), LENGUA)
    lo.caras.append(dict(cx=cx, cy=cy, giro=giro, ojos=ojos, boca=boca, orejas=orejas, sx=sx,
                         dentro=dentro, nariz_arriba=giro <= -30))


def panoleta_hd(lo, nuca, garganta, punta, rombo=True, nudo=(0.0, 0.0)):
    """La pañoleta de lya_cuerpo.panoleta (misma banda, nudo y triángulo), con la segunda punta
    del nudo; los pliegues y el rombo van después (panos)."""
    (nx, ny), (gx, gy) = nuca, garganta
    lo.trazo([(nx, ny), (gx, gy)], [3.8, 3.8], TELA)
    ndx, ndy = nudo
    lo.poli([(nx - 0.4, ny - 0.6), (nx - 4.6 + ndx, ny + 2.0 + ndy), (nx - 3.6 + ndx * 0.8, ny + 3.6 + ndy),
             (nx - 1.8 + ndx * 0.5, ny + 4.4 + ndy)], TELA)
    tri = None
    if punta is not None:
        px_, py_ = punta
        tri = [(gx - 7.4, gy - 1.6), (gx + 2.0, gy + 0.6), (px_, py_)]
        lo.poli(tri, TELA)
    lo.panos.append(dict(nuca=nuca, garganta=garganta, tri=tri, rombo=rombo and tri is not None, nudo=nudo))


def pie_hd(lo, x, y, capa, cerca=True, ang=0.0):
    lo.elipse(x + 1.3, y + 0.4, 2.5 if cerca else 2.3, 1.3 if cerca else 1.2, capa, ang=ang)
    lo.patas.append((x + 1.3, y + 0.4, capa, ang))


def cola_hd(lo, base, puntos, anchos, capa=COLA, giro=0.0):
    """La cola de lya_cuerpo.cola, esponjada: mechones a los dos lados que apuntan a la punta."""
    bx, by = base
    pts = [(bx + x, by + y) for x, y in LC.girar(puntos, giro)]
    lo.trazo(pts, anchos, capa)
    for i in range(1, len(pts)):
        (x0, y0), (x1, y1) = pts[i - 1], pts[i]
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy) or 1
        ux, uy = dx / ln, dy / ln
        nx, ny = -uy, ux
        if i == 1:
            continue
        for f in (0.45,):
            w = (anchos[i - 1] + (anchos[i] - anchos[i - 1]) * f) / 2
            cx, cy = x0 + dx * f, y0 + dy * f
            for lado in (-1, 1):
                ex, ey = cx + nx * w * lado * 0.92, cy + ny * w * lado * 0.92
                a = math.degrees(math.atan2(uy + ny * lado * 0.75, ux + nx * lado * 0.75))
                mechon(lo, ex, ey, a, 1.7, 2.6, capa)
    (xa, ya), (xb, yb) = pts[-2], pts[-1]
    a = math.degrees(math.atan2(yb - ya, xb - xa))
    mechon(lo, xb, yb, a + 8, 1.7, 2.0, capa)
    lo.colas.append((pts, anchos, capa))


_pierna_vieja = LC.pierna


def pierna_hd(lo, cadera, a1, a2, l1, l2, anchos, capa, cerca=True, con_pie=True):
    fin = _pierna_vieja(lo, cadera, a1, a2, l1, l2, anchos, capa, cerca, con_pie)
    if con_pie:
        a = math.radians(a2)
        lo.patas.append((fin[0] + math.cos(a) * 1.2, fin[1] - math.sin(a) * 1.2 + 0.3, capa, -a2))
    return fin


class Parche:
    """Mientras dura, las poses de lya_cuerpo dibujan en un Grabador con la cara nueva (y parada y
    sentada con sus mechones, también las que llaman otras poses: saltar, aullar)."""

    def __enter__(self):
        self.viejo = (LC.Lienzo, LC.cabeza, LC.panoleta, LC.pie, LC.pierna, LC.cola, LC.parada, LC.sentada)
        (LC.Lienzo, LC.cabeza, LC.panoleta, LC.pie, LC.pierna, LC.cola, LC.parada,
         LC.sentada) = (Grabador, cabeza_hd, panoleta_hd, pie_hd, pierna_hd, cola_hd, parada, sentada)
        return self

    def __exit__(self, *a):
        LC.Lienzo, LC.cabeza, LC.panoleta, LC.pie, LC.pierna, LC.cola, LC.parada, LC.sentada = self.viejo


# ---------------------------------------------------------------------------
# Las poses (las ocho que se enseñan)
# ---------------------------------------------------------------------------
def _onda(dib, cx, cy, r, rumbo, abre, ancho, e):
    caja = [(cx - r) * e, (cy - r) * e, (cx + r) * e, (cy + r) * e]
    dib.arc(caja, rumbo - abre, rumbo + abre, fill=255, width=max(1, round(ancho * e)))


def _zeta(dib, x, y, tam, ancho, e):
    pts = [(x, y), (x + tam, y), (x, y + tam), (x + tam, y + tam)]
    dib.line([(px * e, py * e) for px, py in pts], fill=255, width=max(1, round(ancho * e)), joint="curve")


def _destello(dib, x, y, r, e):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.32
        pts.append(((x + math.cos(a) * rr) * e, (y + math.sin(a) * rr) * e))
    dib.polygon(pts, fill=255)


def _salchicha(lo, cx, cy, largo, grueso, ang, capa=OBJETO):
    """La salchicha: una cápsula (capa OBJETO) con sus amarras y su brillo encima; en BOCADO (la que
    muerde, detrás del hocico) sin ellos, que se pintarían encima de la cara."""
    n = 14
    r = grueso / 2
    pts = []
    for lado, (x0, a0) in enumerate(((largo / 2 - r, -90), (-(largo / 2 - r), 90))):
        for i in range(n + 1):
            a = math.radians(a0 + 180 * i / n)
            pts.append((x0 + r * math.cos(a), r * math.sin(a)))
    pts = [(cx + x, cy + y) for x, y in LC.girar(pts, ang)]
    lo.poli(pts, capa)

    def brillo(dib, e, aa, col):
        a = [(cx + x, cy + y) for x, y in LC.girar([(-largo / 2 + r + 0.4, -r * 0.45), (largo / 2 - r - 1.2, -r * 0.45)], ang)]
        dib.line([(x * e, y * e) for x, y in a], fill=(255, 220, 190, 255), width=max(1, round(0.7 * e)))
        for s in (-1, 1):
            (x, y), = LC.girar([(s * (largo / 2 + 0.1), 0)], ang)
            dib.ellipse([(cx + x - 0.55) * e, (cy + y - 0.55) * e, (cx + x + 0.55) * e, (cy + y + 0.55) * e],
                        fill=(96, 38, 22, 255))
    if capa == OBJETO:
        lo.encima_de_todo.append(brillo)


def mechon(lo, x, y, rumbo, largo=1.8, ancho=2.4, capa=CUERPO):
    """Un mechón de pelo que sale de (x, y) hacia el rumbo (grados; 0 = derecha, 90 = abajo)."""
    a = math.radians(rumbo)
    ux, uy = math.cos(a), math.sin(a)
    nx, ny = -uy, ux
    lo.poli([(x + nx * ancho / 2 - ux * 0.6, y + ny * ancho / 2 - uy * 0.6), (x + ux * largo, y + uy * largo),
             (x - nx * ancho / 2 - ux * 0.6, y - ny * ancho / 2 - uy * 0.6)], capa)


_parada_vieja, _sentada_vieja = LC.parada, LC.sentada


def parada(**kw):
    """La de lya_cuerpo.parada con mechones en la panza, el muslo y el pecho."""
    lo = _parada_vieja(**kw)
    b, r = kw.get("bajar", 0.0), kw.get("resp", 0.0)
    for x in (23.4, 26.8, 30.2):
        mechon(lo, x, 39.6 + b, 104, 1.7, 2.6)
    for th in (138, 158):
        a = math.radians(th)
        mechon(lo, 19.6 + 6.4 * math.cos(a), 32.0 + b - r * 0.4 + 6.6 * math.sin(a), th + 8, 1.8, 2.6)
    mechon(lo, 43.0, 36.6 + b - r * 0.5, 50, 1.6, 2.4)
    return lo


def sentada(**kw):
    """La de lya_cuerpo.sentada con mechones en el pecho y el anca."""
    lo = _sentada_vieja(**kw)
    mechon(lo, 39.2, 37.2, 30, 1.6, 2.4)
    mechon(lo, 39.8, 34.6, 10, 1.4, 2.2)
    for th in (205, 228):
        a = math.radians(th)
        mechon(lo, 26.4 + 7.6 * math.cos(a), 43.2 + 6.0 * math.sin(a), th, 1.8, 2.6)
    return lo


def poses():
    """-> [(nombre, Grabador)]: quieta, atenta, sentada, feliz, triste, aullar, dormir y pedir."""
    out = []
    with Parche():
        out.append(("quieta", parada(resp=0.5, cola_giro=4)))
        out.append(("atenta", parada(cola_giro=13, orejas="atentas", cab_dy=-1.0, cab_giro=-6, alta=True)))
        out.append(("sentada", sentada(giro=-3, resp=0.3)))
        lo = parada(cola_giro=16, alta=True, boca="lengua", ojos="felices", cab_giro=-5, cab_dy=-0.4)

        def meneo(dib, e, aa):
            for r, ab in ((4.0, 26), (6.4, 22)):
                _onda(dib, 7.2, 13.2, r, 215, ab, 0.7, e)
        lo.adornos.append(meneo)
        out.append(("feliz", lo))
        lo = sentada(ojos="tristes", orejas="caidas", cab=(41.8, 20.4), giro=26, cola_giro=-4)
        out.append(("triste", lo))
        cx, cy, giro = 40.4, 18.4 - 0.6, -46
        lo = sentada(ojos="cerrados", boca="aullido", cab=(cx, cy), giro=giro, cola_giro=6)
        (nx, ny), = LC.girar([(12.6, 1.4)], giro)

        def ondas(dib, e, aa, x0=cx + nx, y0=cy + ny):
            for r in (4.6, 7.4, 10.2):
                _onda(dib, x0, y0, r, giro, 30, 0.75, e)
        lo.adornos.append(ondas)
        out.append(("aullar", lo))
        lo = LC.dormir(resp=0.5)

        def zetas(dib, e, aa):
            _zeta(dib, 49.6, 26.0, 2.6, 0.7, e)
            _zeta(dib, 53.6, 17.6, 3.6, 0.8, e)
        lo.adornos.append(zetas)
        out.append(("dormir", lo))
        lo = sentada(boca="lengua", ojos="brillosos", manos="una", fase=1, giro=-8, cab=(41.4, 16.8), cola_giro=12)
        _salchicha(lo, 49.4, 6.8, 10.4, 4.2, 18)

        def brillo(dib, e, aa):
            _destello(dib, 43.0, 4.8, 1.9, e)
            _destello(dib, 56.2, 12.4, 1.5, e)
        lo.adornos.append(brillo)
        out.append(("pedir", lo))
    return out


# ---------------------------------------------------------------------------
# Los cuadros del juego (1.8.0): todas las poses de Lya.lua en el acabado B
# ---------------------------------------------------------------------------
def _con_adornos(lo, fn):
    """Agrega un adorno que se tiñe (fn(dib, e) en pixeles del dibujo de hoy, x e)."""
    lo.adornos.append(lambda dib, e, aa: fn(dib, e))
    return lo


def _zetas(lo, lista):
    """Las "z" al dormir: (x, y, tamaño, grosor) en pixeles del dibujo de hoy."""
    return _con_adornos(lo, lambda dib, e: [_zeta(dib, x, y, t, g, e) for x, y, t, g in lista])


def _destellos(lo, lista):
    return _con_adornos(lo, lambda dib, e: [_destello(dib, x, y, r, e) for x, y, r in lista])


def _ondas_de(lo, x0, y0, radios, rumbo, abre, ancho=0.75):
    return _con_adornos(lo, lambda dib, e: [_onda(dib, x0, y0, r, rumbo, abre, ancho, e) for r in radios])


def _trazos(lo, lineas, ancho=0.7):
    """Rayitas que se tiñen (las de la vuelta al buscarse la cola)."""
    def fn(dib, e):
        for pts in lineas:
            dib.line([(x * e, y * e) for x, y in pts], fill=255, width=max(1, round(ancho * e)), joint="curve")
    return _con_adornos(lo, fn)


def _rayitas(lo, lado):
    """lya_cuerpo.rayitas, en trazos curvos: dos rayitas de la vuelta, arriba y abajo."""
    arriba = [(2.4, 10.4), (4.0, 10.6), (5.2, 11.6), (5.9, 12.9)]
    abajo = [(52.4, 32.4), (53.2, 33.8), (54.4, 34.8), (56.0, 34.9)]
    if lado < 0:
        arriba = [(LC.W - x, y) for x, y in arriba]
        abajo = [(LC.W - x, y) for x, y in abajo]
    return _trazos(lo, [arriba, abajo])


def _cara_frente(lo, cx=30.0):
    """La cara de frente (cola4): las orejas por dentro, los ojos almendrados, la nariz, la lengua y
    el rombo de la pañoleta (lya_cuerpo los pone pixel a pixel)."""
    orejas = [list(t) for t in lo.orejas]

    def fn(dib, e, aa, _):
        def P(pts):
            return [(x * e, y * e) for x, y in pts]
        for tri in orejas:
            dib.polygon(P(tri), fill=OREJA + (255,))
            mx, my = sum(x for x, _ in tri) / 3, sum(y for _, y in tri) / 3
            dib.polygon(P([(mx + (x - mx) * 0.55, my + (y - my) * 0.55 + 0.3) for x, y in tri]), fill=OREJA_HONDO + (255,))
        for s in (-1, 1):
            ox = cx + s * 3.6
            almendra = [(ox - s * 1.6, 16.2), (ox - s * 0.8, 15.1), (ox + s * 0.6, 14.9), (ox + s * 1.5, 15.7),
                        (ox + s * 0.7, 16.8), (ox - s * 0.6, 16.9)]
            dib.polygon(P(almendra), fill=LC.OJO_OSCURO + (255,))
            dib.polygon(P(LC.elipse_pts(ox + s * 0.05, 15.95, 1.05, 0.85, n=16)), fill=LC.OJO + (255,))
            dib.polygon(P(LC.elipse_pts(ox, 16.0, 0.5, 0.55, n=12)), fill=LC.PUPILA + (255,))
            dib.polygon(P(LC.elipse_pts(ox - 0.35, 15.6, 0.26, 0.24, n=8)), fill=LC.BRILLO_OJO + (255,))
            _linea(dib, P([(ox - s * 1.8, 15.9), (ox - s * 0.9, 14.8), (ox + s * 0.6, 14.6), (ox + s * 1.7, 15.5)]),
                   0.4, LC.PIEL["linea"] + (255,), e)
        dib.polygon(P(LC.elipse_pts(cx, 19.4, 3.0, 1.5, n=20)), fill=LC.PIEL["medio"] + (255,))
        dib.polygon(P(LC.elipse_pts(cx, 18.9, 1.45, 1.0, n=18)), fill=LC.NARIZ + (255,))
        dib.polygon(P(LC.elipse_pts(cx - 0.5, 18.5, 0.5, 0.28, n=10)), fill=LC.NARIZ_BRILLO + (255,))
        _linea(dib, P([(cx - 1.9, 20.9), (cx - 0.9, 21.4), (cx, 20.6), (cx + 0.9, 21.4), (cx + 1.9, 20.9)]), 0.35,
               LC.PIEL["linea"] + (255,), e)
        dib.polygon(P([(cx - 0.9, 21.2), (cx + 0.9, 21.2), (cx + 1.0, 22.6), (cx, 23.4), (cx - 1.0, 22.6)]),
                    fill=LC.LENGUA + (255,))
        _linea(dib, P([(cx, 21.6), (cx, 22.8)]), 0.25, LC.LENGUA_SOMBRA + (255,), e)
        # el rombo de Alfa sobre el pecho, facetado como en _pano
        rx, ry, R = cx, 28.6, 2.4
        dib.polygon(P([(rx, ry - R - 0.45), (rx + R * 0.82 + 0.45, ry), (rx, ry + R + 0.45), (rx - R * 0.82 - 0.45, ry)]),
                    fill=LC.VERDE_LINEA + (255,))
        for p1, p2, col in (((rx, ry - R), (rx - R * 0.82, ry), (246, 255, 232)), ((rx, ry - R), (rx + R * 0.82, ry), (214, 240, 196)),
                            ((rx - R * 0.82, ry), (rx, ry + R), (200, 232, 178)), ((rx + R * 0.82, ry), (rx, ry + R), (168, 212, 146))):
            dib.polygon(P([p1, p2, (rx, ry)]), fill=col + (255,))
    lo.encima_de_todo.append(fn)
    return lo


def _panoleta_libre(lo, nuca, garganta, tri, nudo=(0.0, 0.0)):
    """La pañoleta con su triángulo donde se pida (con la cabeza abajo el triángulo cuelga)."""
    (nx, ny), (gx, gy) = nuca, garganta
    lo.trazo([(nx, ny), (gx, gy)], [3.8, 3.8], TELA)
    ndx, ndy = nudo
    lo.poli([(nx - 0.4, ny - 0.6), (nx - 4.6 + ndx, ny + 2.0 + ndy), (nx - 3.6 + ndx * 0.8, ny + 3.6 + ndy),
             (nx - 1.8 + ndx * 0.5, ny + 4.4 + ndy)], TELA)
    lo.poli(tri, TELA)
    lo.panos.append(dict(nuca=nuca, garganta=garganta, tri=tri, rombo=True, nudo=nudo))


def _entre(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def agachada(cab=(49.0, 35.4), giro=72.0, ojos="abiertos", boca="cerrada", orejas="atras", cola_giro=8.0, resp=0.0):
    """De pie con la cabeza abajo, la nariz al suelo (olfatear, comer): el cuerpo de la parada y el
    cuello que baja hacia adelante. cab = el centro del cráneo; giro = cuánto baja la nariz."""
    lo = LC.Lienzo()
    r = resp
    # las patas del otro lado
    lo.trazo([(39.6, 36.0), (40.4, 42.2), (40.2, 48.4)], [4.0, 3.4, 3.0], LEJANA)
    LC.pie(lo, 40.2, 48.4, LEJANA, cerca=False)
    lo.trazo([(21.6, 36.0), (20.2, 42.6), (21.4, 48.4)], [4.8, 3.2, 2.8], LEJANA)
    LC.pie(lo, 21.4, 48.4, LEJANA, cerca=False)
    # el cuerpo (el de la parada)
    lo.elipse(19.6, 32.0 - r * 0.4, 7.2, 7.4 + r * 0.4, CUERPO)
    lo.elipse(28.6, 33.2 - r * 0.6, 10.4, 6.8 + r * 0.6, CUERPO)
    lo.elipse(38.4, 32.6 - r * 0.5, 6.8, 7.8 + r * 0.5, CUERPO)
    # el cuello: de la cruz y el pecho hacia la nuca y la garganta (baja hacia adelante)
    hx, hy = cab
    (nux, nuy), (gax, gay) = LC.girar([(-5.6, -2.2), (-1.6, 4.6)], giro)
    cruz, nuca_c = (39.8, 24.8), (hx + nux, hy + nuy)
    pecho, garg_c = (44.2, 38.0), (hx + gax, hy + gay)
    lo.poli([(33.4, 27.0), cruz, nuca_c, garg_c, pecho, (39.0, 37.0)], CUERPO)
    for x in (23.4, 26.8, 30.2):
        mechon(lo, x, 39.6, 104, 1.7, 2.6)
    for th in (138, 158):
        a = math.radians(th)
        mechon(lo, 19.6 + 6.4 * math.cos(a), 32.0 - r * 0.4 + 6.6 * math.sin(a), th + 8, 1.8, 2.6)
    # la cola arriba (le interesa lo que huele)
    LC.cola(lo, (13.6, 27.6), *LC.COLA_ALTA, giro=cola_giro)
    # las patas de este lado
    lo.trazo([(37.2, 37.0), (37.0, 42.6), (37.8, 48.4)], [4.6, 3.9, 3.4], PATA)
    LC.pie(lo, 37.8, 48.4, PATA)
    lo.trazo([(17.8, 36.4), (15.4, 42.6), (16.8, 48.4)], [5.8, 3.6, 3.2], PATA)
    LC.pie(lo, 16.8, 48.4, PATA)
    # la pañoleta: la banda rodea el cuello cerca de la cabeza y el triángulo cuelga de la garganta
    arriba, abajo = _entre(cruz, nuca_c, 0.5), _entre(pecho, garg_c, 0.45)
    nuca, garganta = _entre(arriba, abajo, 0.2), _entre(arriba, abajo, 0.86)
    gx, gy = garganta
    tri = [(gx - 4.2, gy - 0.8), (gx + 2.6, gy + 0.8), (gx - 1.2, gy + 7.6)]
    _panoleta_libre(lo, nuca, garganta, tri, nudo=(0.6, -0.4))
    LC.cabeza(lo, hx, hy, giro=giro, ojos=ojos, boca=boca, orejas=orejas)
    return lo


def _husmeo(lo, x, y):
    """Dos soplidos chiquitos junto a la nariz (se tiñen)."""
    return _ondas_de(lo, x, y, (1.6, 2.8), -30, 32, 0.55)


# ---------------------------------------------------------------------------
# 1.8.1: bostezo y rascarse
# ---------------------------------------------------------------------------
def rascando(pata=None, cab=(41.4, 19.8), giro=14.0, ojos="felices", boca="cerrada", orejas="caidas",
             cola_giro=0.0, resp=0.0):
    """Sentada, rascándose detrás de la oreja con la pata de atrás de este lado. pata = (rodilla, tobillo,
    pie) en pixeles del dibujo de hoy (None: la pata en el suelo, como en la sentada). La cabeza baja
    un poco y alza la nariz (gusto), y la oreja de ese lado cae hacia la pata."""
    lo = LC.Lienzo()
    r = resp
    hx, hy = cab
    baja = hy - 16.6                    # cuánto bajó la cabeza respecto a la sentada
    # la mano del otro lado, un poco adelante (se ve entre la de este lado y el pecho)
    lo.trazo([(38.6, 39.0), (39.6, 48.4)], [4.0, 3.0], LEJANA)
    LC.pie(lo, 39.6, 48.4, LEJANA, cerca=False)
    if pata is not None:                # la pata de atrás del otro lado, en el suelo
        lo.elipse(31.2, 48.7, 4.2, 1.5, LEJANA)
    # el cuerpo de la sentada; el cuello baja con la cabeza
    lo.elipse(26.4, 43.2 - r * 0.3, 8.2, 6.6 + r * 0.3, CUERPO)
    lo.elipse(30.4, 37.0 - r * 0.4, 7.0, 8.4 + r * 0.4, CUERPO, ang=14)
    lo.elipse(34.6, 33.4 - r * 0.5, 6.2, 7.4 + r * 0.3, CUERPO)
    lo.poli([(29.6, 29.0), (hx - 6.8, hy + 2.0), (hx + 0.6, hy + 3.8), (40.6, 33.0)], CUERPO)
    LC.cola(lo, (20.0, 46.6), *LC.COLA_SUELO, giro=cola_giro)
    if pata is None:
        lo.elipse(32.0, 48.6, 4.4, 1.6, PATA)
    # la mano de este lado, firme y un poco adelante (aguanta el cuerpo)
    lo.trazo([(36.6, 37.0), (37.4, 42.8), (37.8, 48.4)], [4.6, 3.9, 3.4], FRENTE)
    LC.pie(lo, 37.8, 48.4, FRENTE)
    mechon(lo, 39.6, 36.0, 24, 1.6, 2.4)
    for th in (205, 228):
        a = math.radians(th)
        mechon(lo, 26.4 + 7.6 * math.cos(a), 43.2 + 6.0 * math.sin(a), th, 1.8, 2.6)
    LC.panoleta(lo, (hx - 7.4, hy + 6.8 - r * 0.3), (hx - 0.4, hy + 9.8 - r * 0.3), (38.6, 35.2 + baja * 0.5 - r * 0.5))
    if pata is not None:
        rodilla, tobillo, pie = pata
        # el muslo es el anca, que se adelanta; lo que se ve subir es la pata desde la rodilla
        lo.elipse(28.2, 41.8, 8.4, 6.2, CUERPO, ang=-10)
        lo.trazo([(32.6, 41.6), rodilla, tobillo, pie], [5.0, 4.4, 3.4, 3.0], PATA_ALTA)
        (tx, ty), (px_, py_) = tobillo, pie
        a = math.atan2(py_ - ty, px_ - tx)
        fx, fy = px_ + math.cos(a) * 1.1, py_ + math.sin(a) * 1.1
        lo.elipse(fx, fy, 2.5, 1.4, PATA_ALTA, ang=math.degrees(a))
        lo.patas.append((fx, fy, PATA_ALTA, -math.degrees(a)))
    LC.cabeza(lo, hx, hy - r * 0.5, giro=giro, ojos=ojos, boca=boca, orejas=orejas)
    return lo


def _rasca(lo, pie, lado):
    """Las rayitas del rasqueo junto al pie (se tiñen): dos arcos cortos por fuera."""
    x, y = pie
    if lado:
        lineas = [[(x - 3.8, y - 3.0), (x - 5.0, y - 1.6), (x - 5.2, y + 0.2)], [(x - 1.6, y - 4.8), (x - 0.2, y - 5.8), (x + 1.4, y - 5.8)]]
    else:
        lineas = [[(x - 4.0, y + 0.4), (x - 5.2, y + 2.0), (x - 5.0, y + 3.6)], [(x - 3.0, y - 3.8), (x - 1.8, y - 5.0), (x - 0.2, y - 5.4)]]
    return _trazos(lo, lineas, 0.75)


# Los cuadros nuevos de la 1.8.1 (en este orden, al final de ORDEN de Lya.lua) y cómo pasan (para la hoja
# y las animaciones; en el juego van en POSES de Lya.lua con estos mismos valores).
NUEVAS_181 = ["bostezo1", "bostezo2", "bostezo3", "bostezo4", "rascarse1", "rascarse2", "rascarse3", "rascarse4"]
POSES_181 = {
    "bostezo": {"cada": 0.22, "unaVez": True,
                "cuadros": ["bostezo1", "bostezo2", "bostezo2", "bostezo2", "bostezo2", "bostezo2", "bostezo1",
                            "bostezo3", "bostezo3", "bostezo4", "bostezo4", "bostezo4", "bostezo4", "bostezo4"]},
    "rascarse": {"cada": 0.1, "unaVez": True,
                 "cuadros": ["rascarse1"] + ["rascarse2", "rascarse3"] * 6 + ["rascarse1"] + ["rascarse4"] * 8},
}


def cuadros_181():
    """-> [(nombre, Grabador)]: bostezo1-4 y rascarse1-4 (1.8.1), en el orden de NUEVAS_181."""
    out = []
    with Parche():
        # bostezo: sentada (el de estirarse es de pie): abre poco, abre todo con la cabeza atrás y los
        # ojos apretados, cierra relamiéndose y se queda con ojos de sueño
        out.append(("bostezo1", sentada(ojos="apretados", boca="bostezo-medio", orejas="atras", cab=(41.2, 16.4),
                                        giro=-12, resp=0.5, cola_giro=2)))
        out.append(("bostezo2", sentada(ojos="apretados", boca="bostezo-grande", orejas="atras", cab=(40.6, 16.2),
                                        giro=-28, resp=1.0, cola_giro=4)))
        out.append(("bostezo3", sentada(ojos="cerrados", boca="lengua", orejas="arriba", cab=(41.4, 16.8), giro=-3,
                                        resp=0.4, cola_giro=2)))
        out.append(("bostezo4", sentada(ojos="somnolientos", boca="cerrada", orejas="arriba", cab=(41.6, 17.4),
                                        giro=5, resp=0.0)))
        # rascarse: sube la pata, rasca rápido detrás de la oreja (dos tiempos con sus rayitas) y se queda contenta
        out.append(("rascarse1", rascando(((34.6, 41.0), (34.2, 36.2), (33.0, 32.0)), cab=(41.4, 18.4), giro=8,
                                          ojos="abiertos", orejas="caidas")))
        lo = rascando(((35.2, 39.8), (32.6, 30.6), (30.4, 22.6)), cab=(41.0, 20.6), giro=-8, ojos="felices",
                      cola_giro=4)
        out.append(("rascarse2", _rasca(lo, (29.8, 21.6), True)))
        lo = rascando(((35.4, 40.4), (33.2, 32.4), (31.2, 25.2)), cab=(41.0, 21.2), giro=-4, ojos="felices",
                      boca="lengua", cola_giro=-2)
        out.append(("rascarse3", _rasca(lo, (30.8, 24.2), False)))
        out.append(("rascarse4", rascando(None, cab=(41.4, 16.8), giro=-4, ojos="felices", boca="lengua",
                                          orejas="arriba", cola_giro=8)))
    return out


def cuadros_juego():
    """-> [(nombre, Grabador)] en el orden de ORDEN de src/Alfa_Lya/Lya.lua: las 39 poses de hoy (las
    de lya_cuerpo.cuadros, dibujadas de nuevo) y las nuevas de la 1.8.0: feliz, triste, comer y
    olfatear. Un nombre que empieza con "~" se pinta al espejo (el otro lado de la vuelta)."""
    out = []

    def add(n, lo):
        out.append((n, lo))
    with Parche():
        QUIETA = [(0, 0.0), (7, 0.5), (13, 1.0), (7, 0.5)]
        for ojos, suf in (("abiertos", ""), ("cerrados", "-parpadeo")):
            for i, (cg, r) in enumerate(QUIETA):
                add(f"quieta{i + 1}{suf}", parada(cola_giro=cg, resp=r, ojos=ojos))
        for ojos, suf in (("abiertos", ""), ("cerrados", "-parpadeo")):
            for i, cg in enumerate((1, 13)):
                add(f"atenta{i + 1}{suf}", parada(cola_giro=cg, orejas="atentas", cab_dy=-1.0, cab_giro=-6, alta=True,
                                                   ojos=ojos))
        for ojos, suf in (("abiertos", ""), ("cerrados", "-parpadeo")):
            for i, (cg, r) in enumerate(((0, 0.0), (10, 1.0))):
                add(f"sentada{i + 1}{suf}", sentada(cola_giro=cg, resp=r, ojos=ojos, giro=-3))
        # pedir: la manita arriba, la lengua, la salchicha y su destello (que va y viene)
        PEDIR = [("una", 0, -10, (41.4, 17.2), 0, 0), ("una", 1, -6, (41.4, 16.8), 12, 1),
                 ("dos", 1, -12, (42.0, 15.6), 6, 0)]
        for i, (manos, fase, giro, cab, cg, sy) in enumerate(PEDIR):
            lo = sentada(boca="lengua", ojos="brillosos", manos=manos, fase=fase, giro=giro, cab=cab, cola_giro=cg)
            _salchicha(lo, 49.4, 6.4 + sy, 10.4, 4.2, 18)
            _destellos(lo, [(42.6 + (i % 2) * 14.0, 2.6 + sy + (i % 2) * 9.0, 1.8 - (i % 2) * 0.3)])
            add(f"pedir{i + 1}", lo)
        for i in range(6):
            add(f"correr{i + 1}", LC.correr(i))
        add("cola1", _rayitas(LC.cola_lado(0), 1))
        add("cola2", LC.cola_espalda(0))
        add("~cola3", _rayitas(LC.cola_lado(1), 1))
        add("cola4", _cara_frente(LC.cola_frente()))
        for i in range(2):
            lo = LC.dormir(resp=1.0 * i)
            if i == 0:
                _zetas(lo, [(50.2, 27.2, 2.6, 0.7)])
            else:
                _zetas(lo, [(51.0, 24.4, 2.6, 0.7), (54.0, 16.2, 3.6, 0.8)])
            add(f"dormir{i + 1}", lo)
        for abre in (0, 1):
            cx, cy, giro = 40.4, 18.4 - abre * 0.6, -40 - 6 * abre
            lo = sentada(ojos="cerrados", boca="aullido", orejas="arriba", cab=(cx, cy), giro=giro, cola_giro=6 * abre)
            (nx, ny), = LC.girar([(12.4, 1.6)], giro)
            add(f"aullar{abre + 1}", _ondas_de(lo, cx + nx, cy + ny, (4.6, 7.4) if not abre else (4.4, 6.8, 9.2), giro, 28))
        for i in range(3):
            add(f"saltar{i + 1}", LC.saltar(i))
        add("estirarse1", LC.reverencia())
        add("estirarse2", LC.reverencia(ojos="cerrados", boca="bostezo", hondo=1.0, orejas="atras"))
        add("estirarse3", parada(ojos="cerrados", boca="bostezo", cab_giro=-24, cab_dy=-0.6, cola_giro=-6, orejas="atras"))
        # --- 1.8.0: las nuevas ---
        # feliz: la cola arriba que se menea (tres tiempos), la lengua y los ojos contentos
        for i, (cg, r) in enumerate(((6, 0.2), (17, 0.7), (28, 0.3))):
            lo = parada(cola_giro=cg, alta=True, boca="lengua", ojos="felices", cab_giro=-5, cab_dy=-0.4, resp=r)
            if i != 1:
                (tx, ty), = LC.girar([LC.COLA_ALTA[0][-1]], cg)
                _ondas_de(lo, 13.6 + tx - 0.6, 27.6 + ty - 1.4, (3.4, 5.4), 232 if i == 0 else 252, 22, 0.7)
            add(f"feliz{i + 1}", lo)
        # triste: sentada, la cabeza baja, las orejas caídas y una lágrima; respira despacio
        for ojos, suf in (("tristes", ""), ("cerrados", "-parpadeo")):
            for i, (cg, r) in enumerate(((-4, 0.0), (-1, 0.8))):
                add(f"triste{i + 1}{suf}", sentada(ojos=ojos, orejas="caidas", cab=(41.8, 20.4 - r * 0.3), giro=26,
                                                    cola_giro=cg, resp=r))
        # comer: la salchicha en el suelo, la muerde, la mastica y se relame
        lo = agachada(cab=(49.0, 35.4), giro=72, ojos="brillosos", cola_giro=10)
        _salchicha(lo, 52.4, 49.0, 9.0, 3.4, -2)
        add("comer1", lo)
        lo = agachada(cab=(49.4, 36.2), giro=78, ojos="felices", cola_giro=22)
        _salchicha(lo, 52.2, 48.8, 9.0, 3.4, -6, capa=BOCADO)
        add("comer2", lo)
        lo = agachada(cab=(48.6, 31.0), giro=40, ojos="felices", cola_giro=8, resp=0.4)
        (bx, by), = LC.girar([(8.4, 3.6)], 40)
        _salchicha(lo, 48.6 + bx, 31.0 + by + 1.6, 6.4, 3.0, 96, capa=BOCADO)
        add("comer3", lo)
        lo = parada(cola_giro=18, alta=True, boca="lengua", ojos="felices", cab_giro=-8, cab_dy=-0.4, resp=0.5)
        _destellos(lo, [(56.4, 10.6, 1.7), (51.6, 5.2, 1.2)])
        add("comer4", lo)
        # olfatear: la nariz al suelo, va y viene un poquito, y dos soplidos
        for i, (cab, giro, cg) in enumerate((((49.0, 35.4), 72, 8), ((49.4, 36.2), 77, 14), ((48.6, 34.8), 67, 4))):
            lo = agachada(cab=cab, giro=giro, cola_giro=cg)
            if i:
                (nx, ny), = LC.girar([(11.8, 1.2)], giro)
                _husmeo(lo, cab[0] + nx + 1.6, cab[1] + ny - 0.6)
            add(f"olfatear{i + 1}", lo)
    return out


# La hoja del juego: cada cuadro de 120 x 108 empieza cada PASO_JUEGO texeles (un margen vacío entre
# cuadros, para que el filtro lineal del juego no tome pixeles del vecino), 8 por fila en una hoja
# de 1024 x 1024 (potencia de 2, como pide el juego).
PASO_JUEGO = 128
HOJA_JUEGO = (1024, 1024)
COLS_JUEGO = HOJA_JUEGO[0] // PASO_JUEGO


def pintar_juego(nombre, rec):
    """-> (pelaje, borde) del cuadro en el acabado B (con el espejo si el nombre empieza con "~")."""
    p, b = pintar(rec, ACABADOS["B"])
    if nombre.startswith("~"):
        p, b = p.transpose(Image.FLIP_LEFT_RIGHT), b.transpose(Image.FLIP_LEFT_RIGHT)
    return p, b


def orilla_limpia(im, margen=1):
    """Cuántos pixeles visibles hay en las `margen` filas y columnas de la orilla del cuadro (0 = nada se corta)."""
    a = im.getchannel("A")
    w, h = a.size
    n = 0
    for caja in ((0, 0, w, margen), (0, h - margen, w, h), (0, 0, margen, h), (w - margen, 0, w, h)):
        n += sum(a.crop(caja).histogram()[1:])
    return n


def hojas_juego(destino=MEDIA_LYA, muestra=None):
    """Escribe lya-cuerpo.tga y lya-cuerpo-borde.tga (las que carga el juego). -> código de salida."""
    lista = cuadros_juego()
    lua = LC.orden_lua()
    # 1.8.1: bostezo y rascarse entran a la hoja cuando Lya.lua ya los tiene en ORDEN (al final)
    if NUEVAS_181[0] in lua:
        lista += cuadros_181()
    nombres = [n.lstrip("~") for n, _ in lista]
    if lua != nombres:
        print("ORDEN no cuadra con Lya.lua:\n  aquí:", nombres, "\n  Lya.lua:", lua)
        return 1
    filas = -(-len(lista) // COLS_JUEGO)
    assert filas * PASO_JUEGO <= HOJA_JUEGO[1], "no caben"
    pelo = Image.new("RGBA", HOJA_JUEGO, (0, 0, 0, 0))
    borde = Image.new("RGBA", HOJA_JUEGO, (255, 255, 255, 0))
    malos = []
    pares = []
    for i, (n, rec) in enumerate(lista):
        p, b = pintar_juego(n, rec)
        assert p.size == (CW, CH), p.size
        if orilla_limpia(p) or orilla_limpia(b):
            malos.append(n.lstrip("~"))
        x, y = (i % COLS_JUEGO) * PASO_JUEGO, (i // COLS_JUEGO) * PASO_JUEGO
        pelo.paste(p, (x, y))
        borde.paste(b, (x, y))
        pares.append((n.lstrip("~"), (p, b)))
    if malos:
        print("se salen del cuadro (la orilla debe quedar vacía):", ", ".join(malos))
        return 1
    destino.mkdir(parents=True, exist_ok=True)
    pelo.save(destino / "lya-cuerpo.tga")
    borde.save(destino / "lya-cuerpo-borde.tga")
    print(len(lista), "cuadros de", CW, "x", CH, "en", destino / "lya-cuerpo.tga", "(", HOJA_JUEGO, ", paso", PASO_JUEGO, ")")
    colita(destino)
    if muestra:
        hoja_muestra(pares, muestra)
    return 0


def hoja_muestra(pares, carpeta, z=2):
    """Cada cuadro ampliado sobre fondo oscuro y claro, con su nombre (para revisar a ojo)."""
    carpeta.mkdir(parents=True, exist_ok=True)
    cols = 9
    cw, ch = CW * z + 8, CH * z + 22
    filas = -(-len(pares) // cols)
    hoja = Image.new("RGBA", (cols * cw, filas * ch * 2), (0, 0, 0, 255))
    d = ImageDraw.Draw(hoja)
    for j, fondo_c in enumerate(((22, 28, 25), (180, 186, 178))):
        for i, (n, (p, b)) in enumerate(pares):
            x, y = (i % cols) * cw, (j * filas + i // cols) * ch
            celda = Image.new("RGBA", (CW, CH), fondo_c + (255,))
            celda.alpha_composite(componer(p, b))
            hoja.paste(celda.resize((CW * z, CH * z), Image.LANCZOS), (x + 4, y + 18))
            d.text((x + 6, y + 3), n, font=inter("medium", 12), fill=(200, 210, 200, 255))
    destino = carpeta / "lya-juego-hoja.png"
    hoja.convert("RGB").save(destino)
    print("hoja:", destino)


# ---------------------------------------------------------------------------
# La colita del globo (1.8.0): sale del borde de abajo y apunta hacia ella
# ---------------------------------------------------------------------------
# En el juego se pinta de COLITA_PX[0] x COLITA_PX[1] px (Lya.lua) con su orilla izquierda en la
# del globo y COLITA_SOLAPE px arriba de su borde de abajo (tapa la línea del borde donde nace). Se
# dibuja al doble (texturas de 64 x 32) y se tiñe: el relleno con el panel del Kit y la orilla con
# su línea fuerte. Del lado derecho, el juego la voltea con SetTexCoord.
COLITA_PX = (32, 16)
COLITA_SOLAPE = 1.0
COLITA_BASE = (12.0, 25.0)       # dónde nace (x, en px del cuadro de la colita), en el borde del globo
COLITA_PUNTA = (3.0, 12.5)       # la punta, abajo a la izquierda (11,5 px bajo el globo)


def colita(destino=MEDIA_LYA):
    """Escribe lya-colita.tga (el relleno) y lya-colita-borde.tga (sus dos orillas), blancas para teñir."""
    z, k = 2, 8                    # pixeles de la textura por px del juego; sobremuestreo
    W, H = COLITA_PX[0] * z, COLITA_PX[1] * z
    e = z * k
    (b0, b1), (tx, ty) = COLITA_BASE, COLITA_PUNTA
    s = COLITA_SOLAPE
    tri = [(b1, s), (tx, ty), (b0, s)]
    relleno = nueva(W * k, H * k)
    ImageDraw.Draw(relleno).polygon([(x * e, y * e) for x, y in [(b1, 0.0)] + tri + [(b0, 0.0)]], fill=255)
    linea = nueva(W * k, H * k)
    ImageDraw.Draw(linea).line([(x * e, y * e) for x, y in tri], fill=255, width=e, joint="curve")
    # la línea por fuera del relleno: lo que tapa el relleno del globo se queda adentro
    for m, nombre in ((relleno, "lya-colita.tga"), (linea, "lya-colita-borde.tga")):
        im = Image.new("RGBA", (W, H), (255, 255, 255, 0))
        im.putalpha(m.reduce(k))
        im.save(destino / nombre)
    print("colita:", destino / "lya-colita.tga", W, "x", H)


# ---------------------------------------------------------------------------
# Pintar un cuadro
# ---------------------------------------------------------------------------
def _poli_en(dib, pts, e, fill):
    dib.polygon([(x * e, y * e) for x, y in pts], fill=fill)


def pintar(rec, ac, w=LC.W, h=LC.H):
    """Un Grabador con el acabado ac (ACABADOS[x]) -> (pelaje RGBA, borde RGBA) de w*T x h*T."""
    aa = ac["aa"]
    k = SS if aa else 1             # lienzo de trabajo: x SS en los suaves, la textura en el pixel
    e = T * k                       # pixeles de trabajo por pixel del dibujo de hoy
    W, H = w * T * k, h * T * k
    capas = sorted({c for _, c in rec.ops})
    # 1) la máscara de cada capa, dibujada en grande y suavizada (en el pixel, se corta después)
    mascaras, grandes = {}, {}
    for c in capas:
        m = nueva(w * F, h * F)
        d = ImageDraw.Draw(m)
        for pts, cc in rec.ops:
            if cc == c:
                _poli_en(d, pts, F, 255)
        m = suavizar(m, SUAVE.get(c, 0.5) * F)
        grandes[c] = m
        mascaras[c] = m if aa else umbral(m.reduce(SS), 128)
    # 2) lo que se ve de cada capa: la más cercana gana
    rango = {c: i + 1 for i, c in enumerate(capas)}
    ident = nueva(W, H)
    for c in capas:
        ident.paste(rango[c], (0, 0), mascaras[c])
    vista = {c: ident.point(lambda v, r=rango[c]: 255 if v == r else 0) for c in capas}
    silueta = ident.point(lambda v: 255 if v else 0)
    pielvista = nueva(W, H)
    for c in capas:
        if GRUPO[c] == "piel":
            pielvista = o_(pielvista, vista[c])
    # 3) la luz de cada grupo (sobre su forma entera) y las sombras de lo de enfrente
    grupos = {}
    for c in capas:
        grupos.setdefault(VOLUMEN.get(c, c), []).append(c)
    pelo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for vol, cs in grupos.items():
        g = GRUPO[cs[0]]
        forma = nueva(w * F, h * F)
        for c in cs:
            forma = o_(forma, grandes[c])
        luz = sombreado(forma, F, **ac.get("luz", {}))
        if not aa:
            luz = luz.reduce(SS)
        for c in cs:
            cerca = nueva(W, H)
            for c2 in capas:
                if c2 > c and (c, c2) not in SIN_ORILLA:
                    cerca = o_(cerca, vista[c2])
            # la sombra que echa lo de enfrente (abajo a la derecha de su orilla)
            sombra = desplazar(cerca, 0.5 * e, 0.7 * e).filter(ImageFilter.GaussianBlur(0.6 * e))
            sombra = y_(sombra, vista[c])
            l2 = ImageChops.subtract(luz, sombra.point(lambda v: v * 0.45))
            col = colorear(l2, ac["paletas"][g], ac["escalones"])
            pelo.paste(col, (0, 0), vista[c])
            # una luz en la orilla de lo que va delante de otra parte (la cabeza sobre el cuello,
            # la oreja sobre el cráneo): en una loba negra es lo que separa las partes
            atras = nueva(W, H)
            for c2 in capas:
                if c2 < c and (c2, c) not in SIN_ORILLA:
                    atras = o_(atras, vista[c2])
            if ac.get("brillo_interno") and g in ("piel", "tela"):
                ancho = ac["brillo_interno"]
                junto = dilatar(atras, ancho, suave=aa) if aa else dilatar(atras, 1, suave=False)
                rim = y_(junto, vista[c])
                claro = ac["paletas"][g][-2][1]
                pelo.paste(claro + (255,), (0, 0), rim.point(lambda v, f=ac["brillo_fuerza"]: v * f))
            # la orilla oscura junto a lo que está más cerca
            if ac["linea"]:
                ancho = ac["linea"]
                junto = dilatar(cerca, ancho, suave=aa) if aa else dilatar(cerca, 1, suave=False)
                orilla = y_(junto, vista[c])
                oscuro = ac["paletas"][g][0][1]
                pelo.paste(oscuro + (255,), (0, 0), orilla)
    # 4) el pelo: rayitas claras desde la orilla de arriba (lomo, anca, cola y cabeza)
    dib = ImageDraw.Draw(pelo)
    if ac.get("pelaje"):
        _pelaje(dib, pelo, vista, capas, e, aa, ac)
    # 5) la cara, las orejas por dentro, la pañoleta y las patitas
    for cara in rec.caras:
        _cara(dib, pelo, cara, e, aa, vista.get(CABEZA))
    tapa = vista.get(PATA_ALTA)
    for p in rec.panos:
        if tapa is None:
            _pano(dib, p, e, aa, ac)
        else:   # 1.8.1: la pata que rasca va delante de la pañoleta: sus pliegues y su rombo no la pisan
            capa = Image.new("RGBA", pelo.size, (0, 0, 0, 0))
            _pano(ImageDraw.Draw(capa), p, e, aa, ac)
            capa.putalpha(menos(capa.getchannel("A"), tapa))
            pelo.alpha_composite(capa)
    for x, y, c, ang in rec.patas:
        if c in (PATA, FRENTE, PATA_ALTA):
            _dedos(dib, x, y, ang, e, aa, vista.get(c))
    for fn in rec.encima_de_todo:
        fn(dib, e, aa, None)
    # el polvito del galope (lya_cuerpo.correr: un pixel cada uno), en bolitas suaves fuera del cuerpo
    for (px_, py_), al in getattr(rec, "polvo", {}).items():
        x, y, r = (px_ + 0.5) * e, (py_ + 0.5) * e, 0.6 * e
        dib.ellipse([x - r, y - r, x + r, y + r], fill=LC.POLVO + (al,))
    # 5) el contorno oscuro y, más afuera, el borde que se tiñe
    co, bo = ac["contorno"], ac["borde"]
    if aa:
        fuera1 = dilatar(silueta, co)
        fuera2 = dilatar(silueta, co + bo)
    else:
        fuera1 = dilatar(silueta, co, suave=False)
        fuera2 = dilatar(silueta, co + bo, suave=False)
    contorno = menos(fuera1, silueta)
    pelo.paste(CONTORNO + (255,), (0, 0), contorno)
    if ac.get("luz_borde") and aa:
        # una luz fina azulada en la orilla de arriba a la izquierda (el pelo negro se lee de noche)
        arriba = menos(silueta, desplazar(silueta, 0.55 * e, 0.7 * e))
        arriba = y_(arriba, pielvista)
        pelo.paste((110, 138, 196, 255), (0, 0), arriba.point(lambda v: v * 0.55))
    borde = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    borde.putalpha(menos(fuera2, fuera1))
    # los adornos que se tiñen (z, ondas, destellos), fuera de la silueta y su contorno
    ador = nueva(W, H)
    dador = ImageDraw.Draw(ador)
    for fn in rec.adornos:
        fn(dador, e, aa)
    ador = menos(ador, fuera1)
    borde.putalpha(o_(borde.getchannel("A"), ador))
    return reducir(pelo, k), reducir(borde, k)


def _pelaje(dib, im, vista, capas, e, aa, ac):
    """Rayitas de pelo: cada tanto, desde la primera fila de pelaje de arriba, una rayita que baja
    hacia atrás, del tono claro (se ven donde da la luz)."""
    W, H = im.size
    piel = nueva(W, H)
    for c in capas:
        if GRUPO[c] == "piel" and c not in (PATA, OREJA_C, PATA_ALTA):
            piel = o_(piel, vista[c])
    pm = piel.load()
    paso = max(2, round(ac["pelaje"] * e))
    claro = ac["paletas"]["piel"][-2][1]
    medio = ac["paletas"]["piel"][-3][1]
    largo = 1.5 * e
    capa = Image.new("RGBA", im.size, (0, 0, 0, 0))
    dib = ImageDraw.Draw(capa)
    for x in range(paso // 2, W, paso):
        y = 0
        while y < H and not pm[x, y]:
            y += 1
        if y >= H - 2:
            continue
        y0 = y + 0.35 * e
        for j, (col, l) in enumerate(((claro, largo), (medio, largo * 0.7))):
            xx = x - j * 0.9 * e
            yy = y0 + j * 0.9 * e
            if not (0 <= int(xx) < W and 0 <= int(yy) < H and pm[int(xx), int(yy)]):
                continue
            fin = (xx - 0.55 * l, yy + l)
            if not (0 <= int(fin[0]) < W and 0 <= int(fin[1]) < H and pm[int(fin[0]), int(fin[1])]):
                continue
            a = 255 if not aa else 150
            dib.line([(xx, yy), fin], fill=col + (a,), width=max(1, round(0.32 * e)))
    capa.putalpha(ImageChops.multiply(capa.getchannel("A"), piel))
    im.alpha_composite(capa)


def _transf(cara, e):
    cx, cy, giro, sx = cara["cx"], cara["cy"], cara["giro"], cara["sx"]

    def t(pts):
        return [((cx + sx * x) * e, (cy + y) * e) for x, y in LC.girar(pts, giro)]
    return t


def _linea(dib, pts, ancho, col, e):
    dib.line(pts, fill=col, width=max(1, round(ancho * e)), joint="curve")


def _cara(dib, im, cara, e, aa, cabeza):
    """Ojo, ceja, nariz, boca y la oreja por dentro (en pixeles del dibujo de hoy, x e)."""
    t0 = _transf(cara, e)

    def t(pts, ojo=False):
        if ojo:
            pts = [(3.6 + (x - 3.6) * 1.18, -1.3 + (y + 1.3) * 1.18) for x, y in pts]
        return t0(pts)
    ojos, boca = cara["ojos"], cara["boca"]
    # la oreja por dentro, dos tonos (no con la nariz al cielo)
    if not cara["nariz_arriba"]:
        de = cara["dentro"]
        cxo = sum(x for x, _ in de) / 3
        cyo = sum(y for _, y in de) / 3
        dib.polygon(t(de), fill=OREJA + (255,))
        hondo = [(cxo + (x - cxo) * 0.55, cyo + (y - cyo) * 0.55 + 0.3) for x, y in de]
        dib.polygon(t(hondo), fill=OREJA_HONDO + (255,))
    # la boca
    if boca in ABRE:
        ang = ABRE[boca]
        bis = (3.6, 3.0)
        dentro = [(4.2, 2.5), (10.0, 2.0), LC.girar([(9.4, 2.6)], ang, *bis)[0], (4.4, 3.2)]
        dib.polygon(t(dentro), fill=BOCA + (255,))
        dib.polygon(t([(9.2, 1.9), (9.9, 1.9), (9.5, 3.1)]), fill=DIENTE + (255,))      # el colmillo
        if boca == "bostezo":
            dib.polygon(t([LC.girar([(5.4, 3.0)], ang, *bis)[0], LC.girar([(8.6, 2.9)], ang, *bis)[0],
                           LC.girar([(7.8, 3.6)], ang, *bis)[0]]), fill=LC.LENGUA + (255,))
        elif boca in ("bostezo-medio", "bostezo-grande"):
            # 1.8.1: la lengua sobre la quijada, con la punta enroscada hacia arriba, y el colmillo de abajo
            def q(pts):
                return t(LC.girar(pts, ang, *bis))
            lengua = [(4.6, 2.9), (7.4, 2.6), (8.9, 2.2), (9.5, 1.5), (9.9, 2.1), (9.4, 3.2), (7.6, 3.7), (5.0, 3.6)]
            dib.polygon(q(lengua), fill=LC.LENGUA + (255,))
            _linea(dib, q([(5.6, 3.15), (8.4, 2.85)]), 0.28, LC.LENGUA_SOMBRA + (255,), e)
            if boca == "bostezo-grande":
                dib.polygon(q([(8.6, 2.5), (9.3, 2.5), (8.9, 1.5)]), fill=DIENTE + (255,))
    else:
        sonrisa = ojos == "felices" or boca == "lengua"
        if sonrisa:
            boca_pts = [(5.0, 2.6), (5.8, 3.6), (7.4, 3.7), (9.6, 2.6)]
        elif ojos == "tristes":
            boca_pts = [(5.6, 3.7), (7.6, 3.1), (9.8, 2.6)]
        else:
            boca_pts = [(5.6, 3.4), (7.4, 3.0), (9.8, 2.4)]
        _linea(dib, t(boca_pts), 0.4, LC.PIEL["linea"] + (255,), e)
        if boca == "lengua":
            _linea(dib, t([(7.4, 4.2), (7.6, 6.0)]), 0.3, LC.LENGUA_SOMBRA + (255,), e)
    # la nariz: negra, redonda, con su brillo
    nariz = LC.elipse_pts(10.7, 0.8, 1.35, 1.0, n=20)
    dib.polygon(t(nariz), fill=LC.NARIZ + (255,))
    dib.polygon(t(LC.elipse_pts(10.3, 0.35, 0.55, 0.3, n=10)), fill=LC.NARIZ_BRILLO + (255,))
    # el hocico: una luz suave sobre el puente
    _linea(dib, t([(5.0, -1.9), (7.6, -1.3), (9.6, -0.6)]), 0.35, (44, 52, 72, 255), e)
    # el ojo
    almendra = [(2.0, -1.3), (2.8, -2.1), (4.2, -2.25), (5.3, -1.4), (4.4, -0.45), (3.0, -0.4)]
    if ojos in ("abiertos", "brillosos", "tristes", "somnolientos"):
        if ojos == "tristes":
            almendra = [(2.0, -1.0), (2.9, -1.55), (4.3, -1.65), (5.3, -1.2), (4.4, -0.45), (3.0, -0.4)]
        elif ojos == "somnolientos":   # 1.8.1: con sueño (tras el bostezo): el párpado a media asta
            almendra = [(2.0, -0.8), (2.9, -1.1), (4.3, -1.15), (5.3, -0.9), (4.4, -0.45), (3.0, -0.4)]
        mask = Image.new("L", im.size, 0)
        ImageDraw.Draw(mask).polygon(t(almendra, True), fill=255)
        capa = Image.new("RGBA", im.size, (0, 0, 0, 0))
        dc = ImageDraw.Draw(capa)
        dc.polygon(t(almendra, True), fill=LC.OJO_OSCURO + (255,))
        dc.polygon(t(LC.elipse_pts(4.0, -1.15, 1.0, 1.0, n=20), True), fill=LC.OJO + (255,))
        dc.polygon(t(LC.elipse_pts(4.05, -0.85, 0.75, 0.55, n=16), True), fill=LC.OJO_CLARO + (255,))
        rp = 0.62 if ojos == "brillosos" else 0.45
        py = {"tristes": -0.8, "somnolientos": -0.7}.get(ojos, -1.2)
        dc.polygon(t(LC.elipse_pts(4.25, py, rp, rp * 1.05, n=16), True), fill=LC.PUPILA + (255,))
        dc.polygon(t(LC.elipse_pts(4.6, py - 0.45, 0.3, 0.26, n=10), True), fill=LC.BRILLO_OJO + (255,))
        if ojos == "brillosos":
            dc.polygon(t(LC.elipse_pts(3.7, -0.65, 0.2, 0.18, n=8), True), fill=LC.BRILLO_OJO + (255,))
        im.paste(capa, (0, 0), ImageChops.multiply(mask, capa.getchannel("A")))
        # el párpado: una raya oscura arriba, con su rabito hacia atrás
        if ojos == "tristes":
            _linea(dib, t([(1.5, -0.7), (2.0, -1.1), (2.9, -1.65), (4.3, -1.75), (5.4, -1.2)], True), 0.42,
                   LC.PIEL["linea"] + (255,), e)
        elif ojos == "somnolientos":   # el párpado pesado, más grueso y del tono claro del ojo cerrado
            _linea(dib, t([(1.5, -0.55), (2.0, -0.85), (2.9, -1.2), (4.3, -1.25), (5.4, -0.9)], True), 0.5,
                   PARPADO + (255,), e)
        else:
            _linea(dib, t([(1.4, -0.9), (2.0, -1.4), (2.8, -2.2), (4.2, -2.35), (5.4, -1.4)], True), 0.42,
                   LC.PIEL["linea"] + (255,), e)
    elif ojos == "felices":
        _linea(dib, t([(2.2, -0.9), (3.0, -1.9), (4.2, -2.0), (5.1, -1.0)]), 0.5, PARPADO + (255,), e)
    elif ojos == "apretados":   # 1.8.1: el bostezo: la raya sube hacia el centro (aprieta) y se arruga
        _linea(dib, t([(1.9, -1.0), (3.0, -1.65), (4.3, -1.6), (5.4, -0.9)]), 0.55, PARPADO + (255,), e)
        _linea(dib, t([(2.9, -0.35), (4.3, -0.3)]), 0.3, (84, 94, 120, 255), e)
    else:  # cerrados
        _linea(dib, t([(2.0, -1.4), (3.0, -0.8), (4.3, -0.8), (5.3, -1.4)]), 0.45, PARPADO + (255,), e)
    # la ceja: un mechón claro sobre el ojo
    ceja = {"tristes": [(2.6, -2.7), (4.0, -3.1), (5.0, -3.9)], "abiertos": [(2.6, -3.0), (4.0, -3.35), (5.0, -3.2)],
            "brillosos": [(2.6, -3.2), (4.0, -3.7), (5.0, -3.5)], "felices": [(2.6, -3.0), (4.0, -3.5), (5.0, -3.3)],
            "apretados": [(2.4, -3.2), (3.8, -3.9), (5.0, -3.5)], "somnolientos": [(2.6, -2.6), (4.0, -2.75), (5.0, -2.55)]}
    if ojos in ceja:
        _linea(dib, t(ceja[ojos]), 0.4, (58, 70, 100, 255), e)
    if ojos == "tristes":
        gota = [(4.3, 0.1)] + [(4.25 + 0.48 * math.cos(math.radians(a)), 1.25 + 0.55 * math.sin(math.radians(a)))
                               for a in range(-30, 211, 20)]
        dib.polygon(t(gota), fill=LAGRIMA + (255,))
        dib.polygon(t(LC.elipse_pts(4.12, 1.05, 0.14, 0.16, n=8)), fill=(235, 246, 255, 255))


def _pano(dib, p, e, aa, ac):
    """Los pliegues de la pañoleta y el rombo de Alfa, facetado."""
    (nx, ny), (gx, gy) = p["nuca"], p["garganta"]
    oscuro = ac["paletas"]["tela"][0][1] + (255,)
    # un pliegue a lo largo de la banda
    _linea(dib, [((nx + 0.6) * e, (ny + 0.9) * e), ((gx - 0.4) * e, (gy + 1.0) * e)], 0.3, oscuro, e)
    # el nudo: una rayita
    _linea(dib, [((nx - 1.4) * e, (ny + 0.2) * e), ((nx - 0.2) * e, (ny + 1.0) * e)], 0.35, oscuro, e)
    if p["tri"]:
        a, b, c = p["tri"]
        _linea(dib, [((a[0] * 0.3 + c[0] * 0.7) * e, (a[1] * 0.3 + c[1] * 0.7) * e),
                     ((b[0] * 0.25 + c[0] * 0.75 + 0.6) * e, (b[1] * 0.25 + c[1] * 0.75) * e)], 0.3, oscuro, e)
    if p["rombo"]:
        a, b, c = p["tri"]
        rx = (a[0] + b[0] + c[0]) / 3 + 0.2
        ry = (a[1] + b[1] + c[1]) / 3 - 1.0
        R = 2.5
        out = [(rx, ry - R - 0.45), (rx + R * 0.82 + 0.45, ry), (rx, ry + R + 0.45), (rx - R * 0.82 - 0.45, ry)]
        dib.polygon([(x * e, y * e) for x, y in out], fill=LC.VERDE_LINEA + (255,))
        cara = [((rx, ry - R), (rx - R * 0.82, ry), (rx, ry), (246, 255, 232)),
                ((rx, ry - R), (rx + R * 0.82, ry), (rx, ry), (214, 240, 196)),
                ((rx - R * 0.82, ry), (rx, ry + R), (rx, ry), (200, 232, 178)),
                ((rx + R * 0.82, ry), (rx, ry + R), (rx, ry), (168, 212, 146))]
        for p1, p2, p3, col in cara:
            dib.polygon([(x * e, y * e) for x, y in (p1, p2, p3)], fill=col + (255,))
        dib.ellipse([(rx - 1.1) * e, (ry - 1.4) * e, (rx - 0.4) * e, (ry - 0.7) * e], fill=(255, 255, 255, 255))


def _dedos(dib, x, y, ang, e, aa, vista):
    """Dos rayitas de los dedos al frente de la patita."""
    for dx in (0.7, 1.6):
        p0 = LC.girar([(dx, -0.4), (dx + 0.1, 0.9)], -ang if ang else 0)
        dib.line([((x + px_) * e, (y + py_) * e) for px_, py_ in p0], fill=LC.PIEL["linea"] + (255,),
                 width=max(1, round(0.3 * e)))


# ---------------------------------------------------------------------------
# Para ver los cuadros (revisión rápida)
# ---------------------------------------------------------------------------
def componer(pelo, borde, tinte=VERDE, alfa=0.6):
    im = Image.new("RGBA", pelo.size, (0, 0, 0, 0))
    color = Image.new("RGBA", pelo.size, tinte + (255,))
    color.putalpha(borde.getchannel("A").point(lambda v: int(v * alfa)))
    im.alpha_composite(color)
    im.alpha_composite(pelo)
    return im


def prueba(carpeta):
    lista = poses()
    filas = []
    for clave in "ABC":
        ac = ACABADOS[clave]
        fila = []
        for nombre, rec in lista:
            p, b = pintar(rec, ac)
            fila.append(componer(p, b))
        filas.append(fila)
    z = 3
    hoja = Image.new("RGB", (len(lista) * (CW * z + 6), 3 * (CH * z + 6) + 3 * (CH // 2 + 10)), (40, 52, 44))
    for j, fila in enumerate(filas):
        for i, im in enumerate(fila):
            hoja.paste(im.resize((CW * z, CH * z), Image.NEAREST), (i * (CW * z + 6), j * (CH * z + 6)),
                       im.resize((CW * z, CH * z), Image.NEAREST))
            chica = reducir(im, 2)
            y0 = 3 * (CH * z + 6) + j * (CH // 2 + 10)
            hoja.paste(chica, (i * (CW * z + 6), y0), chica)
    carpeta.mkdir(parents=True, exist_ok=True)
    hoja.save(carpeta / "prueba.png")
    print("prueba:", carpeta / "prueba.png")


# ---------------------------------------------------------------------------
# La flecha: tres formas, cada una con el acabado de su propuesta
# ---------------------------------------------------------------------------
LADO = 128          # la textura de la flecha (como hoy); el juego la pinta a 61 px (DISCO * 0.95)
TRABAJO = 512       # el lienzo de trabajo de la flecha


def _elipse128(cx, cy, rx, ry, ang=0.0, n=28):
    return LC.elipse_pts(cx, cy, rx, ry, ang, n)


def forma_dardo():
    """El dardo (se tiñe), con facetas, y la huella de Lya en negro."""
    dardo = [(64, 7), (78.5, 47), (101, 103), (64, 84), (27, 103), (49.5, 47)]
    return {
        "piezas": [([dardo], "tinte")],
        "facetas": [([(64, 7), (49.5, 47), (27, 103), (64, 84)], 255), ([(64, 7), (78.5, 47), (101, 103), (64, 84)], 200)],
        "detalles": _detalles_huella,
    }


def _detalles_huella(dib, esc, aa, ac):
    def P(pts):
        return [(x * esc, y * esc) for x, y in pts]
    oscuro = ac["paletas"]["piel"][1][1] + (255,)
    cx, cy = 64, 64
    dib.polygon(P([(cx, cy - 1), (cx + 8.5, cy + 4.5), (cx + 7.5, cy + 11.5), (cx, cy + 13.5), (cx - 7.5, cy + 11.5),
                   (cx - 8.5, cy + 4.5)]), fill=oscuro)
    for dx, dy, a in ((-10.5, -5, 20), (-4, -11.5, 6), (4, -11.5, -6), (10.5, -5, -20)):
        dib.polygon(P(_elipse128(cx + dx, cy + dy, 3.2, 4.2, a)), fill=oscuro)


def forma_rombo():
    """El rombo de la pañoleta de Lya, alargado como aguja (se tiñe), con su rombo claro."""
    kite = [(64, 6), (87, 70), (64, 114), (41, 70)]
    c = (64, 70)
    return {
        "piezas": [([kite], "tinte")],
        "facetas": [([(64, 6), (41, 70), c], 255), ([(64, 6), (87, 70), c], 222), ([(41, 70), (64, 114), c], 196),
                    ([(87, 70), (64, 114), c], 160)],
        "detalles": _detalles_rombo,
    }


def _detalles_rombo(dib, esc, aa, ac):
    def P(pts):
        return [(x * esc, y * esc) for x, y in pts]
    rx, ry, R = 64, 64, 9.5
    dib.polygon(P([(rx, ry - R - 2.2), (rx + R * 0.78 + 2.2, ry), (rx, ry + R + 2.2), (rx - R * 0.78 - 2.2, ry)]),
                fill=LC.VERDE_LINEA + (255,))
    for p1, p2, col in (((rx, ry - R), (rx - R * 0.78, ry), (246, 255, 232)), ((rx, ry - R), (rx + R * 0.78, ry), (214, 240, 196)),
                        ((rx - R * 0.78, ry), (rx, ry + R), (200, 232, 178)), ((rx + R * 0.78, ry), (rx, ry + R), (168, 212, 146))):
        dib.polygon(P([p1, p2, (rx, ry)]), fill=col + (255,))
    dib.polygon(P(_elipse128(rx - 2.6, ry - 3.2, 1.3, 1.3)), fill=(255, 255, 255, 255))


# La cabeza de lobo vista desde arriba se probó (oscura y teñida) y no se leía como Lya a 61 px
# (parecía una capucha o un bicho): quedan las dos formas que sí se leen.
FORMAS = {"dardo": ("Dardo con huella", forma_dardo), "rombo": ("Rombo de su pañoleta", forma_rombo)}
# El gris de lo que se tiñe (el juego lo multiplica por el color de lejos o de llegada).
TINTE_SUAVE = [(0, (120, 120, 120)), (120, (196, 196, 196)), (200, (244, 244, 244)), (255, (255, 255, 255))]
TINTE_PIXEL = [(0, (150, 150, 150)), (100, (205, 205, 205)), (185, (255, 255, 255))]
TINTE_PLANO = [(0, (176, 176, 176)), (125, (236, 236, 236))]


def flecha(forma, clave):
    """-> (fijo RGBA, tinte RGBA) de la flecha `forma` con el acabado `clave`: 128 x 128 (64 x 64 en el
    pixel fino, que el juego pintaría sin suavizar). El tinte es gris con alfa: el juego lo multiplica
    por el color de lejos (el acento) o el de llegada."""
    ac = ACABADOS[clave]
    pixel = not ac["aa"]
    N = 64 if pixel else LADO
    k = TRABAJO // N
    esc = TRABAJO / LADO
    f = FORMAS[forma][1]()
    tinte_pal = {"A": TINTE_PIXEL, "B": TINTE_SUAVE, "C": TINTE_PLANO}[clave]
    mascaras = []
    for polys, tipo in f["piezas"]:
        m = nueva(TRABAJO, TRABAJO)
        d = ImageDraw.Draw(m)
        for pts in polys:
            d.polygon([(x * esc, y * esc) for x, y in pts], fill=255)
        m = suavizar(m, 2.0)
        mascaras.append((m, tipo))
    # lo que se ve de cada pieza (las de después van encima)
    vistas_g = []
    tapado = nueva(TRABAJO, TRABAJO)
    for m, tipo in reversed(mascaras):
        vistas_g.append((menos(m, tapado), m, tipo))
        tapado = o_(tapado, m)
    vistas_g.reverse()
    silueta_g = tapado

    def baja(m):
        return umbral(m.reduce(k), 128) if pixel else m

    W = TRABAJO if not pixel else N
    fijo = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    tinte = Image.new("RGBA", (W, W), (255, 255, 255, 0))
    for i, (vis, entera, tipo) in enumerate(vistas_g):
        luz = sombreado(entera, esc * 3.0, **ac.get("luz", {}))
        if tipo == "tinte":
            if f["facetas"]:
                capa = Image.new("L", (TRABAJO, TRABAJO), 0)
                dc = ImageDraw.Draw(capa)
                for pts, nivel in f["facetas"]:
                    dc.polygon([(x * esc, y * esc) for x, y in pts], fill=nivel)
                if clave != "C":      # las facetas con un poco del volumen encima (no en la pegatina)
                    capa = ImageMath.lambda_eval(lambda a: a["c"] + (a["l"] - 128) * 0.3, c=capa, l=luz).convert("L")
                gris = Image.merge("RGB", (capa, capa, capa))
                if clave == "A":
                    gris = gris.point(lambda v: 255 if v > 232 else 214 if v > 190 else 176)
            else:
                gris = colorear(luz, tinte_pal, ac["escalones"])
            if pixel:
                gris = gris.reduce(k)
            tinte.paste(gris, (0, 0), baja(vis))
        else:
            l2 = luz.reduce(k) if pixel else luz
            fijo.paste(colorear(l2, ac["paletas"]["piel"], ac["escalones"]), (0, 0), baja(vis))
        # la orilla oscura junto a lo que va encima
        encima = nueva(TRABAJO, TRABAJO)
        for vis2, _, _ in vistas_g[i + 1:]:
            encima = o_(encima, vis2)
        if pixel:
            junto = y_(dilatar(baja(encima), 1, suave=False), baja(vis))
        else:
            junto = y_(dilatar(encima, ac["linea"] * 1.2), vis)
        fijo.paste(CONTORNO + (255,), (0, 0), junto)
    dib = ImageDraw.Draw(fijo)
    f["detalles"](dib, W / LADO, not pixel, ac)
    # el contorno oscuro (fijo) y el halo que se tiñe
    sil = baja(silueta_g)
    if pixel:
        fuera1 = dilatar(sil, 1, suave=False)
        fuera2 = dilatar(sil, 2, suave=False)
        halo = menos(fuera2, fuera1)
    else:
        co = {"B": 2.6, "C": 4.2}[clave] * esc
        ha = {"B": 4.5, "C": 4.6}[clave] * esc
        fuera1 = dilatar(sil, co)
        fuera2 = dilatar(sil, co + ha)
        halo = menos(fuera2, fuera1)
        if clave == "B":      # en la ilustración, el halo se desvanece hacia afuera (un brillo)
            halo = o_(halo.filter(ImageFilter.GaussianBlur(ha * 0.45)).point(lambda v: min(255, int(v * 0.9))),
                      menos(dilatar(sil, co + ha * 0.4), fuera1))
            halo = menos(halo, fuera1)
    fijo.paste(CONTORNO + (255,), (0, 0), menos(fuera1, sil))
    tinte.putalpha(o_(tinte.getchannel("A"), halo))
    if pixel:
        return fijo, tinte
    return reducir(fijo, k), reducir(tinte, k)


def flecha_hoy():
    """La flecha de hoy (motor/Alfa/Media/Nav/lobo-flecha*.tga): (lobo, borde), 128 x 128."""
    return (Image.open(MEDIA_NAV / "lobo-flecha.tga").convert("RGBA"),
            Image.open(MEDIA_NAV / "lobo-flecha-borde.tga").convert("RGBA"))


def multiplicar(im, color, alfa=1.0):
    """Lo que hace SetVertexColor: el color de la textura por el color dado."""
    r, g, b, a = im.split()
    rgb = [ch.point(lambda v, k=k: v * k // 255) for ch, k in zip((r, g, b), color)]
    return Image.merge("RGBA", (*rgb, a.point(lambda v: int(v * alfa))))


def flecha_en_pantalla(par, angulo, color=VERDE, hoy=False, pixel=False, tam=61):
    """La flecha girada `angulo` grados (como las manecillas) en su tamaño de pantalla, en un
    cuadro de 64 x 64 (el disco)."""
    if hoy:
        lobo, borde = par
        im = Image.new("RGBA", lobo.size, (0, 0, 0, 0))
        im.alpha_composite(multiplicar(borde, (0, 0, 0), 0.82))
        im.alpha_composite(multiplicar(lobo, color))
    else:
        fijo, tinte = par
        im = Image.new("RGBA", fijo.size, (0, 0, 0, 0))
        im.alpha_composite(multiplicar(tinte, color))
        im.alpha_composite(fijo)
    if pixel:                 # el pixel fino: 64 x 64 sin suavizar, girado como lo gira el juego (NEAREST)
        rot = im.rotate(-angulo, resample=Image.NEAREST)
        disco = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        disco.alpha_composite(rot, ((64 - rot.width) // 2, (64 - rot.height) // 2))
        return disco
    rot = im.convert("RGBa").rotate(-angulo, resample=Image.BICUBIC).resize((tam, tam), Image.LANCZOS).convert("RGBA")
    disco = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    disco.alpha_composite(rot, ((64 - tam) // 2, (64 - tam) // 2))
    return disco


# ---------------------------------------------------------------------------
# Letras y colores del Kit
# ---------------------------------------------------------------------------
_letras = {}


def letra(nombre, tam):
    clave = (nombre, tam)
    if clave not in _letras:
        _letras[clave] = ImageFont.truetype(str(LETRAS / nombre), tam)
    return _letras[clave]


def inter(peso, tam):
    return letra({"regular": "Inter-Regular.ttf", "medium": "Inter-Medium.ttf", "semibold": "Inter-SemiBold.ttf"}[peso], tam)


def fira(tam, gruesa=True):
    return letra("FiraSans-SemiBold.ttf" if gruesa else "FiraSans-Medium.ttf", tam)


KIT = {"panel": (24, 32, 27), "lineaFuerte": (52, 66, 58), "texto": (230, 239, 228), "textoSuave": (163, 177, 164),
       "textoTenue": (138, 153, 139), "acento": VERDE, "fondo": (16, 20, 18), "hundido": (13, 17, 15)}
TEXTO_FLECHA = (172, 236, 124)     # arrowText: el acento subido hacia el texto (Tokens.lua, subirHasta)
LLEGADA = (107, 217, 153)          # arrowNear: el color de llegada (éxito del Kit)


def texto_sombra(dib, xy, texto, fuente, color, sombra=(0, 0, 0), alfa=230, ancla="la"):
    x, y = xy
    dib.text((x + 1, y + 1), texto, font=fuente, fill=sombra + (alfa,), anchor=ancla)
    dib.text((x, y), texto, font=fuente, fill=color + (255,), anchor=ancla)


def renglones_flecha(img, cx, y, dist="143 yd", meta="Gryan Mantorrecio", eta="≈ 1 min a pie", color=TEXTO_FLECHA):
    """Los renglones bajo el disco: la distancia, la meta y el tiempo (como en Nav/Arrow.lua)."""
    d = ImageDraw.Draw(img)
    texto_sombra(d, (cx, y), dist, inter("semibold", 13), color, ancla="mt")
    if meta:
        texto_sombra(d, (cx, y + 18), meta, inter("medium", 12), KIT["texto"], ancla="mt")
    if eta:
        texto_sombra(d, (cx, y + 34), eta, inter("regular", 11), KIT["textoSuave"], ancla="mt")


# ---------------------------------------------------------------------------
# El globo de Lya, con colita
# ---------------------------------------------------------------------------
CORTE = 6          # K.CORTE.panel


def globo(lineas, colita=True, ancho_max=300, colita_x=16, colita_alto=11, colita_dx=-9, z=4):
    """El globo del Kit (caja oscura, línea fuerte, esquinas cortadas y la marca del acento arriba)
    con "Lya:" en el acento. lineas = [[(texto, color, fuente), ...], ...]. Con colita, sale del
    borde de abajo cerca de la izquierda y apunta abajo a la izquierda, hacia ella.
    -> (imagen RGBA, (x, y) de la punta de la colita)."""
    pad = 12
    medir = ImageDraw.Draw(Image.new("L", (4, 4)))
    anchos = []
    for ln in lineas:
        anchos.append(sum(medir.textlength(t, font=fu) for t, _, fu in ln))
    alto_ln = 18
    if max(anchos) + pad * 2 + 22 > ancho_max:
        raise ValueError("el texto del globo no cabe en %d px: acórtalo" % ancho_max)
    w = int(max(anchos) + pad * 2 + 22)
    h = pad * 2 + alto_ln * len(lineas) - 2
    extra = colita_alto + 2 if colita else 0
    W, H = w + 2, h + extra + 2
    S = z
    lienzo = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(lienzo)
    c = CORTE
    base_iz, base_de = colita_x, colita_x + 13
    tip = (colita_x + colita_dx, h + colita_alto)
    contorno = [(c, 0), (w, 0), (w, h - c), (w - c, h)]
    if colita:
        contorno += [(base_de, h), tip, (base_iz, h)]
    contorno += [(0, h), (0, c)]
    P = [((x + 0.5) * S, (y + 0.5) * S) for x, y in contorno]
    d.polygon(P, fill=KIT["panel"] + (250,))
    d.line(P + [P[0]], fill=KIT["lineaFuerte"] + (255,), width=S, joint="curve")
    # la marca del acento (28 x 2) arriba a la izquierda, después del corte
    d.rectangle([(c + 8) * S, 0, (c + 8 + 28) * S, 2 * S], fill=KIT["acento"] + (255,))
    im = lienzo.resize((W, H), Image.LANCZOS)
    dt = ImageDraw.Draw(im)
    y = pad - 1
    for ln in lineas:
        x = pad
        for t, col, fu in ln:
            dt.text((x, y), t, font=fu, fill=col + (255,))
            x += dt.textlength(t, font=fu)
        y += alto_ln
    # la X de cerrar
    xx, yy = w - 13, 12
    dt.line([(xx - 3, yy - 3), (xx + 3, yy + 3)], fill=KIT["textoTenue"] + (255,), width=1)
    dt.line([(xx - 3, yy + 3), (xx + 3, yy - 3)], fill=KIT["textoTenue"] + (255,), width=1)
    return im, tip


def lineas_lya(hoy=False):
    """El ejemplo: un aviso de las bolsas dicho con su voz (punto 4 del plan) y el dato debajo."""
    t13 = inter("regular", 13)
    if hoy:
        return [[("Lya: ", VERDE, t13), ("Bolsas casi llenas: 2 casillas libres.", KIT["texto"], t13)]]
    return [[("Lya: ", VERDE, t13), ("¡Ey! Tus bolsas ya casi no aguantan.", KIT["texto"], t13)],
            [("2 casillas libres", KIT["textoSuave"], inter("medium", 12))]]


# ---------------------------------------------------------------------------
# Lya en pantalla
# ---------------------------------------------------------------------------
def lya_hoy():
    """Los cuadros de hoy (60 x 54) de las poses que se comparan."""
    lista = dict(LC.cuadros())
    return {"quieta": lista["quieta1"], "atenta": lista["atenta1"], "sentada": lista["sentada1"],
            "feliz": lista["cola1"], "aullar": lista["aullar2"], "dormir": lista["dormir2"], "pedir": lista["pedir1"]}


def en_pantalla(par, tam=64, hd=True, pixel=False):
    """Un cuadro como lo pinta el juego al tamaño `tam` del deslizador (64 = el de fábrica).
    Hoy: NEAREST (los pixeles salen disparejos fuera de 64 y 128). HD: la textura de 120 x 108
    se reduce suave; el pixel fino solo a 128 va 1:1 sin suavizar."""
    pelo, borde = par
    im = componer(pelo, borde)
    w, h = round(LC.W * tam / 64), round(LC.H * tam / 64)
    if not hd:
        return im if (w, h) == im.size else im.resize((w, h), Image.NEAREST)
    if pixel and (w, h) == im.size:
        return im
    if (w, h) == (im.width // 2, im.height // 2):
        return reducir(im, 2)
    return im.convert("RGBa").resize((w, h), Image.BILINEAR).convert("RGBA")


_suelo = {}


def suelo_y_sombra(tam=64):
    """La elipse del suelo (teñida con el acento, a medio respirar) y la sombra, de 64 x 16 a tamaño 64."""
    if tam not in _suelo:
        w, h = round(64 * tam / 64), round(16 * tam / 64)
        sombra = Image.open(MEDIA_LYA / "lya-sombra.tga").convert("RGBA").resize((w, h), Image.BILINEAR)
        sombra.putalpha(sombra.getchannel("A").point(lambda v: int(v * 0.85)))
        suelo = multiplicar(Image.open(MEDIA_LYA / "lya-suelo.tga").convert("RGBA"), VERDE, 0.6).resize((w, h), Image.BILINEAR)
        _suelo[tam] = (suelo, sombra)
    return _suelo[tam]


def poner_lya(img, par, x, piso, tam=64, hd=True, pixel=False, con_suelo=True):
    """Pone a Lya con sus patas en la fila `piso` y su cuadro empezando en x. -> (x, y, ancho, alto)."""
    im = en_pantalla(par, tam, hd, pixel)
    y = piso - im.height + round(3 * tam / 64)     # PISO de Lya.lua: 3 pixeles del dibujo
    if con_suelo:
        suelo, sombra = suelo_y_sombra(tam)
        cx = x + im.width // 2
        img.alpha_composite(suelo, (cx - suelo.width // 2, piso - suelo.height // 2))
        img.alpha_composite(sombra, (cx - sombra.width // 2, piso - sombra.height // 2))
    img.alpha_composite(im, (x, y))
    return x, y, im.width, im.height


# ---------------------------------------------------------------------------
# Las hojas
# ---------------------------------------------------------------------------
FONDO_HOJA = (17, 21, 19)
CAJA = (30, 38, 34)
GRIS_NOTA = (150, 162, 152)


def fondo(nombre, caja):
    """Un pedazo de la foto del juego; si se pide más ancho que la foto, sigue con su espejo."""
    im = Image.open(FONDOS / f"{nombre}.jpg").convert("RGBA")
    x0, y0, x1, y1 = caja
    if x1 <= im.width:
        return im.crop(caja)
    tira = Image.new("RGBA", (x1, im.height))
    x, espejo = 0, False
    while x < x1:
        tira.paste(im.transpose(Image.FLIP_LEFT_RIGHT) if espejo else im, (x, 0))
        x += im.width
        espejo = not espejo
    return tira.crop(caja)


def redondear(im, r=10):
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius=r, fill=255)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (0, 0), m)
    return out


def caja(w, h, color=CAJA, r=8):
    return redondear(Image.new("RGBA", (w, h), color + (255,)), r)


def poner_globo(img, x, y, w, h, colita=True):
    """El globo junto a Lya: con colita, la punta sobre su cabeza; sin ella, como hoy (abajo a la
    izquierda del globo en la esquina de arriba a la derecha de Lya, 4 px más abajo)."""
    gl, tip = globo(lineas_lya(), colita=colita)
    if colita:
        nariz = (x + round(w * 0.84), y + round(h * 0.16))
        img.alpha_composite(gl, (nariz[0] - tip[0] + 2, nariz[1] - tip[1] - 4))
    else:
        img.alpha_composite(gl, (x + w, y + 4 - gl.height))


def escena(lya_par, flecha_par, hd=True, pixel=False, hoy=False, fondo_nombre="campo-niebla",
           caja_fondo=(70, 90, 550, 420), angulo=-28):
    """Un pedazo de tu pantalla (1920 x 1080, tamaño real): Lya con su globo y la flecha con sus renglones."""
    img = fondo(fondo_nombre, caja_fondo)
    W, H = img.size
    disco = flecha_en_pantalla(flecha_par, angulo, hoy=hoy, pixel=pixel and not hoy)
    fx, fy = W - 150, 20
    img.alpha_composite(disco, (fx - 32, fy))
    renglones_flecha(img, fx, fy + 64 + 12)
    x, y, w, h = poner_lya(img, lya_par, 54, H - 40, 64, hd, pixel)
    poner_globo(img, x, y, w, h, colita=not hoy)
    return redondear(img)


def titulo(d, xy, texto, color=KIT["texto"], tam=30):
    d.text(xy, texto, font=fira(tam), fill=color + (255,))


def nota(d, xy, texto, color=GRIS_NOTA, tam=15, peso="regular", ancla="la"):
    d.text(xy, texto, font=inter(peso, tam), fill=color + (255,), anchor=ancla)


def ampliar(im, z, filtro=Image.NEAREST):
    return im.resize((round(im.width * z), round(im.height * z)), filtro)


DESCRIPCION = {
    "A": ("Pixel fino", "Pixel art como el de hoy, al doble: seis tonos por color, contorno de un pixel y nada suavizado.",
          "Nítida a tamaño 128 (un pixel de la textura = 1 px); a 64 el juego la reduce a la mitad y se suaviza un poco."),
    "B": ("Ilustración lisa", "Degradados suaves, una luz azulada en la orilla y contorno fino; se dibuja a 4x y se reduce.",
          "Limpia a cualquier tamaño del deslizador: nunca salen pixeles disparejos."),
    "C": ("Pegatina", "Sombras planas (dos tonos y un brillo), contorno grueso y el borde verde más ancho.",
          "La que mejor se lee sobre cualquier fondo, de día o de noche, también en tamaños chicos."),
}
CORTO = {"A": "Pixel art al doble; nítida a 128", "B": "Degradados suaves; limpia a todo tamaño",
         "C": "Contorno grueso; se lee en cualquier fondo"}


def hoja_propuesta(clave, lista, hoy, destino):
    ac = ACABADOS[clave]
    pixel = not ac["aa"]
    pares = {n: pintar(rec, ac) for n, rec in lista}
    flechas = {f: flecha(f, clave) for f in FORMAS}
    ANCHO, M = 1600, 40
    hoja = Image.new("RGBA", (ANCHO, 3200), FONDO_HOJA + (255,))
    d = ImageDraw.Draw(hoja)
    nombre, linea1, linea2 = DESCRIPCION[clave]
    titulo(d, (M, 26), f"Propuesta {clave} · {nombre}", VERDE, 40)
    nota(d, (M, 84), linea1, KIT["texto"], 17)
    nota(d, (M, 108), linea2, GRIS_NOTA, 16)
    y = 152
    # 1) la pantalla: la propuesta y la de hoy, a tamaño real; y la loba ampliada
    nota(d, (M, y), "En tu pantalla de 1920 × 1080, a tamaño real (Lya a 64, la flecha de 64 px):", KIT["texto"], 16, "semibold")
    y += 30
    nueva = escena(pares["quieta"], flechas["dardo"], hd=True, pixel=pixel)
    antes = escena(hoy["quieta"], flecha_hoy(), hd=False, hoy=True)
    nota(d, (M, y), f"{clave} · {nombre}", VERDE, 15, "semibold")
    nota(d, (M + nueva.width + 24, y), "Hoy", GRIS_NOTA, 15, "semibold")
    hoja.alpha_composite(nueva, (M, y + 24))
    hoja.alpha_composite(antes, (M + nueva.width + 24, y + 24))
    zx = M + 2 * (nueva.width + 24)
    zw = ANCHO - M - zx
    nota(d, (zx, y), "Ampliada ×4 (la de hoy a la derecha)", GRIS_NOTA, 15, "semibold")
    hoja.alpha_composite(caja(zw, nueva.height), (zx, y + 24))
    grande = ampliar(componer(*pares["quieta"]), 2)
    chica = ampliar(componer(*hoy["quieta"]), 4)
    gx = zx + (zw - grande.width - chica.width - 12) // 2
    gy = y + 24 + (nueva.height - grande.height) // 2
    hoja.alpha_composite(grande, (gx, gy))
    hoja.alpha_composite(chica, (gx + grande.width + 12, gy))
    nota(d, (gx + grande.width // 2, gy + grande.height + 8), clave, VERDE, 14, "semibold", "mt")
    nota(d, (gx + grande.width + 12 + chica.width // 2, gy + grande.height + 8), "hoy", GRIS_NOTA, 14, "semibold", "mt")
    y += 24 + nueva.height + 40
    # 2) las poses ampliadas ×6 y, debajo, en tamaño real sobre el juego
    nota(d, (M, y), "Las ocho poses (ampliadas ×6; feliz y triste son nuevas):", KIT["texto"], 16, "semibold")
    y += 30
    z = 3
    cw, chh = CW * z, CH * z
    sep = (ANCHO - 2 * M - 4 * cw) // 3
    for i, (n, _) in enumerate(lista):
        x = M + (i % 4) * (cw + sep)
        yy = y + (i // 4) * (chh + 46)
        hoja.alpha_composite(caja(cw, chh + 34, (34, 44, 38)), (x, yy))
        g = ampliar(componer(*pares[n]), z)
        hoja.alpha_composite(g, (x, yy + 30))
        nota(d, (x + 12, yy + 8), n + ("  (nueva)" if n in ("feliz", "triste") else ""), KIT["texto"], 14, "semibold")
    y += 2 * (chh + 46) + 4
    nota(d, (M, y), "En tamaño real (Lya a 64) sobre el juego:", GRIS_NOTA, 14, "semibold")
    y += 24
    tira = fondo("campo-niebla", (40, 300, 40 + ANCHO - 2 * M, 300 + 96))
    paso = tira.width // 8
    for i, (n, _) in enumerate(lista):
        poner_lya(tira, pares[n], i * paso + (paso - 60) // 2, 96 - 18, 64, True, pixel)
    hoja.alpha_composite(redondear(tira, 8), (M, y))
    y += 96 + 40
    # 3) la flecha: tres formas, cada una ampliada y a tamaño real
    nota(d, (M, y), "La flecha, de la misma familia: ampliada ×3 y a tamaño real (verde = lejos; turquesa = ya llegas). "
         "Hoy es una cabeza de lobo verde:",
         KIT["texto"], 16, "semibold")
    y += 30
    cols = list(FORMAS) + ["hoy"]
    cwf = (ANCHO - 2 * M - (len(cols) - 1) * 16) // len(cols)
    alto_f = 430
    for i, f in enumerate(cols):
        x = M + i * (cwf + 16)
        es_hoy = f == "hoy"
        hoja.alpha_composite(caja(cwf, alto_f), (x, y))
        nota(d, (x + 12, y + 10), FORMAS[f][0] if not es_hoy else "Hoy (cabeza de lobo verde)",
             VERDE if not es_hoy else GRIS_NOTA, 15, "semibold")
        par = flecha_hoy() if es_hoy else flechas[f]
        disco = flecha_en_pantalla(par, 0, hoy=es_hoy, pixel=pixel and not es_hoy)
        g = ampliar(disco, 3)
        hoja.alpha_composite(caja(g.width + 12, g.height + 12, (48, 58, 52)), (x + (cwf - g.width - 12) // 2, y + 38))
        hoja.alpha_composite(g, (x + (cwf - g.width) // 2, y + 44))
        yy = y + 38 + g.height + 12 + 14
        w2 = (cwf - 24) // 2
        for j, (fn, desde, ang, color, dist) in enumerate((("campo-niebla", (260, 250), -35, VERDE, "143 yd"),
                                                           ("puerto-noche", (200, 160), 50, LLEGADA, "12 yd"))):
            t = fondo(fn, (desde[0], desde[1], desde[0] + w2, desde[1] + 112))
            t.alpha_composite(flecha_en_pantalla(par, ang, color=color, hoy=es_hoy, pixel=pixel and not es_hoy),
                              (w2 // 2 - 32, 8))
            renglones_flecha(t, w2 // 2, 8 + 64 + 12, dist=dist, meta="", eta="")
            hoja.alpha_composite(redondear(t, 8), (x + 8 + j * (w2 + 8), yy))
        yy += 112 + 12
        if es_hoy:
            nota(d, (x + 12, yy), "128 × 128 · el lobo y su borde se tiñen", GRIS_NOTA, 13)
        else:
            fijo, _ = par
            nota(d, (x + 12, yy), f"{fijo.width} × {fijo.height} · el negro fijo, el verde se tiñe", GRIS_NOTA, 13)
    y += alto_f + 40
    # 4) el globo con colita
    nota(d, (M, y), "El globo, con colita hacia ella (tamaño real y ampliado ×2), junto al de hoy:", KIT["texto"], 16,
         "semibold")
    y += 30
    escenas = []
    for par, hd, colita in ((pares["sentada"], True, True), (hoy["sentada"], False, False)):
        t = fondo("puerto-noche", (60, 180, 60 + 440, 180 + 150))
        x0, y0, w0, h0 = poner_lya(t, par, 40, 150 - 18, 64, hd, pixel and hd)
        poner_globo(t, x0, y0, w0, h0, colita=colita)
        escenas.append(t)
    for j, t in enumerate(escenas):
        hoja.alpha_composite(redondear(t, 8), (M + j * (440 + 20), y + 22))
        nota(d, (M + j * (440 + 20), y), (f"{clave} · con colita" if j == 0 else "Hoy · sin colita"),
             VERDE if j == 0 else GRIS_NOTA, 14, "semibold")
    nx = M + 2 * (440 + 20) + 10
    for k, linea in enumerate(("Mismo Kit de Alfa: caja oscura, línea fuerte, esquinas",
                               "cortadas y la marca verde arriba. La colita sale del",
                               "borde de abajo y apunta a su cabeza; cuando ella mira",
                               "al otro lado, la colita se voltea con ella.")):
        nota(d, (nx, y + 30 + k * 22), linea, GRIS_NOTA, 15)
    y += 22 + 150 + 16
    zw = (ANCHO - 2 * M - 20) // 2
    for j, t in enumerate(escenas):
        x0 = (20, 28)[j]
        g = ampliar(t.crop((x0, 0, x0 + zw // 2, 150)), 2)
        hoja.alpha_composite(redondear(g, 8), (M + j * (zw + 20), y))
    y += 300 + 40
    # 5) los tamaños del deslizador
    nota(d, (M, y), "Los tamaños del deslizador (48 · 64 · 96 · 128): arriba la propuesta, abajo la de hoy "
         "(fuera de 64 y 128 sus pixeles salen disparejos):", KIT["texto"], 16, "semibold")
    y += 30
    for par, hd in ((pares["quieta"], True), (hoy["quieta"], False)):
        t = fondo("campo-niebla", (60, 270, 60 + ANCHO - 2 * M, 270 + 150))
        x = 60
        for tam in (48, 64, 96, 128):
            _, _, w, _ = poner_lya(t, par, x, 150 - 26, tam, hd, pixel and tam == 128)
            texto_sombra(ImageDraw.Draw(t), (x + w // 2, 150 - 6), str(tam), inter("semibold", 12), KIT["texto"], ancla="ms")
            x += w + 150
        texto_sombra(ImageDraw.Draw(t), (t.width - 14, 12), f"{clave} · {nombre}" if hd else "hoy",
                     inter("semibold", 14), VERDE if hd else KIT["texto"], ancla="ra")
        hoja.alpha_composite(redondear(t, 8), (M, y))
        y += 150 + 10
    y += 30
    hoja.crop((0, 0, ANCHO, y)).convert("RGB").save(destino)
    return pares, flechas


def hoja_resumen(todas, hoy, destino):
    """Las tres propuestas y la de hoy, lado a lado, a tamaño real y ampliadas."""
    ANCHO, M = 1920, 30
    cols = ["hoy"] + list(todas)
    cw = (ANCHO - 2 * M - (len(cols) - 1) * 20) // len(cols)
    hoja = Image.new("RGBA", (ANCHO, 1400), FONDO_HOJA + (255,))
    d = ImageDraw.Draw(hoja)
    titulo(d, (M, 22), "Lya y la flecha: las propuestas junto a la de hoy", KIT["texto"], 36)
    nota(d, (M, 72), "Arriba, un pedazo de tu pantalla de 1920 × 1080 a tamaño real (Lya a 64). Abajo, Lya ampliada ×4, "
         "cuatro poses a tamaño real y las dos flechas de cada propuesta ampliadas ×2.", GRIS_NOTA, 16)
    y0 = 116
    for i, cl in enumerate(cols):
        x = M + i * (cw + 20)
        es_hoy = cl == "hoy"
        nom = "Hoy" if es_hoy else f"{cl} · {DESCRIPCION[cl][0]}"
        sub = "Pixel art de 60 × 54; globo sin colita" if es_hoy else CORTO[cl]
        titulo(d, (x, y0), nom, KIT["texto"] if es_hoy else VERDE, 26)
        nota(d, (x, y0 + 38), sub, GRIS_NOTA, 14)
        y = y0 + 66
        if es_hoy:
            pares, discos, pixel = hoy, [flecha_en_pantalla(flecha_hoy(), 0, hoy=True)], False
            esc = escena(hoy["quieta"], flecha_hoy(), hd=False, hoy=True, caja_fondo=(110, 90, 110 + cw, 400))
        else:
            pares, flechas = todas[cl]
            pixel = not ACABADOS[cl]["aa"]
            discos = [flecha_en_pantalla(flechas[f], 0, pixel=pixel) for f in FORMAS]
            esc = escena(pares["quieta"], flechas["dardo"], hd=True, pixel=pixel, caja_fondo=(110, 90, 110 + cw, 400))
        hoja.alpha_composite(esc, (x, y))
        y += esc.height + 14
        hoja.alpha_composite(caja(cw, 236), (x, y))
        g = ampliar(componer(*pares["quieta"]), 4 if es_hoy else 2)
        hoja.alpha_composite(g, (x + (cw - g.width) // 2, y + (236 - g.height) // 2))
        y += 236 + 14
        tira = fondo("puerto-noche", (40, 260, 40 + cw, 260 + 84))
        paso = cw // 4
        for j, n in enumerate(("atenta", "feliz", "aullar", "pedir")):
            if n in pares:
                poner_lya(tira, pares[n], j * paso + (paso - 60) // 2, 84 - 14, 64, not es_hoy, pixel)
        hoja.alpha_composite(redondear(tira, 8), (x, y))
        y += 84 + 14
        hoja.alpha_composite(caja(cw, 168), (x, y))
        nombres = ["la de hoy"] if es_hoy else [FORMAS[f][0] for f in FORMAS]
        n = len(discos)
        for j, (dsc, nm) in enumerate(zip(discos, nombres)):
            gg = ampliar(dsc, 2)
            xx = x + (cw - n * gg.width - (n - 1) * 14) // 2 + j * (gg.width + 14)
            hoja.alpha_composite(gg, (xx, y + 8))
            nota(d, (xx + gg.width // 2, y + 146), nm.split(" ")[0].lower() if not es_hoy else nm, GRIS_NOTA, 13,
                 "medium", "mt")
        y += 168
    hoja.crop((0, 0, ANCHO, y + 26)).convert("RGB").save(destino)


# ---------------------------------------------------------------------------
# 1.8.1: la hoja de bostezo y rascarse (Toxic las ve antes de que entren al juego)
# ---------------------------------------------------------------------------
SALIDA_181 = RAIZ / "docs" / "notas-1.8.1" / "lya-poses"
TEXTO_181 = {
    "bostezo": ("Bostezo", "Cuando llevas un rato quieto: se sienta, abre la boca hasta atrás con los ojos apretados, "
                "se relame y se queda con ojos de sueño.",
                ["abre la boca", "bien abierta", "se relame", "ojos de sueño"], "puerto-noche", (40, 210)),
    "rascarse": ("Rascarse", "De vez en cuando, en reposo: se sienta, sube la pata de atrás, se rasca detrás de la "
                 "oreja (rápido) y se queda contenta.",
                 ["sube la pata", "rasca: arriba", "rasca: abajo", "contenta"], "humedales-niebla", (0, 180)),
}
ANCHO_181 = 1520


def _coma(v, d=1):
    """Un número con coma decimal (como se escribe en México en los textos de Alfa)."""
    return f"{v:.{d}f}".replace(".", ",")


def _celda_juego(par, fondo_c=(22, 28, 25)):
    celda = Image.new("RGBA", (CW, CH), fondo_c + (255,))
    celda.alpha_composite(componer(*par))
    return celda


def _tira_juego(nombre_fondo, desde, w, h, lyas, tam, etiquetas=None, piso_margen=30):
    """Una tira del juego (w x h, a tamaño real) con Lya en cada lugar: lyas = [(par, x)], etiquetas debajo."""
    t = fondo(nombre_fondo, (desde[0], desde[1], desde[0] + w, desde[1] + h))
    piso = h - piso_margen
    for i, (par, x) in enumerate(lyas):
        _, _, ancho, _ = poner_lya(t, par, x, piso, tam)
        if etiquetas and etiquetas[i]:
            texto, color = etiquetas[i]
            texto_sombra(ImageDraw.Draw(t), (x + ancho // 2, h - 8), texto, inter("semibold", 13), color, ancla="ms")
    return t


def bloque_181(pose, pares):
    """La tira de una pose nueva: sus cuadros ampliados x2, cómo pasan y a tamaño real (128 y 64) sobre el juego."""
    nombre, que, partes, fondo_nombre, desde = TEXTO_181[pose]
    datos = POSES_181[pose]
    nombres = [n for n in NUEVAS_181 if n.startswith(pose)]
    total = len(datos["cuadros"]) * datos["cada"]
    im = Image.new("RGBA", (ANCHO_181, 600), FONDO_HOJA + (255,))
    d = ImageDraw.Draw(im)
    titulo(d, (0, 0), f"{nombre} · {len(nombres)} cuadros nuevos", VERDE, 28)
    nota(d, (ANCHO_181, 10), f"uno cada {_coma(datos['cada'], 2)} s · una sola vez · {_coma(total)} s en total",
         GRIS_NOTA, 15, "semibold", "ra")
    nota(d, (0, 44), que, KIT["texto"], 16)
    y = 80
    # 1) los cuadros, ampliados x2
    z = 2
    cw, chh = CW * z + 24, CH * z + 46
    for i, n in enumerate(nombres):
        x = i * (cw + 16)
        im.alpha_composite(caja(cw, chh, (34, 44, 38)), (x, y))
        g = ampliar(_celda_juego(pares[n]), z, Image.LANCZOS)
        im.alpha_composite(redondear(g, 6), (x + 12, y + 34))
        nota(d, (x + 12, y + 9), f"{i + 1} · {partes[i]}", KIT["texto"], 14, "semibold")
        nota(d, (x + cw - 12, y + 10), n, GRIS_NOTA, 12, "medium", "ra")
    # 2) cómo pasan: un cuadrito por cada paso, con el número del cuadro
    sx = len(nombres) * (cw + 16)
    sw = ANCHO_181 - sx
    im.alpha_composite(caja(sw, chh), (sx, y))
    nota(d, (sx + 14, y + 9), "Así pasan (cada cuadrito es un paso):", KIT["texto"], 14, "semibold")
    chip, sep = 26, 5
    por_fila = (sw - 28 + sep) // (chip + sep)
    rapidos = {2} if pose == "bostezo" else {2, 3}      # en verde, lo que más dura (o lo que se repite)
    for k, n in enumerate(datos["cuadros"]):
        num = nombres.index(n) + 1
        cx = sx + 14 + (k % por_fila) * (chip + sep)
        cy = y + 40 + (k // por_fila) * (chip + sep)
        fill = (70, 112, 52) if num in rapidos else (52, 66, 58)
        d.rounded_rectangle([cx, cy, cx + chip, cy + chip], radius=5, fill=fill + (255,))
        nota(d, (cx + chip // 2, cy + chip // 2 + 1), str(num), KIT["texto"], 13, "semibold", "mm")
    filas = -(-len(datos["cuadros"]) // por_fila)
    yy = y + 40 + filas * (chip + sep) + 10
    _parrafo(d, (sx + 14, yy), _ASI_PASAN[pose], sw - 28, GRIS_NOTA, 14)
    y += chh + 18
    # 3) a tamaño real sobre el juego, en la misma tira: a 128 (la más grande) y a 64 (la de fábrica)
    h = 172
    t = fondo(fondo_nombre, (desde[0], desde[1], desde[0] + ANCHO_181, desde[1] + h))
    dt = ImageDraw.Draw(t)
    piso = h - 30
    for tam, x0, paso in ((128, 30, 190), (64, 880, 120)):
        for i, n in enumerate(nombres):
            x = x0 + i * paso
            _, _, w, _ = poner_lya(t, pares[n], x, piso, tam)
            texto_sombra(dt, (x + w // 2, h - 8), str(i + 1), inter("semibold", 13), KIT["texto"], ancla="ms")
    texto_sombra(dt, (14, 12), "A 128 (la más grande)", inter("semibold", 14), VERDE)
    texto_sombra(dt, (866, 12), "A 64 (la de fábrica)", inter("semibold", 14), VERDE)
    dt.line([(840, 14), (840, h - 14)], fill=(150, 160, 152, 255), width=1)
    im.alpha_composite(redondear(t, 8), (0, y))
    y += h
    return im.crop((0, 0, ANCHO_181, y))


_ASI_PASAN = {
    "bostezo": "Abre la boca y la deja bien abierta un segundo; cierra relamiéndose y se queda con ojos de sueño. "
               "Luego, lo de antes. Hoy ya bosteza de pie al final de «estirarse»: este es otro, sentada.",
    "rascarse": "Sube la pata y se rasca rápido seis veces (10 cuadros por segundo, lo más rápido que pasa Lya, "
                "igual que al correr); baja la pata y se queda contenta un momento. Luego, lo de antes.",
}


def _parrafo(d, xy, texto, ancho, color, tam=14, alto=21):
    """Un párrafo que se parte por palabras para caber en `ancho` px. -> y de abajo."""
    x, y = xy
    fu = inter("regular", tam)
    linea = ""
    for palabra in texto.split():
        prueba_ = (linea + " " + palabra).strip()
        if linea and d.textlength(prueba_, font=fu) > ancho:
            d.text((x, y), linea, font=fu, fill=color + (255,))
            y += alto
            linea = palabra
        else:
            linea = prueba_
    if linea:
        d.text((x, y), linea, font=fu, fill=color + (255,))
        y += alto
    return y


def medir_181(pares):
    """Si caben en la hoja de hoy: cuántas celdas, memoria, peso en el zip (deflate 9, como empaquetar.py)
    y que ningún cuadro nuevo toque su orilla. -> (dict, hoja de muestra RGBA con los nuevos puestos)."""
    import io
    import zipfile
    pelo = Image.open(MEDIA_LYA / "lya-cuerpo.tga").convert("RGBA")
    borde = Image.open(MEDIA_LYA / "lya-cuerpo-borde.tga").convert("RGBA")
    hoy = len(LC.orden_lua())
    total = (HOJA_JUEGO[0] // PASO_JUEGO) * (HOJA_JUEGO[1] // PASO_JUEGO)

    def zipeado(*ims):
        b = io.BytesIO()
        with zipfile.ZipFile(b, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for i, im in enumerate(ims):
                t = io.BytesIO()
                im.save(t, format="TGA")
                z.writestr(f"{i}.tga", t.getvalue())
        return len(b.getvalue())
    antes = zipeado(pelo, borde)
    pelo2, borde2 = pelo.copy(), borde.copy()
    sucios = []
    for k, n in enumerate(NUEVAS_181):
        i = hoy + k
        x, y = (i % COLS_JUEGO) * PASO_JUEGO, (i // COLS_JUEGO) * PASO_JUEGO
        p, b = pares[n]
        if orilla_limpia(p) or orilla_limpia(b):
            sucios.append(n)
        pelo2.paste(p, (x, y))
        borde2.paste(b, (x, y))
    despues = zipeado(pelo2, borde2)
    m = {"hoy": hoy, "nuevas": len(NUEVAS_181), "despues": hoy + len(NUEVAS_181), "celdas": total,
         "libres": total - hoy - len(NUEVAS_181), "memoria": 2 * HOJA_JUEGO[0] * HOJA_JUEGO[1] * 4,
         "zip_antes": antes, "zip_despues": despues, "sucios": sucios, "cuadro": (CW, CH), "paso": PASO_JUEGO,
         "hoja": HOJA_JUEGO}
    muestra = Image.new("RGBA", HOJA_JUEGO, (13, 17, 15, 255))
    muestra.alpha_composite(componer(pelo2, borde2))
    return m, muestra


def _seccion_caben(m, muestra):
    """La hoja de texturas con las celdas nuevas marcadas y las cuentas."""
    lado = 448
    im = Image.new("RGBA", (ANCHO_181, lado + 60), FONDO_HOJA + (255,))
    d = ImageDraw.Draw(im)
    titulo(d, (0, 0), "¿Caben en las hojas de hoy? Sí", VERDE, 28)
    y = 48
    chica = muestra.resize((lado, lado), Image.LANCZOS)
    dc = ImageDraw.Draw(chica)
    paso = lado / (HOJA_JUEGO[0] / PASO_JUEGO)
    for i in range(m["celdas"]):
        x0, y0 = (i % COLS_JUEGO) * paso, (i // COLS_JUEGO) * paso
        caja_c = [x0 + 1, y0 + 1, x0 + paso - 2, y0 + paso - 2]
        if i >= m["despues"]:
            dc.rectangle(caja_c, outline=(90, 104, 96, 255), width=1)
            dc.text((x0 + paso / 2, y0 + paso / 2), "libre", font=inter("medium", 11), fill=(120, 134, 124, 255), anchor="mm")
        elif i >= m["hoy"]:
            dc.rectangle(caja_c, outline=VERDE + (255,), width=2)
        else:
            dc.rectangle(caja_c, outline=(52, 66, 58, 255), width=1)
    im.alpha_composite(caja(lado + 16, lado + 16, (34, 44, 38)), (0, y - 8))
    im.alpha_composite(chica, (8, y))
    x = lado + 48
    mib = m["memoria"] / 1048576
    lineas = [
        (f"Hoy: {m['hoy']} cuadros en {m['celdas']} celdas (8 × 8, una cada {m['paso']} texeles) de dos hojas de "
         f"{m['hoja'][0]} × {m['hoja'][1]}.", KIT["texto"]),
        (f"Con bostezo (4) y rascarse (4): {m['despues']} de {m['celdas']}. Quedan {m['libres']} celdas libres.", KIT["texto"]),
        (f"Memoria: la misma, {_coma(mib, 0)} MiB las dos hojas (TGA de 32 bits). No hace falta otra hoja.", VERDE),
        (f"Cada cuadro: {m['cuadro'][0]} × {m['cuadro'][1]} texeles, con su margen vacío"
         + (" (ninguno toca su orilla)." if not m["sucios"] else f" (tocan su orilla: {', '.join(m['sucios'])})."),
         KIT["texto"]),
        (f"En el zip: {m['zip_antes'] // 1024} KiB → {m['zip_despues'] // 1024} KiB (+{(m['zip_despues'] - m['zip_antes']) // 1024} KiB, "
         "medido con la compresión de empaquetar.py).", KIT["texto"]),
        ("Poses: 14 → 16. En verde, las celdas nuevas; abajo a la derecha, las libres.", GRIS_NOTA),
    ]
    for texto, color in lineas:
        nota(d, (x, y + 6), texto, color, 16)
        y += 34
    return im


def hoja_poses_181(carpeta=SALIDA_181):
    """Escribe hoja.png (todo junto), bostezo.png y rascarse.png (una tira por pose) y bostezo.gif y
    rascarse.gif (cómo se mueve, a 128 sobre el juego). No toca src/. -> código de salida."""
    carpeta.mkdir(parents=True, exist_ok=True)
    pares = {n: pintar_juego(n, rec) for n, rec in cuadros_181()}
    recs = dict(cuadros_juego())
    hoy = {n: pintar_juego(n, recs[n]) for n in ("quieta1", "sentada1", "estirarse3")}
    m, muestra = medir_181(pares)
    if m["sucios"]:
        print("se salen del cuadro (la orilla debe quedar vacía):", ", ".join(m["sucios"]))
        return 1
    M = 40
    hoja = Image.new("RGBA", (ANCHO_181 + 2 * M, 4000), FONDO_HOJA + (255,))
    d = ImageDraw.Draw(hoja)
    titulo(d, (M, 26), "Lya · bostezo y rascarse (1.8.1)", VERDE, 40)
    nota(d, (M, 84), "Dos poses nuevas en la ilustración lisa que ya está en el juego: la misma loba negra, su pañoleta "
         "verde con el rombo y sus ojos ámbar.", KIT["texto"], 17)
    nota(d, (M, 108), "Cada una sale como mucho una vez cada 10 minutos. Todo va sobre fotos del juego a tamaño real de "
         "una pantalla de 1920 × 1080; los cuadros, ampliados ×2.", GRIS_NOTA, 16)
    y = 152
    # 1) junto a las de hoy, a 64 y a 128
    nota(d, (M, y), "Junto a las de hoy, a tamaño real: Lya a 64 (la de fábrica) y a 128 (la más grande).",
         KIT["texto"], 16, "semibold")
    y += 30
    cuales = [(hoy["quieta1"], ("quieta · hoy", KIT["texto"])), (hoy["sentada1"], ("sentada · hoy", KIT["texto"])),
              (hoy["estirarse3"], ("estirarse (su bostezo de pie) · hoy", KIT["texto"])),
              (pares["bostezo2"], ("bostezo · nueva", VERDE)), (pares["rascarse2"], ("rascarse · nueva", VERDE))]
    for tam, nombre_fondo, desde, h in ((64, "campo-niebla", (0, 300), 118), (128, "menethil-puerta", (0, 170), 176)):
        slot = ANCHO_181 // len(cuales)
        w = round(LC.W * tam / 64)
        lyas = [(par, i * slot + (slot - w) // 2) for i, (par, _) in enumerate(cuales)]
        t = _tira_juego(nombre_fondo, desde, ANCHO_181, h, lyas, tam, [e for _, e in cuales])
        texto_sombra(ImageDraw.Draw(t), (ANCHO_181 - 12, 10), f"a {tam}", inter("semibold", 14), KIT["texto"], ancla="ra")
        hoja.alpha_composite(redondear(t, 8), (M, y))
        y += h + 12
    y += 28
    # 2) cada pose, con sus cuadros en fila
    for pose in ("bostezo", "rascarse"):
        b = bloque_181(pose, pares)
        tira = Image.new("RGBA", (b.width + 2 * 24, b.height + 2 * 24), FONDO_HOJA + (255,))
        tira.alpha_composite(b, (24, 24))
        tira.convert("RGB").save(carpeta / f"{pose}.png")
        hoja.alpha_composite(b, (M, y))
        y += b.height + 44
    # 3) si caben
    c = _seccion_caben(m, muestra)
    hoja.alpha_composite(c, (M, y))
    y += c.height + 30
    hoja.crop((0, 0, ANCHO_181 + 2 * M, y)).convert("RGB").save(carpeta / "hoja.png")
    for pose in ("bostezo", "rascarse"):
        animacion_181(pose, pares, hoy["quieta1"], carpeta / f"{pose}.gif")
    print("hoja:", carpeta / "hoja.png")
    print(f"caben: {m['hoy']} + {m['nuevas']} = {m['despues']} de {m['celdas']} celdas ({m['libres']} libres); "
          f"memoria {m['memoria'] // 1048576} MiB igual; zip {m['zip_antes'] // 1024} -> {m['zip_despues'] // 1024} KiB")
    return 0


def animacion_181(pose, pares, quieta, destino, tam=128):
    """Un GIF de la pose a tamaño real sobre el juego: quieta 1 s, la pose con sus tiempos y quieta otra vez."""
    _, _, _, fondo_nombre, desde = TEXTO_181[pose]
    datos = POSES_181[pose]
    w, h = 300, 170
    base = fondo(fondo_nombre, (desde[0] + 200, desde[1], desde[0] + 200 + w, desde[1] + h))
    pasos = [(quieta, 1000)] + [(pares[n], round(datos["cada"] * 1000)) for n in datos["cuadros"]] + [(quieta, 1200)]
    cuadros, tiempos = [], []
    x0, piso = (w - 120) // 2, h - 24
    for par, ms in pasos:
        t = base.copy()
        poner_lya(t, par, x0, piso, tam)
        cuadros.append(t.convert("RGB"))
        tiempos.append(ms)
    # Una sola paleta para todos los cuadros (que el fondo no parpadee): 168 colores del fondo, 64 de
    # Lya y los de sus detalles chicos, fijos (si no, el ámbar de los ojos y la lengua se pierden).
    caja_lya = (x0 - 10, piso - 120, x0 + 130, piso + 10)
    lya = Image.new("RGB", (caja_lya[2] - caja_lya[0], (caja_lya[3] - caja_lya[1]) * len(cuadros)))
    for i, c in enumerate(cuadros):
        lya.paste(c.crop(caja_lya), (0, i * (caja_lya[3] - caja_lya[1])))
    fijos = [LC.OJO, LC.OJO_CLARO, LC.OJO_OSCURO, LC.BRILLO_OJO, LC.PUPILA, LC.LENGUA, LC.LENGUA_SOMBRA, BOCA,
             DIENTE, PARPADO, OREJA, OREJA_HONDO, (255, 170, 186), (206, 92, 116), (150, 56, 80), (246, 255, 232),
             (214, 240, 196), (168, 212, 146), (110, 138, 196), (58, 70, 100), (196, 150, 90), (120, 90, 70),
             (230, 239, 228), (163, 177, 164)]
    colores = (base.convert("RGB").quantize(colors=168, method=Image.Quantize.MEDIANCUT).getpalette()[:168 * 3]
               + lya.quantize(colors=64, method=Image.Quantize.MEDIANCUT).getpalette()[:64 * 3]
               + [v for c in fijos for v in c])
    pal = Image.new("P", (1, 1))
    pal.putpalette(colores + [0] * (768 - len(colores)))
    gif = [c.quantize(palette=pal, dither=Image.Dither.NONE) for c in cuadros]
    gif[0].save(destino, save_all=True, append_images=gif[1:], duration=tiempos, loop=0, optimize=False)


def peso_texturas(n_cuadros, w, h):
    """Lo que pesan las dos hojas (pelaje y borde) en TGA de 32 bits, en potencias de 2: (ancho, alto, bytes)."""
    def pot(v):
        p = 1
        while p < v:
            p *= 2
        return p
    mejor = None
    for ancho in (1024, 2048):
        filas = -(-n_cuadros // (ancho // w))
        alto = pot(filas * h)
        if alto <= 2048 and (mejor is None or ancho * alto < mejor[0] * mejor[1]):
            mejor = (ancho, alto)
    return mejor[0], mejor[1], 2 * mejor[0] * mejor[1] * 4


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--juego" in sys.argv:
        return hojas_juego(muestra=pathlib.Path(args[0]) if args else None)
    if "--poses" in sys.argv:
        return hoja_poses_181(pathlib.Path(args[0]) if args else SALIDA_181)
    carpeta = pathlib.Path(args[0]) if args else SALIDA
    if "--prueba" in sys.argv:
        prueba(carpeta)
        return 0
    carpeta.mkdir(parents=True, exist_ok=True)
    claves = [c for c in (args[1] if len(args) > 1 else "ABC")]
    hoy = lya_hoy()
    lista = poses()
    todas = {}
    for clave in claves:
        todas[clave] = hoja_propuesta(clave, lista, hoy, carpeta / f"{clave}.png")
        print("hoja:", carpeta / f"{clave}.png")
    hoja_resumen(todas, hoy, carpeta / "resumen.png")
    print("hoja:", carpeta / "resumen.png")
    print("texturas de Lya hoy (39 cuadros de 60 x 54):", peso_texturas(39, LC.W, LC.H))
    print("texturas de Lya nuevas (45 cuadros de 120 x 108):", peso_texturas(45, CW, CH))
    return 0


if __name__ == "__main__":
    sys.exit(main())
