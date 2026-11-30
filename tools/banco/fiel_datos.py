"""Los datos del juego fiel (fiel.lua) que run.py le pasa al banco con BANCO_FIEL=1.

Los usa tools/banco/run.py y también el banco de la 1.4.6 de tools/paridad.py (que
carga este mismo fiel.lua para que las dos versiones corran en el mismo juego).
"""
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parent.parent.parent


def datos_fieles(lua, g, DIST: pathlib.Path) -> None:
    """1.5.0 (fiel.lua): BANCO_MAPAS_MARCOS (con tipo y padre) y BANCO_MAPAS_REJILLA de
    tools/mapas.json (medido en el juego) y BANCO_ANCHOS: el ancho de cada letra de los
    .ttf de Alfa a 100 pt (con PIL), para que GetStringWidth mida como el juego."""
    import json
    mapas_json = RAIZ / "tools" / "mapas.json"
    if mapas_json.exists():
        d = json.loads(mapas_json.read_text(encoding="utf-8"))
        t = lua.table()
        for k, m in (d.get("marcos") or {}).items():
            if all(x in m for x in ("c", "top", "bottom", "left", "right")):
                campos = {x: m[x] for x in ("c", "top", "bottom", "left", "right", "tipo", "padre") if x in m}
                t[int(k)] = lua.table(**campos)
        g.BANCO_MAPAS_MARCOS = t
        r = lua.table()
        for k, filas in (d.get("rejilla") or {}).items():
            r[int(k)] = lua.table(*filas)
        g.BANCO_MAPAS_REJILLA = r
    letras = DIST / "Alfa" / "Media" / "Fonts"
    if letras.is_dir():
        try:
            from PIL import ImageFont
        except ImportError:
            return
        puntos = list(range(32, 127)) + list(range(160, 256)) + list(range(0x400, 0x460)) + [
            0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x2190, 0x2191, 0x2192, 0x2193, 0x00B7, 0x2122]
        anchos = lua.table()
        for ttf in sorted(letras.glob("*.ttf")):
            f = ImageFont.truetype(str(ttf), 100)
            t = lua.table()
            for cp in puntos:
                try:
                    t[cp] = float(f.getlength(chr(cp)))
                except Exception:  # noqa: BLE001 (una letra sin ese signo: queda el de la «o»)
                    pass
            anchos[ttf.stem] = t
        # La letra del juego (FRIZQT__) no viaja con Alfa: la más ancha de las de Alfa en su lugar.
        if anchos["OpenSans-Regular"] is not None:
            anchos["FRIZQT__"] = anchos["OpenSans-Regular"]
        g.BANCO_ANCHOS = anchos
