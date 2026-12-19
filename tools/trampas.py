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
  * (1.7.8) usar un valor ANTES de preguntar si es secreto: en la misma función, `x ~= ""`, `x == y`,
                                     `x < 3`, `#x`, `x:find(`, `t[x]` o `string.lower(x)` y después
                                     `N.Secreto(x)` / `issecretvalue(x)` / `N.Leer(x)`. En el juego el uso
                                     truena antes de llegar a la pregunta («attempt to compare local 's'
                                     (a secret string value...)», DatosPropios.lua:3646, en una mazmorra).
                                     El secreto va primero: `if N.Secreto(x) then ... end` y luego lo demás.
                                     También `N.LeerNumero(x) or tonumber(x)` y `N.Leer(x) or x`: con un
                                     secreto la lectura da nil y el «or» devuelve el secreto.
                                     (`python -I tools/trampas.py --secretos` enseña solo éstas)
  * (1.7.8, guardianes) `pcall(x.SetPassThroughButtons, ...)` o `pcall(x.SetPropagateKeyboardInput / ...MouseClicks /
                                     ...MouseMotion, ...)` en una función que no mira si estás en pelea
                                     (InCombatLockdown, enCombate, N.FueraDeCombate...): en pelea el juego los
                                     bloquea en CUALQUIER marco y el pcall no lo evita (lección 1.7.0); dentro de
                                     un PLAYER_REGEN_DISABLED (antes del candado) sí se puede
Lo que es a propósito lleva `-- trampa: ok` en la misma línea.

1.7.8 (guardianes, ficha 8): lo suelto, con trinquete (como tools/sin_polestar.py). Tres cuentas en src/ y
motor/Alfa/: `C_Timer.After/NewTimer/NewTicker` fuera de Base/Tiempos.lua y Nucleo/Reloj.lua (sin protección
ni medida: un error sale como ventana roja cada vez; usa N.Despues / N.Una / N.Cada), los pcall sueltos
(--pcall) y `geterrorhandler()(` a mano (usa N.Error, que anota y no repite). Sus marcas viven en
tools/trampas.json («_sueltos»): tools/prueba.py falla si una sube (línea SUELTOS); `--aceptar` solo las baja.
  python -I tools/trampas.py --sueltos         las tres cuentas, contra su marca, y dónde están
  python -I tools/trampas.py --sueltos --bajar las marcas de lo suelto a lo de hoy (solo bajan; no acepta trampas)
1.7.9 (25): una cuarta cuenta, «scripts»: `SetScript/HookScript("OnUpdate"|"OnEvent", fn)` propio sin N.Medir (sin
medir: su tirón sale sin causa). Se pone con N.Script(marco, "OnUpdate", fn) o se envuelve con N.Medir(fn); quitarlo
(`, nil)`) no cuenta.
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


# ---------------------------------------------------------------------------
# 1.7.8: usar antes de preguntar si es secreto
# ---------------------------------------------------------------------------
# Las preguntas: N.Secreto(x), issecretvalue(x), esSecreto(x), secreto(x), M.Secreto(x), U.Secreto(x)...,
# y las lecturas que ya preguntan: N.Leer(x), N.LeerNumero(x), U.Leer(x), M.Leer(x).
_VAR = r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*"
# (solo N.Leer y U.Leer: M.Leer de Vista lee una CVar y Ci.Leer de Cita lee un comando)
_PREGUNTA = re.compile(r"(?<![\w.:])(?:(?:[A-Za-z_]\w*\.)?Secreto|[NU]\.(?:LeerNumero|Leer)|issecretvalue|esSecreto|secreto)"
                       r"\s*\(\s*(" + _VAR + r")\s*[,)]")
_BLOQUE = re.compile(r"\b(function|do|then|repeat|elseif|end|until)\b")


def _funciones(limpio: str) -> list[tuple[int, int]]:
    """[(inicio, fin)] de cada `function ... end` (para saber dentro de qué función está algo)."""
    pila, out, salta = [], [], False
    for p in _BLOQUE.finditer(limpio):
        w = p.group(1)
        if w == "elseif":
            salta = True
        elif w == "then" and salta:
            salta = False
        elif w in ("end", "until"):
            if pila:
                tipo, ini = pila.pop()
                if tipo == "function":
                    out.append((ini, p.end()))
        else:
            pila.append((w, p.start()))
    return out


