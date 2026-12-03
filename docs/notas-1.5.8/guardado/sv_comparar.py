# -*- coding: utf-8 -*-
"""Compara dos variables guardadas de Alfa (la .bak y la nueva) por rama y tamaño.

Uso:  .venv/Scripts/python -I docs/notas-1.5.8/guardado/sv_comparar.py VIEJO NUEVO [profundidad]

Solo lee. Imprime ramas (sin valores) con su tamaño aproximado en bytes al
volverlas a escribir, cuántas entradas tienen y qué ramas aparecen o
desaparecen. Nunca imprime valores (hay nombres de otros jugadores).
"""
import sys
from lupa import LuaRuntime

LUA = r'''
local function tam(v, vistos)
  local t = type(v)
  if t == "string" then return #v + 4 end
  if t == "number" then return 8 end
  if t == "boolean" then return 6 end
  if t ~= "table" then return 4 end
  if vistos[v] then return 0 end
  vistos[v] = true
  local s = 4
  for k, x in next, v do
    s = s + tam(k, vistos) + tam(x, vistos) + 6
  end
  return s
end
local function cuenta(v)
  if type(v) ~= "table" then return 0 end
  local n = 0
  for _ in next, v do n = n + 1 end
  return n
end
local function arbol(raiz, prof)
  local out = {}
  local function rec(v, ruta, p)
    out[#out + 1] = { ruta, tam(v, {}), cuenta(v), type(v) }
    if p >= prof or type(v) ~= "table" then return end
    local claves = {}
    for k in next, v do claves[#claves + 1] = k end
    for _, k in ipairs(claves) do
      local x = v[k]
      if type(x) == "table" then
        rec(x, ruta .. "." .. tostring(k), p + 1)
      end
    end
  end
  for nombre, v in next, raiz do rec(v, nombre, 1) end
  return out
end
return arbol
'''


def cargar(ruta, prof):
    lua = LuaRuntime(unpack_returned_tuples=True)
    arbol = lua.execute(LUA)
    texto = open(ruta, "rb").read().decode("utf-8", "replace")
    env = lua.eval("{}")
    f = lua.eval("function(src, env) local fn = assert(load(src, 'sv', 't', env)); fn(); return env end")
    f(texto, env)
    filas = arbol(env, prof)
    res = {}
    for i in range(1, len(filas) + 1):
        r = filas[i]
        res[r[1]] = (int(r[2]), int(r[3]), r[4])
    return res


def main():
    viejo, nuevo = sys.argv[1], sys.argv[2]
    prof = int(sys.argv[3]) if len(sys.argv) > 3 else 3
    umbral = int(sys.argv[4]) if len(sys.argv) > 4 else 300
    a, b = cargar(viejo, prof), cargar(nuevo, prof)
    rutas = sorted(set(a) | set(b))
    print("%-70s %9s %9s %9s  %s" % ("rama", "antes", "ahora", "dif", "entradas antes->ahora"))
    for r in rutas:
        ta = a.get(r, (0, 0, ""))
        tb = b.get(r, (0, 0, ""))
        if max(ta[0], tb[0]) < umbral and r in a and r in b:
            continue
        marca = ""
        if r not in a:
            marca = "  [NUEVA]"
        elif r not in b:
            marca = "  [YA NO ESTÁ]"
        print("%-70s %9d %9d %+9d  %d->%d%s" % (r[:70], ta[0], tb[0], tb[0] - ta[0], ta[1], tb[1], marca))


if __name__ == "__main__":
    main()
