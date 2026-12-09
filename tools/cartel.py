"""El póster de cada versión para Discord: el lobo y la luna, el número y cuatro íconos.

Uso:  python -I tools/cartel.py 1.5.9      deja paquetes/anuncio-1.5.9.png

Lee docs/anuncios/<versión>.json:
  {"tema": "Menos es más", "puntos": [["ruta", "Guías 1-60"], ... cuatro en total]}
El primer dato de cada punto es un ícono de Alfa (motor/Alfa/Media/UI/ic-<nombre>.tga);
el segundo, dos o tres palabras. Lo dibuja Microsoft Edge sin abrir ventana.
"""
import html
import json
import os
import pathlib
import random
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


def leer(version: str) -> dict:
    f = RAIZ / "docs" / "anuncios" / f"{version}.json"
    if not f.exists():
        raise SystemExit(f"Falta {f.relative_to(RAIZ)}: el tema y los cuatro puntos del póster (mira el de la 1.5.9)")
    d = json.loads(f.read_text(encoding="utf-8"))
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
    d = leer(version)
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


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    print(dibujar(sys.argv[1]))