def _usos(var: str) -> list[re.Pattern]:
    v = re.escape(var)
    antes, despues = r"(?<![\w.:#])", r"(?![\w.\[(:])"
    # (con nil sí se puede: tipos distintos, el juego no compara; `x == nil or N.Secreto(x)` vale)
    return [
        re.compile(antes + v + r"\s*(?:==|~=|<=|>=|<(?!=)|>(?!=))(?!\s*nil\b)"),     # x ~= "", x < 3
        re.compile(r"(?<!\bnil)(?<!\bnil )(?:==|~=|<=|>=|<|>)\s*" + v + despues),     # "" ~= x
        re.compile(r"#\s*" + v + despues),                                             # #x
        re.compile(antes + v + r"\s*:\s*\w+\s*\("),                                    # x:find(
        re.compile(r"\[\s*" + v + r"\s*\]"),                                           # t[x]
        re.compile(r"(?<![\w.:])(?:string\.(?:find|match|gmatch|gsub|sub|len|lower|upper|byte|rep)|strlower|strupper|"
                   r"strfind|strmatch|strsub|strlen)\s*\(\s*" + v + despues),          # string.lower(x)
    ]


def _asignacion(var: str) -> re.Pattern:
    v = re.escape(var)
    return re.compile(r"(?<![\w.:])" + v + r"\s*=(?!=)|\blocal\s+[\w\s,]*?(?<![\w.])" + v + r"\b[\w\s,]*=(?!=)|"
                      r"\bfor\s+[\w\s,]*?(?<![\w.])" + v + r"\b[\w\s,]*(?:=|\bin\b)")


# (1.7.8) `N.LeerNumero(x) or tonumber(x)` / `N.Leer(x) or x`: con un secreto la lectura da nil y el «or»
# devuelve el secreto (tonumber de un número secreto es el mismo secreto). MapaDentro.lua:839 tronó así en el
# banco con ENCOUNTER_START en secreto.
_LEER_OR = re.compile(r"(?<![\w.:])(?:\w+\.)?(?:Leer|LeerNumero|Legible)\s*\(\s*(" + _VAR + r")\s*\)\s*or\s+(?:tonumber\s*\(\s*)?(\1)(?![\w.\[(:])")


_SIN_LETRAS = re.compile(r"[^\n]")


def usa_antes_de_preguntar(limpio: str) -> list[tuple[int, str]]:
    """[(línea, variable)] donde un valor se usa (compara, mide, indexa, sirve de llave) en la misma función
    ANTES de la primera pregunta por su secreto. Cuenta desde la última vez que se le dio valor."""
    funciones = _funciones(limpio)
    out, vistos = [], set()
    for m in _PREGUNTA.finditer(limpio):
        var, p = m.group(1), m.start()
        dentro = [f for f in funciones if f[0] <= p < f[1]]
        ini = max((f[0] for f in dentro), default=0)
        # (las funciones de adentro no son de ésta: se tapan)
        partes, pos = [], ini
        for a, b in sorted(f for f in funciones if ini < f[0] < p):
            if a < pos:
                continue  # (una de adentro de otra de adentro: ya tapada)
            fin = min(b, p)
            partes.append(limpio[pos:a])
            partes.append(_SIN_LETRAS.sub(" ", limpio[a:fin]))
            pos = fin
        partes.append(limpio[pos:p])
        trozo = "".join(partes)
        # desde la última vez que se le dio valor (o desde los parámetros)
        desde = 0
        for a in _asignacion(var).finditer(trozo):
            desde = a.end()
        resto = trozo[desde:]
        # ¿ya se preguntó antes (desde ese valor)? entonces esta pregunta no es la primera
        if any(q.group(1) == var for q in _PREGUNTA.finditer(resto)):
            continue
        for u in _usos(var):
            x = u.search(resto)
            if x:
                linea = limpio.count("\n", 0, ini + desde + x.start()) + 1
                if (linea, var) not in vistos:
                    vistos.add((linea, var))
                    out.append((linea, var))
                break
    return out


