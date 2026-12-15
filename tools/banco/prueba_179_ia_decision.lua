-- Prueba de la 1.7.9 (mejora 79): «Ponte esto», saber por qué no salió ni una vez.
--
-- Toxic jugó unas 6 h (mucho en mazmorras) y las ofertas de equipo decían «nada medido»: solo se anotaba la oferta que
-- salía, nunca por qué una pieza nueva no se ofrecía. Ahora cada pieza nueva que se puede poner lleva su decisión
-- (N.Equipo.Decidir, N.DatosPersonaje("builds").decisionEquipo): ofrecida, peor, aún sin nivel, en pelea, el aviso se
-- calló, apagado... y tools/leer_juego.py lo cuenta. Con el código de antes no hay decisiones: falla.
PRUEBA_AREA("1.7.9 por qué no salió «Ponte esto»")
dofile("tools/banco/equipo177.lua")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = N.Equipo
local MB = NS_OF("Alfa_Bolsas").Mejora
local K = N.Kit

Q177.Objeto(97741, "INVTYPE_CHEST", 4, 3, 15, { ITEM_MOD_STRENGTH_SHORT = 5 })
Q177.Objeto(97742, "INVTYPE_CHEST", 4, 3, 20, { ITEM_MOD_STRENGTH_SHORT = 6 })  -- mejor (+20 %)
Q177.Objeto(97743, "INVTYPE_CHEST", 4, 3, 20, { ITEM_MOD_STRENGTH_SHORT = 2 })  -- peor
Q177.Objeto(97744, "INVTYPE_CHEST", 4, 3, 40, { ITEM_MOD_STRENGTH_SHORT = 9 })  -- mejor, pero pide el 40
Q177.Objeto(97746, "INVTYPE_CHEST", 4, 3, 20, { ITEM_MOD_STRENGTH_SHORT = 7 })  -- mejor
Q177.Poner(5, 97741)
Q177.Reiniciar()
N.PonerAjuste("qol.wearOffer", true)

local function registro() local d = N.DatosPersonaje("builds") return d and d.decisionEquipo end
local function de(id)
  local r = registro()
  for _, x in ipairs(r and r.l or {}) do if x.id == id then return x.q end end
  return nil
end
local function llega(ids)
  Q177.Bolsa(ids)
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(3)
end

PASO("cada pieza nueva lleva su decisión (peor, sin nivel, ofrecida)", function()
  REVISA(type(E.Decidir) == "function", "N.Equipo no anota por qué no ofreció una pieza")
  if type(E.Decidir) ~= "function" then return end
  llega({})
  llega({ 97743 })
  REVISA(de(97743) == "peor", "una pieza peor no dice «peor»: " .. tostring(de(97743)))
  llega({ 97743, 97744 })
  REVISA(de(97744) == "nivel", "una pieza que pide el 40 no dice «nivel»: " .. tostring(de(97744)))
  llega({ 97743, 97744, 97742 })
  TIEMPO(1)
  REVISA(de(97742) == "ofrecida", "la pieza mejor no quedó «ofrecida»: " .. tostring(de(97742)))
  local r = registro()
  REVISA(r and r.n and r.n.ofrecida == 1 and (r.n.cola or 0) == 0, "la que pasó de la cola a ofrecida se contó dos veces")
  REVISA(r and r.n and r.n.peor == 1 and r.n.nivel == 1, "las cuentas no cuadran")
  -- lo que ya estaba no se vuelve a decidir
  llega({ 97743, 97744, 97742 })
  REVISA(registro().n.peor == 1, "la misma pieza se contó otra vez sin volver a llegar")
end)

PASO("el aviso que espera o se calla dice «calma»; si sale después, «ofrecida»", function()
  if type(E.Decidir) ~= "function" then return end
  local of, av = MB.Oferta, K.Aviso
  local guardado
  K.Aviso = function(o) guardado = o return nil end -- (como en calma o en la mazmorra: espera)
  MB.Oferta = function() return { id = 97746, link = Q177.Enlace(97746), slot = 5, pct = 40 } end
  MB.Revisar()
  K.Aviso = av
  REVISA(de(97746) == "calma", "el aviso que esperó no dice «calma»: " .. tostring(de(97746)))
  if guardado and guardado.alMostrar then guardado.alMostrar({}) end
  REVISA(de(97746) == "ofrecida", "el aviso que salió después no pasó a «ofrecida»: " .. tostring(de(97746)))
  MB.Oferta = of
end)

PASO("en pelea dice «pelea» hasta que sale", function()
  if type(E.Decidir) ~= "function" then return end
  local of = MB.Oferta
  MB.Oferta = function() return { id = 97747, link = Q177.Enlace(97747), slot = 5, pct = 10 } end
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  MB.Revisar()
  REVISA(de(97747) == "pelea", "lo que llegó en pelea no dice «pelea»: " .. tostring(de(97747)))
  InCombatLockdown = icl
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(de(97747) == "ofrecida", "al terminar la pelea no pasó a «ofrecida»: " .. tostring(de(97747)))
  MB.Oferta = of
end)

PASO("por qué no: los motivos de N.Equipo.PorQueNo", function()
  if type(E.PorQueNo) ~= "function" then REVISA(false, "falta N.Equipo.PorQueNo") return end
  REVISA(E.PorQueNo(Q177.Enlace(97743)) == "peor", "peor")
  REVISA(E.PorQueNo(Q177.Enlace(97744)) == "nivel", "nivel")
  REVISA(E.PorQueNo(Q177.Enlace(97741)) == "igual", "la que llevas puesta no dice «igual»: " .. tostring(E.PorQueNo(Q177.Enlace(97741))))
  REVISA(E.PorQueNo(Q177.Enlace(97742)) == nil, "una mejora dice que no")
  N.PonerAjuste("gear.minUpgrade", 50)
  REVISA(E.PorQueNo(Q177.Enlace(97742)) == "poco", "lo que gana menos del mínimo no dice «poco»: " .. tostring(E.PorQueNo(Q177.Enlace(97742))))
  N.PonerAjuste("gear.minUpgrade", 1)
end)

PASO("apagada: se anota desde cuándo y se borra al prenderla", function()
  if type(E.Decidir) ~= "function" then return end
  N.PonerAjuste("qol.wearOffer", false)
  RUN_TIMERS(1)
  REVISA(registro() and registro().apagada, "con «Ponte esto» apagado no se anotó")
  N.PonerAjuste("qol.wearOffer", true)
  RUN_TIMERS(1)
  REVISA(registro() and registro().apagada == nil, "al prenderla sigue como apagada")
end)

PASO("el registro tiene tope", function()
  if type(E.Decidir) ~= "function" then return end
  for i = 1, 40 do E.Decidir(98000 + i, "peor") end
  E.Decidir(1, "nada-de-esto")
  local r = registro()
  REVISA(#r.l == E.DECISION_TOPE, "el registro no se poda a " .. E.DECISION_TOPE .. " (" .. #r.l .. ")")
  REVISA(r.n["nada-de-esto"] == nil, "se anotó algo que no es de la lista")
  -- y el de las ofertas (1.7.7) no se llenó con esto
  local m = N.DatosPersonaje("builds").medirEquipo or {}
  for _, x in ipairs(m) do REVISA(x.q ~= "peor", "las decisiones se metieron al registro de las ofertas") break end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
