"""Latidos que respetan «Menos movimiento» (1.5.1).

Uso:  python -I tools/latidos.py        (revisa src/; sale con 1 si hay alguno)

Un AnimationGroup en bucle (`:SetLooping("BOUNCE")` o `"REPEAT"`) late, gira
o brilla sin parar. Con «Menos movimiento» (ui.reduceMotion) prendido no debe
moverse: se arranca con `K.Latir(ag)` / `K.Latir(ag, si)` (Kit/Comun.lua), que
lo deja quieto y visible con el ajuste, o con una guarda `K.MenosMovimiento()`
a la vista (en la misma línea o hasta 3 líneas antes).

Cómo lo revisa (sin entender Lua, a propósito sencillo):
  1. Cada `X:SetLooping(...)` da un nombre: X (`ag`, `late`, `latido`...).
  2. Si X se guarda en otro lado (`p.anim = ag`, `{ late = ag }`), ese campo
     también es un nombre del bucle (dentro de las 40 líneas siguientes).
  3. Cada `<...>.<nombre>:Play()` o `<nombre>:Play()` del mismo archivo debe
     pasar por K.Latir o tener la guarda. Un caso a propósito lleva al final
     de la línea `-- latido: ok` y la razón.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CARPETAS = ("src",)

BUCLE = re.compile(r"([A-Za-z_][\w]*(?:\.[A-Za-z_]\w*)*)\s*:\s*SetLooping\s*\(\s*\"(BOUNCE|REPEAT)\"")
PLAY = re.compile(r"([A-Za-z_][\w]*(?:\.[A-Za-z_]\w*)*)\s*:\s*Play\s*\(")
GUARDA = re.compile(r"Latir|MenosMovimiento|reduceMotion")
OK = re.compile(r"--\s*latido:\s*ok")


def _ultimo(expr):
    return expr.split(".")[-1]


def revisar_texto(texto, nombre="?"):
    lineas = texto.split("\n")
    nombres = set()
    for i, l in enumerate(lineas):
        for m in BUCLE.finditer(l):
            x = _ultimo(m.group(1))
            nombres.add(x)
            # 2. dónde se guarda (p.anim = ag / { late = ag } / campo = ag,)
            guarda = re.compile(r"([A-Za-z_][\w\.]*)\s*=\s*" + re.escape(x) + r"\b(?!\s*[\.:\(])")
            for j in range(max(0, i - 15), min(len(lineas), i + 40)):
                for g in guarda.finditer(lineas[j]):
                    lhs = _ultimo(g.group(1))
                    if lhs != x and not lineas[j].lstrip().startswith("local " + lhs):
                        nombres.add(lhs)
    malos = []
    if not nombres:
        return malos
    for i, l in enumerate(lineas):
        codigo = l.split("--", 1)[0] if not OK.search(l) else ""
        for m in PLAY.finditer(codigo):
            if _ultimo(m.group(1)) not in nombres:
                continue
            cerca = "\n".join(lineas[max(0, i - 3):i + 1])
            if GUARDA.search(cerca):
                continue
            malos.append(f"{nombre}:{i + 1}: {l.strip()[:110]}")
    return malos


def revisar(raiz=RAIZ):
    malos = []
    for carpeta in CARPETAS:
        for p in sorted((raiz / carpeta).rglob("*.lua")):
            texto = p.read_bytes().decode("utf-8", "replace")
            if "SetLooping" not in texto:
                continue
            malos += revisar_texto(texto, p.relative_to(raiz).as_posix())
    return malos


def _autoprueba():
    """El revisor mismo: lo de antes falla y lo de ahora pasa."""
    viejo = 'local ag = f:CreateAnimationGroup()\nag:SetLooping("BOUNCE")\nf.late = ag\n' \
            'function x() if not f.late:IsPlaying() then f.late:Play() end end\n'
    nuevo = viejo.replace("if not f.late:IsPlaying() then f.late:Play() end", "K.Latir(f.late)")
    guardado = viejo.replace("then f.late:Play()", "and not K.MenosMovimiento() then f.late:Play()")
    fundido = 'local a = f:CreateAnimationGroup()\nf.sale = a\nf.sale:Play()\n'
    fallas = []
    if not revisar_texto(viejo):
        fallas.append("autoprueba: un latido sin K.Latir no falla")
    if revisar_texto(nuevo) or revisar_texto(guardado):
        fallas.append("autoprueba: un latido con K.Latir o con la guarda falla")
    if revisar_texto(fundido):
        fallas.append("autoprueba: un fundido sin bucle falla")
    return fallas


if __name__ == "__main__":
    malos = _autoprueba() + revisar()
    for m in malos:
        print("LATIDO", m)
    print(f"LATIDOS: {len(malos)} bucles de animación sin «Menos movimiento»")
    sys.exit(1 if malos else 0)
