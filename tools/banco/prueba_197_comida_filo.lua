-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.7 (punto 10): comida y filo.
--
-- La comida que da un beneficio, la piedra de afilar, el aceite y el veneno se quedaban en la bolsa: Alfa solo los
-- nombraba antes de un jefe. Ahora hay un botón más en la fila de tu recuadro, fuera de pelea, con lo que YA llevas y no
-- traes puesto, de una cosa a la vez. Es el botón seguro del juego (type=item y target-slot): lo aprietas tú.
--   F1  guerrero con espada: la mejor piedra que su nivel permite, directo a su arma principal
--   F2  tras el clic sigue la comida, la mejor que puede comer; con «Bien alimentado» y filo, no se ve
--   F3  en pelea se guarda antes de que el juego cierre los botones y nada protegido cambia; al salir, vuelve
--   F4  calla: ciudad, montura, apagado, con candado y si el juego esconde lo que traes puesto
--   F5  pícaro: veneno instantáneo en la principal y mortal en la otra; maza: contrapeso; mago: aceite, no piedra
--   F6  una comida de Forever que Alfa no conoce se reconoce por su cuadro; sin ese cuadro, no se ofrece
--   F7  sin nada de eso en las bolsas, ni botón ni vigilancia
-- Con el código de antes no existe el botón: falla.
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.7 comida y filo")
local T = R170
local CLASE, ARMAS, FILO, BUFOS = "WARRIOR", { [16] = 7, [17] = nil }, {}, {}
local ESCONDE, CIUDAD, MONTA = false, false, false
local uc = UnitClass
UnitClass = function(u, ...) if u == "player" then return CLASE, CLASE, 1 end return uc(u, ...) end
GetInventoryItemID = function(u, r) return u == "player" and ARMAS[r] and 90000 + r or nil end
GetWeaponEnchantInfo = function()
  if ESCONDE then return SECRETO(true), SECRETO(1), SECRETO(0), SECRETO(1), SECRETO(true), SECRETO(1), SECRETO(0), SECRETO(1) end
  return FILO[16] ~= nil, FILO[16], 0, 1, FILO[17] ~= nil, FILO[17], 0, 1
end
IsResting = function() return CIUDAD end
IsMounted = function() return MONTA end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex = function(u, i, f)
  if u ~= "player" or f ~= "HELPFUL" then return nil end
  local id = BUFOS[i]
  if not id then return nil end
  if ESCONDE then return { spellId = SECRETO(id), name = SECRETO("x") } end
  return { spellId = id, name = "Beneficio " .. id }
end
local gn = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) if id == 19705 then return "Bien alimentado" end return gn(id) end
local N = T.Entrar()
local NIVEL = { [2863] = 5, [2871] = 15, [7964] = 25, [12404] = 35, [18262] = 50, [3241] = 15, [2683] = 5, [4457] = 25, [12216] = 40, [6950] = 36,
  [2892] = 30, [20746] = 30, [99001] = 20, [99002] = 20 }
local CONSUMIBLE = { [99001] = true, [99002] = true }
local gi, gx = C_Item.GetItemInfoInstant, C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(id)
  if id == 90016 or id == 90017 then return id, "Arma", "", "", 1, 2, ARMAS[id - 90000] end
  if NIVEL[id] then return id, "Consumible", "", "", 1, CONSUMIBLE[id] and 0 or 7, 5 end
  return gi(id)
