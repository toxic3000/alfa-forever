-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7 (mejora 12): «Pídesela» a quien no usa Alfa (src/Alfa_Rutas/RutaGrupo.lua).
--
-- Error de antes: «Pedírsela» mandaba un mensaje oculto de Alfa a cualquiera de tu grupo y decía «Le pediste a Ana
-- que te las comparta» aunque Ana no usara Alfa: nadie lo recibía. Ahora:
--   1. a quien no usa Alfa, tu clic lo dice en el chat del grupo («¿Me compartes [misión]?»); nada oculto, nada
--      que diga que se lo pediste sin pedírselo
--   2. a quien usa Alfa, el mensaje de Alfa como siempre
--   3. el mismo clic dos veces seguidas no repite la línea (30 s)
--   4. en plena pelea espera a que acabe; con el chat bloqueado por el juego, lo dice y no manda nada
--   5. sin tu clic, nada sale al chat (regla 3)
--   6. si te la comparten (la aceptas antes de 3 min), /alfa confirmar lo marca solo
PRUEBA_AREA("1.7.7 social pidesela")
local candado = false
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
dofile("tools/banco/ruta170.lua")
local T = R170
local MISION = 653
T.TITULOS[MISION] = "Los aliados de Myzrael"
T.Poner({ 1275, 303 })
local N = T.Entrar()
local Ru, K = T.Ru, T.K
local RG = Ru.RutaGrupo

-- Ana, en tu grupo; con Alfa o sin él
local conAlfa = false
local enGrupo = true
local un, ue = UnitName, UnitExists
IsInGroup = function(cat) if cat ~= nil and cat == LE_PARTY_CATEGORY_INSTANCE then return false end return enGrupo end
IsInRaid = function() return false end
UnitExists = function(u) if u == "party1" then return enGrupo end return ue(u) end
UnitName = function(u) if u == "party1" then return "Ana" end return un(u) end
UnitFullName = UnitName
Ambiguate = function(s) return s end
AlfaGrupo.Miembros = function() return (enGrupo and conAlfa) and { { name = "Ana", quests = { [MISION] = { { 1, 5 } } } } } or {} end
AlfaGrupo.Hablo = function(n) return conAlfa and n == "Ana" end
AlfaGrupo.Progreso = function() return {} end

