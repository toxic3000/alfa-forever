-- Prueba de la 1.8.8 (mazmorras, 1 y 2): el plano de una mazmorra es honesto con tu lugar.
--
-- Dentro de las mazmorras de Forever el juego no da tu lugar (o lo da escondido, o de otra instancia). Alfa ya
-- decía «aproximado» para la huella, pero un punto del juego bien fuera del plano se pegaba al borde (0,99) como
-- si fueras tú ahí, y el texto era siempre el mismo sin importar por qué. Ahora:
--   L1  un punto lejos del plano no se pinta (antes: la flecha en el borde)
--   L2  dentro del plano, tu lugar sigue saliendo donde estás
--   L3  Md.SinLugar() dice por qué no hay lugar: nada, secreto, otra instancia o fuera del plano
--   L4  el texto del plano dice ese porqué (no siempre «el juego no dice»)
PRUEBA_AREA("1.8.8 lugar honesto")
local adentro, instancia = false, 36
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Mazmorra", "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N, AD = AlfaNucleo, AlfaDatos
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md = Mz.D, Mz.MapaDentro
AD.Cargar()
C_Map.GetBestMapForUnit = (function(f) return function(u) if adentro then return nil end return f(u) end end)(C_Map.GetBestMapForUnit)
N.Set(D.ID, "historia", false)

local pos, modo = nil, "normal" -- modo: normal | secreto | nada | otra
UnitPosition = function(u)
  if not adentro or u ~= "player" or modo == "nada" or not pos then return nil end
  if modo == "secreto" then return SECRETO(pos[1]), SECRETO(pos[2]), SECRETO(pos[3]), SECRETO(pos[4]) end
  return pos[1], pos[2], pos[3], (modo == "otra") and 999 or pos[4]
end
local key, pp, v

PASO("el plano propio de una mazmorra de Forever", function()
  adentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  key = AD.ClaveMazmorra(instancia)
  pp = Md.PlanoPropio(key)
  v = pp and pp.vistas and pp.vistas[1]
  REVISA(pp and v and v.caja, "no hay plano propio de la mazmorra " .. tostring(key))
end)
if not (pp and v) then PRUEBA_FIN() return end
local c = v.caja
-- un punto del mundo que cae en (px, py) del plano (0-1): wy = -(x0 + px*ancho), wx = -(y0 + py*alto)
local function punto(px, py) return -(c.y0 + py * c.alto), -(c.x0 + px * c.ancho), (v.desde and v.hasta and v.hasta < math.huge and v.desde > -math.huge) and (v.desde + v.hasta) / 2 or 0 end

PASO("L2: dentro del plano, tu lugar sale donde estás", function()
  local wx, wy, z = punto(0.4, 0.6)
  pos, modo = { wx, wy, z, instancia }, "normal"
  local x, y = Md.PosicionPropia(v.mapa)
  REVISA(x and y and math.abs(x - 0.4) < 0.02 and math.abs(y - 0.6) < 0.02, "dentro del plano salió " .. tostring(x) .. ", " .. tostring(y))
  REVISA(Md.SinLugar and Md.SinLugar() == nil, "con lugar, SinLugar debe ser nil")
end)

PASO("L1: un punto lejos del plano no se pinta como si fueras tú", function()
  local wx, wy, z = punto(3.5, -2.5)
  pos, modo = { wx, wy, z, instancia }, "normal"
  local x, y = Md.PosicionPropia(v.mapa)
  REVISA(x == nil and y == nil, string.format("un punto fuera del plano se pegó al borde: %s, %s", tostring(x), tostring(y)))
  -- (la orilla sí se perdona: apenas afuera, sigue siendo tu lugar)
  wx, wy, z = punto(1.04, 0.5)
  pos = { wx, wy, z, instancia }
  x = Md.PosicionPropia(v.mapa)
  REVISA(x ~= nil, "apenas afuera de la orilla se perdió tu lugar")
end)

PASO("L3: SinLugar dice por qué no hay lugar", function()
  REVISA(type(Md.SinLugar) == "function", "falta Md.SinLugar")
  if type(Md.SinLugar) ~= "function" then return end
  local wx, wy, z = punto(0.5, 0.5)
  pos, modo = { wx, wy, z, instancia }, "nada"
  Md.PosicionPropia(v.mapa)
  REVISA(Md.SinLugar() == "nada", "sin dato: " .. tostring(Md.SinLugar()))
  modo = "secreto"
  Md.PosicionPropia(v.mapa)
  REVISA(Md.SinLugar() == "secreto", "secreto: " .. tostring(Md.SinLugar()))
  modo = "otra"
  Md.PosicionPropia(v.mapa)
  REVISA(Md.SinLugar() == "otra", "otra instancia: " .. tostring(Md.SinLugar()))
  local fx, fy, fz = punto(4, 4)
  pos, modo = { fx, fy, fz, instancia }, "normal"
  Md.PosicionPropia(v.mapa)
  REVISA(Md.SinLugar() == "fuera", "fuera del plano: " .. tostring(Md.SinLugar()))
end)

PASO("L4: el texto del plano dice el porqué", function()
  local fx, fy, fz = punto(4, 4)
  pos, modo = { fx, fy, fz, instancia }, "normal"
  TIEMPO(1)
  local ok, s = pcall(Md.Leer)
  REVISA(ok, "Md.Leer truena: " .. tostring(s))
  REVISA(ok and s and s.x == nil, "con el punto fuera del plano el estado trae un lugar")
  modo = "secreto"
  ok, s = pcall(Md.Leer)
  REVISA(ok and s and s.x == nil, "con tu lugar en secreto el estado trae un lugar")
  REVISA(Md.SinLugar and Md.SinLugar() == "secreto", "el estado no recordó el secreto: " .. tostring(Md.SinLugar and Md.SinLugar()))
end)

PASO("salir", function()
  adentro, pos = false, nil
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(2)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
