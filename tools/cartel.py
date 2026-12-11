"""El póster de cada versión para Discord (y sus tarjetas, desde la 1.7.0).

Uso:
  python -I tools/cartel.py 1.5.9                  un formato 1: deja paquetes/anuncio-1.5.9.png
  python -I tools/cartel.py 1.7.0                  un formato 2: deja paquetes/anuncio-1.7.0-1.png ... -N.png
  python -I tools/cartel.py 1.7.0 --estilo verde   el título con el verde de Alfa (de fábrica, el del JSON)
  python -I tools/cartel.py 1.7.0 --propuestas     las dos propuestas (dorado y verde) en paquetes/anuncio-1.7.0/
                                                   y una hoja para compararlas (propuestas.png)
  python -I tools/cartel.py 1.7.0 --repintar       vuelve a sacar las capturas de Alfa del banco (con el armado
                                                   de ALFA_DIST o dist/) antes de dibujar
  python -I tools/cartel.py --revisar [versión]    revisa todos los docs/anuncios/*.json (o uno): textos que no
                                                   se cortan (medidos con la letra de verdad), contraste, archivos
                                                   que existen y el globo en su botón. Termina con 1 si algo falla.

Formato 1 (hasta la 1.6.x), docs/anuncios/<versión>.json:
  {"tema": "Menos es más", "puntos": [["ruta", "Guías 1-60"], ... cuatro en total]}
El primer dato de cada punto es un ícono de Alfa (motor/Alfa/Media/UI/ic-<nombre>.tga); el segundo, dos o tres
palabras. Lo dibuja Microsoft Edge sin abrir ventana: el lobo y la luna, el número y cuatro íconos.

Formato 2 (1.7.0, A1/A5): una tarjeta cuadrada de 1080×1080 por frente, para mandar varias en un mensaje.
  {"formato": 2, "tema": "Oro, botín y manada", "estilo": "dorado" | "verde",
   "tarjetas": [
     {"etiqueta": "Economía",                       (la línea chica de arriba; de fábrica, el tema)
      "titulo": "¿Dónde hago oro?",                 (en la placa, hasta dos renglones)
      "subtitulo": "Alfa te dice ...",              (uno o dos renglones)
      "fondo": "forja",                             (marca/fondos/<nombre>.jpg: una captura propia del juego)
      "foco": 0.5,                                  (opcional: qué parte del fondo se ve, de 0 izquierda a 1 derecha)
      "capturas": [{"captura": "159-manual-oficios", (una o dos ventanas de Alfa, del banco)
                    "escena": "galeria159_menu.lua",
                    "entorno": {"BANCO_159_MANUAL": "1", "BANCO_159_VER": "oficios"},
                    "recorte": [x0, y0, x1, y1]}],   (opcional, en pixeles de la captura)
      "llamada": {"texto": "Busca este botón",      (el globo)
                  "boton": "Llévame",               (nombre del marco o su texto, de foto-<captura>.json)
                  "captura": 0,
                  "globo": [790, 494]},             (opcional: el centro del globo, si solo tapa algo)
      "alt": "..."}]}                               (opcional: el texto alternativo de la imagen)

Las capturas salen del banco a 2× (BANCO_FOTO_ESCALA=2) con dónde quedó cada botón (BANCO_FOTO_BOTONES=1:
foto-<captura>.json); se guardan en paquetes/capturas-carteles/ (CARTEL_CAPTURAS elige otra carpeta). La cara es la
de Alfa (Toxic, 11/12/2026: la primera, título con serifa arriba, se parecía a la de otro addon): el medallón del
lobo y una huella por tarjeta arriba, la ventana entre escuadras verdes en medio y, abajo, la placa de esquinas
cortadas con el título y el lobo aullando. La letra es Fira Sans, la de los títulos de Alfa (la galería con
--estilo usa Cormorant Garamond, OFL, marca/letras/); los fondos, capturas de Toxic recortadas sin nombres, chat
ni interfaz (marca/fondos/fondos.json dice de dónde sale cada uno). Diseño propio con los colores de Alfa.
"""
import html
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
UI = RAIZ / "motor" / "Alfa" / "Media" / "UI"
LETRAS = RAIZ / "motor" / "Alfa" / "Media" / "Fonts"
INTRO = RAIZ / "src" / "Alfa_Bienvenida" / "Media"
VERDE, SOMBRA = (139, 224, 78), (4, 10, 5)
ANCHO, ALTO = 838, 560
TOPE_TEMA, TOPE_PUNTO = 28, 14  # letras que caben sin cortarse
ANUNCIOS = RAIZ / "docs" / "anuncios"


# ---------------------------------------------------------------- formato 1 (hasta la 1.6.x), sin cambios

def leer(version: str) -> dict:
    f = ANUNCIOS / f"{version}.json"
    if not f.exists():
        raise SystemExit(f"Falta {f.relative_to(RAIZ)}: el tema y los cuatro puntos del póster (mira el de la 1.5.9)")
    d = json.loads(f.read_text(encoding="utf-8"))
    if d.get("formato") == 2:
        return leer2(version, d)
    fallas = []
    if not d.get("tema") or len(d["tema"]) > TOPE_TEMA:
        fallas.append(f"el tema lleva de 1 a {TOPE_TEMA} letras")
    if len(d.get("puntos", [])) != 4:
        fallas.append("van cuatro puntos")
    for icono, texto in d.get("puntos", []):
        if len(texto) > TOPE_PUNTO:
            fallas.append(f"«{texto}» pasa de {TOPE_PUNTO} letras")
        if not (UI / f"ic-{icono}.tga").exists():
            fallas.append(f"no hay ícono «{icono}» en {UI.relative_to(RAIZ)}")
    if fallas:
        raise SystemExit(f"{f.name}: " + "; ".join(fallas))
    return d


def _edge() -> str:
    for base in ("ProgramFiles(x86)", "ProgramFiles"):
        p = pathlib.Path(os.environ.get(base, "")) / "Microsoft/Edge/Application/msedge.exe"
        if p.exists():
            return str(p)
    raise SystemExit("No encontré Microsoft Edge para dibujar el póster")


def _tinta(origen: pathlib.Path, color, destino: pathlib.Path):
    from PIL import Image
    a = Image.open(origen).convert("RGBA")
    b = Image.new("RGBA", a.size, color)
    b.putalpha(a.getchannel("A"))
    b.save(destino)


