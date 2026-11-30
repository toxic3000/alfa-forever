-- Prueba de la 1.5.0 (paridad, basura de AlfaDatos.EnMapa): pasar los lugares de los PNJ a
-- mapas sin preguntarle al juego en cada punto.
-- banco: BANCO_FIEL=1
-- Antes, cada lugar de cada PNJ eran dos o tres preguntas al juego (C_Map.GetMapPosFromWorldPos,
-- y de vuelta GetWorldPosFromMapPos para revisarlo), y cada una deja un vector nuevo: unos 2,5 KB
-- de basura por lugar (Peligros, Servicios, Lugares de la Enciclopedia y de Rutas). Ahora la zona
-- de cada lugar de un continente viene en el paquete (tools/datos.py, de la rejilla que midió
-- /alfa mapas) y el paso al mapa de esa zona es una recta medida una vez por mapa.
--   1. Cada lugar cae dentro de un mapa que lo contiene (lo de siempre de EnMapa: dentro de 0-100
--      y, de vuelta al mundo, en el mismo lugar), igual que preguntándole al juego punto por punto.
--   2. La basura y las preguntas al juego por lugar quedan bajo su tope (TOPE_KB, TOPE_PREGUNTAS).
PRUEBA_AREA("1.5.0 datos: EnMapa")
PRUEBA_ENTRAR()
local AD = AlfaDatos
local CM = C_Map
local TOPE_KB = 0.05         -- KB de basura de EnMapa por lugar (antes ~5)
local TOPE_LUGARES_KB = 1.5  -- KB de basura de AD.Lugares por lugar, leer el paquete incluido (antes ~6,2)
local TOPE_PREGUNTAS = 0.05  -- preguntas al juego por lugar (antes 2)
local VUELTA_YD = 60

REVISA(AD and AD.Cargar and AD.Cargar(), "no se cargó Alfa_Datos")

-- Los PNJ con lugares en los continentes (los primeros N, en orden de id).
local function pnjs(n)
  local ids = {}
  AD.Cada("pnj", function(id)
    if #ids >= n then return true end
    ids[#ids + 1] = id
  end)
  return ids
end

local function vector(x, y)
  local cv = rawget(_G, "CreateVector2D")
  if cv then return cv(x, y) end
  return { x = x, y = y, GetXY = function(v) return v.x, v.y end }
end
local function xy(p) if p.GetXY then return p:GetXY() end return p.x, p.y end

PASO("el paquete trae la zona de cada lugar de un continente (y se hereda en la línea)", function()
  REVISA(AD.Esquema and AD.Esquema() == AD.ESQUEMA and AD.ESQUEMA >= 5, "el paquete no es del formato con zonas (ESQUEMA 5)")
  -- (PNJ 30: todos sus lugares en el Bosque de Elwynn; solo el primero dice la zona)
  local mu = AD.Mundo(30)
  local sin = 0
  for _, p in ipairs(mu) do if p.zona ~= 1429 then sin = sin + 1 end end
  REVISA(#mu > 3 and sin == 0, ("los %d lugares del PNJ 30 no traen todos la zona 1429 (%d sin ella)"):format(#mu, sin))
end)

PASO("cada lugar cae en un mapa que lo contiene", function()
  local malos, vistos, ej = 0, 0, nil
  for _, id in ipairs(pnjs(600)) do
    for _, p in ipairs(AD.Mundo(id)) do
      if p.c == 0 or p.c == 1 then
        local ui, x, y = AD.EnMapa(p.c, p.wx, p.wy)
        if ui then
          vistos = vistos + 1
          local bien = x >= -0.2 and x <= 100.2 and y >= -0.2 and y <= 100.2
          if bien and CM.GetWorldPosFromMapPos then
            local c2, w = CM.GetWorldPosFromMapPos(ui, vector(x / 100, y / 100))
            if c2 ~= nil and w then
              local a, b = xy(w)
              bien = c2 == p.c and (a - p.wx) ^ 2 + (b - p.wy) ^ 2 <= VUELTA_YD * VUELTA_YD
            end
          end
          if not bien then
            malos = malos + 1
            ej = ej or ("PNJ %d en %d,%d,%d -> mapa %d (%.1f, %.1f)"):format(id, p.c, p.wx, p.wy, ui, x, y)
          end
        end
      end
    end
  end
  REVISA(vistos > 500, "casi no hubo lugares en los continentes (" .. vistos .. ")")
  REVISA(malos == 0, malos .. " de " .. vistos .. " lugares caen fuera del mapa que se les dio: " .. tostring(ej))
end)

PASO("la basura y las preguntas al juego por lugar, bajo su tope", function()
  local ids = pnjs(1500)
  AD.OlvidarCache()
  -- (las rectas por mapa se miden una vez: primero se calientan, como en una sesión de juego)
  for i = 1, 40 do AD.Lugares(ids[i]) end
  AD.OlvidarCache()
  local preguntas = 0
  local a, b = CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos
  CM.GetMapPosFromWorldPos = function(...) preguntas = preguntas + 1 return a(...) end
  if b then CM.GetWorldPosFromMapPos = function(...) preguntas = preguntas + 1 return b(...) end end
  -- 1) solo EnMapa: los lugares ya leídos del paquete (se guardan aquí: la caché es débil)
  local mundos, lugares = {}, 0
  for i, id in ipairs(ids) do mundos[i] = AD.Mundo(id) lugares = lugares + #mundos[i] end
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  for _, mu in ipairs(mundos) do
    for _, p in ipairs(mu) do AD.EnMapa(p.c, p.wx, p.wy) end
  end
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  -- 2) AD.Lugares entero (leer el paquete y armar la lista de cada PNJ incluidos)
  mundos = nil
  AD.OlvidarCache()
  collectgarbage("collect")
  collectgarbage("stop")
  local m1 = collectgarbage("count")
  local n2 = 0
  for _, id in ipairs(ids) do n2 = n2 + #AD.Lugares(id) end
  local kb2 = collectgarbage("count") - m1
  collectgarbage("restart")
  CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos = a, b
  local porLugar, porLugar2 = kb / math.max(1, lugares), kb2 / math.max(1, n2)
  local pp = preguntas / math.max(1, lugares + n2)
  print(("EnMapa: %d lugares, %.0f KB (%.3f KB por lugar); AD.Lugares %.0f KB (%.2f KB por lugar); %d preguntas al juego (%.3f por lugar)"):format(
    lugares, kb, porLugar, kb2, porLugar2, preguntas, pp))
  REVISA(lugares > 1000, "casi no hubo lugares (" .. lugares .. ")")
  REVISA(porLugar <= TOPE_KB, ("pasar los lugares a mapas deja %.3f KB de basura por lugar (tope %.2f)"):format(porLugar, TOPE_KB))
  REVISA(porLugar2 <= TOPE_LUGARES_KB, ("AD.Lugares deja %.2f KB de basura por lugar (tope %.2f)"):format(porLugar2, TOPE_LUGARES_KB))
  REVISA(pp <= TOPE_PREGUNTAS, ("%.3f preguntas al juego por lugar (tope %.2f)"):format(pp, TOPE_PREGUNTAS))
end)
PRUEBA_FIN()
