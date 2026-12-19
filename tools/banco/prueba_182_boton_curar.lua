-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 37): un botón para curarte.
--
-- Toxic (guerrero 38, solo) cayó 3,7 veces por hora en sus días malos. Junto a los botones del recuadro (apuntar,
-- objeto, piedra, raro) hay uno más con la mejor poción de vida (o, sin ella, la mejor venda) que lleva, con su
-- ícono y su cuenta. Es un botón seguro: sus atributos (type=item, item=...) solo se ponen fuera de la pelea; en la
-- pelea se usa con un clic o su tecla. Sin nada para curarte, no se ve. La cuenta de «lo que llevas» es la de Inicio
-- (Comida.lua): nada se cuenta dos veces. Con el código de antes no existe el botón: falla.
--   C1  con pociones, la mejor que puedes usar (no la más alta que no te toca) con su cuenta, dentro del recuadro
--   C2  en la pelea, nada protegido cambia (ni el juego bloquea); al salir, se pone lo nuevo
--   C3  sin pociones, la mejor venda; sin nada, no se ve
--   C4  apagado en Comodidades, no se ve; tiene su tecla (Bindings, atajos del paso)
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 botón para curarte")
local T = R170
T.bolsa[3] = { id = 858, nombre = "Poción de sanación menor", n = 3 }
T.bolsa[4] = { id = 929, nombre = "Poción de sanación", n = 2 }
T.bolsa[5] = { id = 1710, nombre = "Poción de sanación mayor", n = 1 }
T.bolsa[6] = { id = 3928, nombre = "Poción de sanación superior", n = 1 } -- (pide más nivel que el tuyo)
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comodidades")
local Rs, Bt = Ru.Rastreador, Co.Botones
local Ini = NS_OF("Alfa_Inicio")
local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local B0 = bloqueos()
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function pelear() FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true end
local function calmar() candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) end
local function pintar() FIRE_EVENT("BAG_UPDATE_DELAYED") Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
-- (lo que pide más nivel que el tuyo no se puede usar)
local NIVEL_DE = { [858] = 1, [929] = 12, [1710] = 21, [3928] = 38, [3530] = 20 }
local iu = C_Item and C_Item.IsUsableItem
C_Item = C_Item or {}
C_Item.IsUsableItem = function(id) return (NIVEL_DE[id] or 1) <= 37 end
local function curar() return rawget(_G, "AlfaHealButton") end

PASO("C1: con pociones, la mejor que puedes usar, con su cuenta, dentro del recuadro", function()
  REVISA(Ini.Comida and Ini.Comida.MejorCurar, "no hay Co.MejorCurar (la cuenta de lo que llevas)")
  Rs.Mostrar() pintar()
  local b = curar()
  if not REVISA(b, "no existe el botón AlfaHealButton") then return end
  REVISA(b:GetAttribute("type") == "item" and b:GetAttribute("item") == "item:1710",
    "no lleva la mejor que puedes usar (la 1710): " .. tostring(b:GetAttribute("item")))
  REVISA(b:IsShown() and b.alfaDentro, "no está en la fila del recuadro")
  local a = Bt.Acciones()
  local hay
  for _, x in ipairs(a or {}) do if x.clave == "curar" then hay = x end end
  REVISA(hay, "el recuadro no lo cuenta entre sus botones")
  REVISA(hay and tostring(hay.texto):find("Curarte", 1, true), "no dice qué hace: " .. tostring(hay and hay.texto))
  -- la misma cuenta que «Listo para salir»: pociones y vendas que llevas
  local _, _, n = Ini.Comida.Contar()
  REVISA(n == 3 + 2 + 1 + 1, "la cuenta de lo que llevas no es la de las bolsas: " .. tostring(n))
  REVISA(Ini.Comida.MejorCurar() == 1710, "MejorCurar no es la 1710")
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
end)

PASO("C2: en la pelea, nada protegido cambia; al salir, se pone lo nuevo", function()
  local b = curar()
  if not b then return end
  local puestos = 0
  local sa = b.SetAttribute
  b.SetAttribute = function(self, ...) if candado then puestos = puestos + 1 end return sa(self, ...) end
  pelear() RUN_TIMERS(1)
  -- usas la 1710 y recoges otra mejor que sí te toca (otra de nivel 21)
  T.bolsa[5] = nil
  T.bolsa[7] = { id = 13446, nombre = "Poción de sanación mayor", n = 1 }
  NIVEL_DE[13446] = 35
  FIRE_EVENT("BAG_UPDATE_DELAYED") Bt.Repasar() RUN_TIMERS(1)
  REVISA(puestos == 0, "en la pelea se cambiaron " .. puestos .. " atributos del botón seguro")
  REVISA(b:GetAttribute("item") == "item:1710", "en la pelea cambió lo que usa")
  REVISA(bloqueos() == B0, "el juego bloquearía algo en la pelea")
  calmar()
  REVISA(b:GetAttribute("item") == "item:13446", "al salir de la pelea no puso la mejor: " .. tostring(b:GetAttribute("item")))
  b.SetAttribute = sa
end)

PASO("C3: sin pociones, la mejor venda; sin nada, no se ve", function()
  local b = curar()
  if not b then return end
  for k in pairs(T.bolsa) do T.bolsa[k] = nil end
  T.bolsa[3] = { id = 1251, nombre = "Venda de lino", n = 5 }
  T.bolsa[4] = { id = 3530, nombre = "Venda de lana", n = 2 }
  pintar()
  REVISA(b:GetAttribute("item") == "item:3530" and b:IsShown(), "sin pociones no usa la mejor venda: " .. tostring(b:GetAttribute("item")))
  for k in pairs(T.bolsa) do T.bolsa[k] = nil end
  pintar()
  REVISA(not b:IsShown() and b:GetAttribute("item") == nil, "sin nada para curarte el botón se ve o queda armado")
  REVISA(Ini.Comida.MejorCurar() == nil, "MejorCurar dice algo sin llevar nada")
end)

PASO("C4: se apaga en Comodidades y trae su tecla", function()
  local b = curar()
  if not b then return end
  T.bolsa[3] = { id = 858, nombre = "Poción de sanación menor", n = 3 }
  pintar()
  REVISA(b:IsShown(), "con una poción el botón no vuelve")
  N.PonerAjuste("qol.healButton", false) pintar()
  REVISA(not b:IsShown(), "apagado en Comodidades, sigue a la vista")
  N.PonerAjuste("qol.healButton", true) pintar()
  REVISA(b:IsShown(), "prendido otra vez no vuelve")
  local Bv = NS_OF("Alfa_Bienvenida")
  local en
  for _, a in ipairs(Bv.Teclas and Bv.Teclas.PASO or {}) do if a == "CLICK AlfaHealButton:LeftButton" then en = true end end
  REVISA(en, "no está entre los botones del paso de «Tus atajos»")
  REVISA(_G["BINDING_NAME_CLICK AlfaHealButton:LeftButton"] ~= nil, "la tecla no tiene nombre para el juego")
end)

C_Item.IsUsableItem = iu
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