def _pagina(version: str, d: dict) -> str:
    azar = random.Random(4)  # siempre el mismo cielo
    estrellas = ""
    for _ in range(70):
        s = azar.choice([1, 2, 2, 3])
        estrellas += (f'<i style="left:{azar.random() * 100:.1f}%;top:{azar.random() * 75:.1f}%;width:{s}px;'
                      f'height:{s}px;opacity:{azar.random() * .7 + .1:.2f}"></i>')
    puntos = "".join(f'<div><img src="ic{n}.png"><b>{html.escape(t)}</b></div>' for n, (_, t) in enumerate(d["puntos"]))
    numero = 146 if len(version) <= 5 else 118  # 1.5.10 también cabe
    fuente = (LETRAS / "Inter-SemiBold.ttf").as_uri()
    return f"""<!doctype html><meta charset="utf-8"><style>
@font-face{{font-family:I;src:url("{fuente}");font-weight:700}}
*{{box-sizing:border-box;margin:0}}
body{{width:{ANCHO}px;height:{ALTO}px;position:relative;overflow:hidden;font:700 21px/1.2 I;color:#fff;
 background:radial-gradient(circle at 72% 40%,#1f4a1c 0,#0c1a0d 40%,#050906 75%)}}
i,.luna,.lobo,.suelo,.titulo,.puntos{{position:absolute}}
i{{border-radius:9px;background:#d9ffc0}}
.luna{{left:478px;top:40px;width:300px;height:300px;border-radius:50%;box-shadow:0 0 90px 10px #8be04e88;
 background:radial-gradient(circle at 40% 35%,#fbfff6,#cfe0c4 75%)}}
.lobo{{left:425px;top:68px;width:400px}}
.suelo{{left:0;right:0;bottom:0;height:210px;background:linear-gradient(transparent,#050906 55%)}}
.titulo{{left:44px;top:60px;width:420px;color:#8be04e}}
.alfa{{font-size:24px;letter-spacing:9px}}
.num{{font-size:{numero}px;line-height:1;letter-spacing:-7px;color:#fff;margin:6px 0 14px -6px}}
.tema{{font-size:44px;line-height:1.1}}
.puntos{{left:20px;right:20px;bottom:30px;display:flex}}
.puntos div{{flex:1;text-align:center;white-space:nowrap}}
.puntos img{{display:block;width:44px;margin:0 auto 8px}}
</style>{estrellas}<div class="luna"></div><img class="lobo" src="lobo.png"><img class="lobo" src="borde.png">
<div class="suelo"></div><div class="titulo"><div class="alfa">ALFA</div><div class="num">{html.escape(version)}</div>
<div class="tema">{html.escape(d["tema"])}</div></div><div class="puntos">{puntos}</div>"""


def dibujar(version: str) -> pathlib.Path:
    """Formato 1: el póster de 3:2. (Para el formato 2, `imagenes`.)"""
    d = leer(version)
    if d.get("formato") == 2:
        raise SystemExit(f"{version}.json es del formato 2: usa cartel.imagenes()")
    destino = RAIZ / "paquetes" / f"anuncio-{version}.png"
    destino.parent.mkdir(exist_ok=True)
    destino.unlink(missing_ok=True)  # si Edge falla, que no se publique uno viejo
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        t = pathlib.Path(t)
        _tinta(INTRO / "intro-lobo.tga", SOMBRA, t / "lobo.png")
        _tinta(INTRO / "intro-lobo-borde.tga", VERDE, t / "borde.png")
        for n, (icono, _) in enumerate(d["puntos"]):
            _tinta(UI / f"ic-{icono}.tga", VERDE, t / f"ic{n}.png")
        (t / "cartel.html").write_text(_pagina(version, d), encoding="utf-8")
        subprocess.run([_edge(), "--headless", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--force-device-scale-factor=2", f"--window-size={ANCHO},{ALTO}",
                        f"--user-data-dir={t / 'perfil'}", "--virtual-time-budget=3000",
                        f"--screenshot={destino}", (t / "cartel.html").as_uri()],
                       capture_output=True, timeout=90)
    if not destino.exists():
        raise SystemExit("Edge no pudo dibujar el póster")
    return destino


# ---------------------------------------------------------------- formato 2 (1.7.0): tarjetas de 1080×1080

LADO = 1080          # la tarjeta, en pixeles de la imagen final
S = 2                # se dibuja al doble y se achica al final (orillas suaves)
MARCA = RAIZ / "marca"
LETRA_TITULO = MARCA / "letras" / "CormorantGaramond-Regular.ttf"
FONDOS = MARCA / "fondos"
LOGO = RAIZ / "curseforge" / "avatar.png"
CAPTURAS = pathlib.Path(os.environ.get("CARTEL_CAPTURAS") or RAIZ / "paquetes" / "capturas-carteles")
FONDO_BANCO = (34, 40, 48)   # el gris de fondo de las capturas del banco (tools/banco/render.py)
NOCHE = (7, 12, 9)
TEXTO = (238, 242, 234)
TENUE = (160, 176, 160)
ESTILOS = {
    # título: color de arriba y de abajo del degradado; globo: su color y el de su letra
    "dorado": {"titulo": ((250, 228, 170), (214, 166, 72)), "globo": (233, 190, 96), "globo_letra": (22, 16, 6),
               "aro": (240, 200, 110)},
    "verde": {"titulo": ((190, 245, 150), (124, 210, 66)), "globo": VERDE, "globo_letra": (8, 18, 8),
              "aro": VERDE},
}
TITULO_MAX, TITULO_UNO, TITULO_MIN = 76, 60, 52   # el más grande, el más chico a un renglón y el más chico
SUB_TAM, SUB_MIN = 28, 24
GLOBO_TAM = 23
BORDE = 48                                       # de la orilla a la marca y a la placa
PLACA_IZQ = 48                                   # de la placa a sus textos
LOBO_HUECO = 200                                 # el lugar del lobo, a la derecha de la placa
MEDALLA = 84                                     # el medallón del lobo, arriba
CORTE = 30                                       # las esquinas cortadas de la placa
CONTRASTE_TITULO, CONTRASTE_TEXTO = 3.0, 4.5    # WCAG: letra grande y letra normal


def _pil():
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont
    return Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont


_LETRAS = {}


def letra(cual: str, tam: float):
    """La letra de verdad (la que se dibuja) a `tam` pixeles de la imagen final."""
    _, _, _, _, ImageFont = _pil()
    ruta = {"titulo": LETRA_TITULO if LETRA_TITULO.exists() else LETRAS / "Inter-SemiBold.ttf",
            "texto": LETRAS / "Inter-Regular.ttf", "medio": LETRAS / "FiraSans-Medium.ttf",
            "marca": LETRAS / "FiraSans-SemiBold.ttf", "fuerte": LETRAS / "Inter-SemiBold.ttf"}[cual]
    clave = (str(ruta), round(tam * S))
    if clave not in _LETRAS:
        _LETRAS[clave] = ImageFont.truetype(str(ruta), round(tam * S))
    return _LETRAS[clave]


