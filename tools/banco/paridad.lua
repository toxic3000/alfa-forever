-- Paridad con la 1.4.6 (1.5.0, barrido tras el juego real). tools/paridad.py corre esta
-- misma escena en el banco de la 1.4.6 (su build y sus herramientas, de git) y en el de
-- ahora, las dos con el juego fiel (BANCO_FIEL=1, fiel.lua), y compara.
--
-- Una línea «PARIDAD\t<json>» por acción: { id, tipo, abrio, textos, ventana, marcos,
-- chat, avisos, errores, bloqueos, ms, kb, flecha, pines, estirado, fuera, cortados }.
-- Acciones: entrar; cada página (y cada botón principal de cada página); cada comando de
-- /alfa; cada tipo de aviso; la flecha a lugares fijos; el mapa; la pelea (bolsas
-- abiertas y botín en pelea, morir y revivir).
-- BANCO_PARIDAD_SOLO=paginas,comandos,... corre solo esas partes; BANCO_PARIDAD_FOTOS=1
-- deja las capturas (SNAPSHOTS) de cada página y ventana.
SNAPSHOTS = {}
BANCO_LETRA = 0.64
math.randomseed(146)
local clock = os.clock
local sfmt, floor = string.format, math.floor
local VERSION = "?"

local solo
do
  local s = os.getenv and os.getenv("BANCO_PARIDAD_SOLO")
  if s and s ~= "" then solo = {} for x in s:gmatch("[^,]+") do solo[x] = true end end
end
local function parte(n) return not solo or solo[n] end
local FOTOS = os.getenv and os.getenv("BANCO_PARIDAD_FOTOS")

