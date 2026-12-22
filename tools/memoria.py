"""Cuánto guarda Alfa en el disco, por clave (1.4.7, mejora O1).

Uso:
  python -I tools/memoria.py              el desglose del respaldo más nuevo de respaldos/
  python -I tools/memoria.py archivo.zip  el de ese respaldo (WTF-*.zip de tools/instalar.py)
  python -I tools/memoria.py --todos      cómo cambió cada clave en todos los respaldos

Lee las variables guardadas de los respaldos del WTF (respaldos/WTF-*.zip,
nunca el WTF vivo ni nombres de personajes) y mide, con el mismo formato que
el juego escribe, cuántos KB ocupa cada clave de AlfaNucleoDB (cuenta),
AlfaNucleoCharDB (personaje) y AlfaDB.settings. Lo guardado se lee entero
al entrar al juego: una clave que crece sin fin alarga cada carga.

tools/prueba.py llama a revisar(): lo que pasa de su techo (TOPES, en KB)
sale como «MEMORIA ...» y la prueba falla. Un techo se sube a propósito aquí,
con la razón al lado.
"""
from __future__ import annotations

import pathlib
import re
import sys
import zipfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
from sitio import sitio  # noqa: E402
SITE = sitio(RAIZ)
RESPALDOS = RAIZ / "respaldos"

# Techos en KB (lo escrito en el disco, sin comprimir). "*" vale para la clave
# que no está en la lista; "total" para toda la variable.
TOPES = {
    # comercio: los precios de la subasta por reino (llegó a 1,9 MB el 27/11/2026); mapas: la
    # rejilla de /alfa mapas; aprende: lo que Alfa aprende de Forever (tope de 3000 misiones).
    "AlfaNucleoDB": {"total": 3584, "*": 256, "comercio": 2560, "manada": 512, "respaldos": 768, "mapas": 1024, "aprende": 512},
    # rutas: el diario y los planes (106 KB el 28/11/2026).
    "AlfaNucleoCharDB": {"total": 1024, "*": 256},
    "AlfaDB": {"total": 512, "*": 256},
}
VARIABLES = tuple(TOPES)


def _lua():
    if str(SITE) not in sys.path and SITE.is_dir():
        sys.path.insert(0, str(SITE))
    import lupa.lua51 as lua51
    return lua51


# Lo mide Lua mismo (más rápido y sin las trampas de los objetos de lupa):
# los bytes que el juego escribe para v, con su sangría de tabuladores.
_MEDIR = """
local string, pairs, type, tostring = string, pairs, type, tostring
local function medir(v, nivel, visto)
  local t = type(v)
  if t == "string" then return #string.format("%q", v) end
  if t == "number" then return #tostring(v) end
  if t == "boolean" then return v and 4 or 5 end
  if t ~= "table" then return 3 end
  if visto[v] then return 3 end
  visto[v] = true
  local n = 2 + nivel
  for k, x in pairs(v) do
    local clave = type(k) == "string" and (#string.format("%q", k) + 2) or (#tostring(k) + 2)
    n = n + nivel + 1 + clave + 3 + medir(x, nivel + 1, visto) + 2
  end
  visto[v] = nil
  return n
end
return function(v) return medir(v, 0, {}) end
"""


def leer(texto: str):
    """-> ({variable: tabla de Lua}, medir) de un archivo de variables guardadas; medir(v) -> bytes."""
    lua51 = _lua()
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    medir = lua.execute(_MEDIR)
    # Sin bibliotecas: el archivo solo arma tablas (medir ya guardó las suyas).
    lua.execute("for k in pairs(_G) do if k ~= '_G' then _G[k] = nil end end")
    lua.execute(texto)
    g = lua.globals()
    return {n: g[n] for n in VARIABLES if g[n] is not None}, medir


def desglose(tablas: dict, medir) -> dict:
    """-> {variable: {"total": bytes, "claves": {clave: bytes}, "sub": {clave: [(sub, bytes)]}}}"""
    lua51 = _lua()
    out = {}
    for nombre, t in tablas.items():
        if lua51.lua_type(t) != "table":
            continue
        base = t["settings"] if nombre == "AlfaDB" and t["settings"] is not None else t
        claves, sub = {}, {}
        for k in list(base.keys()):
            v = base[k]
            claves[str(k)] = int(medir(v))
            if lua51.lua_type(v) == "table":
                hijos = [(str(h), int(medir(v[h]))) for h in list(v.keys())]
                sub[str(k)] = sorted(hijos, key=lambda x: -x[1])[:5]
        out[nombre] = {"total": int(medir(t)), "claves": claves, "sub": sub}
    return out