def ancho(texto: str, f, espacio: float = 0) -> float:
    """Ancho en pixeles de la imagen final (con `espacio` entre letras, también en pixeles finales)."""
    return (f.getlength(texto) + espacio * S * max(0, len(texto) - 1)) / S


def renglones(texto: str, f, tope: float) -> list:
    """Parte en renglones por palabras sin pasar de `tope` (pixeles finales). Una palabra sola más ancha se queda
    en su renglón (y la revisión lo marca)."""
    out, linea = [], ""
    for palabra in texto.split():
        prueba = f"{linea} {palabra}".strip()
        if linea and ancho(prueba, f) > tope:
            out.append(linea)
            linea = palabra
        else:
            linea = prueba
    if linea:
        out.append(linea)
    return out


def parejos(texto: str, f, tope: float) -> list:
    """Como `renglones`, pero en dos renglones parecidos: que no quede una palabra sola abajo."""
    mejor = renglones(texto, f, tope)
    if len(mejor) != 2:
        return mejor
    t = tope
    while t > tope * 0.5:
        t -= 8
        otra = renglones(texto, f, t)
        if len(otra) != 2:
            break
        mejor = otra
        if ancho(otra[1], f) >= ancho(otra[0], f) * 0.55:
            break
    return mejor


def _lum(c) -> float:
    def canal(v):
        v = v / 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * canal(c[0]) + 0.7152 * canal(c[1]) + 0.0722 * canal(c[2])


def contraste(a, b) -> float:
    la, lb = _lum(a), _lum(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def leer2(version: str, d: dict | None = None) -> dict:
    """El JSON del formato 2, con sus valores de fábrica puestos. No revisa (eso es `revisar_version`)."""
    if d is None:
        d = json.loads((ANUNCIOS / f"{version}.json").read_text(encoding="utf-8"))
    d.setdefault("estilo", "dorado")
    for i, t in enumerate(d.get("tarjetas", []), 1):
        t.setdefault("etiqueta", d.get("tema", ""))
        t.setdefault("capturas", [])
        t.setdefault("llamada", None)
        t.setdefault("foco", 0.5)
        if not t.get("alt"):
            t["alt"] = f"Alfa {version}, {i} de {len(d['tarjetas'])}: {t.get('titulo', '')}. {t.get('subtitulo', '')}"
    return d


# -------- capturas del banco

def _ruta_captura(nombre: str) -> pathlib.Path:
    return CAPTURAS / f"shot-{nombre}.png"


def pintar_capturas(d: dict, todas: bool = False, dist=None) -> list:
    """Saca del banco las capturas que falten (o todas). -> problemas."""
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    pedidas = {}
    for t in d.get("tarjetas", []):
        for c in t.get("capturas", []):
            if todas or not _ruta_captura(c["captura"]).exists() or not (CAPTURAS / f"foto-{c['captura']}.json").exists():
                if not c.get("escena"):
                    continue
                clave = (c["escena"], json.dumps(c.get("entorno") or {}, sort_keys=True))
                pedidas.setdefault(clave, []).append(c["captura"])
    problemas = []
    CAPTURAS.mkdir(parents=True, exist_ok=True)
    for (escena, entorno), nombres in pedidas.items():
        env = {**json.loads(entorno), "BANCO_CAPTURAS": str(CAPTURAS), "BANCO_FOTO_ESCALA": "2", "BANCO_FOTO_BOTONES": "1"}
        salida, cortado = prueba.correr(escena, env, dist=dist)
        if cortado:
            problemas.append(f"el banco cortó {escena}: {cortado}")
        for l in salida:
            if l.startswith(("ERROR", "lupa")):
                problemas.append(f"{escena}: {l[:160]}")
        for n in nombres:
            if not _ruta_captura(n).exists():
                problemas.append(f"{escena} no dibujó la captura «{n}»")
    return problemas


def recortar_borde(im, color=FONDO_BANCO, tolerancia=4):
    """-> (imagen sin el gris de fondo del banco alrededor, (dx, dy) que se recortó a la izquierda y arriba)."""
    Image, *_ = _pil()
    rgb = im.convert("RGB")
    fondo = Image.new("RGB", rgb.size, color)
    from PIL import ImageChops
    dif = ImageChops.difference(rgb, fondo).convert("L").point(lambda v: 255 if v > tolerancia else 0)
    caja = dif.getbbox()
    if not caja:
        return im, (0, 0)
    return im.crop(caja), (caja[0], caja[1])


def version_de_captura(nombre: str):
    """-> (versión del armado con que se pintó, versiones que se leen en sus textos) o (None, []) si no se sabe."""
    meta = CAPTURAS / f"foto-{nombre}.json"
    if not meta.exists():
        return None, []
    m = json.loads(meta.read_text(encoding="utf-8"))
    return m.get("version"), m.get("versiones_en_texto") or []


def capturas_viejas(version: str, d: dict) -> list:
    """Las capturas de un anuncio que no se pintaron con esta versión (o que dicen otra en sus textos)."""
    out = []
    for t in d.get("tarjetas", []):
        for c in t.get("capturas", []):
            armado, vistas = version_de_captura(c["captura"])
            otras = sorted(set(v for v in vistas if v != version))
            if armado != version or otras:
                out.append(f"la captura {c['captura']} es de la {armado or '¿?'}"
                           + (f" (se lee {', '.join(otras)})" if otras else "") + ": cartel.py --repintar con el armado nuevo")
    return sorted(set(out))


def _boton(c: dict, llamada: dict):
    """-> (caja en pixeles de la captura, None) o (None, problema)."""
    meta = CAPTURAS / f"foto-{c['captura']}.json"
    if llamada.get("caja"):
        return llamada["caja"], None
    if not meta.exists():
        return None, f"falta {meta.name} (la captura se saca con BANCO_FOTO_BOTONES=1: cartel.py --repintar)"
    m = json.loads(meta.read_text(encoding="utf-8"))
    ancho_c, alto_c = m.get("tamano", [10 ** 6, 10 ** 6])
    quiere = llamada.get("boton", "")
    visibles = [b for b in m.get("botones", []) if b["caja"][0] >= 0 and b["caja"][1] >= 0
                and b["caja"][2] <= ancho_c and b["caja"][3] <= alto_c]
    for prueba_ in (lambda b: b.get("nombre") == quiere, lambda b: (b.get("texto") or "") == quiere,
                    lambda b: (b.get("texto") or "").startswith(quiere)):
        for b in visibles:
            if quiere and prueba_(b):
                return b["caja"], None
    return None, f"no encuentro el botón «{quiere}» a la vista en {c['captura']}"


# -------- la tarjeta

def _fondo(t: dict, velo: float, tam=(LADO, LADO), alto: float = 0.66, luz: float = 0.9):
    """El fondo al doble (`tam` en pixeles finales; la tarjeta es cuadrada, la galería no): la captura del juego
    arriba, oscurecida y fundida con la noche de Alfa; `velo` oscurece la parte de los textos (0 a 1)."""
    Image, ImageDraw, ImageEnhance, ImageFilter, _ = _pil()
    W, H = tam[0] * S, tam[1] * S
    lienzo = Image.new("RGB", (W, H), NOCHE)
    foto = Image.open(FONDOS / f"{t['fondo']}.jpg").convert("RGB")
    banda = round(H * alto)     # (la tarjeta deja ver más juego que la galería)
    f = max(W / foto.width, banda / foto.height)
    foto = foto.resize((round(foto.width * f), round(foto.height * f)), Image.LANCZOS)
    x0 = round((foto.width - W) * max(0.0, min(1.0, float(t.get("foco", 0.5)))))
    foto = foto.crop((x0, 0, x0 + W, banda)).filter(ImageFilter.GaussianBlur(1.2 * S))
    foto = ImageEnhance.Brightness(foto).enhance(luz)
    # se funde con la noche hacia abajo
    mascara = Image.new("L", (W, banda), 255)
    d = ImageDraw.Draw(mascara)
    inicio = round(banda * 0.5)
    for y in range(inicio, banda):
        d.line([(0, y), (W, y)], fill=round(255 * (1 - (y - inicio) / (banda - inicio)) ** 1.6))
    lienzo.paste(foto, (0, 0), mascara)
    # un brillo verde suave abajo a la izquierda (la luna de Alfa, de lejos)
    brillo = Image.new("L", (W, H), 0)
    ImageDraw.Draw(brillo).ellipse([-W * 0.35, H * 0.72, W * 0.55, H * 1.45], fill=70)
    brillo = brillo.filter(ImageFilter.GaussianBlur(120 * S))
    lienzo.paste(Image.new("RGB", (W, H), (34, 66, 30)), (0, 0), brillo)
    # el velo de arriba para que se lean el título y el subtítulo
    if velo > 0:
        capa = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(capa)
        fin = round(H * 0.58)
        for y in range(fin):
            d.line([(0, y), (W, y)], fill=round(255 * velo * (1 - y / fin) ** 0.7))
        lienzo.paste(Image.new("RGB", (W, H), NOCHE), (0, 0), capa)
    # viñeta
    vin = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vin).rectangle([0, 0, W, H], outline=255, width=round(min(W, H) * 0.06))
    vin = vin.filter(ImageFilter.GaussianBlur(70 * S))
    lienzo.paste(Image.new("RGB", (W, H), (0, 0, 0)), (0, 0), vin.point(lambda v: v * 0.6))
    return lienzo


