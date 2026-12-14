-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (frente P): «Déjalo como estaba» en el chat y lo que el juego deja a medio cerrar.
--
--   1. «Déjalo como estaba» cierra solo las pestañas de Alfa que aún llevan su nombre (la que renombraste ya es
--      tuya y se queda), devuelve a la ranura su nombre y su letra de antes («Clan», 18) y General queda idéntico.
--   2. En pelea espera (nada de FCF_Close en pelea: el juego lo bloquearía en silencio) y al terminar lo hace.
--   3. Una ventana que el juego dejó a medio cerrar en pelea (bloqueo silencioso: sin pestaña, pero a la vista) se
--      esconde al terminar la pelea; y el canario anota el bloqueo en /alfa errores con el archivo de Alfa.
--   4. Después de un /reload, Alfa recuerda sus pestañas (y olvida las que ya no existen).
-- banco: BANCO_RECARGA=2
PRUEBA_AREA("1.7.7 pestañas: déjalo como estaba")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local C = NS_OF("Alfa_Comodidades")
local Pt = C and C.Pestanas
local fase = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1

local function tipos(i) return table.concat(CHAT_TIPOS(i), ",") end
local function callado(fn)
  local av = K.Aviso
  local dichos = {}
  K.Aviso = function(o) dichos[#dichos + 1] = o end
  local ok, e = pcall(fn)
  K.Aviso = av
  if not ok then error(e, 0) end
  return dichos
end

if fase == 1 then
  PASO("0. Antes del /reload: Alfa abre «Grupo» y «Hermandad»", function()
    REVISA(Pt, "no existe Comodidades/Pestanas.lua")
    if not Pt then return end
    callado(function() Pt.Abrir(Pt.Plantilla("grupo")) Pt.Abrir(Pt.Plantilla("hermandad")) end)
    REVISA(Pt.AlfaTiene("grupo") == 4 and Pt.AlfaTiene("hermandad") == 5, "no abrió «Grupo» en la 4 y «Hermandad» en la 5")
  end)
else
  local generalAntes
  PASO("4. Después del /reload, Alfa recuerda sus pestañas", function()
    REVISA(Pt and Pt.AlfaTiene("grupo") == 4 and Pt.AlfaTiene("hermandad") == 5, "tras el /reload Alfa no recuerda sus pestañas")
    generalAntes = tipos(1)
  end)

  PASO("1. «Déjalo como estaba» cierra solo lo de Alfa", function()
    -- El jugador renombra «Hermandad»: ya es suya.
    FCF_SetWindowName(ChatFrame5, "Mi clan")
    local dichos = callado(function() Pt.Volver() end)
    REVISA(not ChatFrame4Tab:IsShown(), "no cerró «Grupo»")
    REVISA(ChatFrame5Tab:IsShown() and GetChatWindowInfo(5) == "Mi clan", "cerró la pestaña que el jugador renombró")
    local nombre, tam = GetChatWindowInfo(4)
    REVISA(nombre == "Clan" and tam == 18, "la ranura 4 no volvió a «Clan» con letra 18: " .. tostring(nombre) .. " " .. tostring(tam))
    REVISA(tipos(1) == generalAntes, "General cambió al cerrar las de Alfa")
    REVISA(#Pt.Lista() == 0, "Alfa sigue recordando pestañas que ya no son suyas")
    REVISA(dichos[1] and tostring(dichos[1].texto):find("1 pestaña", 1, true), "no dijo cuántas cerró")
  end)

  PASO("2. En pelea, «Déjalo como estaba» espera", function()
    callado(function() Pt.Abrir(Pt.Plantilla("botin")) end)
    local i = Pt.AlfaTiene("botin")
    local pelea = InCombatLockdown
    InCombatLockdown = function() return true end
    local bloqueos = CHAT_BLOQUEOS_SILENCIOSOS
    callado(function() Pt.Volver() end)
    REVISA(i and ChatFrame4Tab:IsShown() and CHAT_BLOQUEOS_SILENCIOSOS == bloqueos, "cerró (o intentó cerrar) en plena pelea")
    InCombatLockdown = pelea
    callado(function() FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) end)
    REVISA(not ChatFrame4Tab:IsShown() and not ChatFrame4:IsShown(), "al terminar la pelea no la cerró")
  end)

  PASO("3. Lo que el juego deja a medio cerrar en pelea, y el canario", function()
    local f = FCF_OpenNewWindow("Prueba")
    local i = f:GetID()
    CHAT_BLOQUEO_ES_ERROR = false -- (aquí se quiere ver el bloqueo a propósito)
    local pelea = InCombatLockdown
    InCombatLockdown = function() return true end
    local antes = N.BloqueosSilenciosos and N.BloqueosSilenciosos() or 0
    loadstring("local f = ... FCF_Close(f)", "@Alfa_Prueba/Cerrar.lua")(f)
    REVISA(f:IsShown(), "(el banco) el juego debía dejarla a la vista en pelea")
    REVISA(N.BloqueosSilenciosos and N.BloqueosSilenciosos() == antes + 1, "el canario no contó el bloqueo silencioso")
    local b
    for _, e in ipairs(N.Bloqueos()) do if e.fn == "silencioso" then b = e end end
    REVISA(b and b.addon == "Alfa_Prueba" and tostring(b.where):find("Alfa_Prueba/Cerrar.lua", 1, true),
      "/alfa errores no anota quién causó el bloqueo silencioso: " .. tostring(b and b.where))
    InCombatLockdown = pelea
    CHAT_BLOQUEO_ES_ERROR = true
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    RUN_TIMERS(2)
    REVISA(not f:IsShown(), "al terminar la pelea la ventana a medio cerrar siguió a la vista (ventana " .. i .. ")")
    -- La vía de ADDON_ACTION_BLOCKED también llama al mensaje, pero sin Alfa en la pila: no cuenta dos veces.
    local n = N.BloqueosSilenciosos()
    DisplayInterfaceActionBlockedMessage()
    REVISA(N.BloqueosSilenciosos() == n, "contó un bloqueo sin Alfa en la pila")
  end)
end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
