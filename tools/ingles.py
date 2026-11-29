"""El inglés de los módulos, a pedido (1.5.0, O19).

Cada módulo de src/ trae su inglés en Textos.lua (M.EN = { ... }): ~1,4 MB que
en español nadie lee (N.Textos los vacía al cargar, pero el juego ya tuvo que
leer el archivo entero). tools/build.py llama a aplicar(dist, cfg): saca esas
tablas del Textos.lua de cada módulo a un paquete a pedido, Alfa_Ingles
(LoadOnDemand), y deja en su lugar

    M.EN = (AlfaNucleoIngles and AlfaNucleoIngles["Alfa_Bolsas"]) or {}

con los mismos renglones (los números de línea de un error no cambian). Las
líneas sueltas `M.EN["texto"] = "text"` (solo textos, nada más) también se van
al paquete, en su orden y después de la tabla; las demás (las que leen o
calculan algo) se quedan donde estaban y siguen corriendo igual.

El paquete se carga solo cuando Alfa no está en español: Ingles.lua, el primer
archivo de Alfa_Nucleo (el núcleo carga antes que todos los módulos), lo pide
con C_AddOns.LoadAddOn si el idioma de Alfa (AlfaIdioma o el del juego) no es
esMX ni esES. En español no se lee nada de esto.

Uso suelto (para probarlo sobre un dist ya armado):
  python -I tools/ingles.py            (ALFA_DIST o dist/)
"""
import os
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import renombrar  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parent.parent
PAQUETE = "Alfa_Ingles"
CARGADOR = "Ingles.lua"
SALTO = "\n"

_ASIGNA_TABLA = re.compile(r"(?m)^([ \t]*)([A-Za-z_]\w*)\.EN[ \t]*=[ \t]*\{")
_STR = r'"(?:[^"\\\n]|\\.)*"'
_LINEA_SUELTA = re.compile(r'^[ \t]*([A-Za-z_]\w*)\.EN\[(' + _STR + r')\][ \t]*=[ \t]*(' + _STR + r')[ \t]*;?[ \t]*\r?$')


def leer(p: pathlib.Path) -> str:
    return p.read_bytes().decode("latin-1")


def escribir(p: pathlib.Path, s: str) -> None:
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(s.encode("latin-1"))


def U(s: str) -> str:
    """Un texto de este archivo (Unicode) en la forma de los leídos (bytes UTF-8 como latin-1)."""
    return s.encode("utf-8").decode("latin-1")


def _codigo_mascara(src: str) -> list:
    """Por cada letra del archivo: True si es código (ni texto ni comentario)."""
    mascara = []
    for tipo, t in renombrar.trozos_lua(src):
        mascara.extend([tipo == "codigo"] * len(t))
    return mascara


def partir(src: str, modulo: str):
    """-> (textos_lua_nuevo, cuerpo_del_paquete) o None si no hay tabla M.EN."""
    mascara = _codigo_mascara(src)
    m = None
    for cand in _ASIGNA_TABLA.finditer(src):
        if all(mascara[i] for i in range(cand.start(2), cand.end())):
            m = cand
            break
    if not m:
        return None
    nombre = m.group(2)
    # La llave que cierra la tabla: se cuentan solo las del código.
    abre = m.end() - 1
    nivel, i, fin = 0, abre, None
    while i < len(src):
        if mascara[i]:
            c = src[i]
            if c == "{":
                nivel += 1
            elif c == "}":
                nivel -= 1
                if nivel == 0:
                    fin = i + 1
                    break
        i += 1
    if fin is None:
        return None
    tabla = src[abre:fin]
    reemplazo = '(AlfaNucleoIngles and AlfaNucleoIngles["%s"]) or {}' % modulo + SALTO * tabla.count(SALTO)
    nuevo = src[:abre] + reemplazo + src[fin:]
    # Las líneas sueltas de solo textos (después de la tabla), al paquete.
    sueltas = []
    lineas = nuevo.split(SALTO)
    corte = nuevo[:abre].count(SALTO) + reemplazo.count(SALTO) + 1
    mascara_nueva = _codigo_mascara(nuevo)
    pos = 0
    inicio_linea = []
    for linea in lineas:
        inicio_linea.append(pos)
        pos += len(linea) + 1
    for n in range(corte, len(lineas)):
        mm = _LINEA_SUELTA.match(lineas[n])
        if not mm or mm.group(1) != nombre:
            continue
        # que empiece en código (no dentro de un texto largo o un comentario)
        p0 = inicio_linea[n] + mm.start(1)
        if not mascara_nueva[p0]:
            continue
        sueltas.append("t[%s] = %s" % (mm.group(2), mm.group(3)))
        lineas[n] = "\r" if lineas[n].endswith("\r") else ""
    nuevo = SALTO.join(lineas)
    cuerpo = (U("-- %s: el inglés de %s (generado por tools/ingles.py desde su Textos.lua; no editar).\n" % (PAQUETE, modulo))
              + "AlfaNucleoIngles = AlfaNucleoIngles or {}\n"
              + "local t = " + tabla + "\n"
              + "AlfaNucleoIngles[\"%s\"] = t\n" % modulo)
    if sueltas:
        cuerpo += SALTO.join(sueltas) + SALTO
    return nuevo, cuerpo