def _archivos(zipf: zipfile.ZipFile) -> list[str]:
    # Los de la cuenta (Account/<id>/SavedVariables) y los de cada personaje,
    # sin los .bak; los nombres de personaje no salen de aquí.
    return [n for n in zipf.namelist() if re.search(r"/SavedVariables/Alfa(_Nucleo)?\.lua$", n)]


def de_respaldo(ruta: pathlib.Path) -> dict:
    """-> desglose sumado de todas las variables del respaldo (la cuenta y el personaje más grande)."""
    juntos: dict = {}
    with zipfile.ZipFile(ruta) as z:
        for n in _archivos(z):
            try:
                d = desglose(*leer(z.read(n).decode("utf-8", "replace")))
            except Exception:  # noqa: BLE001 (un archivo dañado no detiene el resto)
                continue
            for var, x in d.items():
                if var not in juntos or x["total"] > juntos[var]["total"]:
                    juntos[var] = x
    return juntos


def respaldos() -> list[pathlib.Path]:
    return sorted(RESPALDOS.glob("WTF-*.zip"), key=lambda p: p.name) if RESPALDOS.is_dir() else []


def pasan(d: dict) -> list[str]:
    malos = []
    for var, x in d.items():
        topes = TOPES.get(var, {})
        if x["total"] > topes.get("total", 1 << 30) * 1024:
            malos.append(f"{var}: {x['total'] / 1024:.0f} KB en total (techo {topes['total']} KB)")
        for k, n in x["claves"].items():
            techo = topes.get(k, topes.get("*", 1 << 30))
            if n > techo * 1024:
                malos.append(f"{var}.{k}: {n / 1024:.0f} KB (techo {techo} KB)")
    return malos


def revisar() -> list[str]:
    """Para tools/prueba.py: lo del respaldo más nuevo que pasa su techo ([] sin respaldos)."""
    r = respaldos()
    if not r:
        return []
    return pasan(de_respaldo(r[-1]))


def informe(d: dict, titulo: str) -> list[str]:
    L = [titulo]
    for var, x in d.items():
        L.append(f"  {var}: {x['total'] / 1024:.0f} KB")
        for k, n in sorted(x["claves"].items(), key=lambda kv: -kv[1])[:20]:
            techo = TOPES.get(var, {}).get(k, TOPES.get(var, {}).get("*"))
            L.append(f"    {k:<24} {n / 1024:8.1f} KB" + (f"  (techo {techo} KB)" if techo else ""))
            for s, m in x["sub"].get(k, [])[:3]:
                if m >= 10 * 1024:
                    L.append(f"      · {s:<22} {m / 1024:8.1f} KB")
    return L


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--todos" in sys.argv:
        filas = {}
        lista = respaldos()
        for r in lista:
            d = de_respaldo(r)
            for var, x in d.items():
                for k, n in x["claves"].items():
                    filas.setdefault(f"{var}.{k}", {})[r.stem] = n
        for clave, por in sorted(filas.items(), key=lambda kv: -max(kv[1].values())):
            serie = " ".join(f"{por.get(r.stem, 0) / 1024:6.0f}" for r in lista)
            print(f"{clave:<36} {serie}")
        print("(KB por respaldo, del más viejo al más nuevo: " + ", ".join(r.stem for r in lista) + ")")
        return 0
    ruta = pathlib.Path(args[0]) if args else (respaldos()[-1] if respaldos() else None)
    if not ruta or not ruta.exists():
        print("No hay respaldos en respaldos/ (los deja tools/instalar.py).")
        return 1
    d = de_respaldo(ruta)
    for l in informe(d, f"Lo guardado en {ruta.name}:"):
        print(l)
    malos = pasan(d)
    for m in malos:
        print("MEMORIA", m)
    print(f"MEMORIA: {len(malos)} claves pasan su techo")
    return 1 if malos else 0


if __name__ == "__main__":
    sys.exit(main())