_PREGUNTA_SOLA = r"(?:(?:[A-Za-z_]\w*\.)?Secreto|issecretvalue|esSecreto|secreto)"


def _fin_pregunta(s: str, i: int) -> int | None:
    """Desde i, una pregunta: [not ](...) o [not ]S(...). -> dónde termina, o None."""
    j = i + 4 if s.startswith("not ", i) else i
    if j < len(s) and s[j] == "(":
        k0 = j
    else:
        m = re.match(_PREGUNTA_SOLA + r"\s*\(", s[j:])
        if not m:
            return None
        k0 = j + m.end() - 1
    d = 0
    for k in range(k0, len(s)):
        d += (s[k] == "(") - (s[k] == ")")
        if d == 0:
            return k + 1
    return None


def arreglar_linea(ruta: pathlib.Path, n: int) -> str | None:
    """(1.7.8) `X ~= "" and not S(X)` -> `not S(X) and X ~= ""` (y con «or» / `== ""`) en la línea n.
    -> la línea nueva, o None si no tiene esa forma (entonces va a mano). Conserva los finales de línea."""
    datos = ruta.read_bytes().decode("utf-8")
    lineas = datos.split("\n")
    linea = lineas[n - 1]
    for m in re.finditer(r"(?<![\w.:])(" + _VAR + r")\s*(==|~=)\s*\"\"\s+(and|or)\s+", linea):
        var, sep = m.group(1), m.group(3)
        fin = _fin_pregunta(linea, m.end())
        if not fin:
            continue
        pregunta = linea[m.end():fin]
        if not re.search(r"\(\s*" + re.escape(var) + r"\s*\)", pregunta):
            continue
        uso = linea[m.start():m.end()].rstrip()[:-len(sep)].rstrip()
        lineas[n - 1] = linea[:m.start()] + pregunta + " " + sep + " " + uso + linea[fin:]
        ruta.write_bytes("\n".join(lineas).encode("utf-8"))
        return lineas[n - 1].strip()
    return None


# 1.7.8 (guardianes): propagar el ratón o el teclado con pcall «por si acaso»
_PROPAGA_PCALL = re.compile(r"\bpcall\s*\(\s*[\w.:]+[.:](SetPassThroughButtons|SetPropagateKeyboardInput|SetPropagateMouseClicks|"
                            r"SetPropagateMouseMotion)\b")
_MIRA_PELEA = re.compile(r"InCombatLockdown|[Ee]nCombate|[Ee]nPelea|FueraDeCombate|PLAYER_REGEN_DISABLED|Protegid")


def propaga_sin_mirar(limpio: str, crudo: str) -> list[tuple[int, str]]:
    """[(línea, función del juego)]: un pcall de SetPassThroughButtons / SetPropagate* en una función que no mira
    si estás en pelea (ni lo registra en PLAYER_REGEN_DISABLED, donde aún se puede)."""
    out = []
    funciones = _funciones(limpio)
    lineas = crudo.splitlines()
    for m in _PROPAGA_PCALL.finditer(limpio):
        p = m.start()
        dentro = [f for f in funciones if f[0] <= p < f[1]]
        ini, fin = (max(dentro, key=lambda f: f[0]) if dentro else (0, len(limpio)))
        n = limpio.count("\n", 0, p) + 1
        # la función y (por un SetScript("OnEvent") de PLAYER_REGEN_DISABLED) las 6 líneas de antes, en crudo
        desde = max(0, limpio.count("\n", 0, ini) - 6)
        hasta = limpio.count("\n", 0, fin) + 1
        # (de las 6 líneas de antes solo cuenta PLAYER_REGEN_DISABLED: un InCombatLockdown de la función vecina no la cubre)
        if not _MIRA_PELEA.search(limpio[ini:fin]) and "PLAYER_REGEN_DISABLED" not in "\n".join(lineas[desde:hasta]):
            out.append((n, m.group(1)))
    return out


ACEPTADAS = RAIZ / "tools" / "trampas.json"