def _luz_bajo(lienzo, caja) -> tuple:
    """El color claro (percentil 90 de la luz) del fondo bajo `caja` (pixeles finales)."""
    x0, y0, x1, y1 = (round(v * S) for v in caja)
    trozo = lienzo.crop((max(0, x0), max(0, y0), min(lienzo.width, x1), min(lienzo.height, y1))).convert("RGB")
    trozo.thumbnail((240, 240))
    datos = sorted(trozo.getdata(), key=_lum)
    if not datos:
        return NOCHE
    return datos[min(len(datos) - 1, int(len(datos) * 0.9))]


def _corte(x0, y0, x1, y1, c) -> list:
    """La placa de Alfa: una caja con dos esquinas cortadas (arriba a la derecha y abajo a la izquierda), al doble."""
    return [(a * S, b * S) for a, b in ((x0, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1), (x0 + c, y1), (x0, y1 - c))]


def _tinte(ruta: pathlib.Path, tam: float, color, opacidad: float = 1.0):
    """Una textura de Alfa (su silueta) del color que se pida, de `tam` pixeles finales."""
    Image, *_ = _pil()
    a = Image.open(ruta).convert("RGBA").getchannel("A").resize((round(tam * S), round(tam * S)), Image.LANCZOS)
    im = Image.new("RGBA", a.size, color + (255,))
    im.putalpha(a.point(lambda v: round(v * opacidad)))
    return im


def acomodar(version: str, d: dict, t: dict, n: int, total: int) -> dict:
    """Dónde va cada cosa (pixeles finales) y lo que no cabe. -> {..., 'problemas': [...]}

    La tarjeta de Alfa: arriba, el medallón del lobo con la versión y las huellas (una por tarjeta); en medio, la
    ventana; abajo, la placa con la etiqueta, el título y el subtítulo, y el lobo aullando asomado en ella."""
    prob = []
    plan = {"problemas": prob}
    tope = LADO - 2 * BORDE - PLACA_IZQ - 36
    etiqueta = t["etiqueta"].upper()
    if ancho(etiqueta, letra("fuerte", 19), 2) > tope - LOBO_HUECO - 40:
        prob.append(f"la etiqueta «{t['etiqueta']}» no cabe en un renglón")
    # el título: la letra más grande que quepa (a un renglón deja su hueco al lobo)
    titulo = (t.get("titulo") or "").strip()
    if not titulo:
        prob.append("falta el título")
    tam = TITULO_MAX
    while True:
        ft = letra("marca", tam)
        lineas = renglones(titulo, ft, tope - LOBO_HUECO)
        if len(lineas) <= (1 if tam > TITULO_UNO else 2) and all(ancho(l, ft) <= tope - LOBO_HUECO for l in lineas):
            break
        if tam <= TITULO_MIN:
            prob.append(f"el título «{titulo}» no cabe en dos renglones ni con letra de {TITULO_MIN}")
            break
        tam -= 2
    # el subtítulo: uno o dos renglones
    sub = (t.get("subtitulo") or "").strip()
    st = SUB_TAM
    while True:
        fs = letra("medio", st)
        ls = parejos(sub, fs, tope - LOBO_HUECO)
        if len(ls) <= 2 and all(ancho(l, fs) <= tope - LOBO_HUECO for l in ls):
            break
        if st <= SUB_MIN:
            prob.append(f"el subtítulo no cabe en dos renglones: «{sub[:60]}…»")
            break
        st -= 1
    alto_t, alto_s = round(tam * 1.16), round(st * 1.36)
    alto = 30 + 34 + 16 + alto_t * len(lineas) + 10 + alto_s * len(ls) + 32
    x0, y0, x1, y1 = BORDE, LADO - BORDE - alto, LADO - BORDE, LADO - BORDE
    plan["placa"] = (x0, y0, x1, y1)
    x, y = x0 + PLACA_IZQ, y0 + 30
    plan["etiqueta"] = (etiqueta, x, y)
    y += 34 + 16
    plan["titulo"] = {"lineas": lineas, "tam": tam, "x": x, "y": y, "alto": alto_t}
    y += alto_t * len(lineas) + 10
    plan["subtitulo"] = {"lineas": ls, "tam": st, "x": x, "y": y, "alto": alto_s}
    plan["textos"] = plan["placa"]
    plan["marca"] = (BORDE, 40, LADO - BORDE, 40 + MEDALLA)
    # la captura: entre la marca y la placa
    zona = (BORDE, 40 + MEDALLA + 26, LADO - BORDE, y0 - 34)
    if zona[3] - zona[1] < 260:
        prob.append("los textos ocupan tanto que no queda lugar para la captura")
    plan["zona"] = zona
    plan["pagina"] = (n, total) if total > 1 else None
    if len(t["capturas"]) > 2:
        prob.append("van una o dos capturas por tarjeta")
    return plan


