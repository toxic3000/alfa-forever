# -*- coding: utf-8 -*-
"""El banco con las variables guardadas cargadas COMO EL JUEGO (análisis 1.5.8, guardado).

tools/banco/run.py carga BANCO_GUARDADAS antes de todos los addons. El juego no:
corre los archivos de un addon, LUEGO pone sus variables guardadas y LUEGO manda
ADDON_LOADED (warcraft.wiki.gg, «Saving variables between game sessions»). Lo que
un archivo de Alfa_Nucleo (o del motor) anote en AlfaNucleoDB/AlfaDB mientras carga
se lo pisa el juego; una tabla que un módulo se quede de antes queda huérfana: lo
que se escribe en ella nunca se guarda.

Este archivo no cambia tools/: lee tools/banco/run.py, le cambia dos cosas en memoria
y lo corre:
  1. BANCO_GUARDADAS se lee aparte (BANCO_SV_PENDIENTES), sin tocar _G.
  2. En cada addon, después de sus archivos y antes de ADDON_LOADED, se ponen SUS
     variables (las de su .toc), como el juego.
Uso: lo llama fiel.py (mismos argumentos que run.py).
"""
import pathlib
import sys

RUN = pathlib.Path(__file__).resolve().parents[3] / "tools" / "banco" / "run.py"

src = RUN.read_text(encoding="utf-8")

viejo1 = '''    if guardadas and pathlib.Path(guardadas).exists():
        named(pathlib.Path(guardadas).read_text(encoding="utf-8"), "guardadas.lua")'''
nuevo1 = '''    if guardadas and pathlib.Path(guardadas).exists():
        g.BANCO_SV_PENDIENTES = lua.eval("function(src) local env = {} local f = assert(loadstring(src, '@guardadas.lua')) setfenv(f, env) f() return env end")(pathlib.Path(guardadas).read_text(encoding="utf-8"))
        print("FIEL: variables guardadas como el juego (después de los archivos de cada addon)")'''
assert viejo1 in src, "run.py cambió: no encuentro dónde carga BANCO_GUARDADAS"
src = src.replace(viejo1, nuevo1)

viejo2 = '''        FIRE_EVENT("ADDON_LOADED", name)
        return True

    g.PY_LOAD_ADDON = load_addon'''
nuevo2 = '''        pend = g.BANCO_SV_PENDIENTES
        if pend is not None:
            for campo in ("SavedVariables", "SavedVariablesPerCharacter"):
                for n in str((META[name][campo] if META[name] else None) or "").split(","):
                    n = n.strip()
                    if n and pend[n] is not None:
                        antes = g[n]
                        if antes is not None and lua.eval("type")(antes) == "table":
                            forma = lua.eval("""function(t) local out = {}
                              local function rec(v, p, h) if type(v) ~= 'table' then out[#out+1] = p .. '=' .. tostring(v) return end
                                local hay = false for k, x in pairs(v) do hay = true if h < 3 then rec(x, p .. '.' .. tostring(k), h + 1) else out[#out+1] = p .. '.' .. tostring(k) end end
                                if not hay then out[#out+1] = p .. '={}' end end
                              rec(t, '', 0) return table.concat(out, ' ') end""")(antes)
                            print("FIEL: %s ya existía al terminar los archivos de %s (se lo pisa lo guardado): %s" % (n, name, forma[:600]))
                        g[n] = pend[n]
        FIRE_EVENT("ADDON_LOADED", name)
        return True

    g.PY_LOAD_ADDON = load_addon'''
assert viejo2 in src, "run.py cambió: no encuentro el ADDON_LOADED de load_addon"
src = src.replace(viejo2, nuevo2)

viejo3 = '''    for name in ADDONS:
        load_addon(name)'''
nuevo3 = '''    if g.BANCO_SV_PENDIENTES is not None:
        lua.execute("""
          local mira = { AlfaDB = true, AlfaCharDB = true, AlfaNucleoDB = true, AlfaNucleoCharDB = true, AlfaRespaldosDB = true }
          local mt = getmetatable(_G) or {}
          local previo = mt.__newindex
          mt.__newindex = function(t, k, v)
            if mira[k] then
              mira[k] = nil
              print("FIEL: " .. k .. " nace mientras cargan los archivos: " .. (debug.traceback("", 2):gsub("\\\\n%s*", " | "):sub(1, 700)))
            end
            if previo then return previo(t, k, v) end
            rawset(t, k, v)
          end
          setmetatable(_G, mt)
        """)
    for name in ADDONS:
        load_addon(name)'''
assert viejo3 in src, "run.py cambió: no encuentro la carga de los addons"
src = src.replace(viejo3, nuevo3, 1)

g = {"__file__": str(RUN), "__name__": "__main__"}
exec(compile(src, str(RUN), "exec"), g)
