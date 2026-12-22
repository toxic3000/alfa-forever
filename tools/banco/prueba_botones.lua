-- Prueba de los botones (1.2.2; tools/prueba.py la corre con las demás):
-- abre cada página de Alfa y clica cada botón a la vista, como un jugador.
-- Si un clic muestra botones nuevos (una pestaña, un menú, un diálogo), los
-- clica también, hasta dos niveles; cada uno se prueba desde la página
-- recién abierta, repitiendo los clics que llevan a él.
--   * Un error de Lua al clicar sale como "FALLA EN: <página> > <botón>".
--   * Un botón que no hace nada que se note (no muestra ni esconde nada, no
--     cambia un ajuste, no avisa, no escribe en el chat, no lanza un evento
--     de Alfa) sale en la lista "SIN EFECTO" para revisarlo a mano.
--   * 1.5.6 (C1): cuenta también los mensajes de la base, los ajustes, los
--     anuncios, el cuadro para copiar, la flecha y arrastrar (durante el clic);
--     lo mudo a propósito (ya elegido, otro clic, se arrastra) lo reconoce sola;
--     lo demás va con su clave a tools/botones.py: un mudo NUEVO hace fallar
--     tools/prueba.py (los conocidos, con su razón, en tools/botones.json). Un
--     SHOW_*/TOGGLE_* sin oyente falla siempre.
-- BANCO_PAGINAS="inicio,rutas" prueba solo esas (para depurar).
SNAPSHOTS = {}
BANCO_LETRA = 0.64
local pasos = 0
local function step(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 500)) end
  end
  return #ERRORS > antes
end
local function T(n) RUN_TIMERS(n or 2) end

Alfa.Hidden = function() return false end
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
T(10)
local A, N = Alfa, AlfaNucleo
local K = N.Kit
print("errores al entrar:", #ERRORS)
for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 400)) end
if AlfaBienvenida and AlfaBienvenida.Pendiente then AlfaBienvenida.Pendiente = function() return false end end
-- Lya se escondió al entrar (la bienvenida estaba pendiente): ya puede verse.
local Ly = NS_OF("Alfa_Lya")
if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
local bv = _G.AlfaBienvenidaVentana
if bv and bv.Hide then bv:Hide() end
-- 1.5.7 (integración): la intro del lobo de la cuenta nueva termina sola en el juego (y mientras se ve
-- toma el ratón: nadie clica debajo), pero el banco no avanza GetTime y se quedaba a la vista toda la
-- recorrida (cuelga de UIParent: cerrarTodo no la ve). «Mi configuración» (Bienvenida) caía en la intro
-- ya abierta y solo dejaba su respuesta para cuando terminara: «sin efecto». Se cierra a mano, como en
-- PRUEBA_ENTRAR y prueba_140_control.
local introAbierta = rawget(_G, "AlfaIntro")
if introAbierta and introAbierta:IsShown() then introAbierta:Hide() end

---------------------------------------------------------------------------
-- Lo que cuenta como "hizo algo"
---------------------------------------------------------------------------
local efecto = 0
local function marcar() efecto = efecto + 1 end
local function espiar(t, k)
  local f = t and rawget(t, k)
  if type(f) ~= "function" then return end
  t[k] = function(...) marcar() return f(...) end
end
espiar(A, "Fire")
espiar(A, "Set")
espiar(A, "RunCommand")
espiar(N, "Set")
espiar(N, "Abrir")
espiar(K, "Aviso")
espiar(K, "Dialogo")
espiar(K, "Menu")
local addMsg = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(...) marcar() return addMsg(...) end
-- Funciones del juego que un botón llama a propósito.
for _, nombre in ipairs({ "ReloadUI", "ToggleWorldMap", "ToggleCharacter", "ToggleSpellBook", "ToggleTalentFrame",
  "OpenAllBags", "CloseAllBags", "ToggleAllBags", "PlaySound", "PlaySoundFile", "AbandonQuest", "C_QuestLog",
  "OpenURL", "ChatFrame_OpenChat", "SetCVar" }) do
  local f = rawget(_G, nombre)
  if type(f) == "function" then _G[nombre] = function(...) marcar() return f(...) end end
