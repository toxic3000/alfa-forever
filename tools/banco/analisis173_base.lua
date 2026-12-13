-- banco: BANCO_FIEL=1
-- Análisis (1.7.3, el «antes»): cuánto cuesta, en un solo cuadro y con el reloj de la máquina, ponerte la caña de pescar,
-- ponerte otra pieza, empezar una pelea con los puntos del minimapa a la vista y buscar en Alfa. Solo mide.
PRUEBA_AREA("1.7.3 base")
local fmt, reloj = string.format, os.clock
JUGADOR_TOXIC()
local CANA = 6256
Enum.ItemClass = Enum.ItemClass or {} Enum.ItemClass.Weapon = 2
Enum.ItemWeaponSubclass = Enum.ItemWeaponSubclass or {} Enum.ItemWeaponSubclass.Fishingpole = 20
local puesto = {}
local linkDe = function(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r" end
local antesL, antesI = GetInventoryItemLink, GetInventoryItemID
GetInventoryItemLink = function(u, r) if puesto[r] then return linkDe(puesto[r]) end return antesL(u, r) end
GetInventoryItemID = function(u, r) if puesto[r] then return puesto[r] end return antesI(u, r) end
local function info(id) if id == CANA then return id, "Arma", "Caña", "INVTYPE_2HWEAPON", 132931, 2, 20 end end
local gi = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(x) local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) if id == CANA then return info(id) end return gi(x) end
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 30)
local N = AlfaNucleo
local function mide(nombre, fn)
  collectgarbage("collect") collectgarbage("stop")
  local p, t = #ALL_FRAMES(), reloj()
  fn()
  local ms = (reloj() - t) * 1000
  collectgarbage("restart")
  print(fmt("MEDIDA %s: %.0f ms en un cuadro, %d marcos nuevos", nombre, ms, #ALL_FRAMES() - p))
end
PASO("equipo", function()
  mide("ponerte una pieza cualquiera", function() FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 5, false) end)
  puesto[16] = CANA
  mide("ponerte la caña (1.ª vez)", function() FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false) end)
  local M = NS_OF("Alfa_Pesca")
  local Eq = M and (M.Eq or M.Equipo)
  print("MODO", M and M.E and M.E.modo, "cana puesta", Eq and Eq.CanaPuesta and Eq.CanaPuesta(), "sabe", M and M.SabePesca and M.SabePesca(), "dormido", M and M.Dormido and M.Dormido())
  CUADROS_JUEGO(2, 30)
  puesto[16] = nil
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false)
  CUADROS_JUEGO(2, 30)
  print("MODO al quitártela", M and M.E and M.E.modo)
  puesto[16] = CANA
  mide("ponerte la caña (2.ª vez)", function() FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false) end)
  CUADROS_JUEGO(2, 30)
  puesto[16] = nil
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 16, false)
  CUADROS_JUEGO(2, 30)
end)
PASO("buscar", function()
  local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
  N.Ventana.Abrir("inicio")
  CUADROS_JUEGO(1, 30)
  for _, q in ipairs({ "mision", "cobre", "mapa", "lobo" }) do
    local peor, suma = 0, 0
    collectgarbage("collect")
    local t0 = reloj()
    O.SetQuery(q)
    local alEscribir = (reloj() - t0) * 1000
    for _ = 1, 60 do
      local t = reloj()
      CUADRO_JUEGO(1 / 30)
      local ms = (reloj() - t) * 1000
      suma = suma + ms
      if ms > peor then peor = ms end
    end
    print(fmt("MEDIDA buscar «%s»: %.0f ms al escribir y %.0f ms el cuadro más largo de los 2 s siguientes", q, alEscribir, peor))
  end
end)
PRUEBA_FIN("base 1.7.3")
