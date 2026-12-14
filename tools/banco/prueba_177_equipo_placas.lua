-- Prueba de la 1.7.7: placas y malla, solo si ya las aprendiste (mejora 29).
--
-- Al llegar al 40, un guerrero puede aprender Placas (hechizo 750) con su instructor, pero no la sabe sola. Antes, Alfa
-- dejaba pasar las placas en cuanto tenías el nivel (Puntaje.lua: `en40` solo subía `desde` a 40) y «Ponte esto» y la
-- flecha verde ofrecían algo que el juego no deja poner. Ahora: sin el hechizo no es usable y la razón es «learn»; con
-- él, sí. Lo mismo para el cazador y la malla (8737).
PRUEBA_AREA("1.7.7 placas solo si las aprendiste")
dofile("tools/banco/equipo177.lua")
Q177.Nivel(40)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo

-- Pecho de malla puesto; en la bolsa, un pecho de placas mejor.
Q177.Objeto(97701, "INVTYPE_CHEST", 4, 3, 30, { ITEM_MOD_STRENGTH_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 6 })
Q177.Objeto(97702, "INVTYPE_CHEST", 4, 4, 40, { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 15 })
Q177.Poner(5, 97701)
Q177.Bolsa({ 97702 })

PASO("guerrero 40 sin Placas: no se ofrecen", function()
  Q177.Sabe(750, false)
  Q177.Reiniciar()
  local ok, razon, desde = E.Usable(Q177.Enlace(97702))
  REVISA(ok == false, "al 40 sin saber Placas, las placas salen como usables (desde " .. tostring(desde) .. ")")
  REVISA(razon == "learn", "la razón no dice que falta aprenderlas (" .. tostring(razon) .. ")")
  REVISA(not E.EsMejora(Q177.Enlace(97702)), "te ofrece placas que el juego no te deja poner")
  REVISA(not E.Flecha(Q177.Enlace(97702)), "las placas sin aprender llevan flecha verde")
  local h = E.ArmaduraPorAprender and E.ArmaduraPorAprender()
  REVISA(h == 750, "Alfa no sabe que te falta aprender Placas (" .. tostring(h) .. ")")
end)

PASO("guerrero 40 con Placas: sí", function()
  Q177.Sabe(750, true)
  FIRE_EVENT("LEARNED_SPELL_IN_TAB", 750, 1)
  RUN_TIMERS(1)
  local ok = E.Usable(Q177.Enlace(97702))
  REVISA(ok == true, "ya sabes Placas y siguen sin poder ponerse")
  REVISA(E.EsMejora(Q177.Enlace(97702)) == true, "con Placas aprendida no te ofrece el pecho mejor")
  REVISA(not (E.ArmaduraPorAprender and E.ArmaduraPorAprender()), "dice que te falta Placas cuando ya la sabes")
end)

PASO("antes del 40 sigue «desde el nivel 40»", function()
  Q177.Sabe(750, false)
  Q177.Nivel(38)
  FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  RUN_TIMERS(1)
  local ok, razon, desde = E.Usable(Q177.Enlace(97702))
  REVISA(ok == true and desde == 40 and razon == nil, "a nivel 38 las placas no esperan al 40 (" .. tostring(ok) .. ", " .. tostring(razon) .. ")")
  REVISA(not (E.ArmaduraPorAprender and E.ArmaduraPorAprender()), "a nivel 38 te pide aprender Placas")
  Q177.Nivel(40)
  FIRE_EVENT("PLAYER_LEVEL_UP", 40)
  RUN_TIMERS(1)
end)

PASO("el cazador y la malla, igual", function()
  local uc = UnitClass
  UnitClass = function(u, ...) if u == nil or u == "player" then return "Cazador", "HUNTER", 3 end return uc(u, ...) end
  Q177.Objeto(97703, "INVTYPE_CHEST", 4, 3, 40, { ITEM_MOD_AGILITY_SHORT = 20 })
  Q177.Sabe(8737, false)
  E.Invalidar()
  local ok, razon = E.Usable(Q177.Enlace(97703))
  REVISA(ok == false and razon == "learn", "un cazador 40 sin Malla puede ponerse malla (" .. tostring(razon) .. ")")
  Q177.Sabe(8737, true)
  FIRE_EVENT("LEARNED_SPELL_IN_TAB", 8737, 1)
  RUN_TIMERS(1)
  REVISA(E.Usable(Q177.Enlace(97703)) == true, "con Malla aprendida el cazador sigue sin poder")
  UnitClass = uc
  E.Invalidar()
end)

PASO("la sonda callada anota qué dice el juego, una vez", function()
  local d = N.DatosPersonaje("builds")
  d.sondaArmadura = nil
  local CP = C_PlayerInfo
  local cu = CP and CP.CanUseItem
  if not CP then C_PlayerInfo = {} CP = C_PlayerInfo end
  CP.CanUseItem = function() return true end
  Q177.Sabe(750, false)
  E.Invalidar()
  E.Usable(Q177.Enlace(97702))
  REVISA(d.sondaArmadura == "si", "la sonda no anotó que el juego decía que sí (" .. tostring(d.sondaArmadura) .. ")")
  CP.CanUseItem = function() return false end
  E.Usable(Q177.Enlace(97702))
  REVISA(d.sondaArmadura == "si", "la sonda se reescribe en cada pieza")
  CP.CanUseItem = cu
  if N.RevisarPorProbar then N.RevisarPorProbar() end
  local hay
  for _, p in ipairs(N.PuntosPorProbar and N.PuntosPorProbar() or {}) do if p.id == "builds.armadura" then hay = p end end
  REVISA(hay ~= nil or not N.PuntosPorProbar, "/alfa confirmar no tiene el punto de las placas")
  REVISA(not hay or hay.estado == "si", "el punto de las placas no quedó visto (" .. tostring(hay and hay.estado) .. ")")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
