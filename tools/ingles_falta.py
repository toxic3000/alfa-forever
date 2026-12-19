"""Textos que salen en español en un cliente en inglés (1.9.0, textos).

En inglés cada módulo trae solo su M.EN (Textos.lua). Un `L["texto"]` que el módulo usa y que ni su M.EN ni el de ningún
otro módulo traduce, sale en español. Este recorrido los junta (las llaves de L["..."] escritas tal cual en el código; las
armadas con format o concatenadas no se ven aquí).

Uso (desde la raíz):
  python -I tools/ingles_falta.py            lista lo que falta y termina con 1 si hay algo
  python -I tools/ingles_falta.py --contar   solo el número

Lo que otro módulo ya traduce lo resuelve `N.Textos` (Nucleo.lua): busca en los M.EN de los demás antes de rendirse; por
eso aquí solo cuenta lo que NINGUNO traduce.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
STR = r'"((?:[^"\\\n]|\\.)*)"'
USA = re.compile(r'\bL\[' + STR + r'\]')
PAR = re.compile(r'\[' + STR + r'\]\s*=\s*' + STR)
EN_SUELTO = re.compile(r'\bEN\[' + STR + r'\]\s*=\s*' + STR)  # M.EN["texto"] = "text" en cualquier archivo (también partido en dos líneas)


def sin_escapes(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


def modulos() -> list:
    return sorted(d for d in (RAIZ / "src").iterdir() if d.is_dir() and d.name not in ("Alfa_Textos",)) + [RAIZ / "motor" / "Alfa"]


def faltan() -> dict:
    ingles, por_modulo = {}, {}
    for d in modulos():
        en = {}
        for f in d.rglob("*.lua"):
            if "Idiomas" in f.parts:
                continue
            t = f.read_bytes().decode("utf-8", "replace")
            for k, v in (PAR.findall(t) if "Textos" in f.name else []) + EN_SUELTO.findall(t):
                en[sin_escapes(k)] = sin_escapes(v)
        por_modulo[d.name] = en
        ingles.update(en)
    out = {}
    for d in modulos():
        usados = set()
        for f in d.rglob("*.lua"):
            if "Idiomas" in f.parts or "Textos" in f.name:
                continue
            for k in USA.findall(f.read_bytes().decode("utf-8", "replace")):
                usados.add(sin_escapes(k))
        # (los textos de una sola palabra suelta que no son frase: nombres propios y siglas pueden ser iguales)
        sin = sorted(k for k in usados if k not in ingles and re.search(r"[A-Za-zÁÉÍÓÚáéíóúñ]{3}", k))
        if sin:
            out[d.name] = sin
    return out


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    f = faltan()
    n = sum(len(v) for v in f.values())
    if "--contar" in sys.argv:
        print(n)
        return 1 if n else 0
    for m, l in f.items():
        print(m)
        for k in l:
            print("   ", repr(k)[:140])
    print(f"INGLÉS: {n} textos que ningún módulo traduce")
    return 1 if n else 0


if __name__ == "__main__":
    sys.exit(main())