---------------------------------------------------------------------------
-- JSON
---------------------------------------------------------------------------
local function js(v)
  local t = type(v)
  if t == "nil" then return "null" end
  if t == "boolean" then return v and "true" or "false" end
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "null" end
    if v == floor(v) and math.abs(v) < 1e15 then return sfmt("%d", v) end
    return sfmt("%.3f", v)
  end
  if t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c)
      if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
      return sfmt("\\u%04x", c:byte())
    end) .. '"'
  end
  if t == "table" then
    if #v > 0 or next(v) == nil then
      local p = {}
      for i = 1, #v do p[i] = js(v[i]) end
      return "[" .. table.concat(p, ",") .. "]"
    end
    local p, ks = {}, {}
    for k in pairs(v) do ks[#ks + 1] = tostring(k) end
    table.sort(ks)
    for _, k in ipairs(ks) do p[#p + 1] = js(k) .. ":" .. js(v[k]) end
    return "{" .. table.concat(p, ",") .. "}"
  end
  return js(tostring(v))
end

---------------------------------------------------------------------------
-- Lo que se ve
---------------------------------------------------------------------------
local function limpio(s)
  s = tostring(s or "")
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1")
  return (s:gsub("[ \t\r\n]+", " "):gsub("^ ", ""):gsub(" $", ""))
end
-- cortar sin partir una letra de varios bytes
local function corta(s, n)
  s = tostring(s or "")
  if #s <= n then return s end
  s = s:sub(1, n)
  return (s:gsub("[\192-\255][\128-\191]*$", ""))
end
local function bajo(f, raiz)
  if not raiz then return true end
  local p = f
  for _ = 1, 60 do
    if p == raiz then return true end
    p = rawget(p, "_parent")
    if not p then return false end
  end
  return false
end
local function deAlfa(f) return RATON_DE_ALFA(f) end
local function textos(raiz, max)
  local out, visto = {}, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and bajo(f, raiz) then
      local t = limpio(rawget(f, "_text"))
      if t ~= "" and (RATON_ALFA(f) or 1) > 0.05 then
        local n = t:gsub("[0-9]+", "#")
        if not visto[n] then visto[n] = true out[#out + 1] = n end
      end
    end
  end
  table.sort(out)
  if max and #out > max then for i = #out, max + 1, -1 do out[i] = nil end end
  return out
end
local function cortados(raiz)
  local n, ej = 0, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and bajo(f, raiz) and (rawget(f, "_text") or "") ~= "" then
      local ok, si = pcall(f.IsTruncated, f)
      if ok and si then
        n = n + 1
        if #ej < 5 then
          -- (de qué archivo es: el primer padre con origen)
          local o, q = nil, rawget(f, "_parent")
          for _ = 1, 8 do if not q or o then break end o = rawget(q, "_origen") q = rawget(q, "_parent") end
          ej[#ej + 1] = corta(limpio(f._text), 60) .. " [" .. tostring(o or "?") .. "]"
        end
      end
    end
  end
  return n, ej
end
local function rect(f)
  local l, b, w, h = RECT_PANTALLA(f)
  return { floor(l + 0.5), floor(b + 0.5), floor(w + 0.5), floor(h + 0.5) }
end
local function nombreDe(f)
  local n = f.GetName and f:GetName()
  if type(n) == "string" and n ~= "" then return n end
  return "<" .. tostring(rawget(f, "_origen") or "?"):gsub("^.*[/\\]", "") .. ">"
end
-- ¿Cuelga de la pantalla? Hijo de UIParent, o de una capa de pantalla completa que cuelga
-- de UIParent (AlfaCapa de la 1.5.0, AlfaUIParent de la 1.4.6).
local function deLaPantalla(f)
  local p = rawget(f, "_parent")
  if p == UIParent then return true end
  if not p or rawget(p, "_parent") ~= UIParent then return false end
  local W, H = PANTALLA_TAM()
  local _, _, w, h = RECT_PANTALLA(p)
  return w >= 0.9 * W and h >= 0.9 * H
end
-- Las ventanas de Alfa a la vista (hijos de UIParent de buen tamaño, o con nombre)
local function ventanas()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    if k ~= "Texture" and k ~= "FontString" and deLaPantalla(f) and deAlfa(f) and f:IsVisible()
      and (RATON_ALFA(f) or 1) > 0.05 then
      local r = rect(f)
      local W, H = PANTALLA_TAM()
      if r[3] >= 40 and r[4] >= 20 and not (r[3] >= 0.9 * W and r[4] >= 0.9 * H) then out[nombreDe(f)] = r end
    end
  end
  return out
end
local function claves(t) local o = {} for k in pairs(t) do o[#o + 1] = k end table.sort(o) return o end

-- Lo que Alfa escribe en el chat y los avisos que se ven
local chat, avisos = {}, {}
local ajustes = 0
local function espiarAjuste(t, k)
  if type(t) ~= "table" or type(rawget(t, k)) ~= "function" or rawget(t, "_paridad_" .. k) then return end
  local f = rawget(t, k)
  rawset(t, k, function(...) ajustes = ajustes + 1 return f(...) end)
  rawset(t, "_paridad_" .. k, true)
end
local function escuchar()
  local Nu = rawget(_G, "AlfaNucleo")
  if Nu then espiarAjuste(Nu, "PonerAjuste") espiarAjuste(Nu, "Set") end
  -- (la base de Alfa pone ajustes por su lado: /alfa arrow, /alfa guia)
  local Ba = rawget(_G, "AlfaBase")
  if type(Ba) == "table" then espiarAjuste(Ba, "PonerAjuste") end
  local Al = rawget(_G, "Alfa")
  if type(Al) == "table" then espiarAjuste(Al, "Set") end
  for i = 1, 10 do
    local cf = rawget(_G, "ChatFrame" .. i)
    if cf and not rawget(cf, "_paridad") then
      local am = cf.AddMessage
      rawset(cf, "AddMessage", function(self, m, ...) chat[#chat + 1] = limpio(m) if am then return am(self, m, ...) end end)
      rawset(cf, "_paridad", true)
    end
  end
  local N = rawget(_G, "AlfaNucleo")
  local K = N and N.Kit
  if K and K.Aviso and not rawget(K, "_paridad") then
    local a0 = K.Aviso
    K.Aviso = function(o, ...)
      local r = a0(o, ...)
      local t = type(o) == "table" and o or { texto = o }
      avisos[#avisos + 1] = limpio((t.titulo and (tostring(t.titulo) .. ": ") or "") .. tostring(t.texto or ""))
      return r
    end
    rawset(K, "_paridad", true)
  end
end

-- La flecha (AlfaNavArrow en las dos versiones): sus textos y la distancia que dice
local function flecha()
  local a = rawget(_G, "AlfaNavArrow")
  if not (a and a:IsVisible()) then return nil end
  local ts = textos(a, 8)
  local dist
  for _, t in ipairs(ts) do
    local n, u = t:match("([#0-9%.,]+) *(yd)")
    if u then dist = t break end
  end
  -- (la distancia de verdad, sin el # de textos())
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and bajo(f, a) then
      local n = limpio(rawget(f, "_text")):match("([0-9][0-9%.,]*) *yd")
      if n then dist = tonumber((n:gsub(",", ""))) break end
    end
  end
  return { textos = ts, yd = dist }
end

-- Los pines del mapa de Alfa: texturas a la vista bajo el mapa, por nombre de archivo
local function pines(raiz)
  local n, porTex = 0, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "Texture" and f:IsVisible() and bajo(f, raiz) then
      local tex = rawget(f, "_tex")
      if type(tex) == "string" and tex ~= "color" then
        local nom = tex:gsub("^.*[/\\]", ""):lower()
        local r = rect(f)
        if r[3] <= 40 and r[4] <= 40 and r[3] >= 4 then
          n = n + 1
          porTex[nom] = (porTex[nom] or 0) + 1
        end
      end
    end
  end
  return n, porTex
end

---------------------------------------------------------------------------
-- Una acción: corre fn, mide y anota lo que se ve después
---------------------------------------------------------------------------
local function cerrarTodo()
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    if k ~= "Texture" and k ~= "FontString" and deLaPantalla(f) and deAlfa(f) and f:IsShown() then
      local n = f.GetName and f:GetName()
      -- lo que siempre está (la flecha, el rastreador, Lya, el botón del minimapa) se queda
      if not (type(n) == "string" and (n:find("Nav") or n:find("Rastreador") or n:find("Lya") or n:find("Minimap") or n:find("Capa") or n:find("UIParent"))) then
        local r = rect(f)
        local W, H = PANTALLA_TAM()
        -- (una capa que llena la pantalla, como AlfaUIParent de la 1.4.6, no es una ventana)
        local capa = r[3] >= 0.9 * W and r[4] >= 0.9 * H
        if r[3] >= 120 and r[4] >= 80 and not capa then pcall(f.Hide, f) end
      end
    end
  end
  local o = rawget(_G, "Alfa") and Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o.Hide then pcall(o.Hide, o) end
  RUN_TIMERS(2)
end

local function accion(id, tipo, fn, opts)
  opts = opts or {}
  -- (lo que dejó la acción de antes termina antes de medir esta: la basura y el tiempo son suyos)
  if tipo ~= "boton" and tipo ~= "comando" and tipo ~= "entrar" then RUN_TIMERS(5) TIEMPO_CORTO(0.6) end
  escuchar()
  local antesVentanas = ventanas()
  local raiz0 = opts.raiz and opts.raiz() or nil
  local textos0 = (raiz0 and raiz0:IsVisible()) and table.concat(textos(raiz0, 400), "|") or nil
  -- (un comando sin ventana: lo que cambió en toda la pantalla, como el rastreador o la flecha)
  local pantalla0 = (tipo == "comando") and table.concat(textos(nil, 600), "|") or nil
  local aj0 = ajustes
  local e0, c0, a0 = #ERRORS, #chat, #avisos
  local b0 = rawget(_G, "BLOQUEOS_BANCO") and #BLOQUEOS_BANCO or 0
  local o0 = rawget(_G, "FIEL_OBJETOS_EVENTOS") or 0
  if tipo ~= "boton" and tipo ~= "comando" then collectgarbage("collect") end
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local ok, err = xpcall(fn, debug.traceback)
  -- ms: lo que tarda el clic mismo (lo que el jugador siente como tirón); msTotal: con
  -- tres vueltas del reloj (lo que se hace después, poco a poco)
  local msClic = (clock() - t0) * 1000
  RUN_TIMERS(opts.vueltas or 3)
  -- (los OnUpdate: la 1.5.0 aparece la ventana con un fundido; sin esto se medía a mitad)
  TIEMPO_CORTO(0.6)
  local ms = (clock() - t0) * 1000
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  if not ok then NOTE("paridad " .. id, err) end
  escuchar()
  local raiz = opts.raiz and opts.raiz() or nil
  local r = { id = id, tipo = tipo, ms = msClic, msTotal = ms, kb = kb }
  r.abrio = raiz ~= nil and raiz:IsVisible() or false
  if raiz and raiz:IsVisible() then
    r.ventana = rect(raiz)
    r.textos = textos(raiz, 400)
    r.cortados, r.cortadosEj = cortados(raiz)
    if FOTOS and opts.foto then
      local entries, l, b, w, h = DUMP(raiz)
      SNAPSHOTS[opts.foto] = { entries = entries, l = l, b = b, w = w, h = h }
    end
  end
  local despues = ventanas()
  local nuevas = {}
  for k, v in pairs(despues) do if not antesVentanas[k] then nuevas[k] = v end end
  r.nuevas = claves(nuevas)
  r.marcos = despues
  r.chat, r.avisos, r.errores = {}, {}, {}
  for i = c0 + 1, #chat do r.chat[#r.chat + 1] = corta(chat[i]:gsub("[0-9]+", "#"), 160) end
  for i = a0 + 1, #avisos do r.avisos[#r.avisos + 1] = corta(avisos[i]:gsub("[0-9]+", "#"), 160) end
  for i = e0 + 1, #ERRORS do r.errores[#r.errores + 1] = corta(ERRORS[i], 400) end
  r.bloqueos = {}
  if rawget(_G, "BLOQUEOS_BANCO") then for i = b0 + 1, #BLOQUEOS_BANCO do r.bloqueos[#r.bloqueos + 1] = BLOQUEOS_BANCO[i] end end
  r.objetos = (rawget(_G, "FIEL_OBJETOS_EVENTOS") or 0) - o0
  r.ajustes = ajustes - aj0
  r.cambioTexto = textos0 ~= nil and r.textos ~= nil and table.concat(r.textos, "|") ~= textos0 or false
  if pantalla0 and table.concat(textos(nil, 600), "|") ~= pantalla0 then r.cambioTexto = true end
  r.flecha = flecha()
  if rawget(_G, "FIEL_FUERA_DE_PANTALLA") then r.fuera = FIEL_FUERA_DE_PANTALLA() end
  if opts.extra then pcall(opts.extra, r, raiz) end
  print("PARIDAD\t" .. js(r))
  if not opts.dejar then cerrarTodo() end
  return r
end

---------------------------------------------------------------------------
-- Entrar (como vistas.lua: sin intro ni bienvenida, la misma suerte)
---------------------------------------------------------------------------
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
local A, N = rawget(_G, "Alfa"), rawget(_G, "AlfaNucleo")
VERSION = (N and N.VERSION) or (C_AddOns.GetAddOnMetadata("Alfa", "Version")) or "?"
accion("entrar", "entrar", function()
  FIRE_EVENT("PLAYER_LOGIN")
  local B = rawget(_G, "AlfaBienvenida")
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(10)
  if B then B.Pendiente = function() return false end end
  if N.Entrando then N.Entrando = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro.Hide then intro:Hide() end
  local Ly = NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
  TIEMPO(2)
end, { dejar = true, extra = function(r) r.version = VERSION r.pantalla = textos(nil, 200) end })
print("PARIDAD_VERSION\t" .. tostring(VERSION))

local function opciones() return (A and A.UI and A.UI.Options and A.UI.Options.frame) or rawget(_G, "AlfaOptions") end
local function abrirPagina(id) A.Fire("SHOW_OPTIONS", id) end

---------------------------------------------------------------------------
-- Las páginas y sus botones
---------------------------------------------------------------------------
local PELIGROSO = { "restablecer", "borrar", "olvidar", "reiniciar", "desinstalar", "eliminar", "quitar todo", "abandonar",
  "salir", "recargar", "reload", "reset", "desactivar", "vender", "destruir", "tirar", "reporte", "enviar", "comprar",
  "publicar", "invitar", "expulsar", "dejar el grupo", "cambiar a", "pantallas", "probar en", "un clic", "importar" }
local function peligroso(t)
  local l = t:lower()
  for _, p in ipairs(PELIGROSO) do if l:find(p, 1, true) then return true end end
  return false
end
local function clicable(f)
  if rawget(f, "_kind") == "EditBox" or rawget(f, "psThumb") then return false end
  local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
  return (s and (s.OnClick or s.OnMouseUp)) or (h and (h.OnClick or h.OnMouseUp)) or rawget(f, "alClic")
end
local function etiqueta(b)
  for _, c in ipairs(rawget(b, "_children") or {}) do
    if rawget(c, "_kind") == "FontString" and c:IsVisible() and (rawget(c, "_text") or "") ~= "" then return limpio(c._text) end
  end
  for _, c in ipairs(rawget(b, "_children") or {}) do
    if rawget(c, "_kind") ~= "Texture" and rawget(c, "_kind") ~= "FontString" then
      for _, d in ipairs(rawget(c, "_children") or {}) do
        if rawget(d, "_kind") == "FontString" and d:IsVisible() and (rawget(d, "_text") or "") ~= "" then return limpio(d._text) end
      end
    end
  end
  return nil
end
-- (los de la barra lateral y el pie se repiten en cada página: se prueban una sola vez)
local probados = {}
local function botones(raiz)
  local out, visto = {}, {}
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    if k ~= "Texture" and k ~= "FontString" and f:IsVisible() and bajo(f, raiz) and f ~= raiz and clicable(f) and f:IsEnabled() ~= false then
      local t = etiqueta(f)
      if t and #t >= 2 and #t <= 48 and not t:find("^[#0-9 %%%.,:/]+$") and not visto[t] and not probados[t] and not peligroso(t) then
        visto[t] = true
        probados[t] = true
        out[#out + 1] = t
      end
    end
  end
  return out
end
local function buscarBoton(raiz, t)
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    if k ~= "Texture" and k ~= "FontString" and f:IsVisible() and bajo(f, raiz) and f ~= raiz and clicable(f) and etiqueta(f) == t then return f end
  end
  return nil
end
local function clic(b)
  local s = rawget(b, "_scripts") or {}
  if s.OnClick or (rawget(b, "_hooks") or {}).OnClick then b:Click("LeftButton")
  elseif s.OnMouseDown or s.OnMouseUp then
    if s.OnMouseDown then s.OnMouseDown(b, "LeftButton") end
    if s.OnMouseUp then s.OnMouseUp(b, "LeftButton") end
  elseif rawget(b, "alClic") then b.alClic(b) end
end

local paginas = {}
for _, spec in ipairs(N.modulos or {}) do paginas[#paginas + 1] = spec.id end
print("PARIDAD_PAGINAS\t" .. js(paginas))
local MAX_BOTONES = tonumber(os.getenv and os.getenv("BANCO_PARIDAD_BOTONES") or "") or 30

if parte("paginas") then
  -- BANCO_PARIDAD_GRUPO=i/n: solo las páginas i, i+n, i+2n... (tools/paridad.py las reparte)
  local gi, gn = (os.getenv and os.getenv("BANCO_PARIDAD_GRUPO") or "1/1"):match("(%d+)/(%d+)")
  gi, gn = tonumber(gi) or 1, tonumber(gn) or 1
  for ip, id in ipairs(paginas) do
    if (ip - 1) % gn ~= gi - 1 then id = nil end
    if id then
    local r = accion("pagina:" .. id, "pagina", function() abrirPagina(id) end,
      { raiz = opciones, foto = "paridad-pagina-" .. id, dejar = true })
    -- otra vez (ya armada)
    accion("pagina2:" .. id, "pagina2", function() abrirPagina(id) end, { raiz = opciones, dejar = true })
    local lista = {}
    local o = opciones()
    if o and o:IsVisible() and MAX_BOTONES > 0 then lista = botones(o) end
    cerrarTodo()
    for i, t in ipairs(lista) do
      if i > MAX_BOTONES then break end
      abrirPagina(id)
      RUN_TIMERS(2)
      local b = buscarBoton(opciones(), t)
      if b then
        accion("boton:" .. id .. ":" .. t, "boton", function() clic(b) end, { raiz = opciones })
      else
        print("PARIDAD_SIN_BOTON\t" .. id .. "\t" .. t)
      end
    end
    end
  end
end

---------------------------------------------------------------------------
-- Los comandos de /alfa
---------------------------------------------------------------------------
if parte("comandos") then
  local lista = {}
  if N.Comandos and N.Comandos.Lista then
    for _, c in ipairs(N.Comandos.Lista()) do lista[#lista + 1] = c.nombre end
  end
  -- (los de la 1.4.6 también, aunque esta versión no los liste: sus nombres viejos)
  local DE_146 = { "acomodar", "alts", "arrow", "audio", "avisame", "avisos", "ayuda", "bags", "banco", "basico", "bienvenida",
    "bolsas", "builds", "calma", "camino", "cerca", "cita", "classtoast", "close", "comandos", "combate", "comercio", "comodidades",
    "companeros", "confirmar", "conseguir", "copiar", "curacion", "datos", "diagnostico", "discord", "dps", "dungeons", "dungeontoast",
    "encargo", "enciclopedia", "escritorio", "estilo", "ficha", "filtrado", "gamepad", "gear", "graficos", "guia", "guide", "guides",
    "hide", "historias", "ignorados", "import", "inicio", "instances", "ir", "legado", "limpia", "limpio", "listo", "llevame", "lobito",
    "lobos", "logros", "lookup", "lya", "manada", "mapa", "mapas", "mascotas", "mazmorras", "mentor", "mision", "monturas", "mount",
    "mundo", "near", "next", "nivel", "nota", "options", "packs", "paisaje", "pantallas", "party", "path", "perdi", "perfil", "pesca",
    "plano", "podio", "prev", "questdb", "questlog", "rares", "raton", "recoleccion", "recorrido", "rendimiento", "reopen", "report",
    "restock", "revisar", "route", "rutas", "seguro", "semana", "sesion", "show", "silenciar", "skip", "skipleg", "sonido", "spot",
    "status", "susurros", "tab", "tabs", "talentos", "talents", "teclas", "temporada", "update", "way", "welcome", "whatsnew", "where",
    "wiki", "xp", "zen" }
  local hay = {}
  for _, c in ipairs(lista) do hay[c] = true end
  for _, c in ipairs(DE_146) do if not hay[c] then lista[#lista + 1] = c hay[c] = true end end
  table.sort(lista)
  print("PARIDAD_COMANDOS\t" .. js(lista))
  for _, c in ipairs(lista) do
    if not peligroso(c) and c ~= "debug" and c ~= "rl" and c ~= "reportar" and c ~= "error" then
      accion("comando:" .. c, "comando", function() SlashCmdList.ALFA(c) end)
    end
  end
end

---------------------------------------------------------------------------
-- Los avisos
---------------------------------------------------------------------------
if parte("avisos") then
  local K = N.Kit
  local function capa() return nil end
  accion("aviso:simple", "aviso", function() K.Aviso({ titulo = "Prueba", texto = "Un aviso de prueba con un texto normal." }) end)
  accion("aviso:largo", "aviso", function()
    K.Aviso({ titulo = "Un título de aviso bastante largo para ver si cabe", texto = "Un texto de aviso largo, de esos que ocupan dos o tres renglones, para ver si se corta o se sale de su caja en la pantalla del juego." })
  end)
  accion("aviso:acciones", "aviso", function()
    K.Aviso({ titulo = "Con botones", texto = "Un aviso con dos acciones.", acciones = { { texto = "Ver", fn = function() end }, { texto = "Luego", fn = function() end } } })
  end)
  if K.Anuncio then
    accion("anuncio", "aviso", function() K.Anuncio({ titulo = "Los Baldíos", texto = "Tierra de centauros" }) end)
  end
  local Ly = rawget(_G, "AlfaLya")
  if Ly and Ly.Decir then
    accion("lya:decir", "aviso", function() Ly.Decir("Hola, lobo. Esto es una prueba de lo que digo.") end)
  end
  accion("evento:nivel", "aviso", function() UnitLevel = function() return 24 end FIRE_EVENT("PLAYER_LEVEL_UP", 24, 10, 0, 0, 1, 0, 0, 0, 0) end)
  accion("evento:zona", "aviso", function() GetZoneText = function() return "Los Baldíos" end GetRealZoneText = GetZoneText FIRE_EVENT("ZONE_CHANGED_NEW_AREA") end)
  accion("evento:mision", "aviso", function() FIRE_EVENT("QUEST_TURNED_IN", 790, 100, 50) end)
  accion("evento:botin", "aviso", function() FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: [Paño de lino].", "", "", "", "Lobato") end)
  GetZoneText = function() return "Durotar" end
  GetRealZoneText = GetZoneText
end

---------------------------------------------------------------------------
-- La flecha y el mapa
---------------------------------------------------------------------------
if parte("flecha") then
  for _, c in ipairs({ "cerca posada", "cerca vuelo", "cerca banco", "mision", "llevame Orgrimmar" }) do
    accion("flecha:" .. c, "flecha", function() SlashCmdList.ALFA(c) TIEMPO(1) end, { dejar = true })
  end
end
if parte("mapa") then
  local Mu = NS_OF("Alfa_Mundo")
  local function mapa() return rawget(_G, "AlfaMundoMapa") end
  local function medirMapa(r, raiz)
    if not raiz then return end
    r.pines, r.pinesPor = pines(raiz)
    if rawget(_G, "FIEL_ARTE_ESTIRADO") then
      local lista, peor = FIEL_ARTE_ESTIRADO(raiz)
      r.estirado, r.estiradoPeor = #lista, peor
    end
  end
  -- (el mapa con la escala de verdad: sin ella el banco dibuja el lienzo, escalado por k, sin
  -- escalar y chiquito en una esquina; lo pidió el agente del mapa. mock.lua lo lee en vivo.)
  BANCO_ESCALA = true
  accion("mapa:abrir", "mapa", function() Mu.Ventana.Abrir() end, { raiz = mapa, foto = "paridad-ventana-mapa", dejar = true, extra = medirMapa })
  for _, z in ipairs({ 1411, 1413, 1429, 1437 }) do
    accion("mapa:zona:" .. z, "mapa", function() Mu.Ventana.IrAZona(z) TIEMPO(1) end, { raiz = mapa, foto = "paridad-ventana-mapa-" .. z, dejar = true, extra = medirMapa })
  end
  -- de cerca: el botón «+» del mapa tres veces (como la rueda), sobre Elwynn
  accion("mapa:cerca:1429", "mapa", function()
    Mu.Ventana.IrAZona(1429)
    TIEMPO(1)
    for _ = 1, 3 do
      Mu.Ventana.Asomar(true) -- (1.9.1, 43: los botones salen al acercar el ratón)
      local b = buscarBoton(mapa(), "+")
      if not b then error("el mapa no tiene botón «+»") end
      clic(b)
      TIEMPO(0.5)
    end
  end, { raiz = mapa, foto = "paridad-ventana-mapa-cerca", dejar = true, extra = medirMapa })
  cerrarTodo()
  BANCO_ESCALA = nil
end

---------------------------------------------------------------------------
-- Otras ventanas de Alfa
---------------------------------------------------------------------------
-- Bolsas con cosas, iguales en las dos versiones (el banco de la 1.4.6 las tiene vacías y el de
-- ahora llenas: sin esto la ventana de las bolsas no se podía comparar). Mochila de 16 y bolsa de 6.
local bolsas, poner, nuevos
local function llenarBolsas()
  if bolsas then return end
  local TAM = { [0] = 16, [1] = 6 }
  bolsas = { [0] = {}, [1] = {} }
  poner = function(b, s, id, n)
    bolsas[b][s] = { itemID = id, stackCount = n or 1, quality = 1, isBound = false,
      hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r", iconFileID = 134400 }
  end
  for s, id in ipairs({ 2589, 2589, 1251, 4865, 6265, 2512, 117, 159 }) do poner(0, s, id, s) end
  nuevos = {}
  local C = C_Container or {}
  C_Container = C
  C.GetContainerNumSlots = function(b) return TAM[b] or 0 end
  C.GetContainerNumFreeSlots = function(b)
    local t = bolsas[b]
    if not t then return 0, 0 end
    local n = 0
    for s = 1, TAM[b] do if not t[s] then n = n + 1 end end
    return n, 0
  end
  C.GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] end
  C.GetContainerItemLink = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.hyperlink end
  C.GetContainerItemID = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.itemID end
  C.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
  C.GetContainerItemCooldown = function() return 0, 0, 0 end
  C.ContainerIDToInventoryID = function(b) return b + 19 end
  GetContainerNumSlots = C.GetContainerNumSlots
  C_NewItems = { IsNewItem = function(b, s) return nuevos[b .. ":" .. s] == true end, RemoveNewItem = function(b, s) nuevos[b .. ":" .. s] = nil end, ClearAll = function() nuevos = {} end }
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE", 1)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
end

if parte("ventanas") then
  llenarBolsas()
  local function v(nombre, global, abrir)
    accion("ventana:" .. nombre, "ventana", abrir, { raiz = function() return rawget(_G, global) end, foto = "paridad-ventana-" .. nombre })
  end
  v("rastreador", "AlfaRastreador", function() NS_OF("Alfa_Rutas").Rastreador.Mostrar() end)
  v("bolsas", "AlfaBolsasVentana", function() if rawget(_G, "AlfaBolsas") and AlfaBolsas.Abrir then AlfaBolsas.Abrir() else ToggleAllBags() end end)
  v("enciclopedia", "AlfaEnciclopediaVentana", function() SlashCmdList.ALFA("enciclopedia") end)
  v("ficha", "AlfaFicha", function() SlashCmdList.ALFA("ficha") end)
  v("comandos", "AlfaComandos", function() SlashCmdList.ALFA("comandos") end)
end

---------------------------------------------------------------------------
-- La pelea: bolsas abiertas y botín en pelea, abrir cosas, morir y revivir
---------------------------------------------------------------------------
if parte("pelea") then
  llenarBolsas()
  local pelea = false
  InCombatLockdown = function() return pelea end
  local uac = UnitAffectingCombat
  UnitAffectingCombat = function(u, ...) if u == "player" then return pelea end return uac(u, ...) end
  local function combate(si)
    pelea = si
    if si then FIRE_EVENT("PLAYER_REGEN_DISABLED") FIRE_EVENT("PLAYER_ENTER_COMBAT")
    else FIRE_EVENT("PLAYER_LEAVE_COMBAT") FIRE_EVENT("PLAYER_REGEN_ENABLED") end
  end
  local function abrirBolsas()
    if rawget(_G, "AlfaBolsas") and AlfaBolsas.Abrir then AlfaBolsas.Abrir() elseif rawget(_G, "ToggleAllBags") then ToggleAllBags() end
  end
  accion("pelea:bolsas-abiertas-botin", "pelea", function()
    abrirBolsas()
    RUN_TIMERS(2)
    combate(true)
    -- botín en pelea con las bolsas abiertas: cosas nuevas en ranuras vacías y una pila que crece
    for i, b in ipairs({ { 0, 9, 2770 }, { 0, 10, 2771 }, { 1, 1, 2589 } }) do
      poner(b[1], b[2], b[3], 1)
      nuevos[b[1] .. ":" .. b[2]] = true
      bolsas[0][1].stackCount = bolsas[0][1].stackCount + 1
      FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: [Objeto " .. b[3] .. "].", "", "", "", "Lobato")
      FIRE_EVENT("ITEM_PUSH", b[1], 134400)
      FIRE_EVENT("BAG_UPDATE", b[1])
      FIRE_EVENT("BAG_UPDATE_DELAYED")
      FIRE_EVENT("BAG_NEW_ITEMS_UPDATED")
      RUN_TIMERS(1)
      TIEMPO_CORTO(0.3)
    end
    TIEMPO(1)
    combate(false)
  end)
  accion("pelea:paginas", "pelea", function()
    combate(true)
    for _, id in ipairs(paginas) do pcall(abrirPagina, id) RUN_TIMERS(1) end
    pcall(function() NS_OF("Alfa_Mundo").Ventana.Abrir() end)
    RUN_TIMERS(1)
    combate(false)
  end)
  accion("pelea:morir-y-revivir", "pelea", function()
    combate(true)
    if rawget(_G, "FIEL_MORIR") then FIEL_MORIR() else FIRE_EVENT("PLAYER_DEAD") end
    combate(false)
    TIEMPO(1)
    if rawget(_G, "FIEL_LIBERAR") then FIEL_LIBERAR() end
    TIEMPO(2)
    if rawget(_G, "FIEL_VOLVER_AL_CUERPO") then FIEL_VOLVER_AL_CUERPO() else FIRE_EVENT("PLAYER_UNGHOST") end
    TIEMPO(2)
  end, { dejar = true })
end

print("PARIDAD_FIN\t" .. #ERRORS)
print("errors: " .. #ERRORS)
