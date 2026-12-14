-- Prueba de la 1.7.7: al subir de nivel, lo que ya te puedes poner (mejora 30).
--
-- Una pieza que guardaste porque pedía tu siguiente nivel no la ofrecía nadie al subir: «Ponte esto» solo miraba lo que
-- llegaba a la bolsa. N.Equipo.YaPuedes(nivelAntes) da lo de tus bolsas que se volvió usable al subir y es mejora (la
-- mejor por ranura), y aparte lo que espera a que aprendas Placas. La tarjeta de nivel lo dice en una línea
-- (Alfa_Inicio/Nivel.lua, pendiente para integrar).
PRUEBA_AREA("1.7.7 lo que ya te puedes poner al subir")
dofile("tools/banco/equipo177.lua")
Q177.Nivel(39)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo

Q177.Objeto(97711, "INVTYPE_CHEST", 4, 3, 30, { ITEM_MOD_STRENGTH_SHORT = 6 })
Q177.Objeto(97712, "INVTYPE_LEGS", 4, 3, 30, { ITEM_MOD_STRENGTH_SHORT = 5 })
Q177.Objeto(97713, "INVTYPE_CHEST", 4, 4, 40, { ITEM_MOD_STRENGTH_SHORT = 20 })      -- placas, nivel 40
Q177.Objeto(97714, "INVTYPE_LEGS", 4, 4, 40, { ITEM_MOD_STRENGTH_SHORT = 18 })       -- placas, nivel 40
Q177.Objeto(97715, "INVTYPE_HAND", 4, 3, 40, { ITEM_MOD_STRENGTH_SHORT = 9 })        -- guantes de malla, nivel 40
Q177.Objeto(97716, "INVTYPE_FEET", 4, 3, 39, { ITEM_MOD_STRENGTH_SHORT = 9 })        -- de tu nivel de antes: ya se ofrecía
Q177.Objeto(97717, "INVTYPE_HAND", 4, 3, 30, { ITEM_MOD_STRENGTH_SHORT = 3 })
Q177.Objeto(97718, "INVTYPE_FEET", 4, 3, 30, { ITEM_MOD_STRENGTH_SHORT = 2 })
Q177.Poner(5, 97711) Q177.Poner(7, 97712) Q177.Poner(10, 97717) Q177.Poner(8, 97718)
Q177.Bolsa({ 97713, 97714, 97715, 97716 })

local function subir()
  Q177.Nivel(40)
  FIRE_EVENT("PLAYER_LEVEL_UP", 40)
  RUN_TIMERS(1)
end

PASO("39 → 40 sin Placas: los guantes sí, las placas esperan al instructor", function()
  Q177.Sabe(750, false)
  subir()
  REVISA(type(E.YaPuedes) == "function", "N.Equipo no sabe qué te puedes poner al subir")
  if type(E.YaPuedes) ~= "function" then return end
  local l, h, n = E.YaPuedes(39)
  REVISA(type(l) == "table" and #l == 1 and l[1].ranura == 10, "al subir no ofrece solo los guantes (" .. tostring(l and #l) .. ")")
  REVISA(h == 750 and n == 2, "no dice que hay 2 placas esperando que aprendas Placas (" .. tostring(h) .. ", " .. tostring(n) .. ")")
  for _, x in ipairs(l or {}) do
    REVISA(not x.enlace:find("97716"), "ofrece al subir unas botas que ya podías ponerte")
  end
end)

PASO("39 → 40 con Placas: las tres", function()
  Q177.Sabe(750, true)
  FIRE_EVENT("LEARNED_SPELL_IN_TAB", 750, 1)
  RUN_TIMERS(1)
  if type(E.YaPuedes) ~= "function" then return REVISA(false, "sin E.YaPuedes") end
  local l, h, n = E.YaPuedes(39)
  REVISA(type(l) == "table" and #l == 3, "con Placas no ofrece las 3 piezas (" .. tostring(l and #l) .. ")")
  REVISA(h == nil and n == 0, "con Placas sigue pidiendo aprenderla")
  REVISA(l and l[1] and l[1].ranura == 5, "la mejor no va primero (" .. tostring(l and l[1] and l[1].ranura) .. ")")
end)

PASO("la tarjeta de nivel lo dice en una línea (Alfa_Inicio/Nivel.lua)", function()
  local Mi = NS_OF("Alfa_Inicio")
  local Nv = Mi and Mi.Nivel
  REVISA(Nv and type(Nv.LineaEquipo) == "function", "la tarjeta de nivel no sabe decir lo que ya te puedes poner")
  if not (Nv and Nv.LineaEquipo) then return end
  local t = Nv.LineaEquipo({ nivel = 40, desdeNivel = 40 })
  REVISA(type(t) == "string" and t:find("3", 1, true) ~= nil, "con Placas no dice las 3 piezas: " .. tostring(t))
end)

PASO("en pelea no recorre las bolsas", function()
  if type(E.YaPuedes) ~= "function" then return end
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(E.YaPuedes(39) == nil, "recorre tus bolsas en plena pelea")
  InCombatLockdown = ic
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
