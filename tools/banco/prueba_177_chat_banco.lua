-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7: el chat del juego en el banco (tools/banco/chat.lua, frente B: B-3, B-4 y B-9).
--
-- Antes, en el banco, el chat era un comodín: abrir una pestaña, cerrarla en pelea o filtrar una línea «pasaba»
-- sin que nada lo imitara. Aquí se revisa que la imitación haga lo que hace el juego (código de referencia/,
-- Blizzard_ChatFrameBase 1.60.1), para que las pruebas de las pestañas (prueba_177_pestanas*) valgan:
--   * FCF_OpenNewWindow usa la primera ranura libre después de las 3 del juego, la deja elegida y le pone 8 tipos
--     (ninguno con el segundo valor); la ranura guarda la letra de la ventana de antes.
--   * FCF_PopInWindow devuelve sus tipos a General (sin revisar si ya estaban: el juego tampoco).
--   * HideUIPanel desde Alfa en pelea no esconde y solo cuenta «acción bloqueada» (sin ADDON_ACTION_BLOCKED).
--   * Un filtro corre una vez por cada ventana que recibe el mensaje.
--   * El menú de la pestaña (MENU_FCF_TAB) y ChatFrame_OpenChat solo con las opciones viejas.
PRUEBA_AREA("1.7.7 chat del banco")
PRUEBA_ENTRAR()
local N = AlfaNucleo

PASO("abrir una ventana nueva como el juego", function()
  REVISA(BANCO_CHAT == true, "el chat del banco no se prendió con BANCO_CHAT=1")
  local f, i = FCF_OpenNewWindow("Prueba")
  REVISA(i == 4, "la nueva no fue a la 4 (la primera libre tras las 3 del juego): " .. tostring(i))
  REVISA(CHAT_ELEGIDA() == f, "la nueva no quedó elegida")
  REVISA(#CHAT_TIPOS(4) == 8, "sin el segundo valor debía traer 8 tipos: " .. #CHAT_TIPOS(4))
  local _, tam = GetChatWindowInfo(4)
  REVISA(tam == 18, "la ranura 4 debía guardar la letra de «Clan» (18): " .. tostring(tam))
  FCF_PopInWindow(ChatFrame4Tab, ChatFrame4)
  REVISA(not ChatFrame4Tab:IsShown(), "al cerrarla la pestaña siguió a la vista")
  local party = 0
  for _, gr in pairs(ChatFrame1.messageTypeList) do if gr == "PARTY" then party = party + 1 end end
  REVISA(party == 2, "FCF_PopInWindow debía devolver PARTY a General aunque ya estaba (2 veces): " .. party)
  -- (lo deja como estaba para lo que sigue)
  CHAT_JUEGO = CHAT_DE_FABRICA()
  CHAT_REARMAR()
end)

PASO("cerrar desde Alfa en pelea: bloqueo silencioso", function()
  local f = FCF_OpenNewWindow("Prueba")
  CHAT_BLOQUEO_ES_ERROR = false
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  local antes = CHAT_BLOQUEOS_SILENCIOSOS
  local codigo = loadstring("local f = ... FCF_Close(f)", "@Alfa_Prueba/Cerrar.lua")
  codigo(f)
  InCombatLockdown = pelea
  CHAT_BLOQUEO_ES_ERROR = true
  REVISA(CHAT_BLOQUEOS_SILENCIOSOS == antes + 1, "HideUIPanel desde Alfa en pelea no contó el bloqueo")
  REVISA(f:IsShown(), "en pelea el juego no la esconde: debía quedar a la vista")
  REVISA(not ChatFrame4Tab:IsShown(), "la pestaña sí se esconde (FCF_Close sigue de largo)")
  CHAT_JUEGO = CHAT_DE_FABRICA()
  CHAT_REARMAR()
end)

PASO("un filtro corre una vez por ventana", function()
  local f = FCF_OpenNewWindow("Grupo", true)
  f:AddMessageGroup("PARTY")
  local veces = 0
  ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_PARTY", function() veces = veces + 1 return false end)
  local llego = ENTREGAR_CHAT("CHAT_MSG_PARTY", "hola", "Alguien")
  REVISA(llego == 2 and veces == 2, "a General y a «Grupo»: 2 ventanas y 2 filtros (" .. llego .. ", " .. veces .. ")")
  CHAT_JUEGO = CHAT_DE_FABRICA()
  CHAT_REARMAR()
end)

PASO("el menú de la pestaña y la caja", function()
  local raiz = ABRIR_MENU_PESTANA(1)
  REVISA(CHAT_BOTON_MENU(raiz, "Nueva ventana"), "el menú de General no trae «Nueva ventana»")
  ChatFrameUtil.OpenChat("hola")
  REVISA(CHAT_ABIERTO == "hola" and ChatFrameUtil.GetActiveWindow() ~= nil, "OpenChat no dejó el texto en la caja")
  CHAT_ESCRIBIENDO(nil)
  REVISA(type(ChatFrame_OpenChat) == "function", "sin BANCO_SIN_OBSOLETAS, ChatFrame_OpenChat debía existir")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
