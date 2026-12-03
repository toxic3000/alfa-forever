"""Carga un SavedVariables de WoW con lupa (sin bibliotecas) y lo vuelve dict de Python."""
import pathlib, sys, json
import lupa.lua51 as lua51

def a_py(v, prof=0):
    if lua51.lua_type(v) == "table":
        d = {}
        for k in v.keys():
            d[k] = a_py(v[k], prof + 1)
        return d
    return v

def cargar(archivo, nombre):
    lua = lua51.LuaRuntime(register_eval=False, register_builtins=False)
    lua.execute("for k in pairs(_G) do if k ~= '_G' then _G[k] = nil end end")
    lua.execute(pathlib.Path(archivo).read_text(encoding="utf-8", errors="replace"))
    g = lua.globals()[nombre]
    return a_py(g) if g is not None else None

if __name__ == "__main__":
    d = cargar(sys.argv[1], sys.argv[2])
    def resumen(d, prof=0, maxp=2):
        for k, v in d.items():
            if isinstance(v, dict):
                print("  " * prof + f"{k!r}: dict({len(v)})")
                if prof < maxp: resumen(v, prof + 1, maxp)
            else:
                s = repr(v)
                print("  " * prof + f"{k!r}: {s[:80]}")
    resumen(d, 0, int(sys.argv[3]) if len(sys.argv) > 3 else 1)
