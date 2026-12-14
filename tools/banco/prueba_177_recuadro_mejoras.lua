-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7: las mejoras del recuadro (docs/PLAN-1.7.7.md, mejoras 1, 2, 3, 4, 16 y 19).
--
--  1. «Mostrar más en el seguimiento» manda: con «Modo compacto» prendido, el menú lo cambiaba y no se veía nada distinto.
--  2. La historia sigue sola: entregas la misión que elegiste y abre otra; si la tomas, la flecha la sigue, sin abrirte el
--     recuadro (cerrado se queda cerrado). Mientras no la tomas, una línea dice cuál sigue.
--  3. «Ahora no» para el objeto que empieza una misión, desde el menú del recuadro, y «Ver lo que dejaste para después».
--  4. En una mazmorra, sin el recuadro de Alfa a la vista, vuelve la lista del juego (aunque «Ocultar el seguimiento del
--     juego» esté prendido); al abrir el recuadro, se esconde.
-- 16. Qué controles del recuadro usas y lo que tarda en enseñar tu avance (solo en tu PC, /alfa rendimiento).
-- 19. Una sola pregunta por misión de grupo: contestada «¿La haces o la saltas?», la tarjeta de élite ya no sale.
PRUEBA_AREA("1.7.7 recuadro, mejoras")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 } -- empieza una misión
T.metas[204] = { { "Hierba de la selva", 2, 7, "item" } }
local N = T.Entrar()
local Ru, Co, K = T.Ru, NS_OF("Alfa_Comodidades"), N.Kit
local Rs, Bt, Se, Gr = Ru.Rastreador, Co.Botones, Ru.Seguida, Ru.Grupo
Rs.Mostrar()
local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
pintar()

-- El menú «⋯» de la cabecera, como lo abre el jugador: -> opciones, elegir(valor)
local function menu()
  local ops, elegir
  CON(K, { Menu = function(_, o, _, f) ops, elegir = o, f end }, function() Rs.Piezas().cab.Menu:Click() end)
  return ops or {}, elegir
