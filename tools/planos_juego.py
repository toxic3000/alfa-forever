"""Alfa - Mazmorras: el plano real de cada mazmorra, del juego instalado (1.7.8).

Toxic, en el Salón de Señores Feudales (mazmorra de Forever): «lo de rojo esperaría ver el mapa de
la mazmorra, con más margen de maniobra, además del mapa de la esquina». WoW Forever no trae planos
de mazmorra para el mapa del juego, pero sí las piezas del minimapa de cada una (las mismas que
dibuja el minimapa de la esquina). Alfa las enseña en grande, con zoom y arrastre.

Qué hace, por cada mazmorra de Alfa_Mazmorras/Datos.lua (CLAVES) que tenga piezas de minimapa:
  * lee el WDT del mapa (MAID: el FileDataID del minimapa de cada pedazo de 533,33 yd);
  * mira en cada pieza dónde hay plano (lo que no es el gris liso de relleno) y saca su recuadro,
    en yardas de la instancia (las de UnitPosition), con un margen;
  * escribe la máscara que tapa el gris (Media/Planos/<mapa>.tga: blanco con alfa, se estira sobre
    el recuadro: MapaDentro.lua la pone a cada pieza con AddMaskTexture);
  * escribe src/Alfa_Mazmorras/PlanosJuego.lua (solo números: el recuadro y las piezas que lo
    tocan, «A,B,fileID»; el juego pinta cada pieza con SetTexture(fileID), nada se copia);
  * deja en fuentes/terreno/<fileID>.jpg una vista de cada pieza para el banco (render.py; fuera
    de git), como tools/bordes.py costa.

    python -I tools/planos_juego.py            lee el juego y escribe todo
    python -I tools/planos_juego.py --revisar  PlanosJuego.lua de acuerdo con sus máscaras (sin el juego)
"""
import io
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))

DATOS = RAIZ / "src" / "Alfa_Mazmorras" / "Datos.lua"
SALIDA = RAIZ / "src" / "Alfa_Mazmorras" / "PlanosJuego.lua"
MEDIA = RAIZ / "src" / "Alfa_Mazmorras" / "Media" / "Planos"
VISTAS = RAIZ / "fuentes" / "terreno"
T = 1600 / 3            # el lado de un pedazo, en yardas
GRIS = (109, 112, 109)  # el relleno de las piezas donde no hay nada
TOLERANCIA = 14         # diferencia (suma de los tres canales) que ya es plano
MUESTRA = 128           # texeles por pieza al medir (512 en el juego)
MARGEN = 0.04           # del lado mayor, alrededor del plano
LADO_MASCARA = 256      # el lado mayor de la máscara (potencia de 2)
VISTA_LADO = 256


def claves():
    """{mapa: clave} de las mazmorras de Forever (CLAVES y FOREVER en Datos.lua). Las clásicas ya
    tienen el plano de Alfa con sus jefes en su lugar (AlfaDatos.PlanoMazmorra)."""
    texto = DATOS.read_text(encoding="utf-8")
    bloque = texto[texto.index("local CLAVES"):texto.index("local FOREVER")]
    todas = {int(m): k for m, k in re.findall(r"\[(\d+)\]\s*=\s*\"([a-z0-9-]+)\"", bloque)}
    linea = re.search(r"local FOREVER = \{([^}]*)\}", texto).group(1)
    forever = {int(m) for m in re.findall(r"\[(\d+)\]", linea)}
    return {m: k for m, k in todas.items() if m in forever}


def pot2(n):
    p = 1
    while p < n:
        p *= 2
    return p


