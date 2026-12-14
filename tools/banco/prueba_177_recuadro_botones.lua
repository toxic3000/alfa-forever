-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7 (frente R): los botones del paso se van con el recuadro.
--
-- Toxic, 13/12: «el ícono del objeto que empieza una misión se queda en la pantalla cuando quito el recuadro. Lo pedí
-- dentro del recuadro: que vaya ligado a él y que cualquier acción del recuadro le afecte también». Hasta la 1.7.6,
-- al esconderse el recuadro (la ×, entrar con él cerrado, una mazmorra con «Ocultar», ocultar Alfa) los botones
-- salían sueltos, de 36 px y con nombre, y el del objeto latiendo sin parar. Ahora Comodidades/Botones.lua es la
-- única dueña de si se ven: dentro con el recuadro, guardados sin él (su tecla sigue), quietos si solo la pelea lo
-- escondió, sueltos si apagas «Dentro del recuadro de tu guía». En la pelea nada protegido: a media luz y, al
-- terminar, se guardan ahí mismo, sin brincar.
PRUEBA_AREA("1.7.7 recuadro y botones")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 } -- empieza una misión
AlfaDB = { settings = { ui = { shown = false } } }                  -- entra con el recuadro cerrado, como Toxic
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comodidades")
local Rs, Bt = Ru.Rastreador, Co.Botones
local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local B0 = bloqueos()
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function pelear() FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true end
local function calmar() candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) end
local function it() return _G.AlfaQuestItemButton end
local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
local function guardado(donde)
  REVISA(not it():IsShown(), donde .. ": el botón sigue a la vista sin el recuadro")
  REVISA(it():GetAttribute("type") == "item" and it():GetAttribute("item") == "item:4056",
    donde .. ": se le borró la acción (su tecla ya no lo usaría)")
end
local function lugar(b) local l, a = RECT_PANTALLA(b) return math.floor(l + 0.5), math.floor(a + 0.5) end

PASO("entras con el recuadro cerrado: nada suelto", function()
  Bt.Repasar() RUN_TIMERS(2)
  REVISA(not Rs.Visible(), "la escena no entró con el recuadro cerrado")
  guardado("al entrar")
end)

PASO("abrirlo los mete; la × los guarda; abrirlo otra vez, dentro", function()
  Rs.Mostrar() pintar()
  REVISA(it():IsShown() and Bt.Dentro(), "abierto, el objeto no entra a la fila")
  Rs.OcultarConAviso() RUN_TIMERS(2)
  guardado("con la ×")
  REVISA(Bt.Acciones() == nil, "guardados, el recuadro todavía los cree a la mano")
  Rs.Mostrar() pintar()
  REVISA(it():IsShown() and it().alfaDentro, "al volver no entra")
  REVISA(it():GetAlpha() == 1, "de vuelta, se quedó a media luz")
end)

PASO("la × en plena pelea: nada se mueve ni se bloquea; a media luz y, al terminar, guardados sin saltar", function()
  local l, a = lugar(it())
  pelear() Rs.OcultarConAviso() RUN_TIMERS(2)
  REVISA(not Rs.Visible(), "en la pelea la × no cerró el recuadro")
  local l2, a2 = lugar(it())
  REVISA(l2 == l and a2 == a, "en la pelea el botón se movió")
  REVISA(it():IsShown() and it():GetAlpha() >= 0.5 and it():GetAlpha() < 1, "cerrado en la pelea, el botón no quedó a media luz (alfa " .. it():GetAlpha() .. ")")
  FIRE(it(), "OnEnter")
  REVISA(it():GetAlpha() == 1, "con el ratón encima sigue a media luz")
  FIRE(it(), "OnLeave")
  REVISA(it():GetAlpha() < 1, "al quitar el ratón no vuelve a media luz")
  REVISA(bloqueos() == B0, "el juego bloquearía algo en la pelea")
  calmar()
  guardado("al terminar la pelea")
  local l3, a3 = lugar(it())
  REVISA(l3 == l and a3 == a, "al terminar la pelea brincó a otro lugar antes de guardarse")
  REVISA(bloqueos() == B0, "el juego bloquearía algo al terminar")
  -- abrirlo en la pelea: vuelven al terminar (el juego no deja enseñarlos antes)
  pelear() Rs.Mostrar() RUN_TIMERS(1)
  REVISA(Rs.Visible(), "en la pelea no se pudo abrir el recuadro")
  REVISA(bloqueos() == B0, "abrirlo en la pelea, el juego bloquearía algo")
  calmar() pintar()
  REVISA(it():IsShown() and it().alfaDentro and it():GetAlpha() == 1, "al terminar la pelea no volvieron a la fila")
end)

