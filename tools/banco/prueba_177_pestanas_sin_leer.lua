-- banco: BANCO_CHAT=1
-- Prueba de la 1.7.7 (mejora 11): saber que tu grupo te escribió en otra pestaña.
--
-- El juego solo hace parpadear la pestaña con los susurros. Con «Grupo» detrás de otra pestaña que no recibe lo del
-- grupo, sale sobre «Grupo» un número con cuántas líneas entraron (las que un filtro escondió no cuentan). Si la
-- pestaña que ves también recibe lo del grupo, no hay nada sin leer. Al abrirla se borra. Nunca toma el ratón.
PRUEBA_AREA("1.7.7 pestañas: sin leer")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local C = NS_OF("Alfa_Comodidades")
local Pt = C and C.Pestanas

local function callado(fn)
  local av = K.Aviso
  K.Aviso = function() end
  local ok, e = pcall(fn)
  K.Aviso = av
  if not ok then error(e, 0) end
end

PASO("1. Tres del grupo con otra pestaña a la vista (una filtrada): «2»", function()
  REVISA(Pt and Pt.SinLeer, "no existe Pt.SinLeer (Comodidades/Pestanas.lua)")
  if not (Pt and Pt.SinLeer) then return end
  callado(function() Pt.Abrir(Pt.Plantilla("grupo")) Pt.Abrir(Pt.Plantilla("botin")) end)
  local g, b = Pt.AlfaTiene("grupo"), Pt.AlfaTiene("botin")
  -- Estás viendo «Botín» (no recibe lo del grupo).
  CHAT_CLIC_PESTANA(b)
  REVISA(CHAT_ELEGIDA() == _G["ChatFrame" .. b], "(el banco) no quedó elegida «Botín»")
  local filtro = function(_, _, msg) return msg == "compro oro barato" end
  ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_PARTY", filtro)
  ENTREGAR_CHAT("CHAT_MSG_PARTY", "¿vamos?", "Alguien")
  ENTREGAR_CHAT("CHAT_MSG_PARTY_LEADER", "ya voy", "Alguien")
  ENTREGAR_CHAT("CHAT_MSG_PARTY", "compro oro barato", "Alguien")
  ChatFrameUtil.RemoveMessageEventFilter("CHAT_MSG_PARTY", filtro)
  REVISA(Pt.SinLeer(g) == 2, "«Grupo» debía tener 2 sin leer (una filtrada no cuenta): " .. Pt.SinLeer(g))
  -- General está escondida y también recibe lo del grupo: ahí también hay sin leer.
  REVISA(Pt.SinLeer(1) == 2, "General escondida también debía contar 2: " .. Pt.SinLeer(1))
  -- Lo de la hermandad cuenta; lo de decir no.
  ENTREGAR_CHAT("CHAT_MSG_SAY", "hola", "Alguien")
  REVISA(Pt.SinLeer(1) == 2, "contó algo que no es de tu grupo ni tu hermandad")
end)

PASO("2. Al abrirla se borra", function()
  if not (Pt and Pt.SinLeer) then return end
  local g = Pt.AlfaTiene("grupo")
  CHAT_CLIC_PESTANA(g)
  REVISA(Pt.SinLeer(g) == 0, "al abrir «Grupo» no se borró su número")
end)

PASO("3. Si la que ves también recibe lo del grupo, nada sin leer", function()
  if not (Pt and Pt.SinLeer) then return end
  local g = Pt.AlfaTiene("grupo")
  CHAT_CLIC_PESTANA(1) -- General, que también recibe lo del grupo
  ENTREGAR_CHAT("CHAT_MSG_PARTY", "¿listos?", "Alguien")
  REVISA(Pt.SinLeer(g) == 0, "contó como sin leer lo que ya estabas viendo en General: " .. Pt.SinLeer(g))
end)

PASO("4. Apagado, no cuenta", function()
  if not (Pt and Pt.SinLeer) then return end
  local b = Pt.AlfaTiene("botin")
  local g = Pt.AlfaTiene("grupo")
  N.PonerAjuste("comodidades.pestanaSinLeer", false)
  CHAT_CLIC_PESTANA(b)
  ENTREGAR_CHAT("CHAT_MSG_PARTY", "¿hola?", "Alguien")
  N.PonerAjuste("comodidades.pestanaSinLeer", true)
  REVISA(Pt.SinLeer(g) == 0, "con el ajuste apagado siguió contando")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
