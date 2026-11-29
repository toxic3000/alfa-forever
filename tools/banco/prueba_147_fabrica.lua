-- Prueba de la 1.4.7: los valores de fábrica no cambian sin querer.
--
-- Lo igual a fábrica no se guarda (Base/Ajustes.lua): si un valor de fábrica
-- desaparece o cambia, cambia el ajuste de cada jugador que nunca lo tocó. Al
-- dejar Polestar, cada parte que se rehace tiene que dar los mismos valores.
-- Esta escena entra al juego con todos los módulos y escribe cada valor de
-- fábrica (motor y Alfa, todos en la base) en una línea «FABRICA_JSON»;
-- tools/prueba.py (y tools/fabrica.py) la comparan con
-- tools/banco/referencia/fabrica.json: una ruta que falta o un valor distinto
-- sale como «FALLA EN». Un cambio a propósito se acepta con
-- `python -I tools/fabrica.py --aceptar` (y, si hace falta, una migración que
-- anote el valor viejo para quien ya jugaba).
PRUEBA_AREA("1.4.7 fábrica")
PRUEBA_ENTRAR()

local function texto(s)
  s = s:gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' end
    if c == "\\" then return "\\\\" end
    return string.format("\\u%04x", c:byte())
  end)
  return '"' .. s .. '"'
end

local function valor(v)
  local t = type(v)
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return texto(tostring(v)) end
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
    return string.format("%.10g", v)
  end
  if t == "boolean" then return tostring(v) end
  if t == "string" then return texto(v) end
  return texto("<" .. t .. ">")
end

PASO("los valores de fábrica, todos", function()
  local B = rawget(_G, "AlfaBase")
  local fabrica = type(B) == "table" and type(B.Fabricas) == "function" and B.Fabricas() or nil
  -- Antes de la 1.4.7 (para comparar con un build viejo: tools/falla_antes.py --ver)
  -- los de fábrica vivían en el motor.
  if not fabrica and Alfa and type(Alfa.RegisterDefaults) == "function" then
    for i = 1, 10 do
      local n, v = debug.getupvalue(Alfa.RegisterDefaults, i)
      if n == "defaults" then fabrica = v end
    end
  end
  REVISA(type(fabrica) == "table", "no hay AlfaBase.Fabricas: los valores de fábrica no se pueden leer")
  if type(fabrica) ~= "table" then return end
  local rutas, visto = {}, {}
  local function plano(prefijo, t)
    if visto[t] then return end
    visto[t] = true
    local claves = {}
    for k in pairs(t) do if type(k) == "string" or type(k) == "number" then claves[#claves + 1] = k end end
    table.sort(claves, function(a, b) return tostring(a) < tostring(b) end)
    if #claves == 0 then rutas[#rutas + 1] = { prefijo, "{}" } end
    for _, k in ipairs(claves) do
      local ruta = prefijo == "" and tostring(k) or (prefijo .. "." .. tostring(k))
      local v = t[k]
      if type(v) == "table" then plano(ruta, v) else rutas[#rutas + 1] = { ruta, valor(v) } end
    end
    visto[t] = nil
  end
  plano("", fabrica)
  REVISA(#rutas > 300, "muy pocos valores de fábrica (" .. #rutas .. "): no cargaron los módulos")
  local partes = {}
  for i, r in ipairs(rutas) do partes[i] = texto(r[1]) .. ":" .. r[2] end
  print("FABRICA_JSON {" .. table.concat(partes, ",") .. "}")
  print("FABRICA: " .. #rutas .. " rutas")
end)

PRUEBA_FIN()