end
local CFU = rawget(_G, "ChatFrameUtil")
if type(CFU) == "table" then espiar(CFU, "OpenChat") end
if type(rawget(_G, "C_CVar")) == "table" then espiar(C_CVar, "SetCVar") end
local QL = rawget(_G, "C_QuestLog")
if type(QL) == "table" then for _, k in ipairs({ "SetSelectedQuest", "AbandonQuest", "SetAbandonQuest", "AddQuestWatch", "RemoveQuestWatch" }) do espiar(QL, k) end end

-- 1.5.6 (C1): desde la 1.5.0 (sin el motor) muchas respuestas ya no pasan por A.Fire
-- ni A.Set: los mensajes de la base (N.Emitir: la flecha, abrir ventanas...), los
-- ajustes (N.PonerAjuste), los anuncios, el cuadro para copiar, la flecha y arrastrar
-- una ventana. Estos cuentan solo si pasan DURANTE el clic (no en los relojes de
-- después, que corren solos y harían parecer vivo a un botón mudo).
local enClic = false
local function marcarEnClic() if enClic then efecto = efecto + 1 end end
local function espiarEnClic(t, k)
  local f = t and rawget(t, k)
  if type(f) ~= "function" then return end
  t[k] = function(...) marcarEnClic() return f(...) end
end
local B = rawget(_G, "AlfaBase")
-- Un mensaje que abre algo (SHOW_*/TOGGLE_*) sin nadie que lo escuche: el clic no hace
-- nada (el Discord del pie de 1.5.0 a 1.5.5). Falla aunque el botón tenga otro efecto.
local mensajesSinOyente = {}
local function revisarOyente(msg)
  if not (enClic and type(msg) == "string" and (msg:find("^SHOW_") or msg:find("^TOGGLE_"))) then return end
  if not (B and B.CuantosEnMensaje) then return end
  if B.CuantosEnMensaje(msg) == 0 and not (B.Desvios and B.Desvios[msg]) then mensajesSinOyente[msg] = true end
end
for _, t in ipairs({ B, N }) do
  if type(t) == "table" then
    local emitir = rawget(t, "Emitir")
    if type(emitir) == "function" then
      t.Emitir = function(msg, ...) revisarOyente(msg) marcarEnClic() return emitir(msg, ...) end
    end
    espiarEnClic(t, "PonerAjuste")
    espiarEnClic(t, "Escribir")
  end
end
espiarEnClic(K, "Anuncio")
espiarEnClic(K, "Copiar")
espiarEnClic(K, "PonerEscalaVentana")
local Vj = rawget(_G, "AlfaViaje")
if type(Vj) == "table" then for _, k in ipairs({ "Destino", "Sostener", "PonerGuia", "Borrar", "Empezar" }) do espiarEnClic(Vj, k) end end
-- Los métodos de los marcos del banco (la tabla Frame de mock.lua no es global: se saca
-- del __index de un marco, siguiendo las envolturas de fiel.lua si las hay).
local MetodosMarco
do
  local function buscar(fn, hondo)
    if type(fn) == "table" then return fn end
    if type(fn) ~= "function" or hondo > 8 then return nil end
    for u = 1, 30 do
      local n, v = debug.getupvalue(fn, u)
      if not n then break end
      if n == "Frame" and type(v) == "table" then return v end
      if type(v) == "function" then local r = buscar(v, hondo + 1) if r then return r end end
    end
    return nil
  end
  local alguno = ALL_FRAMES()[1]
  local mt = alguno and getmetatable(alguno)
  MetodosMarco = mt and buscar(rawget(mt, "__index"), 0)
end
for _, k in ipairs({ "StartMoving", "StartSizing" }) do
  local f = MetodosMarco and rawget(MetodosMarco, k)
  if type(f) == "function" then MetodosMarco[k] = function(...) marcarEnClic() return f(...) end end
end
for _, nombre in ipairs({ "HandleModifiedItemClick", "ChatEdit_InsertLink", "SetItemRef", "OpenWorldMap", "Screenshot" }) do
  local f = rawget(_G, nombre)
  if type(f) == "function" then _G[nombre] = function(...) marcarEnClic() return f(...) end end
