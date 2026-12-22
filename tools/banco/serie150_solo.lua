-- Serie 1.5.0, escenario 7: un lobo solo, sin hermandad, sin grupo y sin nadie en la Red.
--
-- Lo que ve quien juega solo: las páginas de La Jauría, la Red de la manada y lo que se
-- comparte tienen un vacío que se entiende y algo que hacer (un botón, una salida); nada
-- truena y NADA sale de Alfa hacia otros (ni addon, ni chat, ni susurros, ni canales).
-- Cobertura nueva de algo que ya estaba (NO falla con HEAD: así debe ser); lo
-- demás es cobertura nueva de lo de antes.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
S.Escenario(7, "solo, sin hermandad ni grupo")

IsInGuild = function() return false end
GetGuildInfo = function() return nil end
GetNumGuildMembers = function() return 0, 0, 0 end
IsInGroup = function() return false end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 0 end
local canales = {}
JoinChannelByName = function(n) if S.DeAlfa() then canales[#canales + 1] = tostring(n) end end
JoinTemporaryChannel = JoinChannelByName
JoinPermanentChannel = JoinChannelByName
C_ChatInfo.SwapChatChannelsByChannelIndex = function() end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
local errAntes = #ERRORS

local function nadaSalio(cuando)
  REVISA(#S.enviados == 0, cuando .. ": salió algo de Alfa: " .. table.concat(S.enviados, "; ", 1, math.min(#S.enviados, 5)))
  REVISA(#canales == 0, cuando .. ": Alfa entró a canales: " .. table.concat(canales, ", "))
end

PASO("1. diez minutos de juego solo: nada sale de Alfa", function()
  for _ = 1, 60 do TIEMPO(10) end
  nadaSalio("en diez minutos solo")
end)

PASO("2. La Jauría: cada vacío se entiende y trae algo que hacer", function()
  O.Abrir("manada")
  TIEMPO(1)
  local raiz = O.Marco()
  -- 1.9.1 (42): solo, de entrada va corta: cuatro botones que sí sirven; lo demás, con «Ver toda la página»
  local corta = S.Textos(raiz)
  REVISA(S.Boton("Buscar grupo", raiz) and S.Boton("Invitar a alguien", raiz), "la página corta no trae con qué dejar de estar solo")
  local MP = NS_OF("Alfa_Manada").Pagina
  MP.verCompleta = true
  N.RehacerPagina(O.Vista())
  TIEMPO(1)
  local vista = S.Textos(raiz)
  REVISA(S.Hay(vista, "invita a la manada"), "el conteo de la manada no dice qué hacer estando solo")
  REVISA(S.Hay(vista, "necesitas una"), "las citas no dicen que hacen falta una hermandad")
  REVISA(S.Hay(vista, "deja que te vean en el mapa"), "las guaridas no dicen cómo verlas")
  for _, b in ipairs({ "Quiero unirme", "Copiar" }) do
    REVISA(S.Boton(b, raiz), "La Jauría sin hermandad no trae el botón «" .. b .. "»")
  end
  -- lo que necesita que te vean en el mapa viene apagado, y la salida es ese interruptor
  for _, b in ipairs({ "Abrir mi guarida", "Llamar a la manada", "Proponer" }) do
    REVISA(not S.Boton(b, raiz), "«" .. b .. "» se puede usar sin compartir tu lugar")
  end
  REVISA(S.Hay(vista, "Que la manada vea a mi personaje en el mapa"), "no está el interruptor para que te vean en el mapa (la salida de las guaridas)")
  nadaSalio("al abrir La Jauría")
end)

PASO("3. cada botón de La Jauría, solo: responde y no manda nada", function()
  local raiz = O.Marco()
  for _, b in ipairs({ "Quiero unirme", "Copiar" }) do
    local dichos0 = #S.avisos + #S.chat
    local textos0 = table.concat(S.Textos(), "|")
    local boton = S.Clic(b, raiz)
    TIEMPO(2)
    REVISA(boton, "no se pudo dar clic en «" .. b .. "»")
    if boton and b ~= "Copiar" then -- («Copiar» solo deja el enlace listo para Ctrl+C)
      local cambio = (#S.avisos + #S.chat > dichos0) or table.concat(S.Textos(), "|") ~= textos0
      REVISA(cambio, "«" .. b .. "» sin hermandad ni grupo no responde nada")
    end
    nadaSalio("tras «" .. b .. "»")
    S.Clic("Cancelar") S.Clic("Entendido") S.Clic("Cerrar")
    O.Abrir("manada")
    TIEMPO(1)
    raiz = O.Marco()
  end
end)

PASO("4. los comandos de la manada, solo", function()
  for _, c in ipairs({ "lobos", "companeros", "avisame", "aprende" }) do
    local dichos0 = #S.avisos + #S.chat
    local textos0 = table.concat(S.Textos(), "|")
    SlashCmdList.ALFA(c)
    TIEMPO(2)
    local cambio = (#S.avisos + #S.chat > dichos0) or table.concat(S.Textos(), "|") ~= textos0
    REVISA(cambio, "«/alfa " .. c .. "» solo no responde nada")
    nadaSalio("tras «/alfa " .. c .. "»")
  end
end)

PASO("5. compartir sin nadie con quien: nada sale", function()
  local M = rawget(_G, "AlfaManada")
  if M and M.CambiarPlano then pcall(M.CambiarPlano) end
  TIEMPO(3)
  for _ = 1, 30 do TIEMPO(10) end
  nadaSalio("al final")
  local lua = 0
  for i = errAntes + 1, #ERRORS do if not tostring(ERRORS[i]):find("^serie 1%.5%.0") then lua = lua + 1 end end
  REVISA(lua == 0, lua .. " errores de Lua jugando solo")
end)

PASO("el ratón sigue siendo del jugador", function() O.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin(#S.enviados .. " mensajes")
