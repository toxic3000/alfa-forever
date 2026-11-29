-- Prueba de los botones (1.2.2; tools/prueba.py la corre con las demás):
-- abre cada página de Alfa y clica cada botón a la vista, como un jugador.
-- Si un clic muestra botones nuevos (una pestaña, un menú, un diálogo), los
-- clica también, hasta dos niveles; cada uno se prueba desde la página
-- recién abierta, repitiendo los clics que llevan a él.
--   * Un error de Lua al clicar sale como "FALLA EN: <página> > <botón>".
--   * Un botón que no hace nada que se note (no muestra ni esconde nada, no
--     cambia un ajuste, no avisa, no escribe en el chat, no lanza un evento
--     de Alfa) sale en la lista "SIN EFECTO" para revisarlo a mano.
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

local function clicar(b)
  local s = rawget(b, "_scripts") or {}
  if s.OnClick or (rawget(b, "_hooks") and b._hooks.OnClick) then
    FIRE(b, "PreClick", "LeftButton")
    FIRE(b, "OnClick", "LeftButton", false)
    FIRE(b, "PostClick", "LeftButton")
  else
    FIRE(b, "OnMouseDown", "LeftButton")
    FIRE(b, "OnMouseUp", "LeftButton")
  end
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
local yaVisto = {} -- botón -> true (un mismo botón en varias páginas se prueba una vez)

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
  if tieneTextoVisible(b) or tieneAyuda(b) then return end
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

local function repetir(camino)
  for _, b in ipairs(camino) do
    if not (b:IsVisible() and b:IsEnabled() ~= false) then return false end
    local ok = pcall(clicar, b)
    if not ok then return false end
    T(1)
  end
  return true
end

for _, id in ipairs(PAGINAS) do
  local cola = {}
  abrirPagina(id)
  buscarVacios(id)
  for _, b in ipairs(todosLosBotones()) do
    if not yaVisto[b] then yaVisto[b] = true anotarSinNombre(id, b) cola[#cola + 1] = { b = b, camino = {}, nombre = etiqueta(b) } end
  end
  local i, n = 1, 0
  while i <= #cola and n < TOPE_POR_PAGINA do
    local x = cola[i]
    i = i + 1
    abrirPagina(id)
    if repetir(x.camino) and x.b:IsVisible() and x.b:IsEnabled() ~= false then
      n = n + 1
      probados = probados + 1
      local ruta = {}
      for _, c in ipairs(x.camino) do ruta[#ruta + 1] = etiqueta(c) end
      ruta[#ruta + 1] = x.nombre
      local nombre = id .. " > " .. table.concat(ruta, " > ")
      local antesVista, antesTextos = firma(), firmaTodo()
      efecto = 0
      local fallo = step(nombre, function() clicar(x.b) T(2) correrTareas() end)
      if fallo then conError = conError + 1 end
      local cambio = efecto > 0 or firma() ~= antesVista or firmaTodo() ~= antesTextos
      if cambio then buscarVacios(id) end
      if not cambio and not fallo then
        local fn = rawget(x.b, "alClic") or (type(rawget(x.b, "alfaDatos")) == "table" and x.b.alfaDatos.alClic)
          or (rawget(x.b, "_scripts") and (x.b._scripts.OnClick or x.b._scripts.OnMouseUp))
        local donde = ""
        if type(fn) == "function" then
          local info = debug.getinfo(fn, "S")
          donde = "  [" .. tostring(info.short_src):gsub("^.*[/\]", "") .. ":" .. tostring(info.linedefined) .. "]"
        end
        sinEfecto[#sinEfecto + 1] = nombre .. donde
      end
      -- Lo nuevo que apareció con el clic, un nivel más abajo.
      if cambio and #x.camino + 1 < NIVELES then
        local camino = {}
        for _, c in ipairs(x.camino) do camino[#camino + 1] = c end
        camino[#camino + 1] = x.b
        for _, b in ipairs(todosLosBotones()) do
          if not yaVisto[b] then
            yaVisto[b] = true
            anotarSinNombre(id, b)
            cola[#cola + 1] = { b = b, camino = camino, nombre = etiqueta(b) }
          end
        end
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

print(string.format("SIN EFECTO (%d), para revisar a mano:", #sinEfecto))
for _, s in ipairs(sinEfecto) do print("  - " .. s) end
-- 1.4.8 (U70/U71): tools/botones.py lee las líneas de máquina y las compara con
-- tools/botones.json (las aceptadas); prueba.py solo falla con una nueva.
local function enOrden(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end
local ln, lv = enOrden(sinNombre), enOrden(vaciosSinSalida)
print(string.format("SIN NOMBRE (%d): botones de solo ícono sin ayuda", #ln))
for _, k in ipairs(ln) do print("BOTON_SIN_NOMBRE\t" .. k) end
print(string.format("VACÍO SIN SALIDA (%d): vacíos sin botón para seguir", #lv))
for _, k in ipairs(lv) do print("VACIO_SIN_SALIDA\t" .. k) end
print(string.format("PRUEBA: botones, %d probados, %d con error, %d sin efecto, errores: %d", probados, conError, #sinEfecto, #ERRORS))