CARGADOR_LUA = """-- Alfa: el inglés de los módulos, solo si Alfa no está en español (generado por tools/ingles.py).
-- Va primero en Alfa_Nucleo: el núcleo carga antes que todos los módulos de Alfa.
do
	local loc = AlfaIdioma and AlfaIdioma() or (GetLocale and GetLocale()) or "enUS"
	if loc ~= "esMX" and loc ~= "esES" and not AlfaNucleoIngles then
		local cargar = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
		if cargar then pcall(cargar, "%s") end
	end
end
""" % PAQUETE


def _toc(cfg: dict, archivos: list, interfaz: str) -> str:
    l = [
        "## Interface: " + interfaz,
        "## Title: |cff8be04eAlfa|r - English",
        "## Title-esMX: |cff8be04eAlfa|r - inglés",
        "## Title-esES: |cff8be04eAlfa|r - inglés",
        "## Notes: Alfa's texts in English. Loaded on demand only when Alfa is not in Spanish.",
        "## Notes-esMX: Los textos de Alfa en inglés. Se carga solo cuando Alfa no está en español.",
        "## Notes-esES: Los textos de Alfa en inglés. Se carga solo cuando Alfa no está en español.",
        "## Author: toxic3000 - La Jauria",
        "## Version: " + str(cfg.get("version", "")),
        "## X-License: GPL-3.0-only",
        "## Category: Alfa",
        "## Group: Alfa",
        "## LoadOnDemand: 1",
        "",
    ]
    return SALTO.join(l + archivos) + SALTO


def aplicar(dist: pathlib.Path, cfg: dict) -> tuple:
    """-> (módulos con su inglés en el paquete, bytes que ya no se leen en español)."""
    nucleo = dist / "Alfa_Nucleo"
    if not (nucleo / "Alfa_Nucleo.toc").exists():
        return 0, 0
    paquete = dist / PAQUETE
    archivos, ahorro = [], 0
    modulos = sorted(p.name for p in (RAIZ / "src").iterdir() if p.is_dir())
    for modulo in modulos:
        textos = dist / modulo / "Textos.lua"
        if not textos.exists():
            continue
        src = leer(textos)
        r = partir(src, modulo)
        if not r:
            continue
        nuevo, cuerpo = r
        ahorro += len(src.encode("latin-1")) - len(nuevo.encode("latin-1"))
        escribir(textos, nuevo)
        escribir(paquete / (modulo + ".lua"), cuerpo)
        archivos.append(modulo + ".lua")
    if not archivos:
        return 0, 0
    toc_nucleo = nucleo / "Alfa_Nucleo.toc"
    texto = leer(toc_nucleo)
    interfaz = (re.search(r"(?m)^## Interface:\s*(\S+)", texto) or [None, "16001"])[1]
    escribir(paquete / (PAQUETE + ".toc"), U(_toc(cfg, archivos, interfaz)))
    escribir(nucleo / CARGADOR, U(CARGADOR_LUA))
    # El cargador, primer archivo del núcleo (antes de su Textos.lua).
    lineas = texto.split(SALTO)
    for i, linea in enumerate(lineas):
        s = linea.strip()
        if s and not s.startswith("#"):
            eol = "\r" if linea.endswith("\r") else ""
            lineas.insert(i, CARGADOR + eol)
            break
    escribir(toc_nucleo, SALTO.join(lineas))
    return len(archivos), ahorro


if __name__ == "__main__":
    import json
    cfg = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))
    d = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
    n, b = aplicar(d, cfg)
    print(f"inglés a pedido: {n} módulos, {b} bytes menos al entrar en español")