def medir(c, mapa):
    """-> dict con el recuadro, las piezas y la máscara (PIL L), o None sin piezas con plano."""
    from PIL import Image, ImageFilter
    import senderos_terreno as AT
    try:
        ped = AT.pedazos(c, mapa)
    except Exception:  # noqa: BLE001 (mapas de solo un modelo: sin MAID)
        return None
    piezas = {}
    for (A, B), f in ped.items():
        if len(f) > 7 and f[7]:
            piezas[(A, B)] = f[7]
    if not piezas:
        return None
    imgs, hay = {}, {}
    for k, fid in piezas.items():
        try:
            im = Image.open(io.BytesIO(c.leer_id(fid))).convert("RGB")
        except Exception:  # noqa: BLE001
            continue
        imgs[k] = im
        chico = im.resize((MUESTRA, MUESTRA), Image.BILINEAR)
        px = chico.load()
        m = Image.new("L", (MUESTRA, MUESTRA), 0)
        mp = m.load()
        n = 0
        for y in range(MUESTRA):
            for x in range(MUESTRA):
                p = px[x, y]
                if abs(p[0] - GRIS[0]) + abs(p[1] - GRIS[1]) + abs(p[2] - GRIS[2]) > TOLERANCIA:
                    mp[x, y] = 255
                    n += 1
        if n > 0:
            hay[k] = m
    if not hay:
        return None
    # El recuadro, en yardas de pantalla (sx = -y del mundo, sy = -x del mundo; ver MapaDentro.lua aPlano):
    # la esquina noroeste del pedazo (A, B) cae en sx = (A - 32) * T, sy = (B - 32) * T.
    paso = T / MUESTRA
    xs0, ys0, xs1, ys1 = [], [], [], []
    for (A, B), m in hay.items():
        bb = m.getbbox()
        xs0.append((A - 32) * T + bb[0] * paso)
        ys0.append((B - 32) * T + bb[1] * paso)
        xs1.append((A - 32) * T + bb[2] * paso)
        ys1.append((B - 32) * T + bb[3] * paso)
    x0, y0, x1, y1 = min(xs0), min(ys0), max(xs1), max(ys1)
    lado = max(x1 - x0, y1 - y0)
    mg = lado * MARGEN
    x0, y0, x1, y1 = x0 - mg, y0 - mg, x1 + mg, y1 + mg
    ancho, alto = x1 - x0, y1 - y0
    # Las piezas que tocan el recuadro (con plano o sin él: el gris lo tapa la máscara).
    toca = []
    for (A, B), fid in sorted(piezas.items()):
        px0, py0 = (A - 32) * T, (B - 32) * T
        if px0 < x1 and px0 + T > x0 and py0 < y1 and py0 + T > y0 and (A, B) in imgs:
            toca.append((A, B, fid))
    # La máscara: todo el plano medido, sobre el recuadro, con el lado mayor de LADO_MASCARA.
    if ancho >= alto:
        mw, mh = LADO_MASCARA, max(32, pot2(int(LADO_MASCARA * alto / ancho)))
    else:
        mw, mh = max(32, pot2(int(LADO_MASCARA * ancho / alto))), LADO_MASCARA
    # (primero a buena resolución: 2 yd por texel; luego se reduce a la máscara)
    fina = 2.0
    W, H = max(1, int(ancho / fina)), max(1, int(alto / fina))
    grande = Image.new("L", (W, H), 0)
    for (A, B), m in hay.items():
        lado_px = int(round(T / fina))
        pm = m.resize((lado_px, lado_px), Image.BILINEAR)
        ox, oy = int(round(((A - 32) * T - x0) / fina)), int(round(((B - 32) * T - y0) / fina))
        grande.paste(pm, (ox, oy), pm)
    # un poco más ancha (que no muerda la orilla del plano) y suave
    grande = grande.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.0))
    mascara = grande.resize((mw, mh), Image.LANCZOS)
    return {"x0": x0, "y0": y0, "ancho": ancho, "alto": alto, "piezas": toca, "mascara": mascara, "imgs": imgs}


def escribir_mascara(ruta, m):
    from PIL import Image
    im = Image.merge("RGBA", (m, m, m, m))
    ruta.parent.mkdir(parents=True, exist_ok=True)
    im.save(ruta)


