"""Pasa los mapas que Alfa midió en el juego (/alfa mapas) a tools/mapas.json.

Uso (después de /alfa mapas y de salir del juego o /reload):
  .venv/Scripts/python -I tools/mapas.py          lee el WTF y escribe tools/mapas.json
  .venv/Scripts/python -I tools/mapas.py archivo.lua   lee ese SavedVariables

tools/datos.py usa tools/mapas.json para poner cada punto del mundo en su zona.
Solo números (marcos de cada mapa y la zona en cada punto de cada continente);
ningún nombre.

1.5.0 (C14): lo guardado se lee campo por campo, sabiendo qué es cada cosa
(marcos: por id de mapa; rejilla: por continente, sus filas en orden), en vez
de adivinar por las claves: una tabla de mapas que justo tenía los ids 1..n
salía como lista y perdía sus ids, y a una rejilla con una fila sin medir se le
corrían las demás. Ya no compara con los marcos de Polestar (se fue).
"""
from __future__ import annotations

import json
import pathlib
import sys

import lupa.lua51 as lua51

RAIZ = pathlib.Path(__file__).resolve().parent.parent
WTF = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\WTF")
SALIDA = RAIZ / "tools" / "mapas.json"
CAMPOS_MARCO = ("c", "top", "left", "bottom", "right", "tipo", "padre")


def tabla(v) -> dict:
    """Una tabla de Lua como diccionario (sus claves tal cual), o {} si no es tabla."""
    if lua51.lua_type(v) != "table":
        return {}
    return {k: v[k] for k in v.keys()}


def numero(v):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) else None


def leer_marcos(v) -> dict:
    """marcos[uiMapID] = { c, top, left, bottom, right, tipo, padre[, ciudad] } (números y la marca de ciudad)."""
    out = {}
    for k, m in tabla(v).items():
        if not isinstance(k, int):
            continue
        campos = tabla(m)
        marco = {c: numero(campos.get(c)) for c in CAMPOS_MARCO if numero(campos.get(c)) is not None}
        # 1.5.0: si el juego dijo que es una ciudad (C_Map.IsCityMap, Alfa_Nucleo/Mapas.lua)
        if campos.get("ciudad") is True:
            marco["ciudad"] = True
        if all(c in marco for c in ("c", "top", "left", "bottom", "right")):
            out[k] = marco
    return out


def leer_rejilla(v, lado: int) -> dict:
    """rejilla[continente] = [fila 1, fila 2, ...] (texto «zona*veces,...»); una fila que falta queda vacía."""
    out = {}
    for cont, filas in tabla(v).items():
        if not isinstance(cont, int):
            continue
        f = tabla(filas)
        out[cont] = [f.get(j) if isinstance(f.get(j), str) else "" for j in range(1, lado + 1)]
    return out


def a_python(m) -> dict | None:
    campos = tabla(m)
    if not campos:
        return None
    lado = int(numero(campos.get("lado")) or 400)
    return {"juego": campos.get("juego") if isinstance(campos.get("juego"), str) else None,
            "cuando": numero(campos.get("cuando")), "lado": lado,
            "marcos": leer_marcos(campos.get("marcos")), "rejilla": leer_rejilla(campos.get("rejilla"), lado)}


def leer(archivo: pathlib.Path):
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    # Sin bibliotecas: el archivo solo arma tablas.
    lua.execute("for k in pairs(_G) do if k ~= '_G' then _G[k] = nil end end")
    lua.execute(archivo.read_text(encoding="utf-8", errors="replace"))
    g = lua.globals()["AlfaNucleoDB"]
    return a_python(g["mapas"]) if g is not None and g["mapas"] is not None else None


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(sys.argv) > 1:
        archivos = [pathlib.Path(sys.argv[1])]
    else:
        archivos = sorted(WTF.glob("Account/*/SavedVariables/Alfa_Nucleo.lua"), key=lambda p: p.stat().st_mtime, reverse=True)
    m = None
    for a in archivos:
        m = leer(a)
        if m:
            print(f"Leído {a}")
            break
    if not m:
        print("No hay mapas medidos: en el juego escribe /alfa mapas, espera el aviso y sal del juego (o /reload).")
        return 1
    marcos = m["marcos"]
    rejilla = m["rejilla"]
    if not any(any(f) for f in rejilla.values()):
        print("Los mapas medidos ya no traen su rejilla (Alfa la quita a los 7 días): escribe /alfa mapas otra vez. No se tocó nada.")
        return 1
    datos = {"juego": m.get("juego"), "cuando": m.get("cuando"), "lado": m.get("lado"),
             "marcos": {str(k): marcos[k] for k in sorted(marcos)},
             "rejilla": {str(k): rejilla[k] for k in sorted(rejilla)}}
    SALIDA.write_bytes((json.dumps(datos, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8"))
    print(f"Escrito {SALIDA.relative_to(RAIZ)}: {len(marcos)} mapas, {len(rejilla)} continentes con su rejilla")
    return 0


if __name__ == "__main__":
    sys.exit(main())