end
C_Item.GetItemInfo = function(id, ...) if NIVEL[id] then return "Cosa " .. id, "", 1, 10, NIVEL[id] end if gx then return gx(id, ...) end end
local Co, Mz = NS_OF("Alfa_Comodidades"), NS_OF("Alfa_Mazmorras")
local Bt, Rs = Co.Botones, T.Ru.Rastreador
if not REVISA(rawget(_G, "AlfaReadyButton") or (AlfaMazmorras or {}).PorPoner, "no hay botón de comida y filo") then return PRUEBA_FIN() end
local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local B0 = bloqueos()
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function bolsa(t) for k in pairs(T.bolsa) do T.bolsa[k] = nil end for i, id in ipairs(t) do T.bolsa[i] = { id = id, nombre = "Cosa " .. id, n = 3 } end end
local function pintar() FIRE_EVENT("BAG_UPDATE_DELAYED") Bt.Repasar() TIEMPO(3) Rs.Pintar() RUN_TIMERS(1) end
local function b() return rawget(_G, "AlfaReadyButton") end
local function lleva() local x = b() return x and x:IsShown() and x:GetAttribute("item") or nil end
local function clic() for _, f in ipairs(b()._hooks and b()._hooks.PostClick or {}) do f(b(), "LeftButton", false) end if not b()._hooks then FIRE(b(), "PostClick", "LeftButton", false) end TIEMPO(2) end
local function olvidar() TIEMPO(40) end -- (lo del clic deja de callar)

PASO("F1: la mejor piedra que tu nivel permite, a tu arma principal", function()
  bolsa({ 2863, 7964, 12404, 18262, 3241 })
  Rs.Mostrar() pintar()
  if not REVISA(b(), "no existe AlfaReadyButton") then return end
  REVISA(lleva() == "item:12404" and b():GetAttribute("type") == "item", "no lleva la 12404: " .. tostring(lleva()))
  REVISA(b():GetAttribute("target-slot") == 16, "no va al arma principal: " .. tostring(b():GetAttribute("target-slot")))
  local dice
  for _, a in ipairs(Bt.Acciones() or {}) do if a.clave == "poner" then dice = a.texto end end
  REVISA(dice and dice:find("En tu arma", 1, true), "el recuadro no dice qué hace: " .. tostring(dice))
  REVISA(b().alfaDentro, "no va dentro del recuadro")
end)

PASO("F2: tras el clic, la comida; con todo puesto, no se ve", function()
  bolsa({ 12404, 2683, 4457, 12216 }) pintar()
  REVISA(lleva() == "item:12404", "primero el arma: " .. tostring(lleva()))
  clic() FILO[16] = 1800000 pintar()
  REVISA(lleva() == "item:4457", "no ofrece la mejor comida que puede comer (la 4457): " .. tostring(lleva()))
  REVISA(b():GetAttribute("target-slot") == nil, "la comida lleva ranura de arma")
  clic()
  REVISA(lleva() == nil, "sigue ofreciendo comida mientras come")
  BUFOS = { 19709 } olvidar()
  REVISA(lleva() == nil, "con «Bien alimentado» y filo sigue a la vista: " .. tostring(lleva()))
  BUFOS = {} TIEMPO(12)
  REVISA(lleva() == "item:4457", "se acabó el beneficio y no volvió solo: " .. tostring(lleva()))
end)

PASO("F3: en pelea se guarda y nada protegido cambia", function()
  local x, puestos = b(), 0
  local sa = x.SetAttribute
  x.SetAttribute = function(self, ...) if candado then puestos = puestos + 1 end return sa(self, ...) end
  FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true RUN_TIMERS(1)
  REVISA(x:GetAttribute("item") == nil, "en la pelea sigue armado: " .. tostring(x:GetAttribute("item")))
  FILO[16] = nil bolsa({ 7964 }) FIRE_EVENT("BAG_UPDATE_DELAYED") Bt.Repasar() TIEMPO(12)
  REVISA(puestos == 0 and x:GetAttribute("item") == nil, "en la pelea cambió " .. puestos .. " atributos")
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(3)
  REVISA(lleva() == "item:7964", "al salir de la pelea no volvió: " .. tostring(lleva()))
  x.SetAttribute = sa
end)

PASO("F4: cuándo calla", function()
  CIUDAD = true pintar() REVISA(lleva() == nil, "sale en la ciudad") CIUDAD = false
  MONTA = true pintar() REVISA(lleva() == nil, "sale en montura") MONTA = false
  pintar() REVISA(lleva() == "item:7964", "no volvió al bajar")
  N.PonerAjuste("qol.readyButton", false) pintar() REVISA(lleva() == nil, "apagado, sigue a la vista")
  N.PonerAjuste("qol.readyButton", true) pintar() REVISA(lleva() == "item:7964", "prendido no vuelve")
  local de = AlfaComodidades.Proteger
  de("prueba197", function(id) return id == 7964 and "guardado" or nil end) pintar()
  REVISA(lleva() == nil, "ofrece gastar lo que guardas") de("prueba197", nil)
  bolsa({ 7964, 4457 }) BUFOS = { 19709 } ESCONDE = true pintar()
  REVISA(lleva() == nil, "el juego escondió lo que traes puesto y Alfa adivinó: " .. tostring(lleva()))
  ESCONDE = false BUFOS = {}
end)

