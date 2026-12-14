-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (frente P): pestañas del chat con lo que quieras ver (src/Alfa_Comodidades/Pestanas.lua).
--
-- Lo que pidió el jugador: ver lo de su grupo aparte, sin perder nada de General. Se revisa:
--   1. La primera vez que entras a un grupo, Alfa ofrece «Grupo» una vez: «¿Te abro una pestaña solo para tu
--      grupo?…» [Ábrela] [No, gracias]. Ábrela: una ventana del juego en la ranura libre, con los tipos del grupo
--      COPIADOS (General igual), la letra de General (no la de la ventana que antes vivía en esa ranura) y sigues
--      viendo la pestaña que veías. No se vuelve a ofrecer.
--   2. En pelea o mientras escribes no se abre nada: espera y luego sí.
--   3. El clic derecho de una pestaña trae UNA línea de Alfa, «Alfa: nueva pestaña ›», que abre el menú de Alfa;
--      «Canales» no lleva el canal oculto de Alfa; «A tu manera…» con casillas.
--   4. Sin lugar: un mensaje y nada más.
--   5. «No, gracias» apaga la oferta; /alfa pestanas abre el menú; en «im» la nota de /p.
PRUEBA_AREA("1.7.7 pestañas del chat")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local C = NS_OF("Alfa_Comodidades")
local Pt = C and C.Pestanas

local function conAvisos(fn)
  local avisos = {}
  local av = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
  local ok, e = pcall(fn, avisos)
  K.Aviso = av
  if not ok then error(e, 0) end
  return avisos
end
local function buscar(avisos, titulo)
  for _, a in ipairs(avisos) do if tostring(a.titulo):find(titulo, 1, true) then return a end end
end
local function tipos(i) return table.concat(CHAT_TIPOS(i), ",") end
local generalAntes = tipos(1)
local canalesAntes = table.concat(CHAT_CANALES_DE(1), ",")
local function enGrupo(si) IsInGroup = function() return si end FIRE_EVENT("GROUP_ROSTER_UPDATE") RUN_TIMERS(2) end

PASO("1. «Grupo», ofrecida una vez la primera vez que entras a un grupo", function()
  REVISA(Pt, "no existe Comodidades/Pestanas.lua")
  if not Pt then return end
  local av = conAvisos(function() enGrupo(true) end)
  local a = buscar(av, "Una pestaña para tu grupo")
  REVISA(a and tostring(a.texto):find("General sigue igual", 1, true), "al entrar al grupo no ofreció la pestaña de tu grupo")
  local si = a and a.acciones and a.acciones[1]
  local no = a and a.acciones and a.acciones[2]
  REVISA(si and si.texto == "Ábrela" and no and no.texto == "No, gracias", "la oferta no trae [Ábrela] [No, gracias]")
  if not si then return end
  local nuevas = CHAT_NUEVAS
  local listo = conAvisos(function() si.alClic() end)
  REVISA(CHAT_NUEVAS == nuevas + 1, "«Ábrela» no abrió una ventana del juego")
  local nombre, tam = GetChatWindowInfo(4)
  REVISA(nombre == "Grupo", "la pestaña nueva no se llama «Grupo»: " .. tostring(nombre))
  REVISA(tam == 14, "la pestaña nueva debía tener la letra de General (14), no la de «Clan» (18): " .. tostring(tam))
  local t = tipos(4)
  REVISA(t:find("PARTY", 1, true) and t:find("RAID", 1, true) and t:find("INSTANCE_CHAT", 1, true) and not t:find("SAY", 1, true),
    "«Grupo» no trae solo lo del grupo: " .. t)
  REVISA(tipos(1) == generalAntes and table.concat(CHAT_CANALES_DE(1), ",") == canalesAntes, "General cambió: debía seguir igual")
  REVISA(CHAT_ELEGIDA() == ChatFrame1, "dejó elegida la pestaña nueva: el jugador debía seguir viendo General")
  REVISA(buscar(listo, "Grupo") , "no dijo que la pestaña quedó lista")
  REVISA(Pt.AlfaTiene("grupo") == 4, "Alfa no recuerda su pestaña «Grupo»")
  -- Lo que dice el grupo llega a las dos.
  REVISA(ENTREGAR_CHAT("CHAT_MSG_PARTY", "¿vamos?", "Alguien") == 2, "lo del grupo no llegó a General y a «Grupo»")
  -- Salir y volver a un grupo: no se ofrece otra vez, y la pestaña se queda.
  local otra = conAvisos(function() enGrupo(false) enGrupo(true) end)
  REVISA(not buscar(otra, "Una pestaña para tu grupo"), "volvió a ofrecer la pestaña de tu grupo")
  REVISA(ChatFrame4Tab:IsShown(), "al salir del grupo se cerró «Grupo»: debía quedarse")
end)

