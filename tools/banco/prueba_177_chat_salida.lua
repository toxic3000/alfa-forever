-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (mejora 10): una sola salida para lo que Alfa escribe en tu chat.
--
-- Antes, 11 lugares escribían directo en General (DEFAULT_CHAT_FRAME) y B.Escribir también: si escribías «/alfa …»
-- en otra pestaña, la respuesta salía en General y no la veías. Ahora:
--   1. La respuesta a un /alfa sale en la pestaña donde lo escribiste (el juego pasa la caja al comando).
--   2. Sin caja (un botón o una macro), en General, como siempre.
--   3. Las líneas de tus misiones yendo solo van a la pestaña donde marcaste «Tus misiones» (A tu manera); sin
--      ella, a General.
PRUEBA_AREA("1.7.7 una sola salida del chat")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local C = NS_OF("Alfa_Comodidades")
local Pt = C and C.Pestanas

local function cuantas(i) return #CHAT_LINEAS(i) end
local function callado(fn)
  local av = K.Aviso
  K.Aviso = function() end
  local ok, e = pcall(fn)
  K.Aviso = av
  if not ok then error(e, 0) end
end

PASO("1. /alfa escrito en otra pestaña contesta ahí", function()
  local f = FCF_OpenNewWindow("Mía")
  CHAT_CLIC_PESTANA(f:GetID())
  local enGeneral, enMia = cuantas(1), cuantas(f:GetID())
  SlashCmdList.ALFA("help", f.editBox)
  REVISA(cuantas(f:GetID()) > enMia + 3, "la ayuda de /alfa no salió en la pestaña donde se escribió")
  REVISA(cuantas(1) == enGeneral, "la ayuda de /alfa salió en General aunque se escribió en otra pestaña")
end)

PASO("2. Sin caja (un botón, una macro), en General", function()
  local enGeneral = cuantas(1)
  SlashCmdList.ALFA("help")
  REVISA(cuantas(1) > enGeneral + 3, "sin caja, la ayuda no salió en General")
  N.Escribir("hola")
  local l = CHAT_LINEAS(1)[#CHAT_LINEAS(1)]
  REVISA(l and tostring(l.texto):find("Alfa", 1, true) and tostring(l.texto):find("hola", 1, true), "N.Escribir no salió en General con «Alfa:»")
end)

PASO("3. Tus misiones yendo solo, a la pestaña que elegiste", function()
  local Cg = AlfaBase.ChatGrupo
  REVISA(Cg and Cg.Lista and Cg.SoltarListas, "falta el chat de tus misiones (PartyChat.lua)")
  if not (Cg and Pt) then return end
  local enGeneral = cuantas(1)
  Cg.Lista("[Pieles de jabalí]", 601)
  Cg.SoltarListas()
  REVISA(cuantas(1) == enGeneral + 1, "sin pestaña elegida, tus misiones debían ir a General")
  -- A tu manera, con «Tus misiones».
  Pt._.marcadas.misiones = true
  callado(function() Pt.Abrir({ id = "manera", nombre = "Mis cosas", grupos = {}, misiones = true }) end)
  local i = Pt.AlfaTiene("manera")
  REVISA(i, "no abrió la pestaña con «Tus misiones»")
  if not i then return end
  enGeneral = cuantas(1)
  local enMia = cuantas(i)
  Cg.Lista("[Lobos hambrientos]", 602)
  Cg.SoltarListas()
  REVISA(cuantas(i) == enMia + 1 and cuantas(1) == enGeneral, "tus misiones no fueron a la pestaña donde marcaste «Tus misiones»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
