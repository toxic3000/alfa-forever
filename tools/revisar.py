"""Revision automatica de dist/ sin abrir el juego.

Uso:  .venv/Scripts/python -I tools/revisar.py [carpeta ...]

1. Sintaxis: compila cada .lua con Lua 5.1, la misma version que usa WoW.
2. Manifiestos: cada archivo que nombra un .toc o un .xml existe, y cada
   dependencia (## Dependencies / RequiredDeps) es una carpeta de dist/.
3. Nombre viejo: avisa si queda "Polestar" en el codigo de los modulos propios.
4. Texturas nombradas con un texto fijo que no existen (tools/texturas.py, 1.4.0).
5. Globales por accidente: escritos sin local o leidos sin existir (tools/globales.py, 1.4.0).
Sale con codigo 1 si encuentra errores.
"""
import os
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sitio import sitio  # noqa: E402  (1.9.1: también en un worktree sin .venv)
sys.path.insert(0, str(sitio(pathlib.Path(__file__).resolve().parent.parent)))
import lupa.lua51 as lua51  # noqa: E402

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import renombrar  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parent.parent
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
_lua = lua51.LuaRuntime(unpack_returned_tuples=True)
_compilar = _lua.eval("function(src, name) local f, e = loadstring(src, name) return e end")


def sintaxis(archivo: pathlib.Path) -> str | None:
    datos = archivo.read_bytes()
    if datos.startswith(b"\xef\xbb\xbf"):
        datos = datos[3:]
    error = _compilar(datos, "@" + str(archivo.relative_to(DIST)))
    return None if error is None else str(error)


def archivos_xml(xml: pathlib.Path, errores: list, vistos: set) -> None:
    if xml in vistos:
        return
    vistos.add(xml)
    texto = xml.read_bytes().decode("latin-1")
    texto = re.sub(r"<!--.*?-->", "", texto, flags=re.S)
    for ruta in re.findall(r'<(?:Script|Include)\s+file="([^"]+)"', texto):
        destino = xml.parent / ruta.replace("\\", "/")
        if not destino.exists():
            errores.append(f"{xml.relative_to(DIST)} nombra {ruta}, que no existe")
        elif destino.suffix.lower() == ".xml":
            archivos_xml(destino, errores, vistos)


def manifiesto(toc: pathlib.Path, errores: list) -> None:
    carpeta = toc.parent
    texto = toc.read_bytes().decode("latin-1")
    vistos: set = set()
    for linea in texto.replace("\r\n", "\n").split("\n"):  # no splitlines(): ver build.py
        l = linea.strip()
        m = re.match(r"##\s*(Dependencies|RequiredDeps|Dep\w*)\s*:\s*(.*)", l)
        if m:
            for dep in [d.strip() for d in m.group(2).split(",") if d.strip()]:
                if not (DIST / dep).is_dir():
                    errores.append(f"{toc.relative_to(DIST)} depende de {dep}, que no esta en dist/")
            continue
        if not l or l.startswith("#"):
            continue
        destino = carpeta / l.replace("\\", "/")
        if not destino.exists():
            errores.append(f"{toc.relative_to(DIST)} nombra {l}, que no existe")
        elif destino.suffix.lower() == ".xml":
            archivos_xml(destino, errores, vistos)


_ASIGNA_VARIOS = re.compile(r"^\s*(?:local\s+)?([\w.\[\]\"']+(?:\s*,\s*[\w.\[\]\"']+)+)\s*=(?!=)\s*(.+)$")
_Y_O = re.compile(r"(?<![\w.])(?:and|or)(?![\w])")


def _nivel_cero(expr: str) -> list:
    """Parte una expresión por sus comas de nivel 0 (fuera de paréntesis, llaves y corchetes)."""
    out, nivel, actual = [], 0, []
    for c in expr:
        if c in "([{":
            nivel += 1
        elif c in ")]}":
            nivel -= 1
        if c == "," and nivel == 0:
            out.append("".join(actual))
            actual = []
        else:
            actual.append(c)
    out.append("".join(actual))
    return out


def _sin_parentesis(expr: str) -> str:
    """La expresión con lo de adentro de cada paréntesis, llave o corchete vaciado."""
    out, nivel = [], 0
    for c in expr:
        if c in "([{":
            if nivel == 0:
                out.append(c)
            nivel += 1
        elif c in ")]}":
            nivel -= 1
            if nivel == 0:
                out.append(c)
        elif nivel == 0:
            out.append(c)
    return "".join(out)


