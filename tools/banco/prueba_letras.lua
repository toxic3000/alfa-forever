-- Barrido de letra y alineación (1.2.3). Recorre las mismas páginas y
-- pestañas que prueba_botones y, en cada vista, mide cada texto a la vista:
--   * su letra y tamaño: los de Alfa siguen la escala del Kit (K.TIPO); los
--     del motor, la suya. Se listan las combinaciones y dónde salen;
--   * si queda centrado en su botón, pestaña o píldora (más de 1.5 px de
--     diferencia entre el centro del texto y el del botón).
--   * 1.5.0 (U72): su contraste con lo que tiene debajo (WCAG): al menos 4,5:1,
--     y 7:1 con «Alto contraste» (una vuelta más por cada página, sin clics).
--     El fondo es el color de las texturas lisas bajo el centro del texto,
--     mezcladas en el orden en que se dibujan (sobre el mundo, negro). No
--     cuentan: un texto sobre un dibujo (ícono, retrato, arte del juego: su
--     color no se sabe), un texto apagado (el de un botón que no se puede usar,
--     o casi transparente: WCAG lo exime), la pista de un campo vacío y los
--     números del juego sobre los íconos.
-- Lo de abajo es de prueba_botones (cómo abre y clica).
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
local PAGINAS = { "inicio", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
  "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
local solo = rawget(_G, "BANCO_PAGINAS") or (os and os.getenv and os.getenv("BANCO_PAGINAS"))
if type(solo) == "string" and solo ~= "" then
  PAGINAS = {}
  for p in solo:gmatch("[^,]+") do PAGINAS[#PAGINAS + 1] = p end
end
local NIVELES = 2
local TOPE_POR_PAGINA = 160


---------------------------------------------------------------------------
-- La medida
---------------------------------------------------------------------------
local letras = {}      -- "cara|tam" -> { n, ejemplos = {}, donde = {} }
local descentrados = {} -- clave -> texto
local vistos = setmetatable({}, { __mode = "k" })
local function cara(ruta)
  ruta = tostring(ruta or "?")
  return (ruta:gsub("^.*[/\]", ""))
end
-- 1.5.0 (U72): el contraste de cada texto con su fondo.
-- El fondo de un texto lo dibujan sus padres (la ventana, el panel, la fila) y
-- las texturas de su propio marco que van debajo de él: se mezclan en ese orden,
-- sobre el mundo (negro), con la transparencia de cada una.
local CAPA_N = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 9 }
local MINIMO = 4.5
local bajos = {}        -- clave -> texto del aviso
local medidosContraste, sinFondo, medidosAlto = 0, 0, 0
local function lineal(c)
  c = math.max(0, math.min(1, c or 0))
  return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end
local function lum(r, g, b) return 0.2126 * lineal(r) + 0.7152 * lineal(g) + 0.0722 * lineal(b) end
local function razon(a, b)
  local la, lb = lum(a[1], a[2], a[3]), lum(b[1], b[2], b[3])
  if la < lb then la, lb = lb, la end
  return (la + 0.05) / (lb + 0.05)
end
-- Una textura lisa (se sabe su color): un color puesto, la blanca de Alfa o del
-- juego, las piezas de las formas del Kit (esquinas cortadas, bordes).
local function lisa(tex)
  if type(tex) ~= "string" then return false end
  local n = tex:lower():gsub("^.*[/\\]", "")
  return n == "color" or n == "white" or n == "white8x8" or n:find("^cut") ~= nil or n == "ui-tooltip-background"
    or n:find("solid") ~= nil or n:find("^fill") ~= nil
end
local function colorDeTextura(c)
  local vc = c._vc or { 1, 1, 1, 1 }
  local gr = c._grad
  if gr then
    return { (gr[2][1] + gr[3][1]) / 2, (gr[2][2] + gr[3][2]) / 2, (gr[2][3] + gr[3][3]) / 2, ((gr[2][4] or 1) + (gr[3][4] or 1)) / 2 }
  end
  return { vc[1], vc[2], vc[3], vc[4] or 1 }
end
local function colorDelTexto(fs)
  local t = fs._text or ""
  local hex = t:match("^|c(%x%x%x%x%x%x%x%x)")
  if hex then
    return { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255, tonumber(hex:sub(1, 2), 16) / 255 }
  end
  local c = fs._tc or { 1, 1, 1, 1 }
  return { c[1], c[2], c[3], c[4] or 1 }
end
-- Un texto apagado (WCAG lo exime): el de un botón que no se puede usar.
local function apagado(fs)
  local f = fs._parent
  for _ = 1, 3 do
    if not f then break end
    if f.IsEnabled and f:IsEnabled() == false then return true end
    f = rawget(f, "_parent")
  end
  return false
end
-- Las ventanas entran con un fundido: se lleva a su final antes de medir
-- (como hace DUMP antes de una captura), solo en los padres del texto.
local Anim = rawget(A, "Anim")
local function sinFundido(f)
  if Anim and Anim.IsRunning and Anim.Stop then
    for _, k in ipairs({ "alpha", "value" }) do
      if Anim.IsRunning(f, k) then pcall(Anim.Stop, f, k) end
    end
  end
  if K.TerminarAnimacion then
    pcall(K.TerminarAnimacion, f, "alpha")
    pcall(K.TerminarAnimacion, f, "valor")
  end
end
local vistosContraste = setmetatable({}, { __mode = "k" })
local function medirContraste(fs, donde, minimo)
  if vistosContraste[fs] or not fs:IsVisible() then return end
  local texto = (fs._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
  if not texto:find("[%a\128-\255]") then vistosContraste[fs] = true return end -- solo números o signos
  local cadena = {}
  local f = fs._parent
  while f do
    cadena[#cadena + 1] = f
    f = rawget(f, "_parent")
  end
  for i = #cadena, 1, -1 do sinFundido(cadena[i]) end
  local l, b, w, h = fs:GetRect()
  if not (l and w and w > 0 and h and h > 0) then return end
  local cx, cy = l + w / 2, b + h / 2
  -- Fuera de la pantalla o de lo que deja ver su lista desplazada: no se ve (aún).
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  if cx < 0 or cy < 0 or (sw and cx > sw) or (sh and cy > sh) then return end
  for _, g in ipairs(cadena) do
    if rawget(g, "_kind") == "ScrollFrame" or rawget(g, "_clips") then
      local gl, gb, gw, gh = g:GetRect()
      if gl and (cx < gl or cx > gl + gw or cy < gb or cy > gb + gh) then return end
    end
  end
  vistosContraste[fs] = true
  local col = colorDelTexto(fs)
  local alfa = (col[4] or 1) * (fs._alpha or 1) * (fs._parent and fs._parent:GetEffectiveAlpha() or 1)
  if alfa < 0.5 or apagado(fs) or rawget(fs, "alfaPista") then return end
  if fs._parent and fs._parent._kind == "EditBox" then return end
  -- Lo de debajo: de la raíz hacia el texto, cada marco con sus texturas por
  -- capa; en el marco del texto, solo las que van antes que él.
  local capaTexto = CAPA_N[fs._layer or "ARTWORK"] or 3
  local fondo, alguna, hondo = { 0, 0, 0 }, false, nil
  for i = #cadena, 1, -1 do
    local g = cadena[i]
    if g:IsShown() then
      local ga = g:GetEffectiveAlpha() or 1
      local texs = {}
      for _, c in ipairs(rawget(g, "_children") or {}) do
        if c._kind == "Texture" and c._shown and c._layer ~= "HIGHLIGHT" and c._tex ~= nil then
          local capa = CAPA_N[c._layer or "ARTWORK"] or 3
          if i > 1 or capa < capaTexto or (capa == capaTexto and (c._sub or 0) < (fs._sub or 0)) then
            texs[#texs + 1] = { c = c, capa = capa, sub = c._sub or 0, n = #texs }
          end
        end
      end
      table.sort(texs, function(x, y)
        if x.capa ~= y.capa then return x.capa < y.capa end
        if x.sub ~= y.sub then return x.sub < y.sub end
        return x.n < y.n
      end)
      for _, t in ipairs(texs) do
        local c = t.c
        local tl, tb, tw, th = c:GetRect()
        if tl and tw and tw > 0 and th and th > 0 and cx >= tl and cx <= tl + tw and cy >= tb and cy <= tb + th then
          local color = colorDeTextura(c)
          local a = (c._alpha or 1) * ga * (color[4] or 1)
          if a > 0.02 then
            alguna = true
            if not lisa(c._tex) then
              if a >= 0.5 then fondo = nil end -- un dibujo: su color no se sabe
            elseif fondo then
              fondo = { fondo[1] * (1 - a) + color[1] * a, fondo[2] * (1 - a) + color[2] * a, fondo[3] * (1 - a) + color[3] * a }
            elseif a >= 0.95 then
              fondo = { color[1], color[2], color[3] }
            end
          end
        end
      end
    end
  end
  if not (alguna and fondo) then sinFondo = sinFondo + 1 return end
  local visto = { fondo[1] * (1 - alfa) + col[1] * alfa, fondo[2] * (1 - alfa) + col[2] * alfa, fondo[3] * (1 - alfa) + col[3] * alfa }
  medidosContraste = medidosContraste + 1
  local r = razon(visto, fondo)
  if r + 1e-6 < minimo then
    local clave = donde .. " > " .. texto:gsub("\n", " "):sub(1, 40)
    if not bajos[clave] then
      bajos[clave] = string.format("%.2f:1 (mínimo %.1f) texto %02x%02x%02x sobre %02x%02x%02x", r, minimo,
        math.floor(visto[1] * 255 + 0.5), math.floor(visto[2] * 255 + 0.5), math.floor(visto[3] * 255 + 0.5),
        math.floor(fondo[1] * 255 + 0.5), math.floor(fondo[2] * 255 + 0.5), math.floor(fondo[3] * 255 + 0.5))
    end
  end
end
-- Cada texto a la vista que no se midió todavía (para la vuelta de alto contraste).
local function contrasteDe(donde, minimo)
  for _, r in ipairs(raices()) do
    local function ver(f, d)
      if d > 60 or not f:IsShown() then return end
      for _, c in ipairs(rawget(f, "_children") or {}) do
        if c._kind == "FontString" then
          if c._shown and type(c._text) == "string" and c._text ~= "" then medirContraste(c, donde, minimo) end
        elseif c._kind ~= "Texture" then
          ver(c, d + 1)
        end
      end
    end
    ver(r, 0)
  end
end

local function medir(donde)
  for _, r in ipairs(raices()) do
    local function ver(f, d)
      if d > 60 or not f:IsShown() then return end
      if f._kind == "FontString" then
        local t = f._text
        if type(t) == "string" and t ~= "" and not vistosContraste[f] then medirContraste(f, donde, MINIMO) end
        if type(t) == "string" and t ~= "" and f:IsVisible() and not vistos[f] then
          vistos[f] = true
          local ruta, tam = f:GetFont()
          local k = cara(ruta) .. "|" .. tostring(tam) .. "|" .. (f.alfaRol and ("kit:" .. f.alfaRol) or "otro")
          local e = letras[k] or { n = 0, ejemplos = {}, donde = {} }
          letras[k] = e
          e.n = e.n + 1
          if #e.ejemplos < 3 then e.ejemplos[#e.ejemplos + 1] = (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " ")):sub(1, 30) end
          if not e.donde[donde] then e.donde[donde] = true end
          -- ¿centrado en su botón? Se mide el bloque de todos sus textos
          -- (una fila de lista lleva título y detalle uno sobre otro).
          local p = f._parent
          if p and p._kind == "Button" and tieneClic(p) and not vistos[p] then
            vistos[p] = true
            local _, py, _, ph = p:GetRect()
            local abajo, arriba
            for _, h in ipairs(rawget(p, "_children") or {}) do
              if h._kind == "FontString" and h:IsVisible() and type(h._text) == "string" and h._text ~= "" then
                local _, hy, _, hh = h:GetRect()
                if hy and hh and hh > 0 then
                  abajo = math.min(abajo or hy, hy)
                  arriba = math.max(arriba or (hy + hh), hy + hh)
                end
              end
            end
            if ph and ph > 0 and ph <= 44 and abajo then
              local dif = (abajo + arriba) / 2 - (py + ph / 2)
              if math.abs(dif) > 1.5 then
                local clave = donde .. " > " .. t:sub(1, 30)
                descentrados[clave] = string.format("%.1f px %s (botón %d de alto, texto %d)", math.abs(dif), dif > 0 and "arriba" or "abajo", ph, arriba - abajo)
              end
            end
          end
        end
      end
      for _, h in ipairs(rawget(f, "_children") or {}) do ver(h, d + 1) end
    end
    ver(r, 0)
  end
end

local yaVisto = {}
for _, id in ipairs(PAGINAS) do
  local cola = {}
  abrirPagina(id)
  medir(id)
  for _, b in ipairs(todosLosBotones()) do
    if not yaVisto[b] then yaVisto[b] = true cola[#cola + 1] = { b = b, nombre = etiqueta(b) } end
  end
  for _, x in ipairs(cola) do
    abrirPagina(id)
    if x.b:IsVisible() and x.b:IsEnabled() ~= false then
      pcall(clicar, x.b) T(2) correrTareas()
      medir(id .. " > " .. x.nombre)
    end
  end
end
cerrarTodo()

-- 1.5.0 (U72): una vuelta más con «Alto contraste» (7:1), cada página sin clics.
do
  if N.Ocultar then N.Ocultar(false) end -- un clic de la vuelta (Zen) pudo esconder a Alfa
  local antesAC = N.Ajuste and N.Ajuste("nucleo.altoContraste")
  if N.PonerAjuste then N.PonerAjuste("nucleo.altoContraste", true) end
  T(2)
  vistosContraste = setmetatable({}, { __mode = "k" })
  local antesN = medidosContraste
  for _, id in ipairs(PAGINAS) do
    abrirPagina(id)
    contrasteDe(id .. " (alto contraste)", 7)
  end
  cerrarTodo()
  medidosAlto = medidosContraste - antesN
  if N.PonerAjuste then N.PonerAjuste("nucleo.altoContraste", antesAC) end
  T(2)
end

local claves = {}
for k in pairs(letras) do claves[#claves + 1] = k end
table.sort(claves, function(a, b) return letras[a].n > letras[b].n end)
print("LETRAS (cara|tamaño|origen: cuántos textos, ejemplos, dónde):")
for _, k in ipairs(claves) do
  local e = letras[k]
  local d = {}
  for w in pairs(e.donde) do d[#d + 1] = w end
  table.sort(d)
  print(string.format("  %-40s %4d  [%s]  en: %s", k, e.n, table.concat(e.ejemplos, " / "), table.concat(d, " ; ", 1, math.min(#d, 4)) .. (#d > 4 and (" y " .. (#d - 4) .. " más") or "")))
end
local dk = {}
for k in pairs(descentrados) do dk[#dk + 1] = k end
table.sort(dk)
print(string.format("DESCENTRADOS (%d):", #dk))
for _, k in ipairs(dk) do print("  - " .. k .. ": " .. descentrados[k]) end
-- Lo que hace fallar la prueba: un tamaño fuera de la escala de Alfa (la del
-- Kit, K.TIPO, que el motor también sigue), una letra que no es la de Alfa
-- (salvo la muestra «Alfa» del estilo Clásico WoW, a propósito con la del
-- juego) o un texto descentrado en su botón.
local ESCALA = {}
for _, spec in pairs(N.Kit.TIPO) do ESCALA[spec[2]] = true end
for _, k in ipairs(claves) do
  local cara, tam = k:match("^(.-)|([%d%.]+)|")
  local e = letras[k]
  if not ESCALA[tonumber(tam)] then NOTE("letras", "tamaño fuera de la escala: " .. k .. " [" .. table.concat(e.ejemplos, " / ") .. "]") end
  local deAlfa = cara:find("Inter%-") or cara:find("FiraSans%-") or cara:find("OpenSans%-")
  local muestra = #e.ejemplos == 1 and e.ejemplos[1] == "Alfa"
  if not deAlfa and not muestra then NOTE("letras", "letra que no es la de Alfa: " .. k .. " [" .. table.concat(e.ejemplos, " / ") .. "]") end
end
for _, k in ipairs(dk) do NOTE("letras", "descentrado: " .. k .. ": " .. descentrados[k]) end
local bk = {}
for k in pairs(bajos) do bk[#bk + 1] = k end
table.sort(bk)
print(string.format("CONTRASTE: %d textos medidos (%d con alto contraste), %d sobre un dibujo o sin fondo (no cuentan), %d bajo el mínimo", medidosContraste, medidosAlto, sinFondo, #bk))
for _, k in ipairs(bk) do print("  - " .. k .. ": " .. bajos[k]) end
for _, k in ipairs(bk) do NOTE("letras", "contraste bajo: " .. k .. ": " .. bajos[k]) end
if #ERRORS > 0 then print("FALLA EN: letras") for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 300)) end end
print(string.format("PRUEBA: letras, %d combinaciones, %d descentrados, %d con poco contraste, errores: %d", #claves, #dk, #bk, #ERRORS))
