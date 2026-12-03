# -*- coding: utf-8 -*-
"""Revisa archivos de variables guardadas de Alfa tal como los escribió el juego.

Uso:  .venv/Scripts/python -I docs/notas-1.5.8/guardado/sv_revisar.py ARCHIVO...

Solo lee. Para cada archivo dice: si vuelve a cargar, cuántas constantes únicas
tiene (Lua 5.1 admite 262143 por función: un archivo de variables guardadas es
UNA función), la profundidad máxima, los valores raros (inf/nan, cadenas con
bytes de control, claves que no son cadena ni número) y las 12 ramas más
pesadas. Nunca imprime valores (hay nombres de otros jugadores).
"""
import re
import sys
from lupa import LuaRuntime

LIMITE_K = 262143

CADENA = re.compile(rb'"(?:[^"\\]|\\.)*"')
NUMERO = re.compile(rb'(?<![\w."])-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?')

LUA = r'''
local function revisar(env)
  local raros, prof, ramas = {}, 0, {}
  local function tam(v, vistos)
    local t = type(v)
    if t == "string" then return #v + 4 end
    if t ~= "table" then return 8 end
    if vistos[v] then return 0 end
    vistos[v] = true
    local s = 4
    for k, x in next, v do s = s + tam(k, vistos) + tam(x, vistos) + 6 end
    return s
  end
  local function rec(v, ruta, p, vistos)
    if p > prof then prof = p end
    for k, x in next, v do
      local tk = type(k)
      if tk ~= "string" and tk ~= "number" then
        raros[#raros + 1] = ruta .. " clave de tipo " .. tk
      elseif tk == "number" and (k ~= k or k == math.huge or k == -math.huge) then
        raros[#raros + 1] = ruta .. " clave inf/nan"
      end
      local tx = type(x)
      if tx == "number" and (x ~= x or x == math.huge or x == -math.huge) then
        raros[#raros + 1] = ruta .. "." .. tostring(k) .. " valor inf/nan"
      elseif tx == "string" and x:find("[%z\1-\8\11\12\14-\31]") then
        raros[#raros + 1] = ruta .. "." .. tostring(k) .. " cadena con bytes de control"
      elseif tx == "table" then
        if vistos[x] then
          raros[#raros + 1] = ruta .. "." .. tostring(k) .. " tabla repetida"
        else
          vistos[x] = true
          rec(x, ruta .. "." .. tostring(k), p + 1, vistos)
        end
      elseif tx ~= "string" and tx ~= "number" and tx ~= "boolean" then
        raros[#raros + 1] = ruta .. "." .. tostring(k) .. " valor de tipo " .. tx
      end
    end
  end
  local function hojas(v, ruta, p)
    if p >= 3 or type(v) ~= "table" then
      ramas[#ramas + 1] = { ruta, tam(v, {}) }
      return
    end
    local hubo = false
    for k, x in next, v do
      if type(x) == "table" then hubo = true; hojas(x, ruta .. "." .. tostring(k), p + 1) end
    end
    if not hubo then ramas[#ramas + 1] = { ruta, tam(v, {}) } end
  end
  for nombre, v in next, env do
    if type(v) == "table" then rec(v, nombre, 1, {}); hojas(v, nombre, 1) end
  end
  table.sort(ramas, function(a, b) return a[2] > b[2] end)
  return raros, prof, ramas
end
return revisar
'''


def main():
    lua = LuaRuntime(unpack_returned_tuples=True)
    revisar = lua.execute(LUA)
    cargar = lua.eval("function(s) local env = {}; local fn, err = load(s, 'sv', 't', env); if not fn then return nil, err end; local ok, e2 = pcall(fn); if not ok then return nil, e2 end; return env, false end")
    for ruta in sys.argv[1:]:
        datos = open(ruta, "rb").read()
        cadenas = set(CADENA.findall(datos))
        sin_cadenas = CADENA.sub(b'""', datos)
        numeros = set(NUMERO.findall(sin_cadenas))
        k = len(cadenas) + len(numeros)
        env, err = cargar(datos.decode("utf-8", "replace"))
        print("== %s  (%d bytes, %d líneas)" % (ruta.replace("\\", "/").split("/")[-1], len(datos), datos.count(b"\n")))
        print("   carga: %s" % ("bien" if env is not None else "FALLA: %s" % err))
        print("   constantes únicas ~%d (cadenas %d, números %d) = %.1f %% del tope de Lua 5.1"
              % (k, len(cadenas), len(numeros), 100.0 * k / LIMITE_K))
        if env is None:
            continue
        raros, prof, ramas = revisar(env)
        print("   profundidad máxima: %d" % prof)
        nr = len(raros)
        print("   valores raros: %d" % nr)
        for i in range(1, min(nr, 10) + 1):
            print("     - %s" % raros[i])
        print("   ramas más pesadas:")
        for i in range(1, min(len(ramas), 12) + 1):
            print("     %9d  %s" % (ramas[i][2], ramas[i][1]))


if __name__ == "__main__":
    main()