def escribir_lua(planos):
    lineas = [
        "-- Alfa - Mazmorras: el plano real de cada mazmorra (datos). toxic3000 / La Jauría. GPL-3.0.",
        "-- GENERADO por tools/planos_juego.py (1.7.8) desde el juego instalado: no se edita a mano.",
        "-- Solo números: el recuadro del plano en yardas de la instancia (sx = -y, sy = -x del mundo,",
        "-- como MapaDentro.lua aPlano) y las piezas del minimapa del juego que lo tocan («A,B,fileID»:",
        "-- el pedazo A, B de 533,33 yd; el juego las pinta con SetTexture(fileID)). La máscara",
        "-- Media/Planos/<mapa>.tga tapa el gris de relleno de las piezas.",
        "local _, M = ...",
        "",
        "M.PLANOS_JUEGO = {",
    ]
    for mapa in sorted(planos):
        p = planos[mapa]
        piezas = " ".join(f"{A},{B},{fid}" for A, B, fid in p["piezas"])
        lineas.append(f"\t[{mapa}] = {{ x0 = {p['x0']:.1f}, y0 = {p['y0']:.1f}, ancho = {p['ancho']:.1f}, alto = {p['alto']:.1f},"
                      f" piezas = \"{piezas}\" }}, -- {p['clave']}")
    lineas.append("}")
    lineas.append("")
    SALIDA.write_bytes("\n".join(lineas).encode("utf-8"))


def leer_lua():
    texto = SALIDA.read_text(encoding="utf-8")
    out = {}
    for m in re.finditer(r"\[(\d+)\] = \{ x0 = ([-\d.]+), y0 = ([-\d.]+), ancho = ([\d.]+), alto = ([\d.]+), piezas = \"([^\"]*)\" \}", texto):
        piezas = [tuple(int(v) for v in p.split(",")) for p in m.group(6).split()]
        out[int(m.group(1))] = {"x0": float(m.group(2)), "y0": float(m.group(3)), "ancho": float(m.group(4)),
                                "alto": float(m.group(5)), "piezas": piezas}
    return out


def revisar():
    problemas = []
    if not SALIDA.exists():
        return ["falta src/Alfa_Mazmorras/PlanosJuego.lua (python -I tools/planos_juego.py)"]
    planos = leer_lua()
    cl = claves()
    for mapa, p in planos.items():
        if mapa not in cl:
            problemas.append(f"{mapa}: no está en CLAVES de Datos.lua")
        if not (MEDIA / f"{mapa}.tga").exists():
            problemas.append(f"{mapa}: falta Media/Planos/{mapa}.tga")
        if not p["piezas"]:
            problemas.append(f"{mapa}: sin piezas")
        for A, B, _ in p["piezas"]:
            px0, py0 = (A - 32) * T, (B - 32) * T
            if not (px0 < p["x0"] + p["ancho"] and px0 + T > p["x0"] and py0 < p["y0"] + p["alto"] and py0 + T > p["y0"]):
                problemas.append(f"{mapa}: la pieza {A},{B} no toca el recuadro")
    for t in MEDIA.glob("*.tga") if MEDIA.exists() else []:
        if int(t.stem) not in planos:
            problemas.append(f"Media/Planos/{t.name} sobra")
    return problemas


def main():
    if "--revisar" in sys.argv:
        pr = revisar()
        for p in pr:
            print("PROBLEMA:", p)
        print("PLANOS DEL JUEGO:", "bien" if not pr else f"{len(pr)} problemas")
        return 1 if pr else 0
    from casc import Casc
    c = Casc()
    planos = {}
    VISTAS.mkdir(parents=True, exist_ok=True)
    for mapa, clave in sorted(claves().items()):
        r = medir(c, mapa)
        if not r:
            print(f"{mapa} {clave}: sin plano en el minimapa")
            continue
        r["clave"] = clave
        planos[mapa] = r
        escribir_mascara(MEDIA / f"{mapa}.tga", r["mascara"])
        for A, B, fid in r["piezas"]:
            vista = VISTAS / f"{fid}.jpg"
            if not vista.exists():
                r["imgs"][(A, B)].resize((VISTA_LADO, VISTA_LADO)).save(vista, quality=88)
        print(f"{mapa} {clave}: {r['ancho']:.0f} x {r['alto']:.0f} yd, {len(r['piezas'])} piezas, máscara {r['mascara'].size}")
    for t in MEDIA.glob("*.tga"):
        if int(t.stem) not in planos:
            t.unlink()
    escribir_lua(planos)
    print(f"Listo: {len(planos)} planos en {SALIDA.relative_to(RAIZ)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