end
local function opcion(ops, prefijo)
  for _, o in ipairs(ops) do
    if type(o.texto) == "string" and o.texto:sub(1, #prefijo) == prefijo then return o end
  end
  return nil
end
local function textos(ops) local t = {} for _, o in ipairs(ops) do t[#t + 1] = tostring(o.texto) end return table.concat(t, " | ") end

---------------------------------------------------------------------------
PASO("mejora 1: con «Modo compacto» prendido, «Mostrar más» del menú se nota", function()
  N.PonerAjuste("ui.compact", true)
  N.PonerAjuste("rutas.seguimientoCompleto", false)
  RUN_TIMERS(1)
  local ops, elegir = menu()
  local o = opcion(ops, "Mostrar más en el seguimiento")
  REVISA(o ~= nil, "el menú no ofrece «Mostrar más»: " .. textos(ops))
  if not o then return end
  elegir(o.valor) RUN_TIMERS(1)
  REVISA(N.Ajuste("rutas.seguimientoCompleto") == true, "«Mostrar más» no se prendió")
  REVISA(N.Ajuste("ui.compact") ~= true, "«Mostrar más» se prendió y el compacto lo sigue tapando (no se ve nada distinto)")
  -- y de vuelta: «Mostrar menos» no toca el compacto
  ops, elegir = menu()
  o = opcion(ops, "Mostrar menos en el seguimiento")
  REVISA(o ~= nil, "prendido, el menú no ofrece «Mostrar menos»: " .. textos(ops))
  if o then elegir(o.valor) RUN_TIMERS(1) end
  REVISA(N.Ajuste("rutas.seguimientoCompleto") == false, "«Mostrar menos» no lo apagó")
end)

---------------------------------------------------------------------------
PASO("mejora 3: «Ahora no» el objeto que empieza una misión, y de vuelta", function()
  pintar()
  local it = _G.AlfaQuestItemButton
  REVISA(it.alfaLleva and it.alfaEmpieza, "la escena no puso el objeto que empieza una misión en el botón")
  local ops, elegir = menu()
  local o = opcion(ops, "Ahora no")
  REVISA(o ~= nil, "el menú del recuadro no ofrece «Ahora no»: " .. textos(ops))
  if not o then return end
  elegir(o.valor) pintar()
  REVISA(not it.alfaLleva, "tras «Ahora no» el objeto sigue en el botón")
  ops, elegir = menu()
  REVISA(opcion(ops, "Ahora no") == nil, "lo dejaste para después y el menú lo sigue ofreciendo")
  local v = opcion(ops, "Ver lo que dejaste para después")
  REVISA(v ~= nil and v.texto:find("(1)", 1, true), "el menú no ofrece volver a lo que dejaste: " .. textos(ops))
  if v then elegir(v.valor) pintar() end
  REVISA(it.alfaLleva and it.alfaEmpieza, "«Ver lo que dejaste» no lo regresó al botón")
end)

---------------------------------------------------------------------------
PASO("mejora 4: en una mazmorra sin el recuadro, la lista del juego vuelve; al abrirlo, se esconde", function()
  local lista = rawget(_G, "ObjectiveTrackerFrame")
  if type(lista) ~= "table" or not lista.Hide then lista = CreateFrame("Frame", "ObjectiveTrackerFrame", UIParent) end
  lista:Show()
  N.PonerAjuste("qol.hideQuestTracker", true) RUN_TIMERS(1)
  Co.Juego.AplicarSeguimiento() RUN_TIMERS(1)
  REVISA(not lista:IsShown(), "afuera, «Ocultar el seguimiento del juego» no lo escondió")
  CON(N.Cliente, { EnInstancia = function() return true end }, function()
    Rs.Ocultar() RUN_TIMERS(2)
    REVISA(not Rs.Visible(), "la escena no cerró el recuadro")
    REVISA(lista:IsShown(), "en la mazmorra sin el recuadro de Alfa no queda ninguna lista")
    Rs.Mostrar() RUN_TIMERS(2)
    REVISA(not lista:IsShown(), "abriste el recuadro en la mazmorra y la lista del juego sigue")
    -- (revisión: con «En combate: Ocultar», el recuadro abierto se esconde solo en la pelea; eso no es «sin lista»:
    -- la del juego no debe salir en cada pelea y esconderse al terminar)
    N.PonerAjuste("ui.combat", "hide")
    local lock = InCombatLockdown
    FIRE_EVENT("PLAYER_REGEN_DISABLED") InCombatLockdown = function() return true end RUN_TIMERS(1)
    REVISA(not Rs.Visible(), "la escena no escondió el recuadro en la pelea")
    REVISA(not lista:IsShown(), "en la mazmorra, solo por la pelea, salió la lista del juego")
    InCombatLockdown = lock FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2)
    N.PonerAjuste("ui.combat", nil) RUN_TIMERS(1)
    Rs.Ocultar() RUN_TIMERS(2)
  end)
  FIRE_EVENT("PLAYER_ENTERING_WORLD") RUN_TIMERS(2)
  REVISA(not lista:IsShown(), "al salir de la mazmorra la lista del juego no se escondió otra vez")
  Rs.Mostrar() RUN_TIMERS(2)
  N.PonerAjuste("qol.hideQuestTracker", false) RUN_TIMERS(1)
end)

---------------------------------------------------------------------------
PASO("mejora 19: contestada «¿La haces o la saltas?», la tarjeta de élite ya no sale", function()
  local v = { index = 4, objetivos = { { mision = 303, texto = "Los enanos oscuros", estado = "abierta", grupo = { kind = "elite" } } } }
  REVISA(Gr.Elite(v, 4) ~= nil, "la escena no arma la tarjeta de élite")
  Rs.ResponderGrupo(303, "hacer")
  REVISA(Gr.Elite(v, 4) == nil, "ya dijiste «La haré» y la tarjeta de élite pregunta otra vez por la misma misión")
end)

---------------------------------------------------------------------------
PASO("mejora 16: el recuadro cuenta sus controles y mide lo que tarda", function()
  local Us = N.Uso
  REVISA(Us and Us.EXPLICITAS and Us.EXPLICITAS.recuadro, "el recuadro no está entre las páginas contadas a mano")
  Rs.Piezas().cab.Cerrar:Click() RUN_TIMERS(2)
  local b = Us.Pagina("recuadro").b
  REVISA(b.cerrar and b.cerrar.n == 1, "cerrar con la × no se contó")
  REVISA(b.omitir and b.omitir.n == 0, "lo que no usas no sale con 0 (no se sabría qué sobra)")
  Rs.Ocultar() RUN_TIMERS(1)
  REVISA(b.cerrar.n == 1, "cerrarlo otra vez sin abrirlo contó de más")
  local abiertas = b.abrir and b.abrir.n or 0
  Rs.Mostrar() RUN_TIMERS(1)
  REVISA(b.abrir and b.abrir.n == abiertas + 1, "abrirlo no se contó")
  Rs.Mostrar() RUN_TIMERS(1)
  REVISA(b.abrir and b.abrir.n == abiertas + 1, "abrirlo ya abierto contó otra vez")
  FIRE_EVENT("UI_INFO_MESSAGE", 0, "Hierba de la selva: 3/7")
  FIRE_EVENT("QUEST_LOG_UPDATE")
  Rs.Pintar()
  REVISA(Rs.Medida("avance") ~= nil, "no se midió del aviso del juego a la vista")
  REVISA(Rs.Medida("juego") ~= nil and Rs.Medida("pintar") ~= nil, "faltan las medidas del juego o de la pintada")
  local hay = false
  for _, l in ipairs(N.Medidas.Texto() or {}) do
    if type(l) == "string" and l:find("Lo que tarda el recuadro", 1, true) then hay = true end
  end
  REVISA(hay, "/alfa rendimiento no dice lo que tarda el recuadro")
end)

---------------------------------------------------------------------------
PASO("mejora 2: la historia sigue sola, y cerrado se queda cerrado", function()
  local ok = AlfaRuta.LlevameMision(204) RUN_TIMERS(3)
  REVISA(ok and Se.Actual() == 204, "la escena no pudo seguir la misión")
  Rs.Ocultar() RUN_TIMERS(2)
  CON(Ru.Cadenas, { Siguientes = function(q) if q == 204 then return { 187 } end return {} end }, function()
    T.Terminar(204) RUN_TIMERS(2)
    T.Entregar(204) RUN_TIMERS(3)
  end)
  REVISA(Se.Cadena and Se.Cadena() and Se.Cadena().siguientes[1] == 187, "al entregarla no se acordó de la que sigue")
  REVISA(not Rs.Visible() and N.Ajuste("ui.shown") == false, "al entregarla se abrió el recuadro que cerraste")
  -- la línea, con el recuadro a la vista
  Rs.Mostrar() pintar()
  REVISA(T.Dice(T.Recuadro(), "La historia sigue"), "el recuadro no dice cuál sigue")
  Rs.Ocultar() RUN_TIMERS(2)
  T.Tomar(187) RUN_TIMERS(3)
  REVISA(Se.Actual() == 187, "tomaste la que sigue y la flecha no la sigue: " .. tostring(Se.Actual()))
  REVISA(not Rs.Visible() and N.Ajuste("ui.shown") == false, "tomar la que sigue te abrió el recuadro")
  REVISA(not (Se.Cadena and Se.Cadena()), "ya la tomaste y la línea sigue")
end)

PASO("el ratón sigue siendo del jugador", function() Rs.Mostrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