end
if type(rawget(_G, "C_Map")) == "table" then espiarEnClic(C_Map, "OpenWorldMap") end
-- Las animaciones no corren en el banco (mock.lua: un grupo de animación es un comodín y
-- Play no hace nada): un clic que arranca una (la × del globo de Lya cierra con un fundido)
-- sí hizo algo. Los grupos de ahora en adelante y los que ya cuelgan de un marco.
do
  local function esGrupo(v) return type(v) == "table" and type(rawget(v, "CreateAnimation")) == "function" and rawget(v, "IsPlaying") ~= nil end
  local function vigilar(g)
    if rawget(g, "_bancoVigilado") then return end
    rawset(g, "_bancoVigilado", true)
    for _, k in ipairs({ "Play", "Restart" }) do rawset(g, k, function() marcarEnClic() end) end
  end
  local cag = MetodosMarco and rawget(MetodosMarco, "CreateAnimationGroup")
  if type(cag) == "function" then
    MetodosMarco.CreateAnimationGroup = function(...) local g = cag(...) if esGrupo(g) then vigilar(g) end return g end
  end
  for _, f in ipairs(ALL_FRAMES()) do
    for _, v in pairs(f) do
      if esGrupo(v) then vigilar(v) end
    end
  end
end
-- Un clic que pregunta por Mayús/Ctrl/Alt y no hace nada sin ellas (enlazar un
-- objeto o un hechizo en el chat): mudo a propósito, aunque el banco no tenga el enlace.
local preguntoModificador = false
for _, nombre in ipairs({ "IsModifiedClick", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown" }) do
  local f = rawget(_G, nombre)
  if type(f) == "function" then
    _G[nombre] = function(...) if enClic then preguntoModificador = true end return f(...) end
  end
end

-- Lo que se ve: cuántos marcos a la vista y cuáles (por su número en la lista).
local function firma()
  local n, suma = 0, 0
  for i, f in ipairs(ALL_FRAMES()) do
    if f._kind ~= "Texture" and f._kind ~= "FontString" and f:IsVisible() then n = n + 1 suma = (suma + i * 7919) % 1000003 end
  end
  return n .. ":" .. suma
end
-- Y cómo se ven los textos y los colores (un interruptor que se pinta distinto).
local function firmaTextos(raiz)
  local t = {}
  local function ver(f, d)
    if d > 60 or not f:IsShown() then return end
    if f._kind == "FontString" and type(f._text) == "string" then t[#t + 1] = f._text end
    if f._kind == "Texture" then t[#t + 1] = tostring(f._tex) .. (f._vc and table.concat(f._vc, ",") or "") end
    for _, h in ipairs(rawget(f, "_children") or {}) do ver(h, d + 1) end
  end
  if raiz then ver(raiz, 0) end
  return table.concat(t, "|")
end

---------------------------------------------------------------------------
-- Los botones
---------------------------------------------------------------------------
local function tieneClic(f)
  -- Una tarjeta del Kit sin acción no se ilumina ni parece botón: no cuenta.
  local d = rawget(f, "alfaDatos")
  if type(d) == "table" and rawget(f, "Baldosa") and not d.alClic then return false end
  -- Un campo de texto (elige lo escrito al clicar) y la barra para desplazar
  -- no son botones.
  if f._kind == "EditBox" or rawget(f, "psThumb") then return false end
  -- 1.4.8 (U20): la fila de un interruptor del Kit se clica, pero hace lo
  -- mismo que su interruptor (que ya se prueba): no se clica dos veces.
  if rawget(f, "alfaClicable") ~= nil and rawget(f, "Control") then return false end
  local s = rawget(f, "_scripts")
  local h = rawget(f, "_hooks")
  return (s and (s.OnClick or s.OnMouseUp)) or (h and (h.OnClick or h.OnMouseUp))
end

local function etiqueta(b)
  local textos = {}
  local function ver(f, d)
    if d > 4 or #textos >= 2 then return end
    if f._kind == "FontString" and type(f._text) == "string" and f._text ~= "" and f:IsShown() then
      textos[#textos + 1] = (f._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " ")):sub(1, 40)
    end
    for _, h in ipairs(rawget(f, "_children") or {}) do ver(h, d + 1) end
  end
  ver(b, 0)
  local t = table.concat(textos, " / ")
  if t == "" then t = b.alfaIcono or b._name or b.alfaClave or "(sin texto)" end
  return tostring(t)
end

-- Los botones a la vista dentro de `raiz`, en orden; de una lista larga
-- (filas iguales) solo los primeros TOPE_HERMANOS.
local TOPE_HERMANOS = 4
local function clicables(raiz, out)
  out = out or {}
  local function ver(f, d)
    if d > 30 or not f:IsShown() then return end
    local hijos = rawget(f, "_children") or {}
    local n = 0
    for _, h in ipairs(hijos) do
      if h._kind ~= "Texture" and h._kind ~= "FontString" and h:IsShown() then
        if tieneClic(h) and h:IsVisible() and h:IsEnabled() ~= false and (h._mouse ~= false or h._kind == "Button") then
          n = n + 1
          if n <= TOPE_HERMANOS or not h.alfaFila then out[#out + 1] = h end
        end
        ver(h, d + 1)
      end
    end
  end
  if raiz then ver(raiz, 0) end
  return out
end

-- Las tareas de Alfa (armar una ruta, revisar misiones) corren en el
-- OnUpdate de su marco (Alfa_Rutas/Tareas.lua): se dejan terminar.
local Ru = NS_OF("Alfa_Rutas")
local marcoTareas
local function correrTareas()
  if not (Ru and Ru.Tareas and Ru.Tareas.Alguna) then return end
  for _ = 1, 3000 do
    if not Ru.Tareas.Alguna() then break end
    if not marcoTareas then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marcoTareas = f break end
      end
    end
    if not marcoTareas then break end
    FIRE(marcoTareas, "OnUpdate", 0.016)
  end
  T(2)
end

local function clicar(b, boton)
  boton = boton or "LeftButton"
  local s = rawget(b, "_scripts") or {}
  preguntoModificador = false
  enClic = true
  local ok, e = pcall(function()
    if s.OnClick or (rawget(b, "_hooks") and b._hooks.OnClick) then
      FIRE(b, "PreClick", boton)
      FIRE(b, "OnClick", boton, false)
      FIRE(b, "PostClick", boton)
    else
      FIRE(b, "OnMouseDown", boton)
      FIRE(b, "OnMouseUp", boton)
    end
  end)
  enClic = false
  if not ok then error(e, 0) end
end

-- 1.5.6 (C1): arrastrar (la cabecera de una ventana del Kit, un asa para estirar).
local function arrastrar(b)
  enClic = true
  local ok, e = pcall(function()
    local s, h = rawget(b, "_scripts") or {}, rawget(b, "_hooks") or {}
    if s.OnDragStart or h.OnDragStart then
      FIRE(b, "OnDragStart", "LeftButton")
      FIRE(b, "OnDragStop")
    else
      FIRE(b, "OnMouseDown", "LeftButton")
      FIRE(b, "OnMouseUp", "LeftButton")
    end
  end)
  enClic = false
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
-- Volver al punto de partida: todo cerrado y la página abierta
---------------------------------------------------------------------------
-- Lo de Alfa cuelga de su raíz (AlfaCapa, 1.4.8; antes AlfaUIParent); el rastreador, la flecha y el
-- botón del minimapa se quedan (no son ventanas que abre un clic).
local RAIZ = rawget(_G, "AlfaCapa") or rawget(_G, "AlfaUIParent") or UIParent
local function fija(f)
  local nombre = rawget(f, "_name")
  return type(nombre) == "string" and (nombre == "AlfaRastreador" or nombre == "AlfaNavArrow" or nombre == "AlfaLyaLoba"
    or nombre:find("Minimapa") or nombre:find("^AlfaCombate"))
end
local function cerrarTodo()
  if K.CerrarDialogo then pcall(K.CerrarDialogo) end
  for _, f in ipairs(rawget(RAIZ, "_children") or {}) do
    if f._kind ~= "Texture" and f._kind ~= "FontString" and f:IsShown() and not fija(f) then pcall(f.Hide, f) end
  end
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  if o then o:Hide() end
  T(1)
end

local function abrirPagina(id)
  cerrarTodo()
  A.Fire("SHOW_OPTIONS", id)
  T(1)
  correrTareas()
  return A.UI and A.UI.Options and A.UI.Options.frame
end

-- Donde se buscan botones: la ventana de Alfa y lo que esté encima
-- (diálogos, menús, ventanas que abrió el clic), todo en la raíz de Alfa.
local function raices()
  local out = {}
  for _, f in ipairs(rawget(RAIZ, "_children") or {}) do
    if f._kind ~= "Texture" and f._kind ~= "FontString" and f:IsVisible() and not fija(f) then out[#out + 1] = f end
  end
  return out
end
local function firmaTodo()
  local t = {}
  for _, r in ipairs(raices()) do t[#t + 1] = firmaTextos(r) end
  return table.concat(t, "#")
end
local function todosLosBotones()
  local out = {}
  for _, r in ipairs(raices()) do clicables(r, out) end
  return out
end

---------------------------------------------------------------------------
-- La recorrida
---------------------------------------------------------------------------
local PAGINAS = { "inicio", "planes", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
  "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
local solo = rawget(_G, "BANCO_PAGINAS") or (os and os.getenv and os.getenv("BANCO_PAGINAS"))
if type(solo) == "string" and solo ~= "" then
  PAGINAS = {}
  for p in solo:gmatch("[^,]+") do PAGINAS[#PAGINAS + 1] = p end
end
local NIVELES = 2
local TOPE_POR_PAGINA = 160

local probados, sinEfecto, conError = 0, {}, 0
-- Un mismo botón en varias páginas se prueba una vez. 1.5.6 (C1): la clave es el
-- marco Y lo que muestra (el Kit reusa sus piezas: el mismo marco es un botón en
-- una página y otro en la siguiente) y se marca al probarlo, no al ponerlo en la
-- cola (antes lo que no cabía en el tope de una página se perdía para todas: así
-- Talentos, Bolsas y Bienvenida salían con 0 botones probados).
local yaVisto = {}
local function claveVista(b, nombre) return tostring(b) .. "|" .. tostring(nombre) end
-- La página que la ventana enseña ahora (un clic que lleva a otra sección no
-- explora sus botones: esa página tiene su propia vuelta).
local function paginaAhora()
  local V = rawget(N, "Ventana")
  local p = type(V) == "table" and rawget(V, "ultimaVista")
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  if not (o and o:IsShown()) then return nil end
  return p
end
-- 1.5.6 (C1): lo mudo a propósito, que la prueba reconoce sola (sin lista):
--   «ya elegido»  la opción de un selector, la sección o la pestaña donde ya estás;
--   «otro clic»   responde con Mayús o Ctrl (enlazar un objeto), clic derecho (de fábrica)
--                 o Ctrl+clic derecho (el tamaño de una ventana);
--   «se arrastra» la cabecera de una ventana o un asa para estirar.
-- Lo demás sale en SIN EFECTO con una clave estable («carpeta/archivo | texto», los
-- números como #) y tools/botones.py lo compara con lo aceptado (tools/botones.json,
-- cada uno con su razón): uno nuevo hace fallar tools/prueba.py.
local aPropositoCuenta, aPropositoPor = 0, {}
local function yaElegido(b)
  local g = rawget(b, "alfaGrupo")
  if type(g) == "table" and g.alfaValor ~= nil and g.alfaValor == rawget(b, "alfaValorOpcion") then return true end
  if rawget(b, "psOn") or rawget(b, "psSelected") or rawget(b, "alfaElegido") then return true end
  local l = rawget(b, "alfaLista")
  if type(l) == "table" and l.alfaElegida ~= nil and l.alfaElegida == rawget(b, "alfaI") then return true end
  return false
end
-- El archivo del que responde al clic (carpeta/archivo.lua) y su línea.
-- (1.9.1: B.Clic envuelve el clic para medirlo; el que responde es el de adentro)
local function deAdentro(fn)
  if type(fn) == "function" and tostring(debug.getinfo(fn, "S").short_src):find("Eventos.lua", 1, true) then
    for i = 1, 20 do
      local nombre, v = debug.getupvalue(fn, i)
      if not nombre then break end
      if nombre == "fn" and type(v) == "function" then return v end
    end
  end
  return fn
end
local function manejador(b)
  local fn = rawget(b, "alClic") or (type(rawget(b, "alfaDatos")) == "table" and b.alfaDatos.alClic)
    or (rawget(b, "_scripts") and (b._scripts.OnClick or b._scripts.OnMouseUp or b._scripts.OnMouseDown))
  if type(fn) ~= "function" then return "?", nil end
  fn = deAdentro(fn)
  local info = debug.getinfo(fn, "S")
  local src = tostring(info.short_src):gsub("\\", "/")
  src = src:match("(Alfa[%w_]*/.+)$") or src:gsub("^.*/", "")
  return src, info.linedefined
end
-- La clave estable de un botón mudo: su archivo (sin la línea) y su texto, con los números como #.
local function claveMudo(b, nombre)
  local archivo = manejador(b)
  -- (solo cifras ASCII: %d también toma bytes como 0xB3 en Windows y rompía la «ó»)
  local t = tostring(nombre or ""):gsub("[0-9]+", "#"):gsub("[ \t\n]+", " ")
  return archivo .. " | " .. t
end

-- 1.4.8 (U70): un botón de solo ícono sin ayuda («SIN NOMBRE»): no tiene texto
-- a la vista ni globo al pasar el ratón; el jugador no sabe qué hace.
-- 1.4.8 (U71): un vacío del Kit (K.Vacio) sin botón para salir de ahí («VACÍO
-- SIN SALIDA»), salvo los que dicen sinSalida = true (una buena noticia).
-- Se anotan con una clave estable (archivo | ícono, o el título del vacío: sin la
-- página, que cambia según el orden en que se llega a cada botón) y
-- tools/botones.py las compara con las aceptadas (tools/botones.json): solo una
-- nueva hace fallar la prueba.
local sinNombre, vaciosSinSalida = {}, {}
local function archivoDe(fn)
  if type(fn) ~= "function" then return "?" end
  fn = deAdentro(fn)
  local info = debug.getinfo(fn, "S")
  return (tostring(info.short_src):gsub("^.*[/\\]", ""))
end
local function tieneTextoVisible(b)
  local hay = false
  local function ver(f, d)
    if hay or d > 4 then return end
    if f._kind == "FontString" and type(f._text) == "string" and f:IsShown()
      and (f._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%s", "")) ~= "" then hay = true return end
    for _, h in ipairs(rawget(f, "_children") or {}) do ver(h, d + 1) end
  end
  ver(b, 0)
  return hay
end
local function tieneAyuda(b)
  if rawget(b, "alfaInfo") or rawget(b, "alfaAyuda") or rawget(b, "tooltipText") or rawget(b, "alfaConInfo") then return true end
  local s, h = rawget(b, "_scripts"), rawget(b, "_hooks")
  return (s and s.OnEnter) or (h and h.OnEnter) and true or false
end
local function anotarSinNombre(pagina, b)
  -- (1.7.2, 39: alfaObvio = lo que se entiende solo: la flecha de una barra, el modelo con su «Arrastra para girar» abajo)
  if rawget(b, "alfaObvio") or tieneTextoVisible(b) or tieneAyuda(b) then return end
  local fn = rawget(b, "alClic") or (type(rawget(b, "alfaDatos")) == "table" and b.alfaDatos.alClic)
    or (rawget(b, "_scripts") and (b._scripts.OnClick or b._scripts.OnMouseUp))
  local clave = archivoDe(fn) .. " | " .. tostring(rawget(b, "alfaIcono") or rawget(b, "_name") or "(sin ícono)")
  sinNombre[clave] = true
end
local function buscarVacios(pagina)
  local function ver(f, d)
    if d > 40 or not f:IsShown() then return end
    if rawget(f, "alfaVacio") and f:IsVisible() then
      local datos = rawget(f, "alfaDatos")
      local accion = rawget(f, "Accion")
      if not (type(datos) == "table" and datos.sinSalida) and not (accion and accion:IsShown()) then
        local t = rawget(f, "Titulo") and f.Titulo._text or ""
        vaciosSinSalida[tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")] = true
      end
    end
    for _, h in ipairs(rawget(f, "_children") or {}) do
      if h._kind ~= "Texture" and h._kind ~= "FontString" then ver(h, d + 1) end
    end
  end
  for _, r in ipairs(raices()) do ver(r, 0) end
end
-- 1.7.9 (69): «NOMBRE REPETIDO»: dos botones a la vista de una página con la misma clave de N.Uso (se contarían
-- juntos en /alfa uso y no se sabría cuál sobra). Clave estable: «página | clave», con los números como #.
local repetidos = {}
local function buscarRepetidos(pagina)
  local Us = N.Uso
  local V = rawget(N, "Ventana")
  local v = type(V) == "table" and V.Vista and V.Vista()
  if not (type(Us) == "table" and Us.Claves and v) then return end
  local por = {}
  for _, c in pairs(Us.Claves(v)) do por[c] = (por[c] or 0) + 1 end
  for c, n in pairs(por) do
    if n > 1 then repetidos[pagina .. " | " .. (tostring(c):gsub("[0-9]+", "#"))] = true end
  end
end

local function repetir(camino)
  for _, b in ipairs(camino) do
    if not (b:IsVisible() and b:IsEnabled() ~= false) then return false end
    local ok = pcall(clicar, b)
    if not ok then return false end
    T(1)
  end
  return true
end

-- 1.5.6 (C1): un botón que no hizo nada con el clic izquierdo se prueba otra vez
-- como lo usa el jugador de verdad. -> la razón («ya elegido», «otro clic», «se
-- arrastra») o nil si sigue mudo.
local function conModificador(fn)
  local s, c, m = IsShiftKeyDown, IsControlKeyDown, IsModifiedClick
  IsShiftKeyDown, IsControlKeyDown, IsModifiedClick = function() return true end, function() return true end, function() return true end
  local ok, e = pcall(fn)
  IsShiftKeyDown, IsControlKeyDown, IsModifiedClick = s, c, m
  if not ok then error(e, 0) end
end
local function aProposito(id, x, pregunto)
  if yaElegido(x.b) then return "ya elegido" end
  -- La tarjeta del estilo que ya tienes (Kit/Estilos.lua).
  local est = rawget(x.b, "alfaId")
  if est ~= nil and type(K.Estilo) == "function" and K.Estilo() == est then return "ya elegido" end
  -- Un deslizador se arrastra (o con la rueda); su fila, clic derecho = de fábrica.
  if x.b._kind == "Slider" then return "deslizador" end
  -- El botón de una fila de ajustes apagada (depende de otro ajuste que está en «no»).
  local Pz = rawget(K, "Piezas")
  local fila = x.b.GetParent and x.b:GetParent()
  if Pz and Pz.Prendido and type(fila) == "table" and (rawget(fila, "psDepends") or rawget(fila, "psDisabledFn")) then
    local ok, si = pcall(Pz.Prendido, fila)
    if ok and si == false then return "apagado" end
  end
  if pregunto then return "pide Mayús o Ctrl" end
  -- (Mayús/Ctrl + clic; clic derecho con Ctrl, que también vale para quien solo mira el
  -- botón derecho; y arrastrar, solo si el marco se puede arrastrar: cada intento vuelve
  -- a abrir la página, y la escena tiene que caber en su tiempo)
  local s, h = rawget(x.b, "_scripts") or {}, rawget(x.b, "_hooks") or {}
  local intentos = {
    { "otro clic", function(b) conModificador(function() clicar(b) end) end },
    { "otro clic", function(b) conModificador(function() clicar(b, "RightButton") end) end },
  }
  if s.OnDragStart or h.OnDragStart or s.OnMouseDown or h.OnMouseDown then intentos[#intentos + 1] = { "se arrastra", arrastrar } end
  for _, it in ipairs(intentos) do
    abrirPagina(id)
    if repetir(x.camino) and x.b:IsVisible() then
      local antesVista, antesTextos = firma(), firmaTodo()
      efecto = 0
      local ok = pcall(function() it[2](x.b) T(1) end)
      if ok and (efecto > 0 or firma() ~= antesVista or firmaTodo() ~= antesTextos) then return it[1] end
    end
  end
  return nil
end

local mudos = {} -- clave estable -> "página > camino [archivo:línea]"
for _, id in ipairs(PAGINAS) do
  local cola, enCola = {}, {}
  local function encolar(b, camino)
    local nombre = etiqueta(b)
    local k = claveVista(b, nombre)
    if yaVisto[k] or enCola[k] then return end
    enCola[k] = true
    anotarSinNombre(id, b)
    cola[#cola + 1] = { b = b, camino = camino, nombre = nombre, clave = k }
  end
  abrirPagina(id)
  buscarVacios(id)
  buscarRepetidos(id)
  for _, b in ipairs(todosLosBotones()) do encolar(b, {}) end
  local i, n = 1, 0
  while i <= #cola and n < TOPE_POR_PAGINA do
    local x = cola[i]
    i = i + 1
    abrirPagina(id)
    -- (otra página pudo probarlo ya: el mismo botón con lo mismo a la vista)
    if not yaVisto[x.clave] and repetir(x.camino) and x.b:IsVisible() and x.b:IsEnabled() ~= false then
      yaVisto[x.clave] = true
      n = n + 1
      probados = probados + 1
      local ruta = {}
      for _, c in ipairs(x.camino) do ruta[#ruta + 1] = etiqueta(c) end
      ruta[#ruta + 1] = x.nombre
      local nombre = id .. " > " .. table.concat(ruta, " > ")
      local antesVista, antesTextos = firma(), firmaTodo()
      efecto = 0
      local pregunto = false
      local fallo = step(nombre, function() clicar(x.b) pregunto = preguntoModificador T(2) correrTareas() end)
      if fallo then conError = conError + 1 end
      local cambio = efecto > 0 or firma() ~= antesVista or firmaTodo() ~= antesTextos
      local otraPagina = cambio and paginaAhora() ~= nil and paginaAhora() ~= id
      if cambio then buscarVacios(id) end
      if not cambio and not fallo then
        local razon = aProposito(id, x, pregunto)
        if razon then
          aPropositoCuenta = aPropositoCuenta + 1
          aPropositoPor[razon] = (aPropositoPor[razon] or 0) + 1
        else
          local archivo, linea = manejador(x.b)
          local donde = "  [" .. archivo .. ":" .. tostring(linea) .. "]"
          sinEfecto[#sinEfecto + 1] = nombre .. donde
          mudos[claveMudo(x.b, x.nombre)] = nombre .. donde
        end
      end
      -- Lo nuevo que apareció con el clic, un nivel más abajo (no si llevó a otra
      -- página de la ventana: esa se prueba en su propia vuelta).
      if cambio and not otraPagina and #x.camino + 1 < NIVELES then
        local camino = {}
        for _, c in ipairs(x.camino) do camino[#camino + 1] = c end
        camino[#camino + 1] = x.b
        for _, b in ipairs(todosLosBotones()) do encolar(b, camino) end
      end
    end
  end
  print(string.format("  %s: %d botones probados", id, n))
end
cerrarTodo()

-- 1.4.1: después de clicar cada botón de cada página y cerrar todo, nada de
-- Alfa se queda como pared invisible sobre el mundo (raton.lua).
step("el ratón tras clicar todos los botones", function()
  RATON_ADELANTAR(15)
  local p = RATON_BARRIDO("tras los botones")
  if #p > 0 then NOTE("1.4.1 ratón", #p .. " problemas del ratón: " .. table.concat(p, " | ", 1, math.min(#p, 30))) end
end)

-- 1.5.6 (C1): un SHOW_*/TOGGLE_* que nadie escucha es un clic muerto (falla).
for msg in pairs(mensajesSinOyente) do
  NOTE("botones", "un clic avisó " .. msg .. " y nadie lo escucha: el botón no hace nada")
  print("FALLA EN: mensaje sin oyente " .. msg)
end
local razones = {}
for r, c in pairs(aPropositoPor) do razones[#razones + 1] = r .. " " .. c end
table.sort(razones)
print(string.format("A PROPÓSITO (%d): mudos con el clic izquierdo que responden de otra forma (%s)", aPropositoCuenta,
  table.concat(razones, ", ")))
print(string.format("SIN EFECTO (%d), para revisar a mano:", #sinEfecto))
for _, s in ipairs(sinEfecto) do print("  - " .. s) end
-- 1.4.8 (U70/U71): tools/botones.py lee las líneas de máquina y las compara con
-- tools/botones.json (las aceptadas); prueba.py solo falla con una nueva.
local function enOrden(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end
local lm = enOrden(mudos)
print(string.format("SIN EFECTO, claves (%d)", #lm))
for _, k in ipairs(lm) do print("BOTON_SIN_EFECTO\t" .. k) end
local ln, lv = enOrden(sinNombre), enOrden(vaciosSinSalida)
print(string.format("SIN NOMBRE (%d): botones de solo ícono sin ayuda", #ln))
for _, k in ipairs(ln) do print("BOTON_SIN_NOMBRE\t" .. k) end
print(string.format("VACÍO SIN SALIDA (%d): vacíos sin botón para seguir", #lv))
for _, k in ipairs(lv) do print("VACIO_SIN_SALIDA\t" .. k) end
local lr = enOrden(repetidos)
print(string.format("NOMBRE REPETIDO (%d): botones de una página que N.Uso contaría juntos", #lr))
for _, k in ipairs(lr) do print("BOTON_REPETIDO\t" .. k) end
print(string.format("PRUEBA: botones, %d probados, %d con error, %d sin efecto, errores: %d", probados, conError, #sinEfecto, #ERRORS))