_REENVIO = re.compile(r"\bfunction\s+(\w+)\.(\w+)\s*\([^)]*\)\s*return\s+(\w+)\.(\w+)\s*\([^)]*\)\s*end\b")


def se_llama_sola(limpio: str) -> list[tuple[int, str]]:
    """1.7.9: `local V = O` y luego `function V.Puerta(...) return O.Puerta(...) end`: V ES O, así que se llama a sí misma
    y el juego se congela al usarla (Options.lua lo tuvo; abrir la ventana no terminaba nunca)."""
    out = []
    for m in _REENVIO.finditer(limpio):
        a, fa, b, fb = m.groups()
        if fa != fb:
            continue
        alias = [x for x in re.finditer(r"\blocal\s+%s\s*=\s*([\w.]+)[ \t]*(?=\n|;|$)" % re.escape(a), limpio[:m.start()])]
        if a == b or (alias and alias[-1].group(1) == b):
            out.append((limpio.count("\n", 0, m.start()) + 1, f"{a}.{fa}"))
    return out


def revisar() -> list[tuple]:
    """-> [(archivo, línea, clase, mensaje)]; clase: and | ShowUIPanel | pairs | cierraChat | AddMessage | ConfirmTalentWipe | secreto | propagar | sola."""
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
                m = _LEER_OR.search(linea)
                # (dentro de otra lectura, `N.LeerNumero(Cp.Legible and Cp.Legible(x) or x)`, el secreto no sale)
                if m and not re.search(r"(?:Leer|LeerNumero)\s*\([^()]*$", linea[:m.start()]):
                    hallazgos.append((rel, n, "secreto", f"«Leer({m.group(1)}) or {m.group(1)}» devuelve el secreto cuando la "
                                                         "lectura lo calla (usa solo N.LeerNumero / N.Leer)"))
            for n, x in se_llama_sola(limpio):
                if not ok(n):
                    hallazgos.append((rel, n, "sola", f"«{x}» se llama a sí misma para siempre (los dos nombres son la misma tabla)"))
            for n in bucles_que_ceden(limpio):
                if not ok(n):
                    hallazgos.append((rel, n, "pairs", "pairs() en un bucle que cede (saca la lista de claves antes)"))
            for n, fn in propaga_sin_mirar(limpio, crudo):
                if not ok(n):
                    hallazgos.append((rel, n, "propagar", f"pcall({fn}) sin mirar si estás en pelea: en pelea el juego lo "
                                                          "bloquea igual (el pcall no lo evita); antes, InCombatLockdown "
                                                          "o N.FueraDeCombate"))
            for n, var in usa_antes_de_preguntar(limpio):
                if not ok(n):
                    hallazgos.append((rel, n, "secreto", f"«{var}» se usa antes de preguntar si es secreto "
                                                         "(en el juego truena ahí: el secreto va primero)"))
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


# ---------------------------------------------------------------------------
# 1.7.8 (guardianes, ficha 8): lo suelto, con trinquete
# ---------------------------------------------------------------------------
_TEMPORIZADOR = re.compile(r"\bC_Timer\s*\.\s*(After|NewTimer|NewTicker)\s*\(")
_ERROR_A_MANO = re.compile(r"\bgeterrorhandler\s*\(\s*\)\s*\(")
# Los que SON la maquinaria (lo protegido y medido de Alfa: N.Despues, N.Una, N.Cada...).
_SUELTOS_CASA = {"temporizadores": ("motor/Alfa/Base/Tiempos.lua", "src/Alfa_Nucleo/Reloj.lua"),
                 "errores": ("motor/Alfa/Base/Base.lua", "src/Alfa_Nucleo/Errores.lua"),
                 # 1.7.9 (25): el marco de eventos y el del reloj ya se miden por dentro
                 "scripts": ("motor/Alfa/Base/Eventos.lua", "src/Alfa_Nucleo/Reloj.lua")}