PASO("2. En pelea o mientras escribes, espera", function()
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  local nuevas = CHAT_NUEVAS
  local r = Pt.Abrir(Pt.Plantilla("botin"))
  REVISA(r == "pelea" and CHAT_NUEVAS == nuevas, "abrió una pestaña en plena pelea")
  InCombatLockdown = pelea
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(CHAT_NUEVAS == nuevas + 1 and Pt.AlfaTiene("botin"), "al terminar la pelea no abrió «Botín»")
  -- Escribiendo: el juego te quitaría la caja.
  CHAT_ESCRIBIENDO(1)
  nuevas = CHAT_NUEVAS
  r = Pt.Abrir(Pt.Plantilla("susurros"))
  REVISA(r == "espera" and CHAT_NUEVAS == nuevas, "abrió una pestaña mientras escribías")
  CHAT_ESCRIBIENDO(nil)
  RUN_TIMERS(2)
  REVISA(Pt.AlfaTiene("susurros"), "al dejar de escribir no abrió «Susurros»")
  REVISA(CHAT_CAJA_CORTADA == 0, "te cortó la caja de escribir")
end)

PASO("3. El clic derecho de la pestaña: una línea de Alfa y el menú", function()
  local menus = {}
  local km = K.Menu
  K.Menu = function(dueno, opciones, valor, alElegir) menus[#menus + 1] = { dueno = dueno, o = opciones, fn = alElegir } end
  local raiz = ABRIR_MENU_PESTANA(1)
  local b = CHAT_BOTON_MENU(raiz, "Alfa: nueva pestaña")
  REVISA(b, "el clic derecho de la pestaña no trae «Alfa: nueva pestaña ›»")
  REVISA(raiz.divisores == 1, "más de una línea de Alfa en el menú de la pestaña: " .. raiz.divisores)
  if b and b.fn then b.fn() end
  local m = menus[#menus]
  REVISA(m and m.dueno == ChatFrame1Tab, "no abrió el menú de Alfa junto a la pestaña")
  if m then
    local hay = {}
    for _, o in ipairs(m.o) do if o.valor then hay[o.valor] = o end end
    REVISA(hay.grupo and hay.hermandad and hay.canales and hay.manera and hay.volver, "al menú le falta algo (plantillas, «A tu manera…», «Déjalo como estaba»)")
    REVISA(hay.grupo and tostring(hay.grupo.texto):find("ya la tienes", 1, true), "no dice que «Grupo» ya la tienes")
    conAvisos(function() m.fn("canales") end)
    local i = Pt.AlfaTiene("canales")
    local c = i and table.concat(CHAT_CANALES_DE(i), ",") or ""
    REVISA(c:find("General", 1, true) and not c:find("AlfaJauria", 1, true), "«Canales» no trae tus canales o trae el oculto de Alfa: " .. c)
    -- A tu manera: dos casillas y «Abrir con lo marcado (2)».
    m.fn("manera")
    local mm = menus[#menus]
    mm.fn("hermandad")
    mm = menus[#menus]
    mm.fn("cerca")
    mm = menus[#menus]
    local abrir
    for _, o in ipairs(mm.o) do if o.valor == "abrir" then abrir = o end end
    REVISA(abrir and not abrir.apagada and tostring(abrir.texto):find("(2)", 1, true), "«A tu manera» no cuenta las 2 casillas marcadas")
    conAvisos(function() mm.fn("abrir") end)
    local j = Pt.AlfaTiene("manera")
    local t = j and tipos(j) or ""
    REVISA(t:find("GUILD", 1, true) and t:find("SAY", 1, true) and not t:find("PARTY", 1, true), "«A tu manera» no trae lo marcado: " .. t)
  end
  K.Menu = km
end)

PASO("4. Sin lugar: un mensaje y nada más", function()
  -- (ya hay 4 de Alfa: 4..7; se llenan las que quedan)
  while FCF_GetNextOpenChatWindowIndex() do FCF_OpenNewWindow("Mía") end
  local nuevas = CHAT_NUEVAS
  local av = conAvisos(function() Pt.Abrir(Pt.Plantilla("hermandad")) RUN_TIMERS(3) end)
  REVISA(#av == 1 and buscar(av, "No hay lugar para otra pestaña"), "sin lugar no dijo «No hay lugar para otra pestaña: cierra una» (una vez)")
  REVISA(CHAT_NUEVAS == nuevas, "sin lugar abrió algo")
end)

PASO("5. «No, gracias», /alfa pestanas y la nota de «im»", function()
  CHAT_JUEGO = CHAT_DE_FABRICA()
  CHAT_REARMAR()
  Pt.Repasar()
  N.DatosPersonaje("chat").grupoOfrecida = nil
  enGrupo(false)
  local av = conAvisos(function() enGrupo(true) end)
  local a = buscar(av, "Una pestaña para tu grupo")
  REVISA(a, "con el diario vacío no ofreció otra vez")
  if a then a.acciones[2].alClic() end
  REVISA(N.Get("comodidades", "pestanaGrupo") == false, "«No, gracias» no apagó la oferta")
  N.PonerAjuste("comodidades.pestanaGrupo", true)
  local km, abierto = K.Menu, false
  K.Menu = function() abierto = true end
  SlashCmdList.ALFA("pestanas")
  K.Menu = km
  REVISA(abierto, "/alfa pestanas no abrió el menú de pestañas")
  CHAT_ESTILO = "im"
  local listo = conAvisos(function() SlashCmdList.ALFA("pestanas grupo") end)
  CHAT_ESTILO = "classic"
  local l = buscar(listo, "Grupo")
  REVISA(l and tostring(l.texto):find("/p", 1, true), "en el estilo «im» no explicó que al grupo se le escribe con /p")
end)

-- (revisión 1.7.7) El plan: Hermandad solo con hermandad; Susurros solo si tus susurros salen en el chat.
PASO("6. Hermandad sin hermandad y Susurros en ventana aparte: apagadas, con su porqué", function()
  CHAT_JUEGO = CHAT_DE_FABRICA()
  CHAT_REARMAR()
  Pt.Repasar()
  local menus = {}
  local km = K.Menu
  K.Menu = function(dueno, opciones, valor, alElegir) menus[#menus + 1] = { o = opciones } end
  local cv = GetCVar
  CON(_G, { IsInGuild = function() return false end,
    GetCVar = function(n) if n == "whisperMode" then return "popout" end return cv and cv(n) end }, function()
    Pt.Menu()
  end)
  K.Menu = km
  local hay = {}
  for _, o in ipairs((menus[#menus] or {}).o or {}) do if o.valor then hay[o.valor] = o end end
  REVISA(hay.hermandad and hay.hermandad.apagada and hay.hermandad.motivo, "sin hermandad, «Hermandad» se podía abrir (quedaba vacía)")
  REVISA(hay.susurros and hay.susurros.apagada and hay.susurros.motivo, "con los susurros en ventana aparte, «Susurros» se podía abrir (quedaba vacía)")
  REVISA(hay.grupo and not hay.grupo.apagada, "«Grupo» quedó apagada sin razón")
end)

PASO("7. La oferta de «Grupo» nunca sale con la caja abierta: espera a que la sueltes", function()
  N.DatosPersonaje("chat").grupoOfrecida = nil
  N.PonerAjuste("comodidades.pestanaGrupo", true)
  enGrupo(false)
  CHAT_ESCRIBIENDO(1)
  local av = conAvisos(function() enGrupo(true) end)
  REVISA(not buscar(av, "Una pestaña para tu grupo"), "ofreció la pestaña mientras escribías")
  CHAT_ESCRIBIENDO(nil)
  local luego = conAvisos(function() RUN_TIMERS(10) end)
  REVISA(buscar(luego, "Una pestaña para tu grupo"), "al soltar la caja no ofreció la pestaña de tu grupo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