def _sombra(Image, ImageFilter, tam, radio, opacidad, redondeo):
    w, h = tam
    m = round(radio * 3)
    s = Image.new("RGBA", (w + 2 * m, h + 2 * m), (0, 0, 0, 0))
    from PIL import ImageDraw
    ImageDraw.Draw(s).rounded_rectangle([m, m, m + w, m + h], radius=redondeo, fill=(0, 0, 0, opacidad))
    return s.filter(ImageFilter.GaussianBlur(radio)), m


def _poner_capturas(lienzo, t: dict, zona) -> tuple:
    """Pega las capturas en la zona. -> ([(caja final de la captura en pixeles finales, factor, dx, dy, recorte)], problemas)"""
    Image, ImageDraw, _, ImageFilter, _ = _pil()
    puestas, prob = [], []
    zx0, zy0, zx1, zy1 = zona
    zw, zh = zx1 - zx0, zy1 - zy0
    lista = t["capturas"]
    for i, c in enumerate(lista):
        ruta = _ruta_captura(c["captura"])
        if not ruta.exists():
            prob.append(f"falta la captura {ruta.relative_to(RAIZ) if RAIZ in ruta.parents else ruta} (cartel.py --repintar)")
            puestas.append(None)
            continue
        im = Image.open(ruta).convert("RGBA")
        rx, ry = 0, 0
        if c.get("recorte"):
            rx, ry = c["recorte"][0], c["recorte"][1]
            im = im.crop(tuple(c["recorte"]))
        im, (bx, by) = recortar_borde(im)
        rx, ry = rx + bx, ry + by
        if len(lista) == 1:
            caja_w, caja_h = zw, zh
        else:
            caja_w, caja_h = (zw * 0.80, zh * 0.86) if i == 0 else (zw * 0.50, zh * 0.62)
        f = min(caja_w / im.width, caja_h / im.height)     # pixeles finales por pixel de la captura
        w, h = round(im.width * f), round(im.height * f)
        if len(lista) == 1:
            x, y = zx0 + (zw - w) / 2, zy0
        elif i == 0:
            x, y = zx1 - w, zy0
        else:
            x, y = zx0, zy1 - h
        im = im.resize((round(w * S), round(h * S)), Image.LANCZOS)
        red = round(6 * S)
        sombra, m = _sombra(Image, ImageFilter, im.size, 20 * S, 225, red)
        lienzo.alpha_composite(sombra, (round(x * S) - m, round(y * S) - m + round(10 * S)))
        mascara = Image.new("L", im.size, 0)
        ImageDraw.Draw(mascara).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius=red, fill=255)
        im.putalpha(mascara)
        lienzo.alpha_composite(im, (round(x * S), round(y * S)))
        # cuatro escuadras verdes, separadas de la ventana (no un marco entero)
        dib, a, l = ImageDraw.Draw(lienzo), 10, 44
        for ex, ey, sx, sy in ((x - a, y - a, 1, 1), (x + w + a, y - a, -1, 1), (x - a, y + h + a, 1, -1), (x + w + a, y + h + a, -1, -1)):
            dib.line([((ex + sx * l) * S, ey * S), (ex * S, ey * S), (ex * S, (ey + sy * l) * S)], fill=VERDE + (255,),
                     width=round(3 * S), joint="curve")
        puestas.append(((x, y, x + w, y + h), f, rx, ry))
    return puestas, prob


def _choca(a, b, holgura=0) -> bool:
    return not (a[2] + holgura <= b[0] or b[2] + holgura <= a[0] or a[3] + holgura <= b[1] or b[3] + holgura <= a[1])


def _linea_globo(g, aro) -> tuple:
    """-> (x, y en el aro, x, y en el globo) de la línea que los une."""
    ax, ay = min(max((g[0] + g[2]) / 2, aro[0]), aro[2]), min(max((g[1] + g[3]) / 2, aro[1]), aro[3])
    return ax, ay, min(max(ax, g[0]), g[2]), min(max(ay, g[1]), g[3])


