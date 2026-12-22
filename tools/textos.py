"""Traducciones de los modulos de Alfa a los idiomas del juego.

Uso:
  .venv/Scripts/python -I tools/textos.py fuente     reune todos los textos en textos/fuente.json
  .venv/Scripts/python -I tools/textos.py estado     cuanto falta en cada idioma y que esta mal
  .venv/Scripts/python -I tools/textos.py generar    escribe src/Alfa_Nucleo/Idiomas/<loc>.lua
  .venv/Scripts/python -I tools/textos.py aldia      (1.5.4) falla si Idiomas/<loc>.lua no está al día con
                                                     textos/<loc>/*.json (lo corre tools/prueba.py)
  .venv/Scripts/python -I tools/textos.py colisiones [deDE]  (1.4.3) textos en español iguales que en
                                                     dos archivos tienen traducciones distintas: casi
                                                     siempre otra redacción, pero a veces dos sentidos
                                                     («Espacio» la tecla y el lugar en las bolsas) que
                                                     piden una clave con contexto (docs/IDIOMAS.md)

Los textos se escriben en espanol (la clave) y cada modulo trae su ingles
(M.EN en Textos.lua; los consejos de Mazmorras traen el par {es, en}).
Las traducciones van en textos/<loc>/*.json: objetos {"texto en espanol": "traduccion"}.
Solo se generan las que conservan los mismos huecos de formato (%s, %d...),
codigos de color (|c...|r), texturas (|T...|t) y saltos de linea del original.
"""
import json
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sitio import sitio  # noqa: E402  (1.9.1: también en un worktree sin .venv)
sys.path.insert(0, str(sitio(pathlib.Path(__file__).resolve().parent.parent)))
import lupa.lua51 as lua51  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SRC = RAIZ / "src"
TEXTOS = RAIZ / "textos"
IDIOMAS = ["deDE", "frFR", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"]
NOMBRES = {"deDE": "Deutsch", "frFR": "Français", "ptBR": "Português (Brasil)", "ruRU": "Русский",
           "koKR": "한국어", "zhCN": "简体中文", "zhTW": "繁體中文"}
SALIDA = SRC / "Alfa_Nucleo" / "Idiomas"
# Sin la bandera de espacio: "0 % se rompe" es texto normal, no un hueco "% s".
# Tambien cuentan los enlaces |H...|h y |h, para que una traduccion no meta codigos que no estaban.
HUECOS = re.compile(r"%[-+#0]*\d*(?:\.\d+)?[sdifgxXq%]|\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t|\|H[^|]*\|h|\|h|\|n|\n")


def _lua():
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute("""
      local cmt = {}
      local function comodin() return setmetatable({}, cmt) end
      cmt.__index = function() return comodin() end
      cmt.__call = function() return comodin() end
      function cargar(src, M)
        local f, e = loadstring(src) if not f then error(e) end
        local env = setmetatable({}, {__index = function(_, k)
          local v = _G[k] if v ~= nil then return v end return comodin() end})
        setfenv(f, env)
        f("Alfa_X", M)
      end""")
    return lua


def pares() -> dict:
    """{espanol: {"en": ingles, "origen": modulo}} de todos los modulos."""
    lua = _lua()
    todo = {}
    # Textos de la interfaz propia del motor (motor/**/Textos.lua, mismo formato M.EN).
    for textos in sorted((RAIZ / "motor").rglob("Textos*.lua")) if (RAIZ / "motor").is_dir() else []:
        M = lua.table()
        lua.globals().cargar(textos.read_bytes().decode("utf-8-sig"), M)
        if M.EN:
            for es, en in M.EN.items():
                todo.setdefault(str(es), {"en": str(en), "origen": "Interfaz"})
    for carpeta in sorted(SRC.glob("Alfa_*")):
        textos = carpeta / "Textos.lua"
        if textos.exists():
            M = lua.table()
            lua.globals().cargar(textos.read_bytes().decode("utf-8-sig"), M)
            if M.EN:
                for es, en in M.EN.items():
                    todo.setdefault(str(es), {"en": str(en), "origen": carpeta.name})
        for consejo in sorted((carpeta / "Consejos").glob("*.lua")) if (carpeta / "Consejos").is_dir() else []:
            M = lua.table()
            lua.globals().cargar(consejo.read_bytes().decode("utf-8-sig"), M)

            def recorrer(t):
                for _, v in t.items():
                    if lua.eval("type")(v) == "table":
                        a, b = v[1], v[2]
                        if isinstance(a, str) and isinstance(b, str):
                            todo.setdefault(a, {"en": b, "origen": carpeta.name + "/Consejos"})
                        else:
                            recorrer(v)
            if M.Consejos:
                recorrer(M.Consejos)
    return todo


def huecos(s: str):
    """Los huecos de formato (%s, %d...) en su ORDEN, porque string.format de Lua
    no admite reordenarlos; los codigos de color, textura y enlace, en cualquier orden."""
    todos = HUECOS.findall(s)
    formato = [h for h in todos if h.startswith("%") and h != "%%"]
    otros = sorted(h for h in todos if not (h.startswith("%") and h != "%%"))
    return formato, otros


def formas_plural(tx: str, es: str) -> bool:
    """1.4.9 (C63): un plural con varias formas («pocos||muchos», ruso: N.Plural)
    vale si CADA forma tiene los huecos del español."""
    if "||" not in tx or "||" in es:
        return False
    return all(huecos(parte) == huecos(es) for parte in tx.split("||"))


def traducciones(loc: str) -> dict:
    out = {}
    carpeta = TEXTOS / loc
    for f in sorted(carpeta.glob("*.json")) if carpeta.is_dir() else []:
        out.update(json.loads(f.read_text(encoding="utf-8")))
    return out


def revisar(loc: str, fuente: dict):
    tr = traducciones(loc)
    buenas, malas = {}, []
    for es, tx in tr.items():
        if es not in fuente:
            continue  # texto que ya no existe
        if not isinstance(tx, str) or not tx.strip():
            malas.append((es, "vacia"))
        elif huecos(tx) != huecos(es) and not formas_plural(tx, es):
            malas.append((es, f"huecos {huecos(tx)} != {huecos(es)}"))
        else:
            buenas[es] = tx
    faltan = [es for es in fuente if es not in buenas and es not in dict(malas)]
    return buenas, malas, faltan


def lua_str(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def contenido(loc: str, fuente: dict):
    """-> (texto de Idiomas/<loc>.lua, buenas, malas); texto None si no hay nada que poner."""
    buenas, malas, _ = revisar(loc, fuente)
    if not buenas:
        return None, buenas, malas
    lineas = [f"-- Alfa: textos de los modulos en {NOMBRES[loc]} ({loc}). GPL-3.0.",
              "-- Generado por tools/textos.py desde textos/" + loc + "/*.json: no editar a mano.",
              "-- Va en el paquete de idioma del motor (Alfa_" + loc + ", que solo se carga en ese",
              "-- idioma): tools/build.py lo mueve ahi y Alfa_Nucleo lo lee de AlfaNucleoIdiomas.",
              f'if not (GetLocale and GetLocale() == "{loc}") then return end',
              "AlfaNucleoIdiomas = AlfaNucleoIdiomas or {}",
              f"AlfaNucleoIdiomas.{loc} = {{"]
    lineas += [f"\t[{lua_str(es)}] = {lua_str(tx)}," for es, tx in sorted(buenas.items())]
    lineas.append("}")
    return "\n".join(lineas) + "\n", buenas, malas


def al_dia(fuente: dict | None = None) -> list:
    """1.5.4: cada Idiomas/<loc>.lua igual a lo que saldría de textos/<loc>/*.json.
    De la 1.5.1 a la 1.5.3 nadie corrió «generar»: lo traducido en textos/ no llegaba
    al juego y esos textos salían en español. -> lista de idiomas atrasados (con cuántos)."""
    fuente = pares() if fuente is None else fuente
    malos = []
    for loc in IDIOMAS:
        texto, buenas, _ = contenido(loc, fuente)
        if texto is None:
            continue
        f = SALIDA / f"{loc}.lua"
        hoy = f.read_bytes().decode("utf-8").replace("\r\n", "\n") if f.exists() else ""
        if hoy != texto:
            nuevos = sum(1 for es in buenas if lua_str(es) not in hoy)
            malos.append(f"{loc}: src/Alfa_Nucleo/Idiomas/{loc}.lua no está al día ({nuevos} textos traducidos que no llegan al juego); corre: .venv/Scripts/python -I tools/textos.py generar")
    return malos


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    orden = sys.argv[1] if len(sys.argv) > 1 else "estado"
    fuente = pares()
    if orden == "fuente":
        TEXTOS.mkdir(exist_ok=True)
        (TEXTOS / "fuente.json").write_text(
            json.dumps(fuente, ensure_ascii=False, indent=1, sort_keys=True), encoding="utf-8")
        por = {}
        for v in fuente.values():
            por[v["origen"]] = por.get(v["origen"], 0) + 1
        print(f"{len(fuente)} textos en textos/fuente.json")
        for k in sorted(por):
            print(f"  {k}: {por[k]}")
        return 0
    if orden == "estado":
        for loc in IDIOMAS:
            buenas, malas, faltan = revisar(loc, fuente)
            print(f"{loc}: {len(buenas)}/{len(fuente)} listas, {len(malas)} con problemas, {len(faltan)} faltan")
            for es, motivo in malas[:5]:
                print(f"    - {motivo}: {es[:70]!r}")
        return 0
    if orden == "colisiones":
        lenguas = [x for x in (sys.argv[2].split(",") if len(sys.argv) > 2 else IDIOMAS) if x]
        total = 0
        for loc in lenguas:
            vals = {}
            for f in sorted((TEXTOS / loc).glob("*.json")) if (TEXTOS / loc).is_dir() else []:
                for es, tx in json.loads(f.read_text(encoding="utf-8")).items():
                    if es in fuente:
                        vals.setdefault(es, []).append((f.name, tx))
            dif = {es: v for es, v in vals.items() if len({x[1] for x in v}) > 1}
            total += len(dif)
            print(f"{loc}: {len(dif)} textos con traducciones distintas en dos archivos (gana el último)")
            for es, v in sorted(dif.items()):
                print(f"    {es[:60]!r}: " + " | ".join(f"{a}: {t[:40]!r}" for a, t in v))
        return 0
    if orden == "aldia":
        atrasados = al_dia(fuente)
        for m in atrasados:
            print("ATRASADO", m)
        print(f"IDIOMAS AL DÍA: {len(atrasados)} idiomas atrasados")
        return 1 if atrasados else 0
    if orden == "generar":
        SALIDA.mkdir(exist_ok=True)
        generados = []
        for loc in IDIOMAS:
            texto, buenas, malas = contenido(loc, fuente)
            if texto is None:
                continue
            (SALIDA / f"{loc}.lua").write_bytes(texto.replace("\n", "\r\n").encode("utf-8"))  # con CRLF, como siempre
            generados.append(loc)
            print(f"{loc}: {len(buenas)} textos ({len(malas)} descartados por huecos distintos)")
        toc = SRC / "Alfa_Nucleo" / "Alfa_Nucleo.toc"
        texto = toc.read_text(encoding="utf-8")
        # ya no van en el TOC del nucleo (se cargaban los 7 al entrar): build.py
        # pone cada uno en el paquete de su idioma
        texto = re.sub(r"(?m)^Idiomas\\.*\n?", "", texto).rstrip("\n") + "\n"
        toc.write_text(texto, encoding="utf-8")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
