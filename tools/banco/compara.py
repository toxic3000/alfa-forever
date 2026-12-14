"""1.7.8 (guardianes, ficha 2): el banco truena al comparar un secreto con un texto.

En el juego, `s ~= ""` con `s` secreto truena («attempt to compare local 's' (a secret string value...)»,
DatosPropios.lua:3646, 14/12). En el banco el secreto es un userdata con `__eq`, y Lua 5.1 solo llama `__eq`
si los dos lados son del mismo tipo: `secreto ~= ""` da true sin tronar y el error pasa el banco.

Con BANCO_COMPARA_SECRETOS=1, run.py le pasa a reescribir() el código de cada archivo de Alfa antes de
cargarlo, y las comparaciones de una línea

    <nombre> == <literal | nombre>      <nombre> ~= <literal | nombre>

(nombre = `a` o `a.b.c`; literal = texto, número, true o false) pasan a `__CMP(a, b, "==")` (api.lua), que
truena como el juego si un lado es secreto. Solo se reescribe lo que no cambia el orden de las cuentas:
antes del primer nombre va `(`, `,`, `{`, `[`, `=`, `and`, `or`, `if`, `elseif`, `while`, `until`, `return`,
`then`, `do` o `else`, y después del segundo `)`, `,`, `}`, `]`, `;`, el fin de la línea o una palabra
que cierra (`and`, `or`, `then`, `do`, `end`, `else`...). `== nil` no se toca: con nil el juego no compara
(tools/trampas.py piensa igual). Textos y comentarios no se tocan, y ninguna línea cambia de número.

    python -I tools/banco/compara.py archivo.lua     enseña cuántas comparaciones reescribe y cuáles
"""
import re
import sys

PALABRAS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil",
            "not", "or", "repeat", "return", "then", "true", "until", "while"}

_NOMBRE = r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*"
_LITERAL = r"\x01\d+\x02|\d+(?:\.\d+)?|" + _NOMBRE
_ANTES = r"(?:[(,{\[]|(?<![=~<>])=(?!=)|\b(?:and|or|if|elseif|while|until|return|then|do|else)\b)"
_DESPUES = r"(?=\s*(?:[),}\];]|$|\b(?:and|or|then|do|end|else|elseif|local|return|if|for|while|until)\b))"
_CMP = re.compile(r"(" + _ANTES + r")(\s*)(" + _NOMBRE + r")\s*(==|~=)\s*(" + _LITERAL + r")" + _DESPUES, re.M)


def _tapar(texto: str) -> tuple[str, list[str]]:
    """Textos y comentarios -> \\x01n\\x02 (+ sus saltos de línea, para no mover ninguna línea)."""
    guardados, out, i, n = [], [], 0, len(texto)

    def guardar(trozo: str) -> str:
        guardados.append(trozo)
        return "\x01%d\x02" % (len(guardados) - 1) + "\n" * trozo.count("\n")

    while i < n:
        c = texto[i]
        if c == "-" and texto.startswith("--", i):
            m = re.match(r"--\[(=*)\[", texto[i:])
            if m:
                fin = texto.find("]" + m.group(1) + "]", i + m.end())
                fin = n if fin < 0 else fin + len(m.group(1)) + 2
            else:
                fin = texto.find("\n", i)
                fin = n if fin < 0 else fin
            out.append(guardar(texto[i:fin]))
            i = fin
        elif c == "[" and re.match(r"\[=*\[", texto[i:]):
            m = re.match(r"\[(=*)\[", texto[i:])
            fin = texto.find("]" + m.group(1) + "]", i + m.end())
            fin = n if fin < 0 else fin + len(m.group(1)) + 2
            out.append(guardar(texto[i:fin]))
            i = fin
        elif c in "\"'":
            j = i + 1
            while j < n and texto[j] != c and texto[j] != "\n":
                j += 2 if texto[j] == "\\" else 1
            fin = min(j + 1, n)
            out.append(guardar(texto[i:fin]))
            i = fin
        else:
            j = i
            while j < n and texto[j] not in "-[\"'":
                j += 1
            if j == i:
                j += 1
            out.append(texto[i:j])
            i = j
    return "".join(out), guardados


def _destapar(texto: str, guardados: list[str]) -> str:
    out, pos = [], 0
    for m in re.finditer(r"\x01(\d+)\x02", texto):
        trozo = guardados[int(m.group(1))]
        out.append(texto[pos:m.start()])
        out.append(trozo)
        pos = m.end() + trozo.count("\n")  # (los saltos que se pusieron para no mover las líneas)
    out.append(texto[pos:])
    return "".join(out)


def reescribir(texto: str) -> tuple[str, int]:
    """-> (código con __CMP, cuántas comparaciones cambió). Las líneas quedan en su lugar."""
    tapado, guardados = _tapar(texto)
    cuenta = [0]

    def cambiar(m: re.Match) -> str:
        antes, esp, a, op, b = m.groups()
        if a in PALABRAS or (b in PALABRAS and b not in ("true", "false")):
            return m.group(0)
        cuenta[0] += 1
        return '%s%s__CMP(%s, %s, "%s")' % (antes, esp, a, b, op)

    # dos pasadas: `a == b and c == d` (la segunda toma lo que el «and» de la primera dejó)
    nuevo = tapado
    for _ in range(2):
        nuevo = _CMP.sub(cambiar, nuevo)
    return _destapar(nuevo, guardados), cuenta[0]


def reescribir_bytes(src: bytes) -> bytes:
    try:
        texto = src.decode("utf-8")
    except UnicodeDecodeError:
        return src
    # (los datos grandes: tablas, sin comparaciones que importen; reescribirlos solo tarda)
    if len(src) > 600_000:
        return src
    nuevo, n = reescribir(texto)
    return nuevo.encode("utf-8") if n else src


def main() -> int:
    for ruta in sys.argv[1:]:
        texto = open(ruta, encoding="utf-8").read()
        nuevo, n = reescribir(texto)
        print(f"{ruta}: {n} comparaciones")
        for a, b in zip(texto.splitlines(), nuevo.splitlines()):
            if a != b:
                print("  -", a.strip())
                print("  +", b.strip())
        if texto.count("\n") != nuevo.count("\n"):
            print("  ¡CAMBIÓ EL NÚMERO DE LÍNEAS!")
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
