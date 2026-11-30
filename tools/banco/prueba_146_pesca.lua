-- Prueba de la 1.4.6 (Toxic): «la espada de la barra de pesca no funciona:
-- se sube el volumen y se quita la caña, pero no se ponen las armas», fuera y
-- dentro de combate. Antes, si la macro de la espada había corrido, Alfa daba
-- por hecho que tus armas ya estaban y no las volvía a pedir.
SNAPSHOTS = {}
local pasos = 0
local function step(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 700)) end
  end
end
local function check(cond, msg) if not cond then NOTE("1.4.6 pesca", msg) end end
local function T(n) RUN_TIMERS(n or 3) end

---------------------------------------------------------------------------
-- El juego simulado: una caña, una espada, un escudo y un sombrero
---------------------------------------------------------------------------
local CANA, ESPADA, ESCUDO, GORRO, GORRO_PESCA = 6256, 25, 2129, 1000, 1001
local function enlace(id, nombre) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. nombre .. "]|h|r" end
local L_CANA, L_ESPADA, L_ESCUDO, L_GORRO = enlace(CANA, "Caña de pescar"), enlace(ESPADA, "Espada corta"), enlace(ESCUDO, "Escudo"), enlace(GORRO, "Gorro")
-- 1.5.0: la mochila del banco trae cosas (api.lua, BANCO_BOLSAS): como en el juego,
-- tus armas y tu gorro de siempre van en ella mientras pescas.
for s, x in ipairs({ { ESPADA, L_ESPADA }, { ESCUDO, L_ESCUDO }, { GORRO, L_GORRO } }) do
  BANCO_BOLSAS[0][10 + s] = { itemID = x[1], stackCount = 1, quality = 1, hyperlink = x[2], iconFileID = 134400 }
end
local INFO = {
  [CANA] = { "INVTYPE_2HWEAPON", 2, 20 }, [ESPADA] = { "INVTYPE_WEAPON", 2, 7 },
  [ESCUDO] = { "INVTYPE_SHIELD", 4, 6 }, [GORRO] = { "INVTYPE_HEAD", 4, 1 }, [GORRO_PESCA] = { "INVTYPE_HEAD", 4, 1 },
}
Enum.ItemClass = { Weapon = 2, Armor = 4, Consumable = 0 }
Enum.ItemWeaponSubclass = { Fishingpole = 20 }
C_Item.GetItemInfoInstant = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  local i = id and INFO[id]
  if not i then return nil end
  return id, "", "", i[1], 134400, i[2], i[3]
end
local puesto = { [16] = L_CANA, [1] = L_GORRO }
GetInventoryItemLink = function(_, r) return puesto[r] end
GetInventoryItemID = function(_, r) local l = puesto[r] return l and tonumber(l:match("item:(%d+)")) end
local equipados = {}
C_Item.EquipItemByName = function(l, r)
  equipados[#equipados + 1] = { l, r }
  if InCombatLockdown() and r ~= 16 and r ~= 17 then NOTE("1.3.7 pesca", "se pidió armadura en combate: ranura " .. tostring(r)) end
  puesto[r] = l
end
local combate = false
InCombatLockdown = function() return combate end
local avisos = {}

FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
T(10)

local P = NS_OF("Alfa_Pesca")
local N = AlfaNucleo
local Eq, Pe, E = P.Eq, P.Pelear, P.E
check(Eq and Pe and E, "no está el módulo de pesca o Pelear.lua")
if not (Eq and Pe and E) then print(string.format("PRUEBA: 1.3.7 pesca, %d pasos, %d errores", pasos, #ERRORS)) return end

local aviso = N.Kit.Aviso
N.Kit.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
local function ultimoAviso(id)
  for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end
  return nil
end

local boton = rawget(_G, "AlfaPescaPelear")
check(boton and boton.GetAttribute, "no existe el botón seguro AlfaPescaPelear")
-- Nunca SetAttribute en combate.
local enCombateAttr = {}
local setAttr = boton.SetAttribute
boton.SetAttribute = function(self, k, v)
  if InCombatLockdown() then enCombateAttr[#enCombateAttr + 1] = k end
  return setAttr(self, k, v)
end

boton.Icono.SetDesaturated = function(self, v) self._desat = v and true or false end

local function recordar()
  local d = N.DatosPersonaje("pesca")
  d.equipoNormal = { [16] = L_ESPADA, [17] = L_ESCUDO, [1] = L_GORRO }
  puesto[16], puesto[17], puesto[1] = L_CANA, nil, enlace(GORRO_PESCA, "Gorro de pesca")
end


local errores = {}
local anotar = N.AnotarError
N.AnotarError = function(m, p) errores[#errores + 1] = tostring(m) return anotar(m, p) end

step("fuera de combate: la macro quita la caña pero no pone las armas -> Alfa las pone", function()
  recordar()
  P.AbrirModo()
  T(5)
  P.Barra.Desplegar()
  equipados = {}
  errores = {}
  -- Lo que vio Toxic: la caña se fue y la mano quedó vacía.
  puesto[16], puesto[17] = nil, nil
  boton:GetScript("PostClick")(boton, "LeftButton", false)
  T(10)
  check(puesto[16] == L_ESPADA, "no te puso la espada (mano: " .. tostring(puesto[16]) .. ")")
  check(puesto[17] == L_ESCUDO, "no te puso el escudo (otra mano: " .. tostring(puesto[17]) .. ")")
  check(not P.Modo(), "el modo pesca siguió abierto")
  local diag = false
  for _, e in ipairs(errores) do if e:find("la espada no puso tus armas", 1, true) then diag = e end end
  check(diag, "no quedó anotado en /alfa errores por qué no funcionó la macro")
  check(diag and not diag:find("Espada corta", 1, true), "lo anotado trae el nombre de tu objeto")
end)

step("fuera de combate: si la macro sí funcionó, no se piden otra vez", function()
  recordar()
  P.AbrirModo()
  T(5)
  P.Barra.Desplegar()
  equipados = {}
  puesto[16], puesto[17] = L_ESPADA, L_ESCUDO
  boton:GetScript("PostClick")(boton, "LeftButton", false)
  T(10)
  local armas = 0
  for _, x in ipairs(equipados) do if x[2] == 16 or x[2] == 17 then armas = armas + 1 end end
  check(armas == 0, "pidió otra vez las armas que ya tenías puestas")
end)

step("en combate: si la macro no las puso, te lo dice y vuelven al terminar", function()
  recordar()
  P.AbrirModo()
  T(5)
  avisos, equipados, errores = {}, {}, {}
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  combate = true
  T(3)
  -- La macro no hizo nada: la caña sigue en la mano.
  boton:GetScript("PostClick")(boton, "LeftButton", false)
  T(5)
  check(ultimoAviso("pesca.pelear.fallo"), "no te dijo que no pudo ponerte las armas")
  check(#equipados == 0, "en combate se pidió equipo por código")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  T(10)
  check(puesto[16] == L_ESPADA and puesto[17] == L_ESCUDO, "al terminar la pelea no volvieron tus armas")
end)

print(string.format("PRUEBA: 1.4.6 pesca, %d pasos, %d errores", pasos, #ERRORS))