# 1.7.9 (25): un OnUpdate u OnEvent propio que no pasa por los embudos medidos (N.Evento, N.Cada, N.Despues): un
# tirón suyo salía sin causa (4 de 13 en la 1.7.8). Se envuelve con N.Medir(fn) o se pone con N.Script(marco, ...).
# (Se mira la línea cruda: limpiar() borra los textos, y "OnUpdate" es un texto. Una función ya envuelta y guardada
# se llama «...Medido»: `f:SetScript("OnUpdate", trabajarMedido)` no cuenta.)
_SCRIPT_SUELTO = re.compile(r"[:.](?:SetScript|HookScript)\(\s*[\"']On(?:Update|Event)[\"']\s*,(?!\s*nil\b)(?!\s*[NB]\.Medir\b)(?!\s*[\w.]*Medid[oa]\b)")


_ULTIMO_ERROR = re.compile(r"\.ultimoError\s*=[^=]")
_GUARDA_ERROR = re.compile(r"\b(?:B|N|AlfaBase|AlfaNucleo)\.(?:Error|Intentar|AnotarError|AnotarSilencio)\(")


def sueltos() -> dict[str, list[tuple[str, int]]]:
    """-> {"temporizadores": [(archivo, línea)], "pcall": [...], "errores": [...]} en src/ y motor/Alfa/."""
    out = {"temporizadores": [], "pcall": [], "errores": [], "scripts": [], "escondidos": []}
    for base in BASES:
        carpeta = RAIZ / base
        if not carpeta.is_dir():
            continue
        for ruta in sorted(carpeta.rglob("*.lua")):
            rel = ruta.relative_to(RAIZ).as_posix()
            if "/Idiomas/" in rel or rel.startswith(("src/Alfa_Datos", "src/Alfa_Guias", "src/Alfa_Senderos", "src/Alfa_Viajes")):
                continue
            crudo = ruta.read_text(encoding="utf-8", errors="replace")
            crudas = crudo.splitlines()
            for n, linea in enumerate(limpiar(crudo).splitlines(), 1):
                if n <= len(crudas) and OK in crudas[n - 1]:
                    continue
                if _TEMPORIZADOR.search(linea) and rel not in _SUELTOS_CASA["temporizadores"]:
                    out["temporizadores"] += [(rel, n)] * len(_TEMPORIZADOR.findall(linea))
                if _ERROR_A_MANO.search(linea) and rel not in _SUELTOS_CASA["errores"]:
                    out["errores"] += [(rel, n)] * len(_ERROR_A_MANO.findall(linea))
                cruda = crudas[n - 1] if n <= len(crudas) else ""
                if rel not in _SUELTOS_CASA["scripts"] and not cruda.lstrip().startswith("--"):
                    out["scripts"] += [(rel, n)] * len(_SCRIPT_SUELTO.findall(cruda.split("--")[0]))
    out["pcall"] = [(rel, n) for rel, n, _ in pcall_sueltos()]
    return out


def marcas_sueltos() -> dict[str, int]:
    import json
    if not ACEPTADAS.exists():
        return {}
    d = json.loads(ACEPTADAS.read_text(encoding="utf-8")).get("_sueltos") or {}
    return {k: int(v) for k, v in d.items() if not k.startswith("_")}


def sueltos_para_prueba() -> tuple[list[str], bool]:
    """-> (líneas para tools/prueba.py, ¿alguna cuenta pasa de su marca?)."""
    s, marcas = sueltos(), marcas_sueltos()
    lineas, malo = [], False
    for k in ("temporizadores", "pcall", "errores", "scripts", "escondidos"):
        n, tope = len(s[k]), marcas.get(k)
        if tope is None:
            lineas.append(f"SUELTOS: {k} {n} (sin marca en tools/trampas.json: python -I tools/trampas.py --aceptar)")
            malo = True
        elif n > tope:
            lineas.append(f"SUELTOS: {k} {n}, su marca es {tope}: uno nuevo (usa N.Despues / N.Intentar / N.Error / N.Medir)")
            # dónde: los archivos con más de lo que había (sin saber cuál es el nuevo, todos los de ese archivo)
            por = {}
            for rel, linea in s[k]:
                por.setdefault(rel, []).append(linea)
            for rel, ls in sorted(por.items(), key=lambda x: -len(x[1]))[:8]:
                lineas.append(f"   {rel}: {len(ls)} (líneas {', '.join(map(str, ls[:6]))})")
            malo = True
        else:
            lineas.append(f"SUELTOS: {k} {n} (marca {tope})")
    return lineas, malo


