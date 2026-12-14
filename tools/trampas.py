"""Trampas de Lua que ya mordieron a Alfa (1.4.7, mejora R69). Las corre tools/prueba.py.

Uso:
  python -I tools/trampas.py             lista lo que encuentra (termina con 1 si hay algo nuevo)
  python -I tools/trampas.py --aceptar   guarda las de hoy en tools/trampas.json (las viejas, para
                                         arreglarlas con calma; tools/prueba.py solo falla con las nuevas)
  python -I tools/trampas.py --pcall     (1.5.6, C2) solo informa: los pcall sueltos sobre piezas de Alfa,
                                         cuya falla no deja rastro (cámbialos por N.Intentar)

Cada trampa salió en el juego de verdad (CLAUDE.md, «Trampas que salieron»):
  * `local a, b = X and f()`        el «and» deja solo el primer valor de f()
                                     (usa `if X then a, b = f() end`)
  * (1.5.6, C4: `tonumber(N.Leer(v))` ya no es trampa: N.Leer siempre devuelve un valor,
    nil con un secreto, y tonumber(nil) vale en Lua 5.1; lo que tronó el 21/11 fue un
    `tonumber()` sin nada. Daba 10 avisos falsos. N.LeerNumero(v) sigue siendo lo corto.)
  * `ShowUIPanel(` en src/          abre ventanas del juego desde Alfa (contamina y
                                     el juego bloquea; nunca desde Alfa)
  * (1.7.7, B-8) `HideUIPanel(`, `FCF_Close(`, `FCF_ResetChatWindows(` o `ResetChatWindows(` fuera de
                                     src/Alfa_Comodidades/Pestanas.lua: en pelea el juego los bloquea en
                                     silencio (sin ADDON_ACTION_BLOCKED) y el restablecer borra el chat del
                                     jugador; solo Pestanas.lua cierra (fuera de pelea) lo que Alfa abrió
  * (1.7.7, mejora 10) `:AddMessage(` fuera de motor/Alfa/Base/Varios.lua: todo lo que Alfa escribe en
                                     tu chat va por la salida única (N.Escribir / N.LineaChat)
  * (1.7.7, mejora 24) `ConfirmTalentWipe(` en cualquier parte: reiniciar los talentos cuesta oro y
                                     borra lo que elegiste; Alfa solo te lleva al instructor
                                     (M.LlevarAReiniciar), nunca los reinicia por su cuenta
  * `pairs(` en un bucle que cede    (M.Ceder / coroutine.yield dentro de un `for ... in pairs`):
                                     otro escribe en la tabla mientras la tarea duerme y
                                     `next` truena; saca la lista de claves antes
                                     (1.7.2, 46: también `in next,`, ceder(), N.Respiro, LlamarCediendo
                                     y pasarle `ceder` a otra función; una tabla local que nació en la
                                     misma función no cuenta: nadie más la puede tocar)
Lo que es a propósito lleva `-- trampa: ok` en la misma línea.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
BASES = ("src", "motor/Alfa")
OK = "trampa: ok"


# (1.7.2, 49: saltos con re en vez de mirar letra por letra; lo que sale es lo mismo)
_INTERESA = re.compile(r"--|\[=*\[|[\"']")
_LARGO = re.compile(r"\[(=*)\[")
_LARGO_COMENTADO = re.compile(r"--\[(=*)\[")
_FIN_TEXTO = {c: re.compile(r"(?:[^%s\\\n]|\\.)*" % c, re.S) for c in "\"'"}


def limpiar(texto: str) -> str:
    """El código sin comentarios ni textos (cada uno cambia por espacios, conservando los saltos de línea)."""
    out = []
    i, n = 0, len(texto)
    def blanco(s):
        return "".join("\n" if c == "\n" else " " for c in s)
    while i < n:
        m = _INTERESA.search(texto, i)
        if not m:
            break
        out.append(texto[i:m.start()])
        i = m.start()
        c = texto[i]
        if texto.startswith("--", i):
            m = _LARGO_COMENTADO.match(texto, i)
            if m:
                fin = texto.find("]" + m.group(1) + "]", i + len(m.group(0)))
                fin = n if fin < 0 else fin + len(m.group(1)) + 2
            else:
                fin = texto.find("\n", i)
                fin = n if fin < 0 else fin
            out.append(blanco(texto[i:fin]))
            i = fin
            continue
        m = _LARGO.match(texto, i)
        if m:
            fin = texto.find("]" + m.group(1) + "]", i + len(m.group(0)))
            fin = n if fin < 0 else fin + len(m.group(1)) + 2
            out.append('""' + blanco(texto[i + 2:fin]))
            i = fin
            continue
        j = _FIN_TEXTO[c].match(texto, i + 1).end()
        out.append('""' + blanco(texto[i + 2:j + 1]))
        i = j + 1
    out.append(texto[i:])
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


_SHOWUIPANEL = re.compile(r"(?<![\w.:])ShowUIPanel\s*\(")
_CIERRA_CHAT = re.compile(r"(?<![\w.:])(HideUIPanel|FCF_Close|FCF_ResetChatWindows|ResetChatWindows)\s*\(")
_ADDMESSAGE = re.compile(r":\s*AddMessage\s*\(")
SOLO_PESTANAS = "src/Alfa_Comodidades/Pestanas.lua"
SALIDA_UNICA = "motor/Alfa/Base/Varios.lua"
_REINICIA_TALENTOS = re.compile(r"(?<![\w.:])ConfirmTalentWipe\s*\(")
_ABRE = re.compile(r"\b(function|do|then|repeat|elseif)\b")
_CIERRA = re.compile(r"\b(end|until)\b")
_PALABRA = re.compile(r"\b(function|do|then|repeat|elseif|end|until)\b")
_FOR_PAIRS = re.compile(r"\bfor\b[^\n]*?\bin\s+(?:pairs\s*\(|next\s*,)")
_CEDE = re.compile(r"\b[cC]eder\s*[(,)]|\b(?:coroutine\.|co_)yield\s*\(|\bRespiro\s*\(|\bLlamarCediendo\s*\(")
_RESUME = re.compile(r"\b(?:coroutine\.|co_)resume\s*\([^()\n]*\)")  # (ahí `ceder` se entrega, no se llama)
_RECORRE = re.compile(r"\s*(\w+)\s*\)?\s*do\b")
_FUNCION = re.compile(r"\bfunction\b")


def _nacio_aqui(limpio: str, ini: int, nombre: str) -> bool:
    """¿`nombre` es una tabla local que nació ({...}) en la función donde está el bucle (que empieza en ini)?"""
    abiertos = []  # los bloques abiertos hasta el bucle: [(palabra, dónde)]
    salta = False
    for p in _PALABRA.finditer(limpio, 0, ini):
        w = p.group(1)
        if w == "elseif":
            salta = True
        elif w == "then" and salta:
            salta = False
        elif w in ("end", "until"):
            if abiertos:
                abiertos.pop()
        else:
            abiertos.append((w, p.start()))
    fn = max((d for w, d in abiertos if w == "function"), default=None)
    if fn is None:
        return False
    for m in re.finditer(r"\blocal\s+([\w\s,]+?)=([^\n]*)", limpio[fn:ini]):
        nombres = [x.strip() for x in m.group(1).split(",")]
        if nombre in nombres:
            valores, d, v = [], 0, ""
            for c in m.group(2):
                d += (c in "([{") - (c in ")]}")
                if c == "," and d == 0:
                    valores.append(v)
                    v = ""
                else:
                    v += c
            valores.append(v)
            i = nombres.index(nombre)
            if i < len(valores) and valores[i].strip().startswith("{"):
                return True
    return False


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
        if not _CEDE.search(_RESUME.sub("", limpio[do.end():fin])):
            continue
        sola = _RECORRE.match(limpio, m.end())
        if not (sola and _nacio_aqui(limpio, m.start(), sola.group(1))):
            out.append(limpio.count("\n", 0, m.start()) + 1)
    return out


ACEPTADAS = RAIZ / "tools" / "trampas.json"


def revisar() -> list[tuple]:
    """-> [(archivo, línea, clase, mensaje)]; clase: and | ShowUIPanel | pairs | cierraChat | AddMessage | ConfirmTalentWipe."""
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
                if base == "src" and _SHOWUIPANEL.search(linea):
                    hallazgos.append((rel, n, "ShowUIPanel", "ShowUIPanel desde Alfa (nunca: el juego bloquea lo que toca después)"))
                m = _CIERRA_CHAT.search(linea)
                if m and rel != SOLO_PESTANAS:
                    hallazgos.append((rel, n, "cierraChat", m.group(1) + " fuera de Pestanas.lua (en pelea se bloquea en silencio; el chat del jugador no se toca)"))
                if _ADDMESSAGE.search(linea) and rel != SALIDA_UNICA:
                    hallazgos.append((rel, n, "AddMessage", "AddMessage fuera de la salida única (usa N.Escribir o N.LineaChat)"))
                if _REINICIA_TALENTOS.search(linea):
                    hallazgos.append((rel, n, "ConfirmTalentWipe", "ConfirmTalentWipe desde Alfa (nunca: solo lleva al instructor con M.LlevarAReiniciar)"))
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


_PCALL_SUELTO = re.compile(r"(?:^|\bthen\b|\bdo\b|\belse\b|;|\bend\b)\s*pcall\(\s*([^,)]+)")
_API_JUEGO = re.compile(r"^(Set|Get|Show|Hide|Register|Unregister|Enable|Disable|Clear|Highlight|Click|Play|Stop|Start|Raise|"
                        r"Lower|Is|Can|Has|Load|Update|Request|Cancel|Close|Open|Toggle|Pickup|Use|Cast|Target|Accept|"
                        r"Decline|Select|Complete|Abandon|Add|Remove|Release|Retrieve|Send|Invite|Leave|Equip|Delete|"
                        r"Split|Sort|Buy|Sell|Repair|Take|Reset|Expand|Collapse|Confirm)")
_MAQUINARIA = ("N.AnotarError", "N.PasarError", "geterrorhandler", "h", "previo", "anotar", "anotadores[i]", "manejador")


def pcall_sueltos() -> list[tuple]:
    """1.5.6 (C2): los `pcall(...)` sueltos (nadie mira si falló) sobre una pieza de Alfa: su
    falla no deja rastro. -> [(archivo, línea, lo que llama)]. Solo informa (--pcall): el
    arreglo es N.Intentar("clave", fn, ...), que anota la falla en silencio en /alfa errores.
    Lo que envuelve una función del juego que puede no existir sigue con pcall."""
    out = []
    for base in BASES:
        carpeta = RAIZ / base
        if not carpeta.is_dir():
            continue
        for ruta in sorted(carpeta.rglob("*.lua")):
            rel = ruta.relative_to(RAIZ).as_posix()
            if "/Idiomas/" in rel or rel.startswith(("src/Alfa_Datos", "src/Alfa_Guias", "src/Alfa_Senderos", "src/Alfa_Viajes")):
                continue
            for n, linea in enumerate(ruta.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                if linea.lstrip().startswith("--") or OK in linea:
                    continue
                for m in _PCALL_SUELTO.finditer(linea):
                    fn = m.group(1).strip()
                    ultimo = fn.split(".")[-1].split(":")[-1]
                    if fn in _MAQUINARIA or fn.startswith(("C_", "_G", "Enum", "Settings", "GameTooltip", "UIParent")) or ".C_" in fn:
                        continue
                    if ("." in fn or ":" in fn) and _API_JUEGO.match(ultimo) and not fn.startswith(("N.", "K.", "M.", "Alfa")):
                        continue
                    if "." not in fn and ":" not in fn and fn[:1].isupper() and not fn.startswith("Alfa"):
                        continue  # una función global del juego (PlaySound, SetCVar...)
                    out.append((rel, n, fn))
    return out


def main() -> int:
    import json
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--pcall" in sys.argv:
        lista = pcall_sueltos()
        for rel, n, fn in lista:
            print("PCALL SUELTO", f"{rel}:{n}: {fn}")
        print(f"PCALL: {len(lista)} pcall sueltos sobre piezas de Alfa (cámbialos por N.Intentar)")
        return 0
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