def truncados(raices=None) -> list:
    """1.4.5 (mejora 30): «local a, b = X and f(...)» (o «f() or g()») deja en b
    siempre nil: un «and»/«or» corta los valores de f a uno solo. Salió 4 veces
    en la 1.4.3. Se usa «if X then a, b = f() end». Revisa src/ y motor/ (lo
    propio; Polestar no). Una línea que de verdad lo quiere lleva «-- revisar: ok».
    -> ["src/Alfa_X/Archivo.lua:12: local a, b = X and f()"]"""
    out = []
    for base in raices or (RAIZ / "src", RAIZ / "motor"):
        for ruta in sorted(base.rglob("*.lua")):
            texto = ruta.read_bytes().decode("utf-8", "replace").replace("\r\n", "\n")
            crudas = texto.split("\n")
            codigo = "".join(("\n" * t.count("\n")) if tipo == "comentario" else
                             ('""' + "\n" * t.count("\n")) if tipo == "texto" else t
                             for tipo, t in renombrar.trozos_lua(texto)).split("\n")
            i = 0
            while i < len(codigo):
                linea = codigo[i]
                m = _ASIGNA_VARIOS.match(linea)
                n_linea = i
                i += 1
                if not m or "revisar: ok" in crudas[n_linea]:
                    continue
                expr = m.group(2)
                # la expresión sigue en las líneas de abajo mientras haya paréntesis abiertos
                extra = 0
                while expr.count("(") + expr.count("{") > expr.count(")") + expr.count("}") and extra < 12 and i < len(codigo):
                    expr += " " + codigo[i]
                    i += 1
                    extra += 1
                expr = re.split(r"\s(?:then|do)\s|;", expr)[0]
                partes = _nivel_cero(expr.strip())
                if len(partes) != 1:
                    continue
                plano = _sin_parentesis(partes[0])
                if not _Y_O.search(plano) or "function" in plano:
                    continue
                # truncado solo si lo que puede quedar es una llamada (algo que devuelve varios)
                ultimo = _Y_O.split(plano)
                if not any(re.search(r"[\w\])]\s*\(\)\s*$|[\w\])]\s*\(\)\s*[.:]", p.strip()) or p.strip().endswith("()")
                           for p in ultimo):
                    continue
                rel = ruta.relative_to(RAIZ).as_posix() if ruta.is_relative_to(RAIZ) else str(ruta)
                out.append(f"{rel}:{n_linea + 1}: {crudas[n_linea].strip()[:120]}")
    return out


def _codigo_sin_comentarios(ruta: pathlib.Path) -> str:
    texto = ruta.read_bytes().decode("utf-8", "replace").replace("\r\n", "\n")
    return "".join(("\n" * t.count("\n")) if tipo == "comentario" else t for tipo, t in renombrar.trozos_lua(texto))


_CLAVE_L = re.compile(r'\bL\s*\[\s*"((?:[^"\\\n]|\\.)*)"\s*\]')
# 1.4.7 (U31): palabras de programador en lo que lee el jugador.
_TECNICAS = re.compile(r"\bCodex\b|\bLua\b|/reload\b")
# Textos que la dicen a propósito (se agregan aquí con su razón; el coordinador
# arregla los demás). Clave en español, tal cual.
TECNICAS_OK: set = set()


def textos_tecnicos(raices=None) -> list:
    """1.4.7 (U31): claves L["..."] que dicen «Codex», «Lua» o «/reload». Solo avisa."""
    out = []
    for base in raices or (RAIZ / "src", RAIZ / "motor" / "Alfa"):
        for ruta in sorted(base.rglob("*.lua")):
            if ruta.parent.name == "Idiomas":
                continue
            codigo = _codigo_sin_comentarios(ruta)
            for m in _CLAVE_L.finditer(codigo):
                clave = m.group(1)
                if clave in TECNICAS_OK or not _TECNICAS.search(clave):
                    continue
                n = codigo.count("\n", 0, m.start()) + 1
                out.append(f"{ruta.relative_to(RAIZ).as_posix()}:{n}: «{clave[:100]}»")
    return out


# 1.4.7 (U75): un aviso o un vacío que manda a otro lado («Préndelo en…»,
# «Ve a…», «Escribe /alfa…») debe llevar el botón que lo hace por ti. Se mira
# la tabla donde va el texto (o las líneas de alrededor): sin accion,
# acciones, boton, arreglo ni alClic, se avisa. No cuentan lo que sale en el
# chat (N.Imprimir), las respuestas de Lya (respuesta =) ni los pasos de
# «Confirmar en el juego» («1. ...»).
_MANDA = re.compile(r"Préndel[oa]s?\s+(?:en|abajo)\b|Actíval[oa]s?\s+en\b|(?:^|[\s«(])Ve\s+a\s+(?!ver\b)|Escribe\s+/alfa")
_CON_BOTON = re.compile(r"\b(accion|acciones|accion2|boton|botones|arreglo|alClic|onClick)\s*=")
_NO_AVISO = re.compile(r"(?:N\.Imprimir|N\.Escribir|print|respuesta\s*=|pregunta\s*=)\s*\(?\s*[^\n]{0,40}$")
_NL = "\n"


def _tabla_alrededor(codigo: str, pos: int) -> str | None:
    """La tabla { ... } que encierra pos (None si no hay una a menos de 40 líneas)."""
    nivel, i = 0, pos
    while i > 0:
        i -= 1
        c = codigo[i]
        if c == "}":
            nivel += 1
        elif c == "{":
            if nivel == 0:
                break
            nivel -= 1
        if codigo.count(_NL, i, pos) > 40:
            return None
    else:
        return None
    nivel, j = 0, i
    while j < len(codigo):
        c = codigo[j]
        if c == "{":
            nivel += 1
        elif c == "}":
            nivel -= 1
            if nivel == 0:
                return codigo[i:j + 1]
        j += 1
    return codigo[i:]


