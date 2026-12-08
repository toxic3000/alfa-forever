-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (menu): ningún ajuste ni pregunta que no haga nada (nº 3 de docs/notas-1.5.9/retro-bugs.md).
--
-- Desde la 1.5.0, 14 interruptores de la ventana y 4 preguntas del asistente no los leía nadie: se movían y no pasaba
-- nada. Los que volvieron a servir (equipo bugs) siguen; los demás se fueron (tools/banco/referencia/fabrica_quitadas.json).
PRUEBA_AREA("1.5.9 ajustes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana

local MUERTOS = { "behavior.closeSkipped", "behavior.warnClosing", "behavior.lostQuests", "behavior.routeChoice", "behavior.deathskips",
  "behavior.spokenDelay", "behavior.suggestFrom", "behavior.whileHereRadius", "behavior.whileHereTurnins", "behavior.whileHereTurninSeconds",
  "behavior.whileHereFlights", "behavior.whileHereSound", "behavior.whileHereStepKey", "nav.shareTransit", "nav.trailDots", "ui.classCardSound" }
local VIVOS = { "behavior.whileHere", "behavior.skipGrey", "behavior.guideEnd", "behavior.trainReminder", "behavior.offerClassQuests",
  "behavior.autoAccept", "behavior.autoTurnin", "nav.routeLines" }

PASO("la ventana no enseña ajustes que nadie lee", function()
  local hay = {}
  for _, p in ipairs(O.Pages()) do
    local e = O.Estructura(p.key)
    for _, t in ipairs(e and e.tabs or {}) do
      for k in pairs(t.keys) do hay[k] = p.key end
    end
  end
  for _, k in ipairs(MUERTOS) do REVISA(not hay[k], "«" .. k .. "» sigue en " .. tostring(hay[k]) .. " y no hace nada") end
  for _, k in ipairs(VIVOS) do REVISA(hay[k], "se perdió el ajuste «" .. k .. "»") end
end)

PASO("ni el asistente pregunta por ellos", function()
  local claves = {}
  local visto = {}
  local function bajar(t, hondo)
    if type(t) ~= "table" or visto[t] or hondo > 8 then return end
    visto[t] = true
    if type(t.clave) == "string" then claves[t.clave] = true end
    for _, x in pairs(t) do bajar(x, hondo + 1) end
  end
  local Bv = NS_OF("Alfa_Bienvenida")
  bajar(Bv.PantallasDeAjustes(), 0)
  REVISA(next(claves) ~= nil, "(no hallé las preguntas del asistente: la prueba no mide nada)")
  for _, k in ipairs(MUERTOS) do REVISA(not claves[k], "el asistente pregunta por «" .. k .. "», que no hace nada") end
end)

PASO("lo que ya tenías guardado no estorba", function()
  -- Una cuenta vieja con esos ajustes puestos entra y abre Ajustes sin error.
  for _, k in ipairs(MUERTOS) do N.PonerAjuste(k, true) end
  local antes = #ERRORS
  for _, k in ipairs({ "guide", "questing", "map", "appearance", "comodidades" }) do N.Emitir("SHOW_OPTIONS", k) RUN_TIMERS(2) end
  REVISA(#ERRORS == antes, "con los ajustes viejos guardados, Ajustes da error")
end)

PASO("«Tu guía» sigue tu paso", function()
  N.Emitir("SHOW_OPTIONS", "guia")
  RUN_TIMERS(2)
  local veces = 0
  local v = O.Views("guia")[1]
  if not REVISA(v and v.Refresh, "no abre «Tu guía»") then return end
  local antes = v.Refresh
  v.Refresh = function(...) veces = veces + 1 return antes(...) end
  for _, m in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_FIN" }) do
    veces = 0
    N.Emitir(m)
    RUN_TIMERS(1)
    REVISA(veces > 0, "con " .. m .. " la página «Tu guía» no se mueve")
  end
  v.Refresh = antes
end)

PASO("el ratón sigue siendo del jugador", function() O.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
