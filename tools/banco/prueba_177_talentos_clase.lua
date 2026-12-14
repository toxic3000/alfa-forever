-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7 (talentos, 23): lo que te debe tu clase.
--
-- La misión de clase de la Actitud defensiva (nivel 10) sonó una vez al subir y, si la dejaste pasar, nadie
-- vuelve a decirla: a los 30 sigues sin Actitud defensiva. Ahora Talentos lo dice en un renglón: «Te falta
-- Actitud defensiva: te la da una misión de tu clase.» con «Llévame», hasta que la sabes. Se decide por el
-- hechizo (tu libro), no por si la misión sonó; nunca en pelea.
PRUEBA_AREA("1.7.7 talentos: lo que te debe tu clase")
JUGADOR_TOXIC()
local nivel = 12
UnitLevel = function() return nivel end
FIEL_POSICION(0, -8833, 622) -- Ventormenta
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local M = NS_OF("Alfa_Builds")
local Mc = M.MisionClase

local libro = { 2457 } -- Actitud de batalla
local NOMBRES = { [8121] = "Actitud defensiva", [71] = "Actitud defensiva", [8616] = "Actitud rabiosa", [2457] = "Actitud de batalla" }
local nombreJuego = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) return NOMBRES[id] or nombreJuego(id) end
rawset(_G, "C_SpellBook", {}) -- (vacío: el libro clásico de abajo; nil daría el comodín del banco)
rawset(_G, "IsPlayerSpell", function() return false end)
rawset(_G, "IsSpellKnown", function() return false end)
rawset(_G, "GetNumSpellTabs", function() return 1 end)
rawset(_G, "GetSpellTabInfo", function() return "x", nil, 0, #libro end)
rawset(_G, "GetSpellBookItemInfo", function(k) return "SPELL", libro[k] end)

PASO("sin Actitud defensiva: el renglón la dice y «Llévame» pone la flecha", function()
  REVISA(Mc and Mc.DebeAhora and Mc.LlevarDebe and M.Hechizos.Sabe, "falta Mc.DebeAhora / Mc.LlevarDebe / Hc.Sabe") if not (Mc and Mc.DebeAhora) then return end
  M.Hechizos.OlvidarLibro()
  local x = Mc.DebeAhora()
  REVISA(x and x.nombre == "Actitud defensiva", "a los 12 sin Actitud defensiva no dice que te la debe tu clase: " .. tostring(x and x.nombre))
  REVISA(x and (x.lugar or x.llevas), "no sabe a dónde llevarte por ella")
  if x then
    Mc.LlevarDebe(x)
    CUADROS_JUEGO(1, 30)
    local d = V.DestinoActual()
    REVISA(type(d) == "table" and d.map, "«Llévame» no puso la flecha")
  end
end)

PASO("a los 30 sigue diciéndola si no la tienes (no solo al subir)", function()
  nivel = 30
  M.Hechizos.OlvidarLibro()
  FIRE_EVENT("PLAYER_LEVEL_UP", 30)
  local x = Mc.DebeAhora()
  REVISA(x and x.nombre == "Actitud defensiva", "a los 30 sin Actitud defensiva ya no la dice")
end)

PASO("ya la sabes: nada", function()
  libro = { 2457, 71 }
  M.Hechizos.OlvidarLibro()
  FIRE_EVENT("SPELLS_CHANGED")
  local x = Mc.DebeAhora()
  REVISA(x == nil or x.nombre ~= "Actitud defensiva", "ya sabes Actitud defensiva y sigue diciendo que te falta")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