local ocultos, chat = {}, {}
C_ChatInfo.SendAddonMessage = function(_, texto) if tostring(texto):find("^3") then ocultos[#ocultos + 1] = texto end return true end -- (los de Rutas en grupo)
local bloqueado = false
C_ChatInfo.InChatMessagingLockdown = function() return bloqueado end
local function decir(texto, canal) chat[#chat + 1] = { texto = texto, canal = canal } end
SendChatMessage = decir
C_ChatInfo.SendChatMessage = decir
C_QuestLog.GetQuestLink = function(q) return "|cffffff00|Hquest:" .. q .. ":30|h[" .. tostring(T.TITULOS[q]) .. "]|h|r" end

local avisos = {}
local avisoDeVerdad = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoDeVerdad(o) end
local function dichos() local t = {} for i, o in ipairs(avisos) do t[i] = tostring(o.titulo) .. ": " .. tostring(o.texto) end return table.concat(t, " || ") end
local function dijo(trozo)
  for i = #avisos, 1, -1 do if (tostring(avisos[i].titulo) .. " " .. tostring(avisos[i].texto)):find(trozo, 1, true) then return avisos[i] end end
end
local function limpiar() avisos, ocultos, chat = {}, {}, {} end
FIRE_EVENT("GROUP_ROSTER_UPDATE")
TIEMPO(1)

PASO("1. Ana no usa Alfa: tu clic se lo pide en el chat del grupo", function()
  limpiar()
  RG.Pedir("Ana", { MISION })
  TIEMPO(1)
  REVISA(#ocultos == 0, "mandó un mensaje oculto de Alfa a quien no usa Alfa: " .. table.concat(ocultos, " | "))
  REVISA(not dijo("que te las comparta"), "dice que se lo pediste y Ana nunca lo recibió: " .. dichos())
  if not REVISA(#chat == 1, "no lo dijo en el chat del grupo (" .. #chat .. " líneas)") then return end
  REVISA(chat[1].canal == "PARTY", "lo dijo en " .. tostring(chat[1].canal))
  REVISA(chat[1].texto:find("¿Me compartes", 1, true) and chat[1].texto:find("Hquest:" .. MISION, 1, true), "la línea no pide la misión con su enlace: " .. chat[1].texto)
  REVISA(#chat[1].texto <= 250, "la línea pasa de 250 letras")
  REVISA(dijo("en el chat de tu grupo"), "no te dice que lo pidió en el chat: " .. dichos())
end)

PASO("2. Ana usa Alfa: el mensaje de Alfa, como siempre", function()
  limpiar()
  conAlfa = true
  RG.Pedir("Ana", { MISION })
  TIEMPO(1)
  REVISA(#ocultos == 1 and ocultos[1]:find("^3P|"), "no le llegó el pedido de Alfa: " .. table.concat(ocultos, " | "))
  REVISA(#chat == 0, "a quien usa Alfa también le escribió en el chat")
  REVISA(dijo("que te las comparta"), "no dice que se lo pediste: " .. dichos())
  conAlfa = false
end)

PASO("3. dos clics seguidos: una sola línea", function()
  limpiar()
  RG.Pedir("Ana", { MISION })
  REVISA(#chat == 0, "repitió la línea a los pocos segundos")
  REVISA(dijo("hace un momento"), "no dice por qué no la repitió: " .. dichos())
  TIEMPO(31)
  limpiar()
  RG.Pedir("Ana", { MISION })
  REVISA(#chat == 1, "pasados 30 s ya no la vuelve a pedir")
end)

PASO("4. en pelea espera; con el chat bloqueado no manda", function()
  TIEMPO(31)
  limpiar()
  candado = true
  RG.Pedir("Ana", { MISION })
  TIEMPO(1)
  REVISA(#chat == 0, "escribió en el chat en plena pelea")
  REVISA(dijo("al terminar la pelea"), "no dice que espera a que acabe: " .. dichos())
  candado = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(#chat == 1, "al acabar la pelea no la pidió (" .. #chat .. ")")
  TIEMPO(31)
  limpiar()
  bloqueado = true
  RG.Pedir("Ana", { MISION })
  REVISA(#chat == 0, "con el chat bloqueado por el juego mandó la línea")
  REVISA(dijo("no deja escribir"), "no dice que el juego no deja escribir: " .. dichos())
  bloqueado = false
end)

PASO("5. sin tu clic, nada sale al chat", function()
  limpiar()
  for _ = 1, 5 do FIRE_EVENT("GROUP_ROSTER_UPDATE") FIRE_EVENT("QUEST_ACCEPTED", 1, 690) TIEMPO(5) RUN_TIMERS(2) T.Correr() end
  REVISA(#chat == 0, "escribió solo en el chat del grupo: " .. tostring(chat[1] and chat[1].texto))
end)

PASO("6. te la comparten: /alfa confirmar lo marca solo", function()
  local function punto() for _, p in ipairs(N.PuntosPorProbar()) do if p.id == "rutas.pidesela" then return p end end end
  if not REVISA(punto(), "«Pídesela» no está en /alfa confirmar") then return end
  REVISA(punto().estado == nil, "ya salió visto sin que te la compartieran: " .. tostring(punto().estado))
  TIEMPO(31)
  limpiar()
  RG.Pedir("Ana", { MISION })
  TIEMPO(20)
  FIRE_EVENT("QUEST_ACCEPTED", MISION)
  N.RevisarPorProbar()
  REVISA(punto().estado == "si", "te la compartieron y no lo marcó: " .. tostring(punto().estado) .. " " .. tostring(punto().detalle))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
