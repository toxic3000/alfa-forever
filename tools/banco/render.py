"""Paint a DUMP() of the mocked frames into a PNG (a faithful-ish preview of
the layout the code computes: grounds, cut corners, hairlines, pills, text)."""
import pathlib
import re

from PIL import Image, ImageDraw, ImageFont

FONTS = {}
SYMBOL = r"C:\Windows\Fonts\seguisym.ttf"
GLYPH = {
    "chevron-down": "\u2304", "chevron-right": "\u203a", "chevron-left": "\u2039", "chevron-up": "\u2303",
    "check": "\u2713", "close": "\u00d7", "star": "\u2605", "plus": "+", "search": "\u2315", "cross": "\u00d7",
    "info": "i", "lock": "\u25a3", "circle": "\u25cf", "layers": "\u2263", "guides": "\u2630",
}


def font(path_hint: str, size: float, fonts_dir: pathlib.Path):
    name = "Inter-Medium.ttf"
    # (1.3.9) una letra del juego que el banco no tiene llega como tabla
    m = re.search(r"([A-Za-z]+-[A-Za-z]+)\.ttf", path_hint if isinstance(path_hint, str) else "")
    if m and (fonts_dir / (m.group(1) + ".ttf")).exists():
        name = m.group(1) + ".ttf"
    key = (name, round(size))
    if key not in FONTS:
        FONTS[key] = ImageFont.truetype(str(fonts_dir / name), max(6, round(size)))
    return FONTS[key]


