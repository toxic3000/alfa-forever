-- Prueba de la 1.5.0, oleada 3 (B): los marcos de los mapas «e» sin Polestar.
--
-- El puente del motor llenaba N.Cliente.MARCOS_ERA; sin él quedaba vacío y
-- todo punto de mapa «e» (los pines de Mundo, Geo.DePin) daba nil en el juego.
-- Ahora cada marco se saca cuando hace falta y se recuerda:
--   1. primero lo medido con /alfa mapas (AlfaNucleoDB.mapas.marcos);
--   2. si no, el juego (C_Map.GetWorldPosFromMapPos en (0,0) y (1,1));
--   3. en combate no se mide (nil) y después sí; un mapa sin marco se recuerda;
--   4. Cl.MapaAMundo(..., "e") y Geo.DePin de Alfa_Mundo dan el punto del mundo;
--   5. el banco tiene sus marcos (de tools/mapas.json o inventados, marcados).
-- Falla con el código de antes (tools/falla_antes.py).
PRUEBA_AREA("1.5.0 o3b marcos de mapas")
PRUEBA_ENTRAR()
local Cl = AlfaBase.Cliente

local function vec(x, y) return { x = x, y = y, GetXY = function(v) return v.x, v.y end } end

PASO("1. lo medido con /alfa mapas va primero", function()
  REVISA(type(Cl.MarcoDeMapa) == "function", "falta Cl.MarcoDeMapa") if not Cl.MarcoDeMapa then return end
  CON(AlfaNucleoDB, { mapas = { marcos = { [9101] = { c = 1, top = 100, bottom = -100, left = 200, right = -200, tipo = 3 } } } }, function()
    local m = Cl.MarcoDeMapa(9101)
    REVISA(m and m.c == 1 and m.top == 100 and m.right == -200, "no tomó el marco medido")
    local c, wx, wy = Cl.MapaAMundo(9101, 50, 50, "e")
    REVISA(c == 1 and wx == 0 and wy == 0, "MapaAMundo «e» no usó el marco medido: " .. tostring(c) .. " " .. tostring(wx))
  end)
end)

PASO("2. si no, el juego (las esquinas del mapa)", function()
  local preguntas = 0
  CON(C_Map, { GetWorldPosFromMapPos = function(mapa, p)
    if mapa ~= 9102 then return nil end
    preguntas = preguntas + 1
    return 0, vec(-1000 + (p.x or 0) * -2000, 500 + (p.y or 0) * -1000)
  end }, function()
    local m = Cl.MarcoDeMapa(9102)
    REVISA(m and m.c == 0 and m.top == -1000 and m.bottom == -3000 and m.left == 500 and m.right == -500,
      "el marco del juego no salió de sus esquinas")
    local antes = preguntas
    Cl.MarcoDeMapa(9102) local _ = Cl.MARCOS_ERA[9102]
    REVISA(preguntas == antes, "se volvió a preguntar al juego por un marco ya sabido")
    local c, wx, wy = Cl.MapaAMundo(9102, 50, 50, "e")
    REVISA(c == 0 and wx == -2000 and wy == 0, "MapaAMundo «e» con el marco del juego: " .. tostring(wx) .. " " .. tostring(wy))
    -- Sin marco: se recuerda que no hay.
    REVISA(Cl.MarcoDeMapa(9103) == nil, "inventó un marco")
    local n = preguntas
    Cl.MarcoDeMapa(9103)
    REVISA(preguntas == n, "volvió a preguntar por un mapa que no tiene marco")
  end)
end)

PASO("3. en combate no se mide; después sí", function()
  CON(C_Map, { GetWorldPosFromMapPos = function(mapa, p)
    if mapa ~= 9104 then return nil end
    return 1, vec(10 - (p.x or 0) * 20, 10 - (p.y or 0) * 20)
  end }, function()
    CON(_G, { InCombatLockdown = function() return true end }, function()
      REVISA(Cl.MarcoDeMapa(9104) == nil, "midió un marco en combate")
    end)
    REVISA(Cl.MarcoDeMapa(9104) ~= nil, "tras el combate no lo midió (quedó como «no hay»)")
  end)
end)

PASO("4. los pines «e» de Mundo llegan al mundo", function()
  local MM = NS_OF("Alfa_Mundo")
  local Geo = MM and MM.Geo
  if not (Geo and Geo.DePin) then print("AVISO: sin Alfa_Mundo.Geo en el banco") return end
  CON(AlfaNucleoDB, { mapas = { marcos = { [9105] = { c = 1, top = 100, bottom = -100, left = 200, right = -200 } } } }, function()
    -- (del mundo al mapa del continente el banco no sabe: se mira lo que le llega)
    local llego
    CON(Geo, { DeYardas = function(c, wx, wy) llego = { c, wx, wy } return llego end }, function()
      Geo.DePin({ map = 9105, x = 50, y = 50, f = "e" })
    end)
    REVISA(llego and llego[1] == 1 and llego[2] == 0 and llego[3] == 0, "un pin «e» no llegó al mundo (Geo.DePin no tuvo su marco)")
  end)
end)

PASO("5. el banco tiene marcos y dice de dónde", function()
  REVISA(BANCO_MARCOS_FUENTE == "sinteticos" or BANCO_MARCOS_FUENTE == "mapas.json", "el banco no cargó tools/banco/marcos.lua")
  REVISA(rawget(Cl.MARCOS_ERA, 1411) ~= nil, "el banco no trae el marco de Durotar")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
