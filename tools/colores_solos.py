"""Colores de rojo o verde escritos a mano, que no cambian con «Colores para daltonismo» (1.9.0, textos).

El modo daltónico (nucleo.daltonico) cambia los colores del Kit: bien, aviso, peligro y los perjuicios (K.Color / K.ColorPerjuicio /
K.ColorTexto, Okabe e Ito). Un color escrito a mano en el código ({ 0.4, 0.9, 0.5 }, |cff55dd77, SetVertexColor(0.9, 0.2, 0.2))
no lo sigue: en un rojo y un verde que el jugador no distingue, dice lo mismo dos veces. Este recorrido junta los de
src/ y motor/ cuyo tono (HSV) cae en el verde o en el rojo/naranja con color de verdad.

Uso:  python -I tools/colores_solos.py           lista y cuenta; termina con 1 si hay más de los aceptados
      python -I tools/colores_solos.py --contar  solo el número
Los aceptados (con razón: arte, colores de clase del juego, perjuicios que siguen su propia paleta) van en tools/colores_solos.json
como {"archivo:texto": "razón"}.
"""
import colorsys
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
NUM = r"(\d*\.?\d+)"
TABLA = re.compile(r"\{\s*" + NUM + r"\s*,\s*" + NUM + r"\s*,\s*" + NUM + r"\s*(?:,\s*" + NUM + r"\s*)?\}")
LLAMADA = re.compile(r"(Set(?:Text|Vertex|Color)\w*|SetColorTexture|SetShadowColor)\(\s*" + NUM + r"\s*,\s*" + NUM + r"\s*,\s*" + NUM)
HEX = re.compile(r"\|cff([0-9a-fA-F]{6})")


def tono(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    if s < 0.35 or v < 0.35:
        return None
    h *= 360
    if 75 <= h <= 165:
        return "verde"
    if h <= 35 or h >= 340:
        return "rojo"
    return None


def buscar() -> list:
    out = []
    for base in ("src", "motor"):
        for f in sorted((RAIZ / base).rglob("*.lua")):
            if any(p in ("Idiomas", "Textos") for p in f.parts) or "Textos" in f.name or "Datos" in f.name:
                continue
            rel = f.relative_to(RAIZ).as_posix()
            for n, linea in enumerate(f.read_bytes().decode("utf-8", "replace").splitlines(), 1):
                if linea.lstrip().startswith("--"):
                    continue
                vistos = []
                for m in LLAMADA.finditer(linea):
                    vistos.append((float(m.group(2)), float(m.group(3)), float(m.group(4))))
                if "color" in linea.lower() or "Color" in linea:
                    for m in TABLA.finditer(linea):
                        vistos.append((float(m.group(1)), float(m.group(2)), float(m.group(3))))
                for m in HEX.finditer(linea):
                    h = m.group(1)
                    vistos.append(tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))
                for r, g, b in vistos:
                    if max(r, g, b) <= 1.0001 and tono(r, g, b):
                        out.append((f"{rel}:{n}", tono(r, g, b), linea.strip()[:150]))
                        break
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    aceptados = {}
    p = RAIZ / "tools" / "colores_solos.json"
    if p.exists():
        aceptados = json.loads(p.read_text(encoding="utf-8"))
    todos = buscar()
    nuevos = [t for t in todos if t[0].rsplit(":", 1)[0] not in aceptados and t[0] not in aceptados]
    if "--contar" in sys.argv:
        print(len(nuevos))
        return 1 if nuevos else 0
    for donde, color, linea in nuevos:
        print(f"{donde} [{color}] {linea}")
    print(f"COLORES: {len(todos)} escritos a mano en rojo o verde, {len(nuevos)} sin respaldo ({len(todos) - len(nuevos)} aceptados)")
    return 1 if nuevos else 0


if __name__ == "__main__":
    sys.exit(main())
