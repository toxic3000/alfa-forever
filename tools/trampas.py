"""Trampas de Lua que ya mordieron a Alfa (1.4.7, mejora R69). Las corre tools/prueba.py.

Uso:
  python -I tools/trampas.py             lista lo que encuentra (termina con 1 si hay algo nuevo)
  python -I tools/trampas.py --aceptar   guarda las de hoy en tools/trampas.json (las viejas, para
                                         arreglarlas con calma; tools/prueba.py solo falla con las nuevas)

Cada trampa salió en el juego de verdad (CLAUDE.md, «Trampas que salieron»):
  * `local a, b = X and f()`        el «and» deja solo el primer valor de f()
                                     (usa `if X then a, b = f() end`)
  * `tonumber(N.Leer(v))`           con un secreto da tonumber(nil); usa N.LeerNumero(v)
  * `ShowUIPanel(` en src/          abre ventanas del juego desde Alfa (contamina y
                                     el juego bloquea; nunca desde Alfa)
  * `pairs(` en un bucle que cede    (M.Ceder / coroutine.yield dentro de un `for ... in pairs`):
                                     otro escribe en la tabla mientras la tarea duerme y
                                     `next` truena; saca la lista de claves antes
Lo que es a propósito lleva `-- trampa: ok` en la misma línea.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
BASES = ("src", "motor/Alfa")
OK = "trampa: ok"


def limpiar(texto: str) -> str:
    """El código sin comentarios ni textos (cada uno cambia por espacios, conservando los saltos de línea)."""
    out = []
    i, n = 0, len(texto)
    def blanco(s):
        return "".join("\n" if c == "\n" else " " for c in s)
    while i < n:
        c = texto[i]
        if texto.startswith("--", i):
            m = re.match(r"--\[(=*)\[", texto[i:])
            if m:
                fin = texto.find("]" + m.group(1) + "]", i + len(m.group(0)))
                fin = n if fin < 0 else fin + len(m.group(1)) + 2
            else:
                fin = texto.find("\n", i)
                fin = n if fin < 0 else fin
            out.append(blanco(texto[i:fin]))
            i = fin
            continue
        m = re.match(r"\[(=*)\[", texto[i:])
        if m:
            fin = texto.find("]" + m.group(1) + "]", i + len(m.group(0)))
            fin = n if fin < 0 else fin + len(m.group(1)) + 2
            out.append('""' + blanco(texto[i + 2:fin]))
            i = fin
            continue
        if c in "\"'":
            j = i + 1
            while j < n and texto[j] != c and texto[j] != "\n":
                j += 2 if texto[j] == "\\" else 1
            out.append('""' + blanco(texto[i + 2:j + 1]))
            i = j + 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def _arriba(expr: str, que) -> bool:
    """¿Algo de `que(expr, i)` pasa fuera de paréntesis, llaves y corchetes?"""
    d = 0
    for i, c in enumerate(expr):
        if c in "([{":
            d += 1
        elif c in ")]}":
            d -= 1
        elif d == 0 and que(expr, i):
            return True
    return False


_MULTI = re.compile(r"^\s*local\s+\w+(?:\s*,\s*\w+)+\s*=\s*(.+?)\s*;?\s*$")


def and_trunca(linea: str) -> bool:
    m = _MULTI.match(linea)
    if not m:
        return False
    rhs = m.group(1)
    if _arriba(rhs, lambda e, i: e[i] == ","):
        return False
    # un «and» fuera de paréntesis y, después de él, una llamada (f(...) o x:f(...))
    pos = []
    _arriba(rhs, lambda e, i: (re.match(r"\band\b", e[i:]) is not None and (i == 0 or not (e[i - 1].isalnum() or e[i - 1] == "_"))
                              and pos.append(i)) or False)
    return bool(pos) and re.search(r"[\w\]\)]\s*\(", rhs[pos[0]:]) is not None


_TONUMBER_LEER = re.compile(r"\btonumber\s*\(\s*N\.Leer\s*\(")
_SHOWUIPANEL = re.compile(r"(?<![\w.:])ShowUIPanel\s*\(")
_ABRE = re.compile(r"\b(function|do|then|repeat|elseif)\b")
_CIERRA = re.compile(r"\b(end|until)\b")
_PALABRA = re.compile(r"\b(function|do|then|repeat|elseif|end|until)\b")
_FOR_PAIRS = re.compile(r"\bfor\b[^\n]*?\bin\s+pairs\s*\(")
_CEDE = re.compile(r"(?:\bCeder\s*\(|coroutine\.yield\s*\()")


def bucles_que_ceden(limpio: str) -> list[int]:
    """Líneas de los `for ... in pairs(...) do` cuyo cuerpo cede."""
    out = []
    for m in _FOR_PAIRS.finditer(limpio):
        # el «do» del for, y desde ahí hasta su «end»
        do = re.compile(r"\bdo\b").search(limpio, m.end())
        if not do:
            continue
        nivel, pos, saltar_then = 1, do.end(), False
        fin = len(limpio)
        for p in _PALABRA.finditer(limpio, pos):
            w = p.group(1)
            if w == "elseif":
                saltar_then = True
            elif w == "then":
                if saltar_then:
                    saltar_then = False
                else:
                    nivel += 1
            elif w in ("function", "do", "repeat"):
                # «while x do» y «for ... do»: el do es el que abre (while/for no cuentan)
                nivel += 1
            else:
                nivel -= 1
            if nivel == 0:
                fin = p.start()
                break
        if _CEDE.search(limpio, do.end(), fin):
            out.append(limpio.count("\n", 0, m.start()) + 1)
    return out


ACEPTADAS = RAIZ / "tools" / "trampas.json"


def revisar() -> list[tuple]:
    """-> [(archivo, línea, clase, mensaje)]; clase: and | tonumber | ShowUIPanel | pairs."""
    hallazgos = []
    for base in BASES:
        carpeta = RAIZ / base
        if not carpeta.is_dir():
            continue
        for ruta in sorted(carpeta.rglob("*.lua")):
            if ruta.parent.name == "Idiomas" or ruta.name.startswith("Textos"):
                continue
            crudo = ruta.read_text(encoding="utf-8", errors="replace")
            lineas_crudas = crudo.splitlines()
            limpio = limpiar(crudo)
            rel = ruta.relative_to(RAIZ).as_posix()

            def ok(n):
                return 0 < n <= len(lineas_crudas) and OK in lineas_crudas[n - 1]
            for n, linea in enumerate(limpio.splitlines(), 1):
                if ok(n):
                    continue
                if and_trunca(linea):
                    hallazgos.append((rel, n, "and", "«local a, b = X and f()» deja solo el primer valor (usa if X then a, b = f() end)"))
                if _TONUMBER_LEER.search(linea):
                    hallazgos.append((rel, n, "tonumber", "tonumber(N.Leer(...)) da tonumber(nil) con un secreto (usa N.LeerNumero)"))
                if base == "src" and _SHOWUIPANEL.search(linea):
                    hallazgos.append((rel, n, "ShowUIPanel", "ShowUIPanel desde Alfa (nunca: el juego bloquea lo que toca después)"))
            for n in bucles_que_ceden(limpio):
                if not ok(n):
                    hallazgos.append((rel, n, "pairs", "pairs() en un bucle que cede (saca la lista de claves antes)"))
    return hallazgos


def _cuenta(h) -> dict:
    out = {}
    for rel, _, clase, _ in h:
        k = f"{rel}|{clase}"
        out[k] = out.get(k, 0) + 1
    return out


def aceptadas() -> dict:
    import json
    if not ACEPTADAS.exists():
        return {}
    d = json.loads(ACEPTADAS.read_text(encoding="utf-8"))
    return {k: int(v) for k, v in d.items() if not k.startswith("_")}


def nuevas(h: list | None = None) -> tuple[list[str], int]:
    """-> (las trampas que pasan de lo aceptado, en texto; cuántas aceptadas quedan). Para tools/prueba.py."""
    h = revisar() if h is None else h
    acept = aceptadas()
    por = {}
    for x in h:
        por.setdefault(f"{x[0]}|{x[2]}", []).append(x)
    out, viejas = [], 0
    for k, lista in sorted(por.items()):
        tope = acept.get(k, 0)
        viejas += min(tope, len(lista))
        if len(lista) > tope:
            out += [f"{rel}:{n}: {msg}" for rel, n, _, msg in lista]
    return out, viejas


def main() -> int:
    import json
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    h = revisar()
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Trampas que ya estaban (tools/trampas.py --aceptar): se arreglan con calma; una nueva hace fallar tools/prueba.py."}
        d.update(_cuenta(h))
        ACEPTADAS.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(f"TRAMPAS: {len(h)} aceptadas en {ACEPTADAS.relative_to(RAIZ).as_posix()}")
        return 0
    for rel, n, _, msg in h:
        print("TRAMPA", f"{rel}:{n}: {msg}")
    malas, viejas = nuevas(h)
    print(f"TRAMPAS: {len(h)} ({viejas} aceptadas de antes, {len(malas)} nuevas)")
    return 1 if malas else 0


if __name__ == "__main__":
    sys.exit(main())
