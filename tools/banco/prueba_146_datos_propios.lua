-- Prueba de la 1.4.6: datos propios (fase 2 de docs/PLAN-SIN-POLESTAR.md).
--
-- /alfa mapas mide los mapas con lo que dice el propio juego (no con lo que
-- Polestar leyó del cliente): el marco de cada mapa en el mundo y qué zona hay
-- en cada punto de cada continente, para que tools/datos.py ponga cada PNJ en
-- su zona aunque los marcos de dos zonas se encimen en el borde.
PRUEBA_AREA("1.4.6 datos propios")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

-- Un mundo chico: el continente 9001 (2000 yd por lado), dos zonas que se
-- enciman en la franja del centro (9002 a la izquierda, 9003 a la derecha) y un
-- pedazo chico (9004, tipo 5) dentro de 9002, que debe contar como 9002.
local MUNDO = {
  [9001] = { tipo = 2, c = 1, top = 1000, left = 1000, bottom = -1000, right = -1000 },
  [9002] = { tipo = 3, padre = 9001, c = 1, top = 1000, left = 1000, bottom = -1000, right = -200 },
  [9003] = { tipo = 3, padre = 9001, c = 1, top = 1000, left = 200, bottom = -1000, right = -1000 },
  [9004] = { tipo = 5, padre = 9002, c = 1, top = 1000, left = 1000, bottom = 800, right = 800 },
}
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local viejo = {}
for _, k in ipairs({ "GetMapInfo", "GetWorldPosFromMapPos", "GetMapInfoAtPosition", "IsCityMap" }) do viejo[k] = C_Map[k] end
-- 1.5.0 (oleada 3): la 9003 es una ciudad (como dice el juego con C_Map.IsCityMap).
C_Map.IsCityMap = function(id) return id == 9003 end
C_Map.GetMapInfo = function(id)
  local m = MUNDO[id]
  if not m then return nil end
  return { mapID = id, mapType = m.tipo, parentMapID = m.padre or 947 }
end
C_Map.GetWorldPosFromMapPos = function(id, p)
  local m = MUNDO[id]
  if not m then return nil end
  local x, y = p:GetXY()
  return m.c, V2(m.top + (m.bottom - m.top) * y, m.left + (m.right - m.left) * x)
end
C_Map.GetMapInfoAtPosition = function(id, x, y)
  if id ~= 9001 then return nil end
  if x < 0.1 and y < 0.1 then return C_Map.GetMapInfo(9004) end
  return C_Map.GetMapInfo(x < 0.5 and 9002 or 9003)
end

PASO("/alfa mapas mide marcos y zonas, y lo guarda", function()
  local Mp = N.Mapas
  REVISA(Mp ~= nil, "no existe /alfa mapas (Alfa_Nucleo/Mapas.lua)")
  if not Mp then return end
  Mp.TOPE, Mp.LADO = 9010, 40
  if AlfaNucleoDB then AlfaNucleoDB.mapas = nil end
  A.RunCommand("mapas")
  for _ = 1, 400 do
    if not Mp.Midiendo() then break end
    TIEMPO_CORTO(0.05)
  end
  REVISA(not Mp.Midiendo(), "la medición no terminó")
  local g = AlfaNucleoDB and AlfaNucleoDB.mapas
  REVISA(type(g) == "table", "no quedó nada en AlfaNucleoDB.mapas")
  if type(g) ~= "table" then return end
  local m = g.marcos and g.marcos[9002]
  REVISA(m and m.c == 1 and m.top == 1000 and m.left == 1000 and m.bottom == -1000 and m.right == -200,
    "el marco de la zona 9002 no salió como lo da el juego")
  REVISA(g.marcos[9001] and g.marcos[9001].tipo == 2, "el continente no quedó anotado como continente")
  REVISA(g.marcos[1] == nil, "anotó un mapa que el juego no tiene")
  -- 1.5.0: la marca de ciudad (tools/territorios.py no les arma máscara)
  REVISA(g.marcos[9003] and g.marcos[9003].ciudad == true, "la ciudad 9003 no quedó marcada como ciudad")
  REVISA(g.marcos[9002] and g.marcos[9002].ciudad == nil, "una zona que no es ciudad quedó marcada como ciudad")
  local filas = g.rejilla and g.rejilla[9001]
  REVISA(type(filas) == "table" and #filas == 40, "la rejilla del continente no tiene sus 40 filas")
  REVISA(Mp.ZonaEn(filas, g.lado, 0.45, 0.5) == 9002, "en la franja encimada (izquierda) no dice la zona 9002")
  REVISA(Mp.ZonaEn(filas, g.lado, 0.55, 0.5) == 9003, "en la franja encimada (derecha) no dice la zona 9003")
  REVISA(Mp.ZonaEn(filas, g.lado, 0.02, 0.02) == 9002, "el pedazo chico no cuenta como su zona")
  local nombres = false
  for _, v in pairs(g.marcos) do if v.name or v.nombre then nombres = true end end
  REVISA(not nombres, "guardó nombres de mapas (solo van números)")
end)

local combateReal = InCombatLockdown
local function ENTER_COMBAT()
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
end
local function LEAVE_COMBAT()
  InCombatLockdown = combateReal
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end

PASO("en combate no mide: espera a que termine", function()
  local Mp = N.Mapas
  if not Mp then return end
  AlfaNucleoDB.mapas = nil
  ENTER_COMBAT()
  Mp.Medir()
  TIEMPO_CORTO(0.5)
  local f = Mp.Midiendo()
  REVISA(f and AlfaNucleoDB.mapas == nil, "midió en pleno combate")
  LEAVE_COMBAT()
  for _ = 1, 400 do
    if not Mp.Midiendo() then break end
    TIEMPO(1)
  end
  REVISA(type(AlfaNucleoDB.mapas) == "table", "no terminó al salir de combate")
end)

for k, f in pairs(viejo) do C_Map[k] = f end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
