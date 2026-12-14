-- banco: BANCO_CHAT=1
-- banco: BANCO_SIN_OBSOLETAS=1
-- Prueba de la 1.7.7 (mejora 9): «Busco grupo» deja el texto en tu caja, con el enlace de la misión.
--
-- El juego de hoy no trae ChatFrame_OpenChat salvo con la opción vieja loadDeprecationFallbacks (aquí apagada:
-- BANCO_SIN_OBSOLETAS=1); ChatFrameUtil.OpenChat sí está siempre. Antes, los botones que «dejan escrito en tu
-- chat» (la lista de comandos, «Busco grupo») no hacían nada sin esa opción. Ahora:
--   1. «Busco grupo para [misión] (nivel N). ¡Susúrrame!» queda en tu caja con el enlace de la misión, sin
--      hermandad y también en pelea (abrir la caja responde a tu clic; nunca se manda solo).
--   2. La lista de comandos deja «/alfa nombre » escrito.
PRUEBA_AREA("1.7.7 busco grupo en tu caja")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ma = NS_OF("Alfa_Manada")
local Bu = Ma and Ma.Buscador

GetQuestLink = function(q) return "|cffffff00|Hquest:" .. q .. ":24|h[Los lobos de la colina]|h|r" end
IsInGuild = function() return false end

PASO("1. «Busco grupo» con el enlace, sin hermandad y en pelea", function()
  REVISA(rawget(_G, "ChatFrame_OpenChat") == nil, "(el banco) con BANCO_SIN_OBSOLETAS no debía existir ChatFrame_OpenChat")
  REVISA(Bu and Bu.EscribirEnChat, "falta Buscador.EscribirEnChat")
  if not Bu then return end
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  CHAT_ABIERTO = nil
  local ok = Bu.EscribirEnChat(601)
  InCombatLockdown = pelea
  local t = tostring(rawget(_G, "CHAT_ABIERTO"))
  REVISA(ok and t:find("Busco grupo para", 1, true), "«Busco grupo» no dejó el texto en tu caja: " .. t)
  REVISA(t:find("|Hquest:601", 1, true), "el texto no trae el enlace de la misión: " .. t)
  REVISA(t:find("nivel", 1, true) and t:find("Susúrrame", 1, true), "el texto no dice tu nivel ni «¡Susúrrame!»: " .. t)
  CHAT_ESCRIBIENDO(nil)
end)

PASO("1b. «Busco grupo para esta misión» (AlfaManada.BuscoGrupo) sin hermandad ya no dice «Necesitas una hermandad»", function()
  CHAT_ABIERTO = nil
  local ok = AlfaManada.BuscoGrupo("Los lobos de la colina", "q", { qid = 601 })
  local t = tostring(rawget(_G, "CHAT_ABIERTO"))
  REVISA(ok and t:find("|Hquest:601", 1, true), "sin hermandad, «Busco grupo» no dejó el texto con el enlace en tu caja: " .. t)
  CHAT_ESCRIBIENDO(nil)
end)

PASO("2. La lista de comandos deja «/alfa …» en tu caja", function()
  local Co = N.Comandos
  REVISA(Co and Co.Escribir, "falta N.Comandos.Escribir")
  if not Co then return end
  CHAT_ABIERTO = nil
  REVISA(Co.Escribir("pestanas") == true and rawget(_G, "CHAT_ABIERTO") == "/alfa pestanas ", "no dejó «/alfa pestanas » en la caja: " .. tostring(rawget(_G, "CHAT_ABIERTO")))
  CHAT_ESCRIBIENDO(nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