# 1.5.0: el chino y el hangul con una letra que los tiene (en el juego, ARKai y
# 2002.TTF; las de Alfa no los traen y PIL dibujaría cuadros angostos que miden
# menos que la letra de verdad). Miden una letra entera (1 em), como en mock.lua.
CJK_LETRAS = {"hangul": [r"C:\Windows\Fonts\malgun.ttf"], "han": [r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\msjh.ttc"]}
RE_HANGUL = re.compile("[\u1100-\u11ff\u3130-\u318f\uac00-\ud7af]")
RE_CJK = re.compile("[\u2e80-\u9fff\uac00-\ud7af\uf900-\ufaff\uff00-\uffef\u1100-\u11ff]")


def font_cjk(text: str, size: float):
    """-> la letra CJK para ese texto o None (si no tiene CJK o no hay letra)."""
    if not RE_CJK.search(text):
        return None
    tipo = "hangul" if RE_HANGUL.search(text) else "han"
    key = ("cjk-" + tipo, round(size))
    if key not in FONTS:
        FONTS[key] = None
        for ruta in CJK_LETRAS[tipo]:
            try:
                FONTS[key] = ImageFont.truetype(ruta, max(6, round(size)))
                break
            except OSError:
                pass
    return FONTS[key]


def symbol(size):
    key = ("sym", round(size))
    if key not in FONTS:
        try:
            FONTS[key] = ImageFont.truetype(SYMBOL, max(6, round(size)))
        except OSError:
            FONTS[key] = ImageFont.load_default()
    return FONTS[key]


def segments(text, base):
    """'|cffRRGGBBtext|r' -> [(text, rgb)]"""
    out, cur = [], base
    pos = 0
    for m in re.finditer(r"\|c([0-9a-fA-F]{8})|\|r|\|T[^|]*\|t", text):
        if m.start() > pos:
            out.append((text[pos:m.start()], cur))
        tok = m.group(0)
        if tok.startswith("|c"):
            h = m.group(1)
            cur = (int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16), base[3])
        elif tok == "|r":
            cur = base
        pos = m.end()
    if pos < len(text):
        out.append((text[pos:], cur))
    return out


def plain(text):
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t", "", text)


TEXTURAS = {}
USADAS = {}


def textura(ruta: str, dist: pathlib.Path):
    """La imagen real de una textura propia de un addon (archivo .tga o .png) o None."""
    if ruta in TEXTURAS:
        return TEXTURAS[ruta]
    img = None
    partes = ruta.replace("\\", "/").split("/")
    if len(partes) > 3 and partes[0].lower() == "interface" and partes[1].lower() == "addons":
        base = dist.joinpath(*partes[2:])
        for cand in (base, base.with_name(base.name + ".tga"), base.with_name(base.name + ".png")):
            if cand.is_file() and cand.suffix.lower() in (".tga", ".png"):
                try:
                    img = Image.open(cand).convert("RGBA")
                except OSError:
                    img = None
                break
    TEXTURAS[ruta] = img
    return img


def pegar(base, img, caja, color, tc):
    """Pega la textura recortada por sus coordenadas y teñida por su color de vértice."""
    x0, y0, x1, y1 = caja
    w, h = int(round(x1 - x0)), int(round(y1 - y0))
    if w <= 0 or h <= 0:
        return
    W, H = img.size
    if tc and len(tc) >= 4:
        if len(tc) == 8:  # ULx,ULy,LLx,LLy,URx,URy,LRx,LRy
            l, t, r, b = tc[0], tc[1], tc[6], tc[7]
        else:
            l, r, t, b = tc[0], tc[1], tc[2], tc[3]
        flipx, flipy = l > r, t > b
        cl, cr = sorted((l, r))
        ct, cb = sorted((t, b))
        if cl < 0 or ct < 0 or cr > 1 or cb > 1:
            # 1.5.0 (mapa): una textura que se repite (REPEAT): se arma el mosaico que cubre
            # las coordenadas y se recorta de ahí.
            import math as _m
            fx, fy = _m.floor(cl), _m.floor(ct)
            nx, ny = max(1, _m.ceil(cr) - fx), max(1, _m.ceil(cb) - fy)
            if nx * ny <= 400:
                mosaico = Image.new(img.mode, (W * nx, H * ny))
                for i in range(nx):
                    for j in range(ny):
                        mosaico.paste(img, (i * W, j * H))
                img, W, H = mosaico, W * nx, H * ny
                cl, cr, ct, cb = (cl - fx) / nx, (cr - fx) / nx, (ct - fy) / ny, (cb - fy) / ny
        img = img.crop((int(cl * W), int(ct * H), max(int(cl * W) + 1, int(cr * W)), max(int(ct * H) + 1, int(cb * H))))
        if flipx:
            img = img.transpose(Image.FLIP_LEFT_RIGHT)
        if flipy:
            img = img.transpose(Image.FLIP_TOP_BOTTOM)
    img = img.resize((w, h), Image.LANCZOS)
    r, g, b, a = img.split()
    cr, cg, cb, ca = color
    r = r.point(lambda v: v * cr // 255)
    g = g.point(lambda v: v * cg // 255)
    b = b.point(lambda v: v * cb // 255)
    a = a.point(lambda v: v * ca // 255)
    img = Image.merge("RGBA", (r, g, b, a))
    # pegar con su alfa como máscara mezcla sobre el fondo (ImageDraw en RGB también)
    base.paste(img.convert("RGB"), (int(round(x0)), int(round(y0))), a)


MAPAS_GRANDES = (947, 1414, 1415)  # el mundo y los continentes del banco (api.lua)


def es_icono(tex: int, ancho: float, alto: float, escala: float) -> bool:
    """1.7.0 (A4): el número de un ícono del juego (132000-137999: objetos y hechizos) cae en el rango del arte de
    mapa del banco (100000 + mapa * 16 + pieza) y salía como un cuadro morado. Un ícono es chico y cuadrado."""
    return 130000 <= tex < 140000 and ancho <= 72 * escala and alto <= 72 * escala and abs(ancho - alto) <= 2 * escala


def arte_mapa(tex: int, caja, tam):
    """Una pieza del arte de mapa del banco, solo la parte que cae en la imagen:
    -> (imagen, x, y) o None. El mundo y los continentes como un pergamino de poca
    resolución (cuadros gruesos: así se nota si se estira) y cada zona con su tono y
    un grano fino. Solo para ver el armado; no es arte del juego."""
    x0, y0, x1, y1 = caja
    if x1 - x0 <= 0 or y1 - y0 <= 0:
        return None
    cx0, cy0 = max(0, int(x0)), max(0, int(y0))
    cx1, cy1 = min(tam[0], int(x1 + 0.999)), min(tam[1], int(y1 + 0.999))
    if cx1 <= cx0 or cy1 <= cy0:
        return None
    cw, ch = cx1 - cx0, cy1 - cy0
    mapa, pieza = (tex - 100000) // 16, (tex - 100000) % 16
    if mapa in MAPAS_GRANDES:
        chico = Image.new("RGBA", (8, 8))
        px = chico.load()
        for j in range(8):
            for i in range(8):
                v = 150 + ((i * 7 + j * 13 + pieza * 5) % 5) * 14
                px[i, j] = (v + 40, v + 20, v - 30, 255)
        fx, fy = 8 / (x1 - x0), 8 / (y1 - y0)
        ext = ((cx0 - x0) * fx, (cy0 - y0) * fy, (cx1 - x0) * fx, (cy1 - y0) * fy)
        return chico.transform((cw, ch), Image.EXTENT, ext, Image.NEAREST), cx0, cy0
    import colorsys
    r, g, b = colorsys.hsv_to_rgb(((mapa * 47) % 360) / 360, 0.45, 0.62)
    img = Image.new("RGBA", (cw, ch), (int(r * 255), int(g * 255), int(b * 255), 255))
    dd = ImageDraw.Draw(img)
    paso = 6
    for k in range(-ch - paso, cw + paso, paso):
        k0 = k - ((cx0 - int(x0)) % paso)
        dd.line([(k0, 0), (k0 + ch, ch)], fill=(int(r * 200), int(g * 200), int(b * 200), 255))
    return img, cx0, cy0


TERRENO_IDS = {}


def ids_terreno(dist) -> set:
    """(1.5.0) Los fileID de los mosaicos del terreno (Alfa_Mundo/TerrenoDatos.lua del build):
    el banco no tiene las imágenes del minimapa y los dibuja con arte_terreno."""
    clave = str(dist)
    if clave in TERRENO_IDS:
        return TERRENO_IDS[clave]
    ids = set()
    ruta = pathlib.Path(dist) / "Alfa_Mundo" / "TerrenoDatos.lua"
    if ruta.is_file():
        nums = [int(n) for n in re.findall(r"(?<![\w.])(\d+)(?=\s*,)", ruta.read_text(encoding="utf-8", errors="replace"))]
        for i in range(0, len(nums) - 3, 4):
            n, fid = nums[i + 2], nums[i + 3]
            ids.update(range(fid, fid + n))
    # 1.7.8 (mapa): las piezas del plano real de las mazmorras de Forever (tools/planos_juego.py)
    planos = pathlib.Path(dist) / "Alfa_Mazmorras" / "PlanosJuego.lua"
    if planos.is_file():
        ids.update(int(f) for f in re.findall(r"\d+,\d+,(\d+)", planos.read_text(encoding="utf-8", errors="replace")))
    TERRENO_IDS[clave] = ids
    return ids


def arte_terreno(tex: int, caja, tam):
    """(1.5.0) Un mosaico del terreno del banco: un suelo de tono parejo (cambia apenas de un
    mosaico a otro) con su orilla marcada en una línea fina, para ver la rejilla, las
    costuras y las orillas que se funden. -> (imagen, x, y) o None. No es arte del juego."""
    x0, y0, x1, y1 = caja
    if x1 - x0 <= 0 or y1 - y0 <= 0:
        return None
    cx0, cy0 = max(0, int(x0)), max(0, int(y0))
    cx1, cy1 = min(tam[0], int(x1 + 0.999)), min(tam[1], int(y1 + 0.999))
    if cx1 <= cx0 or cy1 <= cy0:
        return None
    cw, ch = cx1 - cx0, cy1 - cy0
    k = (tex * 2654435761) & 0xFFFF
    r, g, b = 92 + k % 17, 104 + (k >> 4) % 15, 70 + (k >> 8) % 13
    img = Image.new("RGBA", (cw, ch), (r, g, b, 255))
    dd = ImageDraw.Draw(img)
    # relieve: unas lomas suaves que cruzan el mosaico (con el tono de cada uno)
    for i in range(0, cw + ch, 9):
        dd.line([(i - (cx0 - x0) % 9, 0), (i - ch - (cx0 - x0) % 9, ch)], fill=(r - 10, g - 8, b - 8, 255))
    # la rejilla: la orilla de cada mosaico, una línea fina más oscura
    linea = (r - 34, g - 34, b - 30, 255)
    for x in (x0, x1 - 1):
        if cx0 <= x < cx1:
            dd.line([(x - cx0, 0), (x - cx0, ch)], fill=linea)
    for y in (y0, y1 - 1):
        if cy0 <= y < cy1:
            dd.line([(0, y - cy0), (cw, y - cy0)], fill=linea)
    return img, cx0, cy0


# 1.5.8 (bordes): con las vistas de los mosaicos del juego (fuentes/terreno/<fileID>.jpg, que deja
# tools/bordes.py costa; fuera de git) el banco pinta el terreno de verdad, con su tono y su
# máscara: así se ve la costa como en el juego. Sin ellas, arte_terreno (un suelo parejo).
VISTAS_TERRENO = pathlib.Path(__file__).resolve().parents[2] / "fuentes" / "terreno"
VISTAS = {}


def arte_terreno_real(tex: int, caja, tam, e):
    """-> (imagen RGBA, x, y) del mosaico con su vista real, recortado a la imagen, o None."""
    if tex not in VISTAS:
        ruta = VISTAS_TERRENO / f"{tex}.jpg"
        VISTAS[tex] = Image.open(ruta).convert("RGB") if ruta.is_file() else None
    img = VISTAS[tex]
    x0, y0, x1, y1 = caja
    if img is None or x1 - x0 <= 0 or y1 - y0 <= 0:
        return None
    cx0, cy0 = max(0, int(x0)), max(0, int(y0))
    cx1, cy1 = min(tam[0], int(x1 + 0.999)), min(tam[1], int(y1 + 0.999))
    if cx1 <= cx0 or cy1 <= cy0:
        return None
    tc = e.get("tc")
    tc = list(tc.values()) if hasattr(tc, "values") else (list(tc) if tc else None)
    l, r, t, b = (tc[0], tc[1], tc[2], tc[3]) if tc and len(tc) == 4 else (0, 1, 0, 1)
    W, H = img.size

    def u(x):  # (CLAMP: lo que cae medio texel fuera lee la orilla)
        return min(max((l + (x - x0) / (x1 - x0) * (r - l)) * W, 0), W)

    def v(y):
        return min(max((t + (y - y0) / (y1 - y0) * (b - t)) * H, 0), H)

    caja_src = (u(cx0), v(cy0), max(u(cx1), u(cx0) + 0.01), max(v(cy1), v(cy0) + 0.01))
    arte = img.resize((cx1 - cx0, cy1 - cy0), Image.LANCZOS, box=caja_src)
    cr, cg, cb = (max(0, min(1, e.get(k, 1))) for k in ("r", "g", "bb"))
    if (cr, cg, cb) != (1, 1, 1):
        arte = Image.merge("RGB", [c.point(lambda q, f=f: int(q * f)) for c, f in zip(arte.split(), (cr, cg, cb))])
    return arte.convert("RGBA"), cx0, cy0


MASCARAS = {}


def con_mascara(img, origen, e, dist, l0, b0, h0, scale):
    """Aplica la máscara de la textura como el juego: su alfa dentro de su rectángulo
    y nada fuera (CLAMPTOBLACKADDITIVE)."""
    m = textura(e.get("mtex") or "", dist)
    if m is None:
        return img
    mx0 = (e["ml"] - l0) * scale
    my0 = (b0 + h0 - (e["mb"] + e["mh"])) * scale
    mw, mh = e["mw"] * scale, e["mh"] * scale
    if mw <= 0 or mh <= 0:
        return img
    alfa_m = m.split()[3]
    MW, MH = alfa_m.size
    w, h = img.size
    u0, v0 = (origen[0] - mx0) / mw * MW, (origen[1] - my0) / mh * MH
    u1, v1 = (origen[0] + w - mx0) / mw * MW, (origen[1] + h - my0) / mh * MH
    lienzo = alfa_m.transform((w, h), Image.EXTENT, (u0, v0, u1, v1), Image.BILINEAR, fillcolor=0)
    r, g, b, a = img.split()
    from PIL import ImageChops
    a = ImageChops.multiply(a, lienzo)
    return Image.merge("RGBA", (r, g, b, a))


RE_HAN_PIEZA = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t|[⺀-鿿豈-﫿＀-￯]")


def _piezas(palabra):
    """Una palabra (sin espacios) -> piezas donde el juego puede partir el renglón:
    entera, o letra por letra en chino (un color «|c...» va pegado a lo que sigue)."""
    if not RE_CJK.search(palabra) or RE_HANGUL.search(palabra):
        return [palabra]
    piezas, pend, pos = [], "", 0
    for m in RE_HAN_PIEZA.finditer(palabra):
        if m.start() > pos:
            pend += palabra[pos:m.start()]
        tok = m.group(0)
        pos = m.end()
        if tok.startswith("|"):
            pend += tok
            continue
        # el signo de cierre («，。：？）») no empieza renglón: va con la letra de antes
        if piezas and tok in "，。：；？！）、」』】" and not plain(pend).strip():
            piezas[-1] += pend + tok
        else:
            piezas.append(pend + tok)
        pend = ""
    resto = pend + palabra[pos:]
    if resto:
        if piezas and not plain(resto).strip():
            piezas[-1] += resto
        else:
            piezas.append(resto)
    return piezas or [palabra]


def wrap(draw, text, fnt, width):
    lines = []
    for para in text.split("\n"):
        # 1.5.0: el juego parte el chino entre dos letras cualesquiera (sin
        # espacios); cada letra CJK es su propia «palabra» y se pega sin espacio.
        line = ""
        primera = True
        for w in para.split(" "):
            piezas = _piezas(w)
            for j, p in enumerate(piezas):
                sep = " " if (j == 0 and not primera and line) else ""
                cand = line + sep + p
                if width > 0 and line and draw.textlength(plain(cand), font=fnt) > width and plain(p).strip():
                    lines.append(line)
                    line = p
                else:
                    line = cand
            primera = False
        lines.append(line)
    return lines


# Textos que no cupieron al dibujarlos (cortados con «…» o con renglones de más):
# run.py los lista como CORTADO para que no se cuelen en la interfaz.
CORTES = []
# Textos que se salen de la caja que los contiene (desalineados o desbordados).
SALEN = []


def render(entries, rect, out_path, fonts_dir, scale=1.25):
    l0, b0, w0, h0 = rect
    W, H = int(w0 * scale), int(h0 * scale)
    base = Image.new("RGB", (W, H), (34, 40, 48))
    d = ImageDraw.Draw(base, "RGBA")
    dist = pathlib.Path(fonts_dir).parents[2]
    entries = sorted(entries, key=lambda e: (e["strata"], e["level"], e["layer"], e["sub"], e["seq"]))

    def box(e):
        x0 = (e["l"] - l0) * scale
        y0 = (b0 + h0 - (e["b"] + e["h"])) * scale
        return x0, y0, x0 + e["w"] * scale, y0 + e["h"] * scale

    def restaurar():
        while recortes:
            caja, viejo, (cx0, cy0, cx1, cy1) = recortes.pop()
            mascara = Image.new("L", viejo.size, 255)
            ImageDraw.Draw(mascara).rectangle([cx0 - caja[0], cy0 - caja[1], cx1 - caja[0] - 1, cy1 - caja[1] - 1], fill=0)
            base.paste(viejo, caja[:2], mascara)

    recortes = []
    for e in entries:
        restaurar()
        a = e.get("a", 1) * e.get("alpha", 1)
        if a <= 0.01:
            continue
        col = (int(255 * max(0, min(1, e["r"]))), int(255 * max(0, min(1, e["g"]))), int(255 * max(0, min(1, e["bb"]))), int(255 * max(0, min(1, a))))
        x0, y0, x1, y1 = box(e)
        if e.get("cw") is not None:
            cx0 = (e["cl"] - l0) * scale
            cy0 = (b0 + h0 - (e["cb"] + e["ch"])) * scale
            cx1, cy1 = cx0 + e["cw"] * scale, cy0 + e["ch"] * scale
            if y1 < cy0 or y0 > cy1 or x1 < cx0 or x0 > cx1:
                continue
            # lo que se sale del area con desplazamiento no se ve: se dibuja y luego
            # se devuelve el fondo que habia fuera del recorte
            if y0 < cy0 or y1 > cy1 or x0 < cx0 or x1 > cx1:
                caja = (max(0, int(x0) - 6), max(0, int(y0) - 6), min(W, int(x1) + 6), min(H, int(y1) + 6))
                if caja[2] > caja[0] and caja[3] > caja[1]:
                    recortes.append((caja, base.crop(caja), (cx0, cy0, cx1, cy1)))
        if e["kind"] == "Line":  # 1.7.2: solo si la escena pone BANCO_LINEAS (dump.lua)
            d.line([((e["x1"] - l0) * scale, (b0 + h0 - e["y1"]) * scale), ((e["x2"] - l0) * scale, (b0 + h0 - e["y2"]) * scale)],
                   fill=col, width=max(1, round(e["grueso"] * scale)))
            continue
        if e["kind"] == "Texture" and e.get("g1") is not None and (e.get("tex") or "").endswith("white"):
            g1, g2 = e["g1"], e["g2"]
            g1 = list(g1.values()) if hasattr(g1, "values") else list(g1)
            g2 = list(g2.values()) if hasattr(g2, "values") else list(g2)
            vert = e.get("gorient") == "VERTICAL"
            n = int((y1 - y0) if vert else (x1 - x0))
            for i in range(max(1, n)):
                t = i / max(1, n - 1)
                # VERTICAL: c1 at the bottom, c2 at the top
                if vert:
                    t = 1 - t
                cc = [g1[k] + (g2[k] - g1[k]) * t for k in range(4)]
                fill = tuple(int(255 * max(0, min(1, v))) for v in cc[:3]) + (int(255 * max(0, min(1, cc[3] * e.get("alpha", 1)))),)
                if vert:
                    d.line([(x0, y0 + i), (x1, y0 + i)], fill=fill)
                else:
                    d.line([(x0 + i, y0), (x0 + i, y1)], fill=fill)
            continue
        if e["kind"] == "Texture":
            if e["w"] <= 0 or e["h"] <= 0:
                continue
            tex = (e.get("tex") or "").replace("\\", "/").split("/")[-1]
            real = None if (tex in ("white", "color", "cut", "circle") or tex.startswith("cut-line")) else textura(e.get("tex") or "", dist)
            if real is not None:
                USADAS[e.get('tex')] = USADAS.get(e.get('tex'), 0) + 1
                tc = e.get("tc")
                tc = list(tc.values()) if hasattr(tc, "values") else (list(tc) if tc else None)
                pegar(base, real, (x0, y0, x1, y1), col, tc)
                d = ImageDraw.Draw(base, "RGBA")
            elif tex in ("white", "color") or tex.startswith("band"):
                # (1.3.9) una línea de menos de un píxel no tumba el dibujo
                d.rectangle([x0, y0, max(x0, x1 - 1), max(y0, y1 - 1)], fill=col)
            elif tex == "cut":
                if e.get("flip"):
                    d.polygon([(x0, y0), (x1, y0), (x0, y1)], fill=col)
                else:
                    d.polygon([(x1, y0), (x1, y1), (x0, y1)], fill=col)
            elif tex.startswith("cut-line"):
                d.line([(x1, y0), (x0, y1)], fill=col, width=max(1, int(scale)))
            elif tex == "circle":
                half = e.get("half")
                if half == "L":
                    d.pieslice([x0, y0, x0 + 2 * (x1 - x0), y1], 90, 270, fill=col)
                elif half == "R":
                    d.pieslice([x1 - 2 * (x1 - x0), y0, x1, y1], 270, 90, fill=col)
                else:
                    d.ellipse([x0, y0, x1, y1], fill=col)
            elif tex in ("shadow", "glow", "emblem-hot", "veil-soft", "watermark", "wordmark", "wordmark-small", "band-stars"):
                pass
            elif tex.isdigit() and int(tex) in ids_terreno(dist):
                # 1.5.0 (mapa): un mosaico del terreno (Alfa_Mundo/TerrenoDatos.lua), con su orilla
                hecho = arte_terreno_real(int(tex), (x0, y0, x1, y1), base.size, e) or arte_terreno(int(tex), (x0, y0, x1, y1), base.size)
                if hecho is not None:
                    arte, ax, ay = hecho
                    if e.get("mtex"):
                        arte = con_mascara(arte, (ax, ay), e, dist, l0, b0, h0, scale)
                    a_ = arte.split()[3].point(lambda v: int(v * max(0, min(1, a))))
                    base.paste(arte.convert("RGB"), (ax, ay), a_)
                    d = ImageDraw.Draw(base, "RGBA")
            elif tex.isdigit() and 100000 <= int(tex) < 200000 and not es_icono(int(tex), x1 - x0, y1 - y0, scale):
                # 1.5.0 (mapa): arte de mapa del banco (api.lua: 100000 + mapa * 16 + pieza)
                hecho = arte_mapa(int(tex), (x0, y0, x1, y1), base.size)
                if hecho is not None:
                    arte, ax, ay = hecho
                    if e.get("mtex"):
                        arte = con_mascara(arte, (ax, ay), e, dist, l0, b0, h0, scale)
                    a_ = arte.split()[3].point(lambda v: int(v * max(0, min(1, a))))
                    base.paste(arte.convert("RGB"), (ax, ay), a_)
                    d = ImageDraw.Draw(base, "RGBA")
            elif tex.isdigit() or ("/" in (e.get("tex") or "").replace("\\", "/") and "addons/" not in (e.get("tex") or "").replace("\\", "/").lower()):
                # arte o icono del juego (el simulador no lo tiene): una ficha sobria
                d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=(30, 38, 32, 255))
                d.rectangle([x0, y0, x1 - 1, y1 - 1], outline=(70, 96, 64, 255), width=max(1, int(scale)))
                r = min(x1 - x0, y1 - y0) * 0.22
                cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
                d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], outline=(120, 170, 90, 255), width=max(1, int(scale)))
            else:
                g = GLYPH.get(tex)
                size = (y1 - y0) * 0.95
                if tex == "emblem":
                    d.polygon([((x0 + x1) / 2, y0), (x1, (y0 + y1) / 2), ((x0 + x1) / 2, y1), (x0, (y0 + y1) / 2)], outline=col, width=2)
                elif g:
                    fnt = symbol(size)
                    tw = d.textlength(g, font=fnt)
                    d.text(((x0 + x1) / 2 - tw / 2, (y0 + y1) / 2), g, font=fnt, fill=col, anchor="lm")
                else:
                    # a glyph: a small facet in its colour
                    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
                    r = min(x1 - x0, y1 - y0) * 0.38
                    d.rectangle([cx - r, cy - r, cx + r, cy + r], outline=col, width=max(1, int(scale)))
        else:
            text = e.get("text") or ""
            if text == "":
                continue
            fnt = font_cjk(text, e["size"] * scale) or font(e.get("fontpath", ""), e["size"] * scale, fonts_dir)
            width = e["setw"] * scale if e["setw"] and e["setw"] > 0 else 0
            if e["wrap"] and width > 0:
                lines = wrap(d, text, fnt, width)
            else:
                lines = text.split("\n")
            if e.get("maxl"):
                if len(lines) > e["maxl"]:
                    CORTES.append((out_path.stem if hasattr(out_path, "stem") else str(out_path), plain(text)[:90], "renglones"))
                lines = lines[: e["maxl"]]
            lh = (e["size"] + 3) * scale
            total = lh * len(lines)
            jv = e.get("jv", "MIDDLE")
            if jv == "TOP":
                ty = y0
            elif jv == "BOTTOM":
                ty = y1 - total
            else:
                ty = (y0 + y1) / 2 - total / 2
            caja_texto = None
            for line in lines:
                pl = plain(line)
                if width > 0 and not e["wrap"] and d.textlength(pl, font=fnt) > width + 1:
                    CORTES.append((out_path.stem if hasattr(out_path, "stem") else str(out_path), pl[:90], "ancho"))
                    while pl and d.textlength(pl + "\u2026", font=fnt) > width:
                        pl = pl[:-1]
                    line = pl + "\u2026"
                    pl = line
                tw = d.textlength(pl, font=fnt)
                jh = e.get("jh", "CENTER")
                if jh == "LEFT":
                    tx = x0
                elif jh == "RIGHT":
                    tx = x1 - tw
                else:
                    tx = (x0 + x1) / 2 - tw / 2
                caja_texto = (min(tx, caja_texto[0]) if caja_texto else tx, max(tx + tw, caja_texto[1]) if caja_texto else tx + tw)
                x = tx
                for seg, c in segments(line, col):
                    d.text((x, ty + lh / 2), seg, font=fnt, fill=c, anchor="lm")
                    x += d.textlength(seg, font=fnt)
                ty += lh
            # ¿se sale de su caja? (el marco que lo contiene), con 2 px de holgura
            if caja_texto and e.get("pw"):
                px0 = (e["pl"] - l0) * scale
                py0 = (b0 + h0 - (e["pb"] + e["ph"])) * scale
                px1, py1 = px0 + e["pw"] * scale, py0 + e["ph"] * scale
                ty0 = ty - total
                hol, holv = 2 * scale, 5 * scale
                # (1.9.1, 50: el contador de un punto del mapa —hasta 3 cifras sobre un punto de 22 px o menos, que empieza
                # adentro— va montado en su esquina a propósito; todo lo demás se sigue marcando)
                contador = (plain(text).isdigit() and len(plain(text)) <= 3 and max(e["pw"], e["ph"]) <= 22
                            and px0 <= caja_texto[0] <= px1 and py0 <= (ty0 + ty) / 2 <= py1)
                if not contador and e["pw"] > 8 and e["ph"] > 8 and (caja_texto[0] < px0 - hol or caja_texto[1] > px1 + hol
                                                     or ty0 < py0 - holv or ty > py1 + holv):
                    SALEN.append((out_path.stem if hasattr(out_path, "stem") else str(out_path), plain(text)[:90]))
    restaurar()
    base.save(out_path)
    return out_path