def _llamada(lienzo, t: dict, puestas, plan, estilo) -> list:
    """El aro alrededor del botón y el globo «Busca este botón». -> problemas"""
    Image, ImageDraw, _, ImageFilter, _ = _pil()
    ll = t.get("llamada")
    if not ll:
        return []
    i = int(ll.get("captura", 0))
    if i >= len(puestas) or not puestas[i]:
        return [f"la llamada apunta a la captura {i}, que no está"]
    c = t["capturas"][i]
    caja, prob = _boton(c, ll)
    if not caja:
        return [prob]
    (cx0, cy0, cx1, cy1), f, rx, ry = puestas[i]
    bx0, by0 = cx0 + (caja[0] - rx) * f, cy0 + (caja[1] - ry) * f
    bx1, by1 = cx0 + (caja[2] - rx) * f, cy0 + (caja[3] - ry) * f
    if bx0 < cx0 - 1 or by0 < cy0 - 1 or bx1 > cx1 + 1 or by1 > cy1 + 1:
        return [f"el botón «{ll.get('boton')}» queda fuera de lo que se ve de la captura"]
    pad = 8
    aro = (bx0 - pad, by0 - pad, bx1 + pad, by1 + pad)
    color = VERDE
    radio = 8
    # brillo y aro
    capa = Image.new("RGBA", lienzo.size, (0, 0, 0, 0))
    ImageDraw.Draw(capa).rounded_rectangle([v * S for v in aro], radius=radio * S, outline=color + (200,), width=round(9 * S))
    lienzo.alpha_composite(capa.filter(ImageFilter.GaussianBlur(7 * S)))
    ImageDraw.Draw(lienzo).rounded_rectangle([v * S for v in aro], radius=radio * S, outline=color + (255,), width=round(4 * S))
    # el globo
    texto = ll.get("texto") or "Busca este botón"
    fg = letra("fuerte", GLOBO_TAM)
    tw = ancho(texto, fg)
    prob = []
    if tw > 460:
        prob.append(f"el globo «{texto}» pasa de un renglón")
    pata = GLOBO_TAM + 5     # la huella de Alfa, antes del texto
    gw, gh = tw + pata + 50, GLOBO_TAM + 29
    libres = [plan["textos"], plan["marca"]]
    cx, cy = (aro[0] + aro[2]) / 2, (aro[1] + aro[3]) / 2
    candidatos = []
    fijo = ll.get("globo")   # [x, y] del centro del globo, en puntos de la tarjeta: si lo automático tapa un texto
    for sep in (() if fijo else (34, 60, 90)):
        candidatos += [
            (aro[0] - sep - gw, cy - gh / 2),       # a la izquierda
            (aro[2] + sep, cy - gh / 2),            # a la derecha
            (cx - gw / 2, aro[1] - sep - gh),       # arriba
            (cx - gw / 2, aro[3] + sep),            # abajo
            (aro[2] - gw, aro[1] - sep - gh),       # arriba, alineado a la derecha
            (aro[0], aro[1] - sep - gh),            # arriba, alineado a la izquierda
            (aro[2] - gw, aro[3] + sep),            # abajo, alineado a la derecha
            (aro[0], aro[3] + sep),                 # abajo, alineado a la izquierda
        ]
    if fijo:
        candidatos = [(fijo[0] - gw / 2, fijo[1] - gh / 2)]
    # el que tape menos: se mide cuánto detalle (orillas de letras y bordes) hay debajo de cada lugar posible
    orillas = lienzo.convert("L").filter(ImageFilter.FIND_EDGES)
    # los otros botones de la captura (salvo los que contienen al señalado, como su tarjeta): taparlos cuesta más
    otros = []
    meta = CAPTURAS / f"foto-{c['captura']}.json"
    if meta.exists():
        for b in json.loads(meta.read_text(encoding="utf-8")).get("botones", []):
            x0_, y0_, x1_, y1_ = b["caja"]
            if x0_ <= caja[0] and y0_ <= caja[1] and x1_ >= caja[2] and y1_ >= caja[3]:
                continue
            h_ = 8   # un poco de aire alrededor de cada botón
            otros.append((cx0 + (x0_ - rx) * f - h_, cy0 + (y0_ - ry) * f - h_, cx0 + (x1_ - rx) * f + h_,
                          cy0 + (y1_ - ry) * f + h_))
    sitio, mejor = None, None
    for k, (gx, gy) in enumerate(candidatos):
        g = (gx, gy, gx + gw, gy + gh)
        if g[0] < 28 or g[1] < 28 or g[2] > LADO - 28 or g[3] > LADO - 28:
            continue
        if any(_choca(g, z, 6) for z in libres) or _choca(g, aro, 4):
            continue
        trozo = orillas.crop(tuple(round(v * S) for v in g))
        tapa = sum(1 for v in trozo.getdata() if v > 40) / max(1, trozo.width * trozo.height)
        # tapar un botón chico cuesta entero; una fila o tarjeta grande, poco (lo que importa de ella ya lo
        # cuentan las orillas de sus letras)
        encima = 0.0
        chicos = [o for o in otros if (o[2] - o[0]) * (o[3] - o[1]) <= 3 * gw * gh]
        for o in otros:
            ix = max(0.0, min(g[2], o[2]) - max(g[0], o[0]))
            iy = max(0.0, min(g[3], o[3]) - max(g[1], o[1]))
            encima += ix * iy * (1 if o in chicos else 0.15)
        # la línea del globo al aro tampoco debe cruzar otro botón chico
        ax_, ay_, px_, py_ = _linea_globo(g, aro)
        cruza = any(o[0] <= px_ + (ax_ - px_) * u / 20 <= o[2] and o[1] <= py_ + (ay_ - py_) * u / 20 <= o[3]
                    for o in chicos for u in range(1, 20))
        puntos = tapa + encima / (gw * gh) + (0.5 if cruza else 0) + k * 0.004   # a igual, el primero (más cerca)
        if mejor is None or puntos < mejor:
            sitio, mejor = g, puntos
    if not sitio:
        return prob + [f"no hay lugar para el globo «{texto}» junto al botón sin tapar los textos"]
    gx0, gy0, gx1, gy1 = sitio
    ax, ay, px, py = _linea_globo(sitio, aro)
    dib = ImageDraw.Draw(lienzo)
    dib.line([(px * S, py * S), (ax * S, ay * S)], fill=color + (255,), width=round(3 * S))
    dib.ellipse([(ax - 5) * S, (ay - 5) * S, (ax + 5) * S, (ay + 5) * S], fill=color + (255,))
    sombra, m = _sombra(Image, ImageFilter, (round(gw * S), round(gh * S)), 12 * S, 220, round(6 * S))
    lienzo.alpha_composite(sombra, (round(gx0 * S) - m, round(gy0 * S) - m + round(5 * S)))
    dib = ImageDraw.Draw(lienzo)
    puntos = _corte(gx0, gy0, gx1, gy1, 12)
    dib.polygon(puntos, fill=VERDE + (255,))
    tinta = ESTILOS["verde"]["globo_letra"]
    lienzo.alpha_composite(_tinte(UI / "ic-huella.tga", pata, tinta), (round((gx0 + 18) * S), round(((gy0 + gy1) / 2 - pata / 2) * S)))
    ImageDraw.Draw(lienzo).text(((gx0 + 18 + pata + 9) * S, (gy0 + gy1) / 2 * S), texto, font=fg, fill=tinta, anchor="lm")
    return prob


def _texto_espaciado(dib, x, y, texto, f, color, espacio):
    for ch in texto:
        dib.text((x * S, y * S), ch, font=f, fill=color)
        x += f.getlength(ch) / S + espacio


def _titulo(lienzo, plan, estilo):
    Image, ImageDraw, _, ImageFilter, _ = _pil()
    p = plan["titulo"]
    ft = letra(p.get("letra", "titulo"), p["tam"])
    mascara = Image.new("L", lienzo.size, 0)
    dm = ImageDraw.Draw(mascara)
    # (la Cormorant regular de la galería, un poco más firme; la de las tarjetas ya lo es)
    grueso = 0 if p.get("letra") else max(1, round(p["tam"] * 0.012 * S))
    for k, linea in enumerate(p["lineas"]):
        y = p["y"] + k * p["alto"]
        dm.text((p["x"] * S, y * S), linea, font=ft, fill=255, stroke_width=grueso, stroke_fill=255)
    caja = mascara.getbbox() or (0, 0, 1, 1)
    sombra = Image.new("RGBA", lienzo.size, (0, 0, 0, 0))
    sombra.putalpha(mascara.filter(ImageFilter.GaussianBlur(9 * S)).point(lambda v: min(255, int(v * 1.1))))
    lienzo.alpha_composite(sombra, (0, round(3 * S)))
    arriba, abajo = ESTILOS[estilo]["titulo"]
    grad = Image.new("RGBA", lienzo.size, abajo + (255,))
    dg = ImageDraw.Draw(grad)
    alto = max(1, caja[3] - caja[1])
    for y in range(caja[1], caja[3]):
        u = (y - caja[1]) / alto
        dg.line([(0, y), (lienzo.width, y)], fill=tuple(round(arriba[j] + (abajo[j] - arriba[j]) * u) for j in range(3)) + (255,))
    grad.putalpha(mascara)
    lienzo.alpha_composite(grad)


