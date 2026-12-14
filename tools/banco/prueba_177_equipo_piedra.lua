-- Prueba de la 1.7.7: piedra de afilar o contrapeso antes del jefe (mejora 37).
--
-- «Lleva a esta mazmorra» y el aviso antes del jefe solo pensaban en venenos de pícaro: la piedra de afilar comprada se
-- quedaba en la bolsa. Ahora, si llevas una que le sirve a tu arma y tu arma no tiene nada, Co.Faltas lo dice (en la
-- línea que ya existía, sin aviso nuevo). Si ya está afilada o no llevas, nada.
PRUEBA_AREA("1.7.7 piedra de afilar antes del jefe")
dofile("tools/banco/equipo177.lua")
PRUEBA_ENTRAR()
local Co = NS_OF("Alfa_Mazmorras").Consumibles

Q177.Objeto(97731, "INVTYPE_2HWEAPON", 2, 8, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20 }) -- espada de dos manos
Q177.Objeto(97732, "INVTYPE_2HWEAPON", 2, 5, 20, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20 }) -- maza de dos manos
Q177.Poner(16, 97731)

local llevas = {}
local CI = C_Item
local cuenta0 = CI.GetItemCount
CI.GetItemCount = function(x, ...) local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) if llevas[id] then return llevas[id] end return cuenta0(x, ...) end
CI.GetWeaponEnchantInfo = nil
local afilada = false
GetWeaponEnchantInfo = function() return afilada, afilada and 1800000 or nil, afilada and 1 or nil, nil, false end

local function dice(faltas, que)
  for _, t in ipairs(faltas or {}) do if t:find(que, 1, true) then return true end end
  return false
end

PASO("con piedra en la bolsa y la espada sin nada: lo dice", function()
  llevas[2871] = 3
  local f = Co.Faltas(false)
  REVISA(dice(f, "piedra de afilar"), "llevas una piedra de afilar y tu espada sin nada, y no lo dice")
end)

PASO("con el arma ya afilada: nada", function()
  afilada = true
  REVISA(not dice(Co.Faltas(false), "piedra de afilar"), "te pide afilar un arma que ya está afilada")
  afilada = false
end)

PASO("sin piedra: nada (no empuja compras)", function()
  llevas[2871] = nil
  REVISA(not dice(Co.Faltas(false), "piedra de afilar") and not dice(Co.Faltas(false), "contrapeso"), "te habla de piedras que no llevas")
end)

PASO("una maza con contrapeso; la piedra de afilar no le sirve", function()
  Q177.Poner(16, 97732)
  llevas[2871] = 2
  REVISA(not dice(Co.Faltas(false), "piedra de afilar"), "a una maza le pide piedra de afilar")
  llevas[3241] = 1
  REVISA(dice(Co.Faltas(false), "contrapeso"), "llevas un contrapeso y tu maza sin nada, y no lo dice")
  llevas[2871], llevas[3241] = nil, nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