PASO("F5: según tu clase y tu arma", function()
  CLASE, ARMAS = "ROGUE", { [16] = 15, [17] = 15 } bolsa({ 6950, 2892, 12404 }) FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED") pintar()
  REVISA(lleva() == "item:6950" and b():GetAttribute("target-slot") == 16, "pícaro, principal: " .. tostring(lleva()))
  FILO[16] = 1 pintar()
  REVISA(lleva() == "item:2892" and b():GetAttribute("target-slot") == 17, "pícaro, la otra: " .. tostring(lleva()) .. " en " .. tostring(b():GetAttribute("target-slot")))
  local dice
  for _, a in ipairs(Bt.Acciones() or {}) do if a.clave == "poner" then dice = a.texto end end
  REVISA(dice and dice:find("otra arma", 1, true), "no dice que es la otra: " .. tostring(dice))
  CLASE, ARMAS, FILO = "WARRIOR", { [16] = 4 }, {} bolsa({ 12404, 3241 }) pintar()
  REVISA(lleva() == "item:3241", "con maza no usa el contrapeso: " .. tostring(lleva()))
  CLASE, ARMAS = "MAGE", { [16] = 10 } bolsa({ 3241, 20746 }) pintar()
  REVISA(lleva() == "item:20746", "el mago no usa su aceite: " .. tostring(lleva()))
  bolsa({ 3241 }) pintar() REVISA(lleva() == nil, "al mago le ofrece un contrapeso")
  CLASE, ARMAS = "SHAMAN", { [16] = 4 } pintar() REVISA(lleva() == nil, "al chamán le tapa su propio hechizo de arma")
  for _, c in ipairs({ { "MAGE", 20746 }, { "ROGUE", 6950 } }) do -- (la caña de pescar no pelea)
    CLASE, ARMAS = c[1], { [16] = 20 } bolsa({ c[2] }) FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED") pintar()
    REVISA(lleva() == nil, c[1] .. ": ofrece gastarlo en la caña de pescar: " .. tostring(lleva()))
  end
  CLASE, ARMAS = "WARRIOR", {} bolsa({ 12404 }) pintar() REVISA(lleva() == nil, "sin arma ofrece piedra")
end)

PASO("F6: la comida que Alfa no conoce", function()
  local viejo = rawget(_G, "C_TooltipInfo")
  bolsa({ 99001 }) pintar()
  REVISA(lleva() == nil, "sin su cuadro la ofrece")
  local nombre = Mz.Consumibles.BienAlimentado()
  if not REVISA(type(nombre) == "string", "el banco no da el nombre de «Bien alimentado»") then return end
  rawset(_G, "C_TooltipInfo", { GetBagItem = function(_, r)
    local id = T.bolsa[r] and T.bolsa[r].id
    return { lines = { { leftText = "Cosa" }, { leftText = id == 99001 and ("Uso: ... quedarás " .. nombre .. " 15 min") or "Uso: sacia." } } }
  end })
  bolsa({ 99002, 99001 }) pintar()
  REVISA(lleva() == "item:99001", "no reconoce la comida nueva por su cuadro: " .. tostring(lleva()))
  bolsa({ 99002 }) pintar() REVISA(lleva() == nil, "ofrece comida sin beneficio")
  rawset(_G, "C_TooltipInfo", viejo)
end)

PASO("F7: sin nada, ni botón ni vigilancia", function()
  bolsa({}) pintar()
  REVISA(lleva() == nil and not b().alfaMira, "sin llevar nada, sigue mirando")
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
  TIEMPO(5) RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