PASO("«Atenuar» en la pelea: los botones también, a media luz", function()
  N.PonerAjuste("ui.combat", "fade")
  pelear() RUN_TIMERS(1)
  REVISA(it():IsShown() and math.abs(it():GetAlpha() - 0.5) < 0.01, "atenuado el recuadro, el botón sigue entero (alfa " .. it():GetAlpha() .. ")")
  calmar()
  REVISA(it():GetAlpha() == 1, "al terminar la pelea se quedó a media luz")
  N.PonerAjuste("ui.combat", nil)
end)

PASO("la mazmorra que guarda el recuadro también guarda los botones", function()
  CON(_G, { IsInInstance = function() return true, "party" end }, function()
    FIRE_EVENT("PLAYER_ENTERING_WORLD") RUN_TIMERS(3)
    REVISA(not Rs.Visible(), "en la mazmorra el recuadro no se guardó (ui.instance de fábrica)")
    guardado("en la mazmorra")
    Rs.Mostrar() pintar() -- abrirlo ahí lo deja abierto ahí
    REVISA(it():IsShown() and it().alfaDentro, "abierto en la mazmorra, no entra")
  end)
  FIRE_EVENT("PLAYER_ENTERING_WORLD") RUN_TIMERS(3) pintar()
end)

PASO("ocultar Alfa: ni un cuadro suelto", function()
  local F = T.Recuadro()
  N.Ocultar(true)
  if not BANCO_ONHIDE_HIJOS and F:IsShown() then FIRE(F, "OnHide") end -- (el juego avisa al recuadro al esconder la capa)
  REVISA(not (it():IsShown() and not it().alfaDentro), "al ocultar Alfa se soltó un cuadro")
  RUN_TIMERS(2)
  REVISA(not it():IsShown(), "con Alfa oculto el botón sigue a la vista")
  N.Ocultar(false) RUN_TIMERS(2)
  if not BANCO_ONHIDE_HIJOS and F:IsShown() then FIRE(F, "OnShow") end
  pintar()
  REVISA(it():IsShown() and it().alfaDentro, "al volver a mostrar Alfa el botón no regresó a la fila")
end)

PASO("su tecla sirve con el recuadro cerrado (la sonda lo anota; el clic de la tarjeta no cuenta)", function()
  local tecla = GetBindingKey
  GetBindingKey = function(c) if c == "CLICK AlfaQuestItemButton:LeftButton" then return "F" end return tecla and tecla(c) end
  Rs.Ocultar() RUN_TIMERS(2)
  REVISA(N.FaltaProbar("recuadro.tecla"), "la sonda ya estaba marcada antes de probar")
  -- el clic de la tarjeta del detalle hace clic en el mismo botón: no es la tecla
  it().alfaClicTarjeta = GetTime()
  it():Click("LeftButton")
  REVISA(N.FaltaProbar("recuadro.tecla"), "un clic de la tarjeta del detalle se contó como la tecla")
  it().alfaClicTarjeta = nil
  NOW = (NOW or 0) + 1
  it():Click("LeftButton")
  REVISA(not N.FaltaProbar("recuadro.tecla"), "la tecla llegó al botón guardado y la sonda no lo anotó")
  GetBindingKey = tecla
  -- (usarlo lo dio por tocado: vuelve, para lo que sigue)
  Co.Calidad.Estado().questLoot.used[4056] = nil
  Co.Empieza.Revisar() RUN_TIMERS(2)
  Rs.Mostrar() pintar()
  REVISA(it():IsShown() and it().alfaDentro, "la escena no devolvió el objeto a la fila")
end)

PASO("lo que se queda igual", function()
  N.PonerAjuste("ui.combat", "hide")
  local l, a = lugar(it())
  pelear() RUN_TIMERS(1)
  REVISA(not Rs.Visible() and it():IsShown(), "escondido por la pelea, el botón se fue")
  local l2, a2 = lugar(it())
  REVISA(l2 == l and a2 == a and it():GetAlpha() == 1, "escondido por la pelea, el botón se movió o quedó a media luz")
  calmar() pintar()
  REVISA(Rs.Visible() and it():IsShown() and it().alfaDentro, "al acabar la pelea no vuelve a la fila")
  N.PonerAjuste("ui.combat", nil)
  N.PonerAjuste("qol.buttonDock", false) RUN_TIMERS(2)
  Rs.OcultarConAviso() RUN_TIMERS(2)
  REVISA(it():IsShown() and it():GetWidth() == 36, "con «Dentro del recuadro» apagado dejaron de andar sueltos")
  N.PonerAjuste("qol.buttonDock", nil) Rs.Mostrar() pintar()
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
