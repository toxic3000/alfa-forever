"""Las escenas visuales clave en las 10 lenguas de Alfa (1.4.3, mejoras 87 y 97).

Uso (después de tools/build.py; ALFA_DIST elige otra carpeta de build):
  python -I tools/lenguas.py                          las 10 lenguas, las escenas clave
  python -I tools/lenguas.py --lenguas deDE,ruRU      solo esas
  python -I tools/lenguas.py --escenas galeria142.lua solo esas escenas
  python -I tools/lenguas.py --estricto               un texto cortado también hace fallar

Corre cada escena con Alfa en otra lengua, como un jugador que la elige en
Ajustes: el banco carga Alfa_Idioma con `AlfaIdiomaDB.idioma = <lengua>` (en
BANCO_GUARDADAS) y el paquete de esa lengua en lugar de Alfa_esMX. El detector
de textos cortados del banco (render.py) mide con las letras de verdad, así
que lo que sale «CORTADO» en alemán o ruso también se corta en el juego.

Las escenas clave: vistas.lua (cada página de Alfa y las ventanas que más se
usan, las mismas de tools/regresion.py) y galeria142.lua (lo nuevo de la
1.4.2). Las capturas van a una carpeta temporal: no pisan las de tools/banco.

El banco acepta aquí los huecos con posición («%2$d», como el juego), que usan
las traducciones del motor en coreano y chino (BANCO_FORMATO_POSICIONAL, comun.lua).

Un error de Lua en cualquier lengua hace fallar. Un texto cortado sale como
AVISO IDIOMA (para el agente del área o para acortar su traducción en
textos/<lengua>/*.json); con --estricto también falla. Los «no salió «...»»
de una galería son revisiones en español y no cuentan en las otras lenguas.

tools/prueba.py lo corre en paralelo con lo demás (`trabajos()` + `informe()`),
estricto desde la 1.5.0: un CORTADO o un SALE en cualquier lengua hace fallar.
El banco mide el chino y el coreano a una letra entera (mock.lua) y los dibuja
con una letra que los tiene, partiendo el chino entre letras (render.py).
"""
import os
import pathlib
import re
import shutil
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402

LENGUAS = ["esMX", "esES", "enUS", "deDE", "frFR", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"]
ESCENAS = ["vistas.lua", "galeria142.lua"]
ERROR_LUA = re.compile(r"\.lua:\d+:")


def modulos_de(loc: str) -> str:
    """Los módulos de prueba.py con el paquete de esa lengua (y Alfa_Idioma, que la elige)."""
    mods = [m for m in prueba.MODULOS.split(",") if m != "Alfa_esMX"]
    paquete = "Alfa_" + loc
    if loc != "enUS" and (prueba.DIST / paquete).is_dir():
        mods.insert(1, paquete)
    return ",".join(["Alfa_Idioma"] + mods)


def correr(loc: str, escena: str) -> list:
    """-> las líneas que importan de una escena en una lengua."""
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix=f"alfa_lengua_{loc}_"))
    try:
        guardadas = carpeta / "guardadas.lua"
        guardadas.write_text('AlfaIdiomaDB = { ["idioma"] = "%s" }\n' % loc, encoding="utf-8")
        salida, cortado = prueba.correr(escena, {"BANCO_GUARDADAS": str(guardadas), "BANCO_CAPTURAS": str(carpeta / "capturas"),
                                                  "BANCO_FORMATO_POSICIONAL": "1"},
                                        modulos_de(loc))
    finally:
        shutil.rmtree(carpeta, ignore_errors=True)
    out = []
    for l in salida:
        if l.startswith(("CORTADO", "SALE")):
            out.append(("corte", l))
        elif l.startswith(("ERROR", "FALLA EN", "lupa.lua51.LuaError")):
            # En español, todo; en otra lengua, solo los errores de Lua (no las revisiones en español).
            if loc.startswith("es") or ERROR_LUA.search(l) or l.startswith("lupa.lua51.LuaError"):
                out.append(("error", l))
        elif l.startswith("   ") and out and out[-1][0] == "error":
            out.append(("error", l))
    if cortado:
        out.append(("error", f"PRUEBA CORTADA: {escena} {cortado}"))
    return out


def trabajos(lenguas=None, escenas=None) -> list:
    """-> [(clave, función sin argumentos)] para correr en paralelo."""
    return [((loc, e), (lambda loc=loc, e=e: correr(loc, e))) for loc in (lenguas or LENGUAS) for e in (escenas or ESCENAS)]


def informe(resultados: dict, estricto=False) -> tuple:
    """resultados {(loc, escena): líneas} -> (texto para imprimir, malo)."""
    texto, errores, cortes = [], 0, 0
    for (loc, escena), lineas in resultados.items():
        for tipo, l in lineas:
            if tipo == "error":
                if not l.startswith("   "):
                    errores += 1
                texto.append(f"IDIOMA {loc} {escena}: {l}" if not l.startswith("   ") else l)
            else:
                cortes += 1
                texto.append(f"{'IDIOMA' if estricto else 'AVISO IDIOMA'} {loc} {escena}: {l}")
    lenguas = sorted({k[0] for k in resultados})
    texto.append(f"IDIOMAS: {len(lenguas)} lenguas, {len(resultados)} escenas, {cortes} textos cortados, {errores} errores")
    return texto, bool(errores or (estricto and cortes))


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if not (prueba.DIST / "Alfa").is_dir():
        print(f"Falta {prueba.DIST}: corre tools/build.py")
        return 1
    args = sys.argv[1:]

    def valor(nombre):
        if nombre in args:
            i = args.index(nombre)
            return [x for x in args[i + 1].split(",") if x]
        return None

    lenguas, escenas = valor("--lenguas"), valor("--escenas")
    from concurrent.futures import ThreadPoolExecutor
    lista = trabajos(lenguas, escenas)
    with ThreadPoolExecutor(max_workers=prueba.hilos()) as pool:
        futuros = [(clave, pool.submit(fn)) for clave, fn in lista]
        resultados = {clave: f.result() for clave, f in futuros}
    texto, malo = informe(resultados, estricto="--estricto" in args)
    for l in texto:
        print(l)
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