def main() -> int:
    import json
    if "--sueltos" in sys.argv:
        sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
        s = sueltos()
        for k, l in s.items():
            por = {}
            for rel, n in l:
                por.setdefault(rel, []).append(n)
            print(f"== {k}: {len(l)}")
            for rel, ls in sorted(por.items(), key=lambda x: -len(x[1])):
                print(f"   {rel}: {len(ls)} (líneas {', '.join(map(str, ls))})")
        if "--bajar" in sys.argv:
            d = json.loads(ACEPTADAS.read_text(encoding="utf-8")) if ACEPTADAS.exists() else {}
            viejas = marcas_sueltos()
            m = d.setdefault("_sueltos", {"_leeme": "Marcas de lo suelto (temporizadores C_Timer, pcall sueltos, geterrorhandler()( "
                                                    "a mano): tools/prueba.py falla si una sube; --aceptar solo las baja."})
            for k, v in s.items():
                m[k] = min(len(v), viejas.get(k, len(v)))
            ACEPTADAS.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
        lineas, malo = sueltos_para_prueba()
        for x in lineas:
            print(x)
        return 1 if malo else 0
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--pcall" in sys.argv:
        lista = pcall_sueltos()
        for rel, n, fn in lista:
            print("PCALL SUELTO", f"{rel}:{n}: {fn}")
        print(f"PCALL: {len(lista)} pcall sueltos sobre piezas de Alfa (cámbialos por N.Intentar)")
        return 0
    h = revisar()
    if "--secretos" in sys.argv:
        s = [x for x in h if x[2] == "secreto"]
        if "--arreglar" in sys.argv:
            # solo los archivos nombrados (o todos con --todos): cada uno lo cuida su área
            nombrados = [a.replace("\\", "/") for a in sys.argv[1:] if not a.startswith("--")]
            quedan = []
            for rel, n, clase, msg in s:
                if "--todos" in sys.argv or any(rel.endswith(x) for x in nombrados):
                    hecho = arreglar_linea(RAIZ / rel, n)
                    print("ARREGLADO" if hecho else "A MANO", f"{rel}:{n}: {hecho or msg}")
                    if not hecho:
                        quedan.append(rel)
            return 1 if quedan else 0
        for rel, n, _, msg in s:
            print("SECRETO", f"{rel}:{n}: {msg}")
        print(f"SECRETOS: {len(s)} usos antes de preguntar si es secreto")
        return 1 if s else 0
    if "--aceptar" in sys.argv:
        d = {"_leeme": "Trampas que ya estaban (tools/trampas.py --aceptar): se arreglan con calma; una nueva hace fallar tools/prueba.py."}
        d.update(_cuenta(h))
        # 1.7.8 (ficha 8): las marcas de lo suelto solo bajan (para subir una, a mano y con su razón en «_razon»)
        viejas, s = marcas_sueltos(), sueltos()
        nuevas_m = {k: min(len(v), viejas.get(k, len(v))) for k, v in s.items()}
        anterior = json.loads(ACEPTADAS.read_text(encoding="utf-8")).get("_sueltos", {}) if ACEPTADAS.exists() else {}
        d["_sueltos"] = {"_leeme": "Marcas de lo suelto (temporizadores C_Timer, pcall sueltos, geterrorhandler()( a mano): "
                                   "tools/prueba.py falla si una sube; --aceptar solo las baja.",
                         **({"_razon": anterior["_razon"]} if "_razon" in anterior else {}), **nuevas_m}
        ACEPTADAS.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
        print(f"TRAMPAS: {len(h)} aceptadas en {ACEPTADAS.relative_to(RAIZ).as_posix()}")
        return 0
    for rel, n, _, msg in h:
        print("TRAMPA", f"{rel}:{n}: {msg}")
    malas, viejas = nuevas(h)
    print(f"TRAMPAS: {len(h)} ({viejas} aceptadas de antes, {len(malas)} nuevas)")
    return 1 if malas else 0


if __name__ == "__main__":
    sys.exit(main())
