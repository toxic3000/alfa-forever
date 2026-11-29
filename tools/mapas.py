"""Pasa los mapas que Alfa midió en el juego (/alfa mapas) a tools/mapas.json.

Uso (después de /alfa mapas y de salir del juego o /reload):
  .venv/Scripts/python -I tools/mapas.py          lee el WTF y escribe tools/mapas.json
  .venv/Scripts/python -I tools/mapas.py archivo.lua   lee ese SavedVariables

tools/datos.py usa tools/mapas.json para poner cada punto del mundo en su zona.
Solo números (marcos de cada mapa y la zona en cada punto de cada continente);
ningún nombre. Compara además los marcos con los de Polestar, para ver que se
midieron bien (deberían coincidir casi al centímetro en lo clásico).
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

import lupa.lua51 as lua51

RAIZ = pathlib.Path(__file__).resolve().parent.parent
WTF = pathlib.Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\WTF")
SALIDA = RAIZ / "tools" / "mapas.json"
POLESTAR = RAIZ / "upstream" / "polestar-0.3.7.2" / "Polestar_QuestDB" / "MapFrames.lua"


def a_python(v):
    if lua51.lua_type(v) == "table":
        claves = list(v.keys())
        if claves and all(isinstance(k, int) for k in claves) and sorted(claves) == list(range(1, len(claves) + 1)):
            return [a_python(v[k]) for k in claves]
        return {k: a_python(v[k]) for k in claves}
    return v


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
    marcos = {int(k): v for k, v in m["marcos"].items()}
    rejilla = {int(k): v for k, v in (m.get("rejilla") or {}).items()}
    datos = {"juego": m.get("juego"), "cuando": m.get("cuando"), "lado": m.get("lado"),
             "marcos": {str(k): marcos[k] for k in sorted(marcos)},
             "rejilla": {str(k): rejilla[k] for k in sorted(rejilla)}}
    SALIDA.write_bytes((json.dumps(datos, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8"))
    print(f"Escrito {SALIDA.relative_to(RAIZ)}: {len(marcos)} mapas, {len(rejilla)} continentes con su rejilla")
    if POLESTAR.exists():
        t = POLESTAR.read_text(encoding="utf-8")
        iguales, distintos = 0, []
        for mm in re.finditer(r"\[(\d+)\] = \{([^}]*)\}", t):
            ui = int(mm.group(1))
            p = dict((k, float(x)) for k, x in re.findall(r"(\w+)=(-?[\d.]+)", mm.group(2)))
            n = marcos.get(ui)
            if not n:
                continue
            dif = max(abs(p[k] - n[k]) for k in ("top", "left", "bottom", "right"))
            if dif < 1 and int(p["c"]) == int(n["c"]):
                iguales += 1
            else:
                distintos.append((ui, round(dif, 1)))
        print(f"Contra los marcos de Polestar: {iguales} iguales, {len(distintos)} distintos {distintos[:10]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