def mandan_sin_boton(raices=None) -> list:
    """1.4.7 (U75): avisos y vacíos que mandan a otro lado sin botón. Solo avisa."""
    out = []
    for base in raices or (RAIZ / "src", RAIZ / "motor" / "Alfa"):
        for ruta in sorted(base.rglob("*.lua")):
            if ruta.parent.name == "Idiomas" or ruta.name.startswith("Textos"):
                continue
            codigo = _codigo_sin_comentarios(ruta)
            if not _MANDA.search(codigo):
                continue
            for c in _CLAVE_L.finditer(codigo):
                clave = c.group(1)
                if not _MANDA.search(clave) or re.match(r"\d+\.\s", clave):
                    continue
                antes = codigo[max(0, codigo.rfind(_NL, 0, c.start()) + 1):c.start()]
                if _NO_AVISO.search(antes):
                    continue
                tabla = _tabla_alrededor(codigo, c.start())
                if tabla is None:
                    a = codigo.rfind(_NL, 0, max(0, c.start() - 400))
                    tabla = codigo[max(0, a):c.end() + 400]
                if _CON_BOTON.search(tabla):
                    continue
                n = codigo.count(_NL, 0, c.start()) + 1
                out.append(f"{ruta.relative_to(RAIZ).as_posix()}:{n}: «{clave[:100]}»")
    return out


def caracteres_raros(raices=None) -> list:
    """1.7.0: caracteres de control o rotos en código y textos (en el juego salen como cuadritos).

    Un «·» guardado con otra codificación quedó como dos caracteres invisibles en DeDonde.lua y
    nada lo veía: salió al mirar una captura. Los textos no deben traer ninguno; tab y salto sí.
    """
    malos = []
    raro = re.compile("[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f\ufffd]")
    for base in raices or (RAIZ / "src", RAIZ / "motor" / "Alfa", RAIZ / "textos"):
        for ruta in sorted(base.rglob("*")):
            if ruta.suffix not in (".lua", ".xml", ".toc", ".json") or not ruta.is_file():
                continue
            try:
                texto = ruta.read_bytes().decode("utf-8")
            except UnicodeDecodeError as e:
                malos.append(f"{ruta.name}: no es UTF-8 ({e.reason})")
                continue
            m = raro.search(texto)
            if m:
                linea = texto.count("\n", 0, m.start()) + 1
                malos.append(f"{ruta.name}:{linea}: carácter U+{ord(m.group()):04X}")
    return malos


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    carpetas = [DIST / a for a in sys.argv[1:]] or sorted(p for p in DIST.iterdir() if p.is_dir())
    errores: list = []
    total = 0
    for carpeta in carpetas:
        for archivo in sorted(carpeta.rglob("*.lua")):
            total += 1
            e = sintaxis(archivo)
            if e:
                errores.append(e)
        for toc in carpeta.glob("*.toc"):
            manifiesto(toc, errores)
        if (RAIZ / "src" / carpeta.name).is_dir():
            for archivo in carpeta.rglob("*.lua"):
                codigo = "".join(t for tipo, t in renombrar.trozos_lua(
                    archivo.read_bytes().decode("latin-1")) if tipo != "comentario")
                if re.search(r"(?i)polestar", codigo):
                    errores.append(f"{archivo.relative_to(DIST)} dice Polestar fuera de comentarios")
    # 1.4.0: texturas nombradas con un texto fijo que no existen (tools/texturas.py).
    import texturas
    texturas.DIST = DIST
    errores += [f"textura: {m}" for m in texturas.revisar()]
    # y los globales por accidente (tools/globales.py).
    import globales
    globales.DIST = DIST
    errores += [f"global: {m}" for m in globales.revisar()]
    # 1.4.5 (30): «local a, b = X and f()» deja solo el primer valor de f.
    errores += [f"valores truncados: {m}" for m in truncados()]
    errores += [f"carácter raro: {m}" for m in caracteres_raros()]
    # 1.4.7 (U31, U75): solo avisan por ahora (los textos los arregla el coordinador).
    tecnicos = textos_tecnicos()
    for m in tecnicos:
        print("AVISO TEXTO TÉCNICO", m)
    sin_boton = mandan_sin_boton()
    for m in sin_boton:
        print("AVISO SIN BOTÓN", m)
    if tecnicos or sin_boton:
        print(f"AVISOS: {len(tecnicos)} textos con «Codex», «Lua» o «/reload»; {len(sin_boton)} avisos que mandan a otro lado sin botón")
    for e in errores:
        print("ERROR", e)
    print(f"{total} archivos Lua revisados en {len(carpetas)} carpetas: "
          f"{'sin errores' if not errores else f'{len(errores)} errores'}")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main())