def tarjeta(version: str, d: dict, n: int, estilo: str | None = None) -> tuple:
    """-> (imagen de 1080×1080 o None, problemas, medidas) de la tarjeta `n` (desde 1)."""
    Image, ImageDraw, _, ImageFilter, _ = _pil()
    estilo = estilo or d.get("estilo", "dorado")
    t = d["tarjetas"][n - 1]
    total = len(d["tarjetas"])
    plan = acomodar(version, d, t, n, total)
    prob = list(plan["problemas"])
    if estilo not in ESTILOS:
        return None, prob + [f"no hay estilo «{estilo}» (dorado o verde)"], {}
    if not (FONDOS / f"{t.get('fondo')}.jpg").exists():
        return None, prob + [f"no hay fondo «{t.get('fondo')}» en marca/fondos/"], {}
    arriba, abajo = ESTILOS[estilo]["titulo"]
    fondo = _fondo(t, 0.12, alto=0.86, luz=1.12).convert("RGBA")
    # la franja de la marca, más oscura: el lobo, la versión y las huellas se leen sobre cualquier fondo
    franja = Image.new("L", fondo.size, 0)
    df = ImageDraw.Draw(franja)
    for y in range(round(190 * S)):
        df.line([(0, y), (fondo.width, y)], fill=round(190 * (1 - y / (190 * S)) ** 0.6))
    fondo.paste(Image.new("RGBA", fondo.size, NOCHE + (255,)), (0, 0), franja)
    px0, py0, px1, py1 = plan["placa"]
    pt, ps = plan["titulo"], plan["subtitulo"]
    pt["letra"] = "marca"
    medidas = {}
    # la placa: tan opaca como haga falta para que se lean el título y el subtítulo
    for velo in (0.80, 0.86, 0.92, 0.97):
        capa = Image.new("RGBA", fondo.size, (0, 0, 0, 0))
        ImageDraw.Draw(capa).polygon(_corte(px0, py0, px1, py1, CORTE), fill=(9, 17, 11, round(255 * velo)))
        base = Image.alpha_composite(fondo, capa)
        luz_t = _luz_bajo(base, (pt["x"], pt["y"], px1 - LOBO_HUECO, pt["y"] + pt["alto"] * len(pt["lineas"])))
        luz_s = _luz_bajo(base, (ps["x"], ps["y"], px1 - LOBO_HUECO, ps["y"] + ps["alto"] * len(ps["lineas"])))
        medidas = {"velo": velo, "titulo": round(min(contraste(abajo, luz_t), contraste(arriba, luz_t)), 2),
                   "subtitulo": round(contraste(TEXTO, luz_s), 2)}
        if medidas["titulo"] >= CONTRASTE_TITULO and medidas["subtitulo"] >= CONTRASTE_TEXTO:
            break
    else:
        prob.append(f"poco contraste aun con la placa cerrada: título {medidas['titulo']} (pide {CONTRASTE_TITULO}), "
                    f"subtítulo {medidas['subtitulo']} (pide {CONTRASTE_TEXTO})")
    lienzo = base
    dib = ImageDraw.Draw(lienzo)
    orilla = _corte(px0, py0, px1, py1, CORTE)
    dib.line(orilla + orilla[:1], fill=VERDE + (150,), width=round(1.5 * S), joint="curve")
    dib.rectangle([px0 * S, (py0 + 30) * S, (px0 + 6) * S, (py1 - CORTE - 14) * S], fill=VERDE + (255,))
    # la luna y el lobo aullando, asomados en la placa
    luna, lado = 190, 218
    lx, ly = px1 - 26 - luna, py1 - 24 - luna
    halo = Image.new("RGBA", lienzo.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([lx * S, ly * S, (lx + luna) * S, (ly + luna) * S], fill=VERDE + (46,))
    lienzo.alpha_composite(halo.filter(ImageFilter.GaussianBlur(16 * S)))
    ImageDraw.Draw(lienzo).ellipse([lx * S, ly * S, (lx + luna) * S, (ly + luna) * S], fill=(44, 74, 34, 255))
    for ruta, color in ((INTRO / "intro-lobo.tga", SOMBRA), (INTRO / "intro-lobo-borde.tga", VERDE)):
        lobo = _tinte(ruta, lado, color)
        ox, oy = lx + luna / 2 - lado / 2, py1 - 2 - lado
        lienzo.paste(lobo, (round(ox * S), round(oy * S)), lobo.getchannel("A"))
    # los textos de la placa
    etiqueta, ex, ey = plan["etiqueta"]
    dib = ImageDraw.Draw(lienzo)
    fe = letra("fuerte", 19)
    dib.polygon(_corte(ex, ey, ex + ancho(etiqueta, fe, 2) + 32, ey + 34, 9), fill=VERDE + (255,))
    _texto_espaciado(dib, ex + 16, ey + 5, etiqueta, fe, ESTILOS["verde"]["globo_letra"] + (255,), 2)
    _titulo(lienzo, plan, estilo)
    dib = ImageDraw.Draw(lienzo)
    fs = letra("medio", ps["tam"])
    for k, linea in enumerate(ps["lineas"]):
        dib.text((ps["x"] * S, (ps["y"] + k * ps["alto"]) * S), linea, font=fs, fill=TEXTO + (255,))
    # arriba: el medallón del lobo, «ALFA» con la versión y una huella por tarjeta
    mx, my = plan["marca"][0], plan["marca"][1]
    if LOGO.exists():
        lg = Image.open(LOGO).convert("RGBA").resize((round(MEDALLA * S),) * 2, Image.LANCZOS)
        lienzo.alpha_composite(lg, (round(mx * S), round(my * S)))
    else:
        prob.append(f"falta el lobo de Alfa ({LOGO.relative_to(RAIZ)})")
    dib = ImageDraw.Draw(lienzo)
    _texto_espaciado(dib, mx + MEDALLA + 18, my + 8, "ALFA", letra("marca", 38), TEXTO + (255,), 6)
    dib.text(((mx + MEDALLA + 19) * S, (my + 54) * S), f"{version}  ·  para WoW Forever", font=letra("fuerte", 18), fill=VERDE + (255,))
    if plan["pagina"]:
        va, total_ = plan["pagina"]
        paso = 42
        for k in range(1, total_ + 1):
            tam = 38 if k == va else 28
            cx = LADO - BORDE - (total_ - k) * paso - 19
            h = _tinte(UI / "ic-huella.tga", tam, VERDE if k == va else TEXTO, 1.0 if k == va else 0.45)
            lienzo.alpha_composite(h, (round((cx - tam / 2) * S), round((my + MEDALLA / 2 - tam / 2) * S)))
    # la ventana de Alfa y la llamada
    puestas, pc = _poner_capturas(lienzo, t, plan["zona"])
    prob += pc
    prob += _llamada(lienzo, t, puestas, plan, estilo)
    final = lienzo.convert("RGB").resize((LADO, LADO), Image.LANCZOS)
    return final, prob, medidas


def revisar_version(version: str, d: dict | None = None, estilo: str | None = None) -> list:
    """-> problemas de todas las tarjetas (sin guardar nada)."""
    d = leer2(version, d)
    prob = []
    if not d.get("tarjetas"):
        return [f"{version}.json: el formato 2 lleva tarjetas"]
    if len(d["tarjetas"]) > 10:
        prob.append(f"{version}.json: Discord acepta hasta 10 imágenes por mensaje")
    if not LETRA_TITULO.exists():
        prob.append(f"falta la letra del título ({LETRA_TITULO.relative_to(RAIZ)}): sale con Inter")
    for n in range(1, len(d["tarjetas"]) + 1):
        _, p, _ = tarjeta(version, d, n, estilo)
        prob += [f"{version}.json tarjeta {n}: {x}" for x in p]
    return prob


def imagenes(version: str, estilo: str | None = None, carpeta: pathlib.Path | None = None, repintar: bool = False,
             estricto: bool = True) -> list:
    """Dibuja el anuncio de la versión. -> [rutas de las imágenes] (una en el formato 1, una por tarjeta en el 2).
    `estricto` (lo de publicar): falla también si una captura no se pintó con esta versión."""
    d = leer(version)
    if d.get("formato") != 2:
        return [dibujar(version)]
    prob = pintar_capturas(d, todas=repintar)
    if estricto:
        prob += capturas_viejas(version, d)
    carpeta = carpeta or RAIZ / "paquetes"
    carpeta.mkdir(parents=True, exist_ok=True)
    rutas = []
    for n in range(1, len(d["tarjetas"]) + 1):
        destino = carpeta / f"anuncio-{version}-{n}.png"
        destino.unlink(missing_ok=True)   # nunca se queda una vieja si esta falla
        im, p, _ = tarjeta(version, d, n, estilo)
        prob += [f"tarjeta {n}: {x}" for x in p]
        if im is not None:
            im.save(destino, optimize=True)
            rutas.append(destino)
    if prob:
        raise SystemExit("El cartel no quedó bien:\n  " + "\n  ".join(prob))
    return rutas


def textos_alt(version: str) -> list:
    """El texto alternativo de cada imagen (para Discord y quien no ve la imagen)."""
    d = leer(version)
    if d.get("formato") != 2:
        return [f"Alfa {version}: {d['tema']}. " + ", ".join(t for _, t in d["puntos"]) + "."]
    return [t["alt"] for t in d["tarjetas"]]


def propuestas(version: str, repintar: bool = False) -> pathlib.Path:
    """Las dos propuestas de estilo, lado a lado. -> la hoja para compararlas."""
    Image, ImageDraw, *_ = _pil()
    carpeta = RAIZ / "paquetes" / f"anuncio-{version}"
    filas = {}
    for i, estilo in enumerate(ESTILOS):
        sub = carpeta / estilo
        filas[estilo] = imagenes(version, estilo, sub, repintar=repintar and i == 0, estricto=False)
    n = max(len(v) for v in filas.values())
    lado = 540
    hoja = Image.new("RGB", (lado * n + 20 * (n + 1), (lado + 60) * len(filas) + 20), (14, 18, 15))
    d = ImageDraw.Draw(hoja)
    for k, (estilo, rutas) in enumerate(filas.items()):
        y = 20 + k * (lado + 60)
        d.text((20, y + 6), f"Título {estilo}", font=letra("fuerte", 13), fill=TEXTO)
        for j, r in enumerate(rutas):
            im = Image.open(r).resize((lado, lado), Image.LANCZOS)
            hoja.paste(im, (20 + j * (lado + 20), y + 44))
    destino = carpeta / "propuestas.png"
    hoja.save(destino, optimize=True)
    return destino


def revisar_todo(version: str | None = None, repintar_faltantes: bool = True, dist=None) -> list:
    """Revisa docs/anuncios/*.json (o el de `version`): el formato 1 con sus topes y el 2 entero."""
    prob = []
    archivos = [ANUNCIOS / f"{version}.json"] if version else sorted(ANUNCIOS.glob("*.json"))
    for f in archivos:
        v = f.stem
        try:
            d = json.loads(f.read_text(encoding="utf-8"))
        except (OSError, ValueError) as e:
            prob.append(f"{f.name}: no se pudo leer ({e})")
            continue
        if d.get("formato") == 2:
            d = leer2(v, d)
            if repintar_faltantes:
                prob += [f"{f.name}: {x}" for x in pintar_capturas(d, dist=dist)]
            for estilo in ESTILOS:
                prob += [f"{x} (estilo {estilo})" for x in revisar_version(v, d, estilo)]
        else:
            try:
                leer(v)
            except SystemExit as e:
                prob.append(str(e))
    return prob


def main(argv) -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--revisar" in argv:
        resto = [a for a in argv if not a.startswith("--")]
        prob = revisar_todo(resto[0] if resto else None)
        for p in prob:
            print("CARTEL", p)
        # capturas de otra versión: se avisa (se repintan al cerrar la versión; publicar sí falla con ellas)
        for f in [ANUNCIOS / f"{resto[0]}.json"] if resto else sorted(ANUNCIOS.glob("*.json")):
            d = json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}
            if d.get("formato") == 2:
                for a in capturas_viejas(f.stem, d):
                    print(f"CARTEL aviso {f.name}: {a}")
        print(f"CARTEL: {len(prob)} problemas")
        return 1 if prob else 0
    resto = [a for a in argv if not a.startswith("--")]
    if not resto:
        print(__doc__)
        return 1
    version = resto[0]
    estilo = argv[argv.index("--estilo") + 1] if "--estilo" in argv else None
    if "--propuestas" in argv:
        print(propuestas(version, repintar="--repintar" in argv))
        return 0
    for r in imagenes(version, estilo, repintar="--repintar" in argv):
        print(r)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
