-- Prueba de la 1.7.9 (mejora 60): el botín de las mazmorras suma lo que venciste.
--
-- En el juego de Toxic, «Lo que cae donde estoy» dentro de una mazmorra mostraba 6 de las 8 criaturas que
-- venció: la lista de una mazmorra solo traía las de las bases (DatosBotin.lua, AD.EnemigosDeZona con "m<mapa>").
-- Lo que se abría dentro ya contaba su botín, pero no de qué mazmorra era. Ahora se anota el mapa de la
-- instancia (si no llega en secreto) y la lista lo suma. Una mazmorra de Forever que las bases no traen sale
-- también en la lista de zonas de la Enciclopedia.
PRUEBA_AREA("1.7.9 botín de mazmorra con lo vencido")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ap, AD = N.Aprende, AlfaDatos
Ap.Olvidar()
AD.Cargar()
AD.CargarBotin()

local FOREVER = 264904 -- un bandido de Forever: no está en las bases
local function tiene(ref, npc)
  for _, e in ipairs(AD.EnemigosDeZona(ref) or {}) do if e.id == npc then return e end end
end
local n = 0
local function abrir(npc)
  n = n + 1
  local g = ("Creature-0-4378-36-12-%d-%08X"):format(npc, n)
  local antes = { rawget(_G, "GetNumLootItems"), rawget(_G, "GetLootSlotLink"), rawget(_G, "GetLootSourceInfo") }
  rawset(_G, "GetNumLootItems", function() return 1 end)
  rawset(_G, "GetLootSlotLink", function() return "|cffffffff|Hitem:2589::::::::|h[Paño]|h|r" end)
  rawset(_G, "GetLootSourceInfo", function() return g, 1 end)
  FIRE_EVENT("LOOT_OPENED")
  rawset(_G, "GetNumLootItems", antes[1]) rawset(_G, "GetLootSlotLink", antes[2]) rawset(_G, "GetLootSourceInfo", antes[3])
end

-- 6 de las Minas de la Muerte que traen las bases, y 2 que no están en su lista (una de las bases de otra
-- zona y una de Forever): como en el juego de Toxic.
local base = {}
for _, e in ipairs(AD.EnemigosDeZona("m36") or {}) do if #base < 6 then base[#base + 1] = e.id end end
local otra
for _, e in ipairs(AD.EnemigosDeZona(1436) or {}) do if not tiene("m36", e.id) then otra = e.id break end end
REVISA(#base == 6 and otra and not tiene("m36", FOREVER), "el banco no tiene las criaturas para la escena")

PASO("dentro de las Minas de la Muerte: las 8 que venciste salen en su lista", function()
  local m = FIEL_MAZMORRA(36)
  TIEMPO(1)
  for _, npc in ipairs(base) do abrir(npc) end
  abrir(otra) abrir(FOREVER) abrir(FOREVER)
  local salen = 0
  for _, npc in ipairs(base) do if tiene("m36", npc) then salen = salen + 1 end end
  if tiene("m36", otra) then salen = salen + 1 end
  local f = tiene("m36", FOREVER)
  if f then salen = salen + 1 end
  print(("KPI 60: criaturas vencidas que salen en su lista: %d de 8 (antes 6 de 8)"):format(salen))
  REVISA(salen == 8, "de las 8 que venciste salen " .. salen .. " en la lista de la mazmorra")
  REVISA(f and f.visto and f.n == 2, "la de Forever no dice que la viste tú ni cuántas veces la abriste")
  REVISA(not tiene(1436, FOREVER), "lo de la mazmorra se coló en la zona de afuera")
  m.Salir()
end)

PASO("una mazmorra de Forever que las bases no traen", function()
  REVISA(AD.EnemigosDeZona("m3065") == nil, "una mazmorra sin nada abierto ya tiene enemigos")
  local m = FIEL_MAZMORRA(3065)
  TIEMPO(1)
  abrir(FOREVER)
  m.Salir()
  REVISA(tiene("m3065", FOREVER), "lo que venciste en El Salón de Señores Feudales no sale en su lista")
  local _, ms = AD.ZonasConEnemigos()
  local esta = false
  for _, id in ipairs(ms) do if id == 3065 then esta = true end end
  REVISA(esta, "la mazmorra de Forever no sale entre las que tienen enemigos")
end)

PASO("si el mapa de la mazmorra llega en secreto, no se anota", function()
  local m = FIEL_MAZMORRA(3066)
  local GI = rawget(_G, "GetInstanceInfo")
  rawset(_G, "GetInstanceInfo", function() return "Mazmorra", "party", 1, "Normal", 5, 0, false, SECRETO(3066), 5 end)
  TIEMPO(1)
  abrir(FOREVER)
  rawset(_G, "GetInstanceInfo", GI)
  m.Salir()
  REVISA(not tiene("m3066", FOREVER), "anotó una mazmorra cuyo número llegó en secreto")
end)

PASO("afuera no se anota ninguna mazmorra", function()
  local antes = Ap.MapasMazmorra and #Ap.MapasMazmorra() or 0
  abrir(FOREVER)
  REVISA((Ap.MapasMazmorra and #Ap.MapasMazmorra() or 0) == antes, "anotó una mazmorra estando afuera")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
