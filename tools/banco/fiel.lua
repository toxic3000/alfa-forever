-- El juego fiel (1.5.0, barrido tras la prueba de Toxic en el juego real).
--
-- La 1.5.0 pasó todo el banco («RESULTADO: todo bien») y en el juego estaba llena de
-- errores: el banco mentía en cosas que el juego hace distinto (ver
-- docs/notas-1.5.0/banco-vs-juego.md). Este archivo lo carga run.py después de
-- comun.lua, en todas las escenas, y hace que el banco se porte como el cliente real
-- donde antes no:
--
-- Siempre (no cambia nada de lo que ya pasaba; solo agrega lo que faltaba):
--   * CreateVector2D / Vector2DMixin de verdad (el de FrameXML, de referencia/; antes
--     era un comodín y todo vector salía nil).
--   * La muerte como el juego (DeathInfoDocumentation): FIEL_MORIR(), FIEL_LIBERAR(),
--     FIEL_VOLVER_AL_CUERPO(), FIEL_ANGEL(), FIEL_REVIVIR_POR_OTRO() lanzan los eventos
--     en el orden del juego (al liberar llega PLAYER_ALIVE siendo fantasma; al volver al
--     cuerpo solo PLAYER_UNGHOST) y UnitIsDead/UnitIsGhost/UnitIsDeadOrGhost y
--     C_DeathInfo.GetCorpseMapPosition dicen lo mismo.
--
-- Con BANCO_FIEL=1 (tools/listo.py y tools/paridad.py la ponen; una escena puede poner
-- «-- banco: BANCO_FIEL=1» en su cabecera):
--   * La pantalla de un monitor 1920x1080 con la escala de la interfaz apagada: la
--     interfaz mide 1365x768 unidades (no 1920x1080), GetPhysicalScreenSize da los
--     pixeles. Una ventana de 1100x700 que «sobraba» en el banco casi llena el juego.
--   * Los mapas de verdad (tools/mapas.json, medido en el juego con /alfa mapas): el
--     rectángulo de cada zona en su continente sale de su marco en el mundo (se
--     enciman, como en el juego, en vez de la cuadrícula ordenada del banco), la zona
--     en cada punto (GetMapInfoAtPosition) de la rejilla medida, y el paso mundo <-> mapa
--     sin recortar a 0-1. FIEL_POSICION(c, wx, wy) pone al jugador en el mundo.
--   * Los objetos llegan tarde, como en el juego: la primera pregunta por un objeto
--     que no está en la memoria del juego da nil; su nombre llega después con
--     GET_ITEM_INFO_RECEIVED e ITEM_DATA_LOAD_RESULT (hasta FIEL_OBJETOS_POR_VUELTA por
--     vuelta del reloj, de fábrica 40). FIEL_OBJETOS_EVENTOS cuenta los que llegaron.
--   * Lo que mide un texto, con las letras de verdad (los anchos de cada letra de los
--     .ttf de Alfa, que run.py lee con PIL: BANCO_ANCHOS) y con renglones partidos por
--     palabra; IsTruncated dice la verdad (antes siempre false).
--   * debugprofilestop() de verdad (los presupuestos de «N ms por cuadro» se cumplen).
--   * Un marco que tiene adentro un marco protegido (un botón seguro, un botón de bolsa
--     de Blizzard) también queda protegido en pelea, como en el juego (mover, mostrar u
--     ocultar la ventana de las bolsas en pelea es lo que el juego bloquea).
--
-- Revisiones (devuelven una lista de problemas; vacía = bien):
--   FIEL_FUERA_DE_PANTALLA()   las ventanas de Alfa a la vista que se salen de la pantalla
--   FIEL_ARTE_ESTIRADO()       arte de mapa dibujado a más de FIEL_ESTIRADO_MAX (2,0) veces
--                              su tamaño de origen (se ve borroso, como el continente
--                              gigante que vio Toxic)
--   FIEL_ENCIMADAS(raiz)       ventanas de Alfa a la vista que se tapan entre sí
local real_type, rawget, rawset, pairs, ipairs, tostring, tonumber = type, rawget, rawset, pairs, ipairs, tostring, tonumber
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local FIEL = os and os.getenv and os.getenv("BANCO_FIEL")
FIEL = (rawget(_G, "BANCO_FIEL") or (FIEL ~= nil and FIEL ~= "" and FIEL ~= "0")) and true or false
BANCO_FIEL = FIEL

---------------------------------------------------------------------------
-- Vector2D de FrameXML (siempre)
---------------------------------------------------------------------------
do
  local ok = false
  local f = io and io.open and io.open("referencia/wow-ui-source/Interface/AddOns/Blizzard_SharedXML/Vector2D.lua", "rb")
  if f then
    local src = f:read("*a")
    f:close()
    local fn = loadstring(src, "@Vector2D.lua")
    if fn then ok = pcall(fn) end
  end
  if not ok or real_type(rawget(_G, "CreateVector2D")) ~= "function" then
    -- (sin referencia/: lo mínimo que hace el de FrameXML)
    Vector2DMixin = Vector2DMixin or {}
    function Vector2DMixin:GetXY() return self.x, self.y end
    function Vector2DMixin:SetXY(x, y) self.x, self.y = x, y end
    function Vector2DMixin:OnLoad(x, y) self:SetXY(x, y) end
    function CreateVector2D(x, y) local v = CreateFromMixins(Vector2DMixin) v:OnLoad(x, y) return v end
  end
  FIEL_VECTOR = CreateVector2D
end

---------------------------------------------------------------------------
-- La muerte (siempre): el estado y los eventos en el orden del juego
---------------------------------------------------------------------------
do
  local estado = "vivo" -- vivo | muerto | fantasma
  local cuerpo -- { mapa, x, y }
  FIEL_MUERTE = function() return estado end
  local uiDOG, uiG, uiD = UnitIsDeadOrGhost, rawget(_G, "UnitIsGhost"), rawget(_G, "UnitIsDead")
  local function esYo(u) return u == "player" end
  UnitIsDeadOrGhost = function(u, ...)
    if esYo(u) then return estado ~= "vivo" end
    return uiDOG(u, ...)
  end
  UnitIsGhost = function(u, ...)
    if esYo(u) then return estado == "fantasma" end
    if real_type(uiG) == "function" then return uiG(u, ...) end
    return false
  end
  UnitIsDead = function(u, ...)
    if esYo(u) then return estado == "muerto" end
    if real_type(uiD) == "function" then return uiD(u, ...) end
    return false
  end
  C_DeathInfo = rawget(_G, "C_DeathInfo") or {}
  if real_type(C_DeathInfo) ~= "table" or getmetatable(C_DeathInfo) then C_DeathInfo = {} end
  C_DeathInfo.GetCorpseMapPosition = function(mapa)
    if estado == "vivo" or not cuerpo then return nil end
    if mapa and mapa ~= cuerpo.mapa then return nil end
    return CreateVector2D(cuerpo.x, cuerpo.y)
  end
  C_DeathInfo.GetDeathReleasePosition = function() return nil end
  C_DeathInfo.GetGraveyardsForMap = function() return {} end
  C_DeathInfo.GetSelfResurrectOptions = function() return {} end
  local function aqui()
    local C = rawget(_G, "C_Map")
    local m = C and C.GetBestMapForUnit and C.GetBestMapForUnit("player")
    local p = m and C.GetPlayerMapPosition and C.GetPlayerMapPosition(m, "player")
    local x, y = 0.5, 0.5
    if p then if p.GetXY then x, y = p:GetXY() else x, y = p.x, p.y end end
    return m, x, y
  end
  -- Morir: PLAYER_DEAD (UnitIsDead). El cuerpo queda donde estabas.
  function FIEL_MORIR()
    local m, x, y = aqui()
    cuerpo = { mapa = m, x = x, y = y }
    estado = "muerto"
    FIRE_EVENT("PLAYER_DEAD")
  end
  -- Liberar el espíritu: el juego lanza PLAYER_ALIVE aunque sigues muerto (fantasma).
  function FIEL_LIBERAR()
    estado = "fantasma"
    FIRE_EVENT("PLAYER_ALIVE")
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  end
  -- Volver al cuerpo y revivir ahí: solo PLAYER_UNGHOST (nada de PLAYER_ALIVE).
  function FIEL_VOLVER_AL_CUERPO()
    FIRE_EVENT("CORPSE_IN_RANGE")
    estado = "vivo"
    cuerpo = nil
    FIRE_EVENT("PLAYER_UNGHOST")
    FIRE_EVENT("CORPSE_OUT_OF_RANGE")
  end
  -- Revivir con el ángel: CONFIRM_XP_LOSS y luego PLAYER_UNGHOST.
  function FIEL_ANGEL()
    FIRE_EVENT("CONFIRM_XP_LOSS")
    estado = "vivo"
    cuerpo = nil
    FIRE_EVENT("PLAYER_UNGHOST")
  end
  -- Que otro jugador te reviva sin haber liberado: PLAYER_ALIVE (ya vivo de verdad).
  function FIEL_REVIVIR_POR_OTRO()
    FIRE_EVENT("RESURRECT_REQUEST", "Sanadora")
    local eraFantasma = estado == "fantasma"
    estado = "vivo"
    cuerpo = nil
    FIRE_EVENT(eraFantasma and "PLAYER_UNGHOST" or "PLAYER_ALIVE")
  end
end

---------------------------------------------------------------------------
-- SetID / GetID (siempre): todo marco del juego los tiene (los botones de bolsa de
-- Blizzard leen la bolsa del GetID de su padre y la ranura del suyo); el banco no los
-- tenía. SetID es protegido en pelea (IsProtectedFunction en la documentación).
---------------------------------------------------------------------------
do
  local mt = getmetatable(CreateFrame("Frame"))
  local indice0 = mt.__index
  local function setID(self, n)
    local bl = rawget(_G, "BLOQUEOS_BANCO")
    local ic = rawget(_G, "InCombatLockdown")
    if bl and rawget(self, "_protegido") and real_type(ic) == "function" and ic() then
      local i = debug.getinfo(2, "S")
      if i and (i.source or ""):find("^@Alfa") then
        local que = "SetID en un marco protegido en pelea (" .. tostring(rawget(self, "_name") or rawget(self, "_origen")) .. ")"
        bl[#bl + 1] = que
        NOTE("ADDON_ACTION_BLOCKED", que .. debug.traceback("", 2))
        return
      end
    end
    rawset(self, "_id", n)
  end
  local function getID(self) return rawget(self, "_id") or 0 end
  -- En la tabla de métodos del banco (la de mock.lua, que su __index lee) si se deja
  -- encontrar: así no se agrega un paso a cada método (las pruebas de tiempo lo notarían).
  local metodos
  for i = 1, 10 do
    local nombre, v = debug.getupvalue(indice0, i)
    if not nombre then break end
    if nombre == "Frame" and real_type(v) == "table" then metodos = v end
  end
  if metodos then
    if metodos.SetID == nil then metodos.SetID = setID end
    if metodos.GetID == nil then metodos.GetID = getID end
  else
    mt.__index = function(t, k)
      local v = indice0(t, k)
      if v == nil then
        if k == "SetID" then return setID elseif k == "GetID" then return getID end
      end
      return v
    end
  end
end

if not FIEL then return end

---------------------------------------------------------------------------
-- El reloj de los presupuestos: debugprofilestop() da milisegundos de verdad (en el
-- banco daba siempre 0 y una tarea «poco a poco, N ms por cuadro» lo hacía todo de
-- una vez: el tiempo de un clic se mezclaba con el trabajo de fondo).
---------------------------------------------------------------------------
do
  local reloj = os.clock
  debugprofilestop = function() return reloj() * 1000 end
  debugprofilestart = function() end
end

---------------------------------------------------------------------------
-- GetRealZoneText(instancia): con el número de una instancia el juego da su nombre
-- (AlfaDatos.Nombre("instancia", id)); el banco no miraba el argumento y toda mazmorra
-- se llamaba «Durotar».
---------------------------------------------------------------------------
do
  local NOMBRES = { [33] = "Castillo de Colmillo Oscuro", [34] = "Las Mazmorras", [36] = "Las Minas de la Muerte",
    [43] = "Cuevas de los Lamentos", [47] = "Horado Rajacieno", [48] = "Cavernas de Brazanegra", [70] = "Uldaman",
    [90] = "Gnomeregan", [129] = "Zahúrda Rajacieno", [189] = "Monasterio Escarlata", [209] = "Zul'Farrak",
    [230] = "Profundidades de Roca Negra", [289] = "Scholomance", [329] = "Stratholme", [349] = "Maraudon",
    [389] = "Sima Ígnea", [109] = "El Templo de Atal'Hakkar", [229] = "Cumbre de Roca Negra", [429] = "La Masacre" }
  local zona0 = GetRealZoneText
  GetRealZoneText = function(id, ...)
    if id ~= nil then return NOMBRES[tonumber(id)] or ("Instancia " .. tostring(id)) end
    return zona0(id, ...)
  end
end

---------------------------------------------------------------------------
-- La pantalla de verdad (1920x1080, escala de interfaz apagada: 768 de alto)
---------------------------------------------------------------------------
FIEL_PIXELES = { 1920, 1080 }
PANTALLA_SIMULADA(768 * 1920 / 1080, 768)
GetPhysicalScreenSize = function() return FIEL_PIXELES[1], FIEL_PIXELES[2] end
-- (los pixeles por unidad de la interfaz: 1080 / 768)
function FIEL_PIXELES_POR_UNIDAD() local _, h = PANTALLA_TAM() return FIEL_PIXELES[2] / h end

---------------------------------------------------------------------------
-- Los mapas de verdad (tools/mapas.json -> BANCO_MAPAS_MARCOS / BANCO_MAPAS_REJILLA, de run.py)
---------------------------------------------------------------------------
do
  local marcos = rawget(_G, "BANCO_MAPAS_MARCOS")
  local rejilla = rawget(_G, "BANCO_MAPAS_REJILLA") -- { [continente] = { [fila] = "zona*n,zona*n" } }
  if real_type(marcos) == "table" and next(marcos) then
    FIEL_MAPAS = true
    local C = C_Map
    local CONT = {}
    for id, m in pairs(marcos) do if m.tipo == 2 then CONT[m.c] = CONT[m.c] or id end end
    -- (Kalimdor y los Reinos del Este primero: 1463/1464 son otras vistas)
    for id, m in pairs(marcos) do if (id == 1414 or id == 1415) and m.tipo == 2 then CONT[m.c] = id end end
    local filas = {}
    local function fila(cont, r)
      local t = rejilla and rejilla[cont]
      if not t then return nil end
      filas[cont] = filas[cont] or {}
      local f = filas[cont][r]
      if f == nil then
        f = {}
        local s = t[r + 1]
        if real_type(s) == "string" then
          for z, n in s:gmatch("(%d+)%*(%d+)") do f[#f + 1] = { tonumber(z), tonumber(n) } end
        end
        filas[cont][r] = f
      end
      return f
    end
    local LADO = 400
    local function zonaEn(cont, x, y)
      if x < 0 or x >= 1 or y < 0 or y >= 1 then return nil end
      local f = fila(cont, floor(y * LADO))
      if not f then return nil end
      local col, acum = floor(x * LADO), 0
      for _, p in ipairs(f) do
        acum = acum + p[2]
        if col < acum then return p[1] ~= 0 and p[1] or nil end
      end
      return nil
    end
    FIEL_ZONA_EN = zonaEn
    local function enMapa(m, wx, wy)
      return (wy - m.left) / (m.right - m.left), (wx - m.top) / (m.bottom - m.top)
    end
    local function alMundo(m, x, y)
      return m.top + (m.bottom - m.top) * y, m.left + (m.right - m.left) * x
    end
    local function xy(p) if real_type(p) ~= "table" then return nil end if p.GetXY then return p:GetXY() end return p.x, p.y end
    local rectOnMap0, info0, hijos0 = C.GetMapRectOnMap, C.GetMapInfo, C.GetMapChildrenInfo
    C.GetMapRectOnMap = function(id, sobre)
      local m, p = marcos[id], marcos[sobre]
      if m and p and m.c == p.c and id ~= sobre then
        local x0, y0 = enMapa(p, m.top, m.left)
        local x1, y1 = enMapa(p, m.bottom, m.right)
        return min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
      end
      -- una zona en el mundo (947): su continente en el mundo y la zona en su continente
      local cont = m and CONT[m.c]
      if m and sobre == 947 and cont and cont ~= id then
        local a, b, c2, d = C.GetMapRectOnMap(id, cont)
        local A, B, Cc, D = rectOnMap0(cont, 947)
        if a and A then return A + (B - A) * a, A + (B - A) * b, Cc + (D - Cc) * c2, Cc + (D - Cc) * d end
      end
      return rectOnMap0(id, sobre)
    end
    C.GetMapInfo = function(id)
      local i = info0(id)
      local m = marcos[id]
      if i and m then i.mapType, i.parentMapID = m.tipo or i.mapType, m.padre or i.parentMapID end
      return i
    end
    C.GetMapChildrenInfo = function(id, tipo, todos)
      local out, visto = {}, {}
      for hijo, m in pairs(marcos) do
        if m.padre == id and (tipo == nil or m.tipo == tipo) then
          local i = C.GetMapInfo(hijo)
          out[#out + 1] = i
          visto[hijo] = true
        end
      end
      for _, i in ipairs(hijos0(id, tipo) or {}) do if not visto[i.mapID] then out[#out + 1] = i end end
      table.sort(out, function(a, b) return a.mapID < b.mapID end)
      return out
    end
    C.GetMapInfoAtPosition = function(cont, x, y)
      local z = zonaEn(cont, x, y)
      return z and C.GetMapInfo(z) or nil
    end
    C.GetWorldPosFromMapPos = function(mapa, pos)
      local m = marcos[mapa]
      local x, y = xy(pos)
      if not (m and x) then return nil end
      local wx, wy = alMundo(m, x, y)
      return m.c, CreateVector2D(wx, wy)
    end
    -- Sin mapa pedido, el juego contesta la zona del punto (por su área), no «el
    -- rectángulo más chico que lo contiene»; con mapa pedido, la posición en ese
    -- mapa aunque se salga de 0-1 (no recorta).
    C.GetMapPosFromWorldPos = function(c, pos, mapa)
      local wx, wy = xy(pos)
      if not wx then return nil end
      if mapa then
        local m = marcos[mapa]
        if not (m and m.c == c) then return nil end
        return mapa, CreateVector2D(enMapa(m, wx, wy))
      end
      local cont = CONT[c]
      local cm = cont and marcos[cont]
      if cm then
        local cx, cy = enMapa(cm, wx, wy)
        local z = zonaEn(cont, cx, cy)
        if z and marcos[z] then return z, CreateVector2D(enMapa(marcos[z], wx, wy)) end
        return cont, CreateVector2D(cx, cy)
      end
      return nil
    end
    -- El jugador en el mundo (de fábrica, Durotar 50,50 como el banco de siempre)
    local yo = {}
    function FIEL_POSICION(c, wx, wy)
      yo.c, yo.wx, yo.wy = c, wx, wy
    end
    do
      local d = marcos[1411]
      if d then FIEL_POSICION(d.c, alMundo(d, 0.5, 0.5)) end
    end
    function FIEL_POSICION_MAPA(mapa, x, y)
      local m = marcos[mapa]
      if m then FIEL_POSICION(m.c, alMundo(m, x, y)) end
    end
    C.GetBestMapForUnit = function(u)
      if u ~= "player" or not yo.c then return nil end
      local id = C.GetMapPosFromWorldPos(yo.c, CreateVector2D(yo.wx, yo.wy))
      return id
    end
    C.GetPlayerMapPosition = function(mapa, u)
      if u ~= "player" or not yo.c then return nil end
      local m = marcos[mapa]
      if not (m and m.c == yo.c) then return nil end
      return CreateVector2D(enMapa(m, yo.wx, yo.wy))
    end
    UnitPosition = function(u)
      if u ~= "player" or not yo.c then return nil end
      return yo.wx, yo.wy, 0, yo.c
    end
  end
end

---------------------------------------------------------------------------
-- Los objetos llegan tarde (como el juego)
---------------------------------------------------------------------------
do
  FIEL_OBJETOS_POR_VUELTA = rawget(_G, "FIEL_OBJETOS_POR_VUELTA") or 40
  FIEL_OBJETOS_EVENTOS = 0
  FIEL_OBJETOS_PEDIDOS = 0
  local listos, pedidos, cola = {}, {}, {}
  local siempre = false
  local function entregar()
    local n = 0
    while #cola > 0 and n < FIEL_OBJETOS_POR_VUELTA do
      local id = table.remove(cola, 1)
      listos[id] = true
      pedidos[id] = nil
      n = n + 1
      FIEL_OBJETOS_EVENTOS = FIEL_OBJETOS_EVENTOS + 1
      FIRE_EVENT("ITEM_DATA_LOAD_RESULT", id, true)
      FIRE_EVENT("GET_ITEM_INFO_RECEIVED", id, true)
    end
    if #cola > 0 then C_Timer.After(0, entregar) end
  end
  local function idDe(x)
    if real_type(x) == "number" then return x end
    if real_type(x) == "string" then return tonumber(x:match("item:(%d+)") or x:match("^(%d+)$")) end
    return nil
  end
  local function pedir(id)
    if listos[id] or pedidos[id] then return end
    pedidos[id] = true
    FIEL_OBJETOS_PEDIDOS = FIEL_OBJETOS_PEDIDOS + 1
    cola[#cola + 1] = id
    if #cola == 1 then C_Timer.After(0, entregar) end
  end
  FIEL_OBJETO_LISTO = function(id) return listos[id] == true end
  function FIEL_OBJETOS_TODOS_LISTOS(si) siempre = si and true or false end
  local function info(x)
    local id = idDe(x)
    if not id then return nil end
    if not (listos[id] or siempre) then pedir(id) return nil end
    local nombre = (rawget(_G, "FIEL_NOMBRES") or {})[id] or "Objeto " .. id -- (las capturas para el público, con nombre)
    local q = id % 5
    return nombre, "|cff9d9d9d|Hitem:" .. id .. "::::::::|h[" .. nombre .. "]|h|r", q, 10 + id % 50, 1 + id % 50,
      "Varios", "Basura", 20, "", 134400, id % 1000, 15, 0
  end
  GetItemInfo = info
  C_Item = C_Item or {}
  C_Item.GetItemInfo = info
  C_Item.GetItemNameByID = function(x) local n = info(x) return n end
  C_Item.IsItemDataCachedByID = function(x) local id = idDe(x) return id ~= nil and (listos[id] == true or siempre) end
  C_Item.RequestLoadItemDataByID = function(x) local id = idDe(x) if id then pedir(id) end end
  -- (el ícono sí está al momento en el juego: viene del archivo del cliente)
  C_Item.GetItemInfoInstant = function(x) local id = idDe(x) if not id then return nil end return id, "Varios", "Basura", "", 134400, 15, 0 end
  GetItemInfoInstant = C_Item.GetItemInfoInstant
end

---------------------------------------------------------------------------
-- Los textos miden lo que miden las letras de verdad
---------------------------------------------------------------------------
do
  local ANCHOS = rawget(_G, "BANCO_ANCHOS") -- { [letra] = { [codepoint] = ancho a 100 pt }, _alto = { [letra] = alto de renglón a 100 } }
  if real_type(ANCHOS) == "table" then
    local fs = UIParent:CreateFontString(nil, "OVERLAY")
    local mt = getmetatable(fs)
    local indice0 = mt.__index
    local function letraDe(self)
      local f = rawget(self, "_font")
      local p = f and f[1]
      local nombre = real_type(p) == "string" and p:match("([%w%-]+)%.[tT][tT][fF]$")
      if nombre and ANCHOS[nombre] then return ANCHOS[nombre], (f and f[2]) or 12 end
      return ANCHOS["FRIZQT__"] or ANCHOS["Inter-Medium"], (f and f[2]) or 12
    end
    local function limpio(s)
      return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "\1"):gsub("|A.-|a", "\1"):gsub("|H.-|h(.-)|h", "%1"))
    end
    -- el ancho de un trozo (sin saltos), a ese tamaño
    local function ancho(tabla, tam, s)
      local w, i, n = 0, 1, #s
      while i <= n do
        local c = s:byte(i)
        local cp, largo
        if c < 0x80 then cp, largo = c, 1
        elseif c >= 0xF0 then cp, largo = 0x10000, 4
        elseif c >= 0xE0 then cp, largo = ((c % 16) * 4096) + ((s:byte(i + 1) or 128) % 64) * 64 + ((s:byte(i + 2) or 128) % 64), 3
        elseif c >= 0xC0 then cp, largo = ((c % 32) * 64) + ((s:byte(i + 1) or 128) % 64), 2
        else cp, largo = 0x3F, 1 end
        if cp == 1 then w = w + 100 -- un ícono en el texto: un cuadro de 1 em
        elseif cp >= 0x2E80 then w = w + 100 -- chino, japonés, coreano: 1 em
        else w = w + (tabla[cp] or tabla[0x6F] or 55) end
        i = i + largo
      end
      return w * tam / 100
    end
    FIEL_ANCHO = function(texto, letra, tam) return ancho(ANCHOS[letra] or ANCHOS["Inter-Medium"], tam or 12, limpio(texto)) end
    -- (el juego mide en C, casi gratis: aquí se recuerda cada medida para que medir no
    -- pese en el tiempo de las páginas más que en el juego)
    local memo, nmemo = {}, 0
    local function medir(self)
      local tabla, tam = letraDe(self)
      local t = rawget(self, "_text") or ""
      local lim = rawget(self, "_w") or 0
      local env = rawget(self, "_wrap") ~= false
      local clave = tostring(tabla) .. "|" .. tam .. "|" .. lim .. "|" .. (env and "1" or "0") .. "|" .. t
      local m = memo[clave]
      if m then return m end
      m = { renglones = nil }
      if nmemo > 20000 then memo, nmemo = {}, 0 end
      memo[clave] = m
      nmemo = nmemo + 1
      return m
    end
    -- 1.7.0: el chino y el japonés no llevan espacios y el juego los parte en cualquier letra (sus
    -- textos de misión no piden nada aparte). El coreano sí lleva: se parte ahí. -> trozos que no se parten
    local function trozos(palabra)
      if not palabra:find("[\226-\239]") then return { palabra } end
      local out, junto, i, n = {}, "", 1, #palabra
      while i <= n do
        local c = palabra:byte(i)
        local largo = c < 0x80 and 1 or c >= 0xF0 and 4 or c >= 0xE0 and 3 or c >= 0xC0 and 2 or 1
        local letra = palabra:sub(i, i + largo - 1)
        local cp = largo == 3 and ((c % 16) * 4096) + ((palabra:byte(i + 1) or 128) % 64) * 64 + ((palabra:byte(i + 2) or 128) % 64) or 0
        if cp >= 0x2E80 and not (cp >= 0xAC00 and cp <= 0xD7AF) then
          if junto ~= "" then out[#out + 1] = junto junto = "" end
          out[#out + 1] = letra
        else
          junto = junto .. letra
        end
        i = i + largo
      end
      if junto ~= "" then out[#out + 1] = junto end
      return out
    end
    local renglones0
    local function renglones(self)
      local m = medir(self)
      if not m.n then m.n, m.ancho = renglones0(self) end
      return m.n, m.ancho
    end
    renglones0 = function(self)
      local tabla, tam = letraDe(self)
      local t = limpio(rawget(self, "_text"))
      local limite = rawget(self, "_w")
      local envolver = rawget(self, "_wrap") ~= false and limite and limite > 0
      local out, masAncho = 0, 0
      for linea in (t .. "\n"):gmatch("(.-)\n") do
        if not envolver then
          out = out + 1
          masAncho = max(masAncho, ancho(tabla, tam, linea))
        else
          local actual = 0
          local esp = ancho(tabla, tam, " ")
          local n = 1
          for palabra in linea:gmatch("%S+") do
            for k, trozo in ipairs(trozos(palabra)) do
              local wp, sep = ancho(tabla, tam, trozo), k == 1 and esp or 0
              if actual > 0 and actual + sep + wp > limite + 0.5 then
                n = n + 1
                masAncho = max(masAncho, actual)
                actual = wp
              else
                actual = actual > 0 and (actual + sep + wp) or wp
              end
            end
          end
          masAncho = max(masAncho, actual)
          out = out + n
        end
      end
      return out, masAncho
    end
    local R = {}
    function R.GetUnboundedStringWidth(self)
      local c = medir(self)
      if c.ub then return c.ub end
      local tabla, tam = letraDe(self)
      local m = 0
      for linea in (limpio(rawget(self, "_text")) .. "\n"):gmatch("(.-)\n") do m = max(m, ancho(tabla, tam, linea)) end
      c.ub = m
      return m
    end
    function R.GetStringWidth(self)
      local w = R.GetUnboundedStringWidth(self)
      local lim = rawget(self, "_w")
      if lim and lim > 0 and w > lim then return lim end
      return w
    end
    function R.GetNumLines(self)
      if (rawget(self, "_text") or "") == "" then return 0 end
      local n = renglones(self)
      local mx = rawget(self, "_max")
      if mx and mx > 0 and n > mx then n = mx end
      return n
    end
    function R.GetStringHeight(self)
      local f = rawget(self, "_font")
      local tam = (f and f[2]) or 12
      return max(1, R.GetNumLines(self)) * (tam + 3)
    end
    function R.IsTruncated(self)
      local txt = rawget(self, "_text")
      if not txt or txt == "" then return false end
      local lim = rawget(self, "_w")
      local n = renglones(self)
      local _, masAncho = renglones(self)
      if rawget(self, "_wrap") == false or not (lim and lim > 0) then
        return lim ~= nil and lim > 0 and R.GetUnboundedStringWidth(self) > lim + 0.5
      end
      local mx = rawget(self, "_max")
      if mx and mx > 0 and n > mx then return true end
      local h = rawget(self, "_h")
      local f = rawget(self, "_font")
      if h and h > 0 and n * (((f and f[2]) or 12) + 3) > h + 2 then return true end
      return masAncho > lim + 0.5
    end
    mt.__index = function(t, k)
      local r = R[k]
      if r and rawget(t, "_kind") == "FontString" then return r end
      return indice0(t, k)
    end
    FIEL_LETRAS = true
  end
end

---------------------------------------------------------------------------
-- El detector de lo protegido en pelea, si el banco no lo trae (el de la 1.4.6:
-- tools/paridad.py corre las dos versiones con el mismo). Igual al de mock.lua, con las
-- funciones que la documentación del juego marca IsProtectedFunction (referencia/).
---------------------------------------------------------------------------
if not rawget(_G, "BLOQUEOS_BANCO") then
  BLOQUEOS_BANCO = {}
  PLANTILLAS_PROTEGIDAS = { ContainerFrameItemButtonTemplate = true, BankItemButtonGenericTemplate = true,
    ReagentBankItemButtonGenericTemplate = true }
  local function plantillaProtegida(t)
    if real_type(t) ~= "string" then return false end
    for x in t:gmatch("[^,%s]+") do if x:find("Secure", 1, true) or PLANTILLAS_PROTEGIDAS[x] then return true end end
    return false
  end
  local function enPelea()
    local f = rawget(_G, "InCombatLockdown")
    local ok, si = pcall(f)
    return ok and si and true or false
  end
  local function llamaAlfa()
    for nivel = 3, 8 do
      local i = debug.getinfo(nivel, "S")
      if not i then return false end
      local s = i.source or ""
      if s:find("^@Alfa") then return true end
      if s:find("^@tools") or s:find("banco") then return false end
    end
    return false
  end
  local crear0 = CreateFrame
  CreateFrame = function(kind, name, parent, template, ...)
    local f = crear0(kind, name, parent, template, ...)
    -- (de qué archivo salió: el de quien llamó, no fiel.lua; RATON_DE_ALFA lo lee)
    local i = debug.getinfo(2, "S")
    rawset(f, "_origen", i and i.short_src or "?")
    if plantillaProtegida(template) then rawset(f, "_protegido", true) end
    return f
  end
  local mt = getmetatable(crear0("Frame"))
  local indice0 = mt.__index
  local PROT = { SetPoint = true, ClearAllPoints = true, SetAllPoints = true, Show = true, Hide = true, SetShown = true,
    SetSize = true, SetWidth = true, SetHeight = true, SetParent = true, SetAttribute = true, SetScale = true,
    EnableMouse = true, SetID = true }
  local envueltas = {}
  mt.__index = function(t, k)
    local v = indice0(t, k)
    if not PROT[k] or real_type(v) ~= "function" then return v end
    local w = envueltas[k]
    if not w then
      w = function(self, ...)
        if rawget(self, "_protegido") and enPelea() and llamaAlfa() then
          local que = k .. " en un marco protegido en pelea (" .. tostring(rawget(self, "_name") or rawget(self, "_origen")) .. ")"
          BLOQUEOS_BANCO[#BLOQUEOS_BANCO + 1] = que
          NOTE("ADDON_ACTION_BLOCKED", que .. debug.traceback("", 2))
          return
        end
        return indice0(self, k)(self, ...)
      end
      envueltas[k] = w
    end
    return w
  end
  FIEL_DETECTOR_PROPIO = true
end

---------------------------------------------------------------------------
-- Lo protegido se hereda hacia arriba (como el juego): un marco que tiene adentro uno
-- protegido no se puede mover, mostrar ni ocultar en pelea. Usa el detector del banco
-- (mock.lua: _protegido y BLOQUEOS_BANCO), si está.
---------------------------------------------------------------------------
if rawget(_G, "BLOQUEOS_BANCO") then
  local crear0 = CreateFrame
  local function heredar(f)
    local p = rawget(f, "_parent")
    for _ = 1, 30 do
      if real_type(p) ~= "table" or p == UIParent or p == rawget(_G, "WorldFrame") then return end
      if rawget(p, "_protegido") then return end
      rawset(p, "_protegido", true)
      rawset(p, "_protegidoPorHijo", true)
      p = rawget(p, "_parent")
    end
  end
  CreateFrame = function(kind, name, parent, template, ...)
    local f = crear0(kind, name, parent, template, ...)
    -- (de qué archivo salió: el de quien llamó, no fiel.lua; RATON_DE_ALFA lo lee)
    local i = debug.getinfo(2, "S")
    rawset(f, "_origen", i and i.short_src or "?")
    if rawget(f, "_protegido") then heredar(f) end
    return f
  end
  local mt = getmetatable(crear0("Frame"))
  local indice0 = mt.__index
  local setParent0
  mt.__index = function(t, k)
    if k == "SetParent" then
      setParent0 = setParent0 or indice0(t, "SetParent")
      return function(self, p, ...)
        local r = setParent0(self, p, ...)
        if rawget(self, "_protegido") and not rawget(self, "_protegidoPorHijo") then heredar(self) end
        return r
      end
    end
    return indice0(t, k)
  end
  FIEL_PROTEGIDO_HEREDADO = true
end

---------------------------------------------------------------------------
-- Revisiones
---------------------------------------------------------------------------
local function deAlfa(f) return RATON_DE_ALFA and RATON_DE_ALFA(f) end
local function nombre(f) return tostring(f.GetName and f:GetName() or rawget(f, "_origen") or "?") end
-- Las ventanas de Alfa a la vista (marcos con nombre, hijos de UIParent, de tamaño de ventana)
local function ventanas()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    local pa = rawget(f, "_parent")
    local W0, H0 = PANTALLA_TAM()
    local enCapa = false
    if pa and pa ~= UIParent and rawget(pa, "_parent") == UIParent then
      local _, _, pw, ph = RECT_PANTALLA(pa)
      enCapa = pw >= 0.9 * W0 and ph >= 0.9 * H0
    end
    if k ~= "Texture" and k ~= "FontString" and (pa == UIParent or enCapa) and deAlfa(f) and f:IsVisible() then
      local l, b, w, h = RECT_PANTALLA(f)
      local W, H = PANTALLA_TAM()
      local capa = w >= 0.9 * W and h >= 0.9 * H -- (una capa de pantalla completa no es una ventana)
      if w >= 120 and h >= 80 and not capa and (RATON_ALFA and RATON_ALFA(f) or 1) > 0.05 then out[#out + 1] = { f = f, l = l, b = b, w = w, h = h } end
    end
  end
  return out
end
FIEL_VENTANAS = ventanas
function FIEL_FUERA_DE_PANTALLA()
  local W, H = PANTALLA_TAM()
  local out = {}
  for _, v in ipairs(ventanas()) do
    local fuera = max(0, -v.l) + max(0, v.l + v.w - W) + max(0, -v.b) + max(0, v.b + v.h - H)
    -- (el juego mete en la pantalla a un marco con SetClampedToScreen si cabe: el banco no
    -- lo mueve, así que eso no cuenta; sí cuenta si ni cabe)
    local metido = rawget(v.f, "_clamp") and v.w <= W + 1 and v.h <= H + 1
    if fuera > 16 and not metido then
      out[#out + 1] = ("%s se sale %d de la pantalla (%dx%d en %d,%d; pantalla %dx%d)"):format(nombre(v.f), fuera, v.w, v.h, v.l, v.b, W, H)
    end
  end
  return out
end
FIEL_ESTIRADO_MAX = 2.0
function FIEL_ARTE_ESTIRADO(raiz)
  local ppu = FIEL_PIXELES_POR_UNIDAD()
  local out, peor = {}, 0
  for _, t in ipairs(ALL_FRAMES()) do
    local tex = rawget(t, "_tex")
    if rawget(t, "_kind") == "Texture" and real_type(tex) == "number" and tex >= 100000 and tex < 200000 and t:IsVisible() then
      local dentro = not raiz
      local p = t
      for _ = 1, 40 do if dentro or not p then break end if p == raiz then dentro = true end p = rawget(p, "_parent") end
      if dentro then
        local _, _, w, h = RECT_PANTALLA(t)
        local veces = max(w, h) * ppu / 256
        if veces > peor then peor = veces end
        if veces > FIEL_ESTIRADO_MAX then
          out[#out + 1] = ("arte de mapa %d (mapa %d) dibujado a %.1f veces su tamaño (%dx%d px por una pieza de 256)"):format(tex, floor((tex - 100000) / 16), veces, w * ppu, h * ppu)
        end
      end
    end
  end
  return out, peor
end
function FIEL_ENCIMADAS(permitidas)
  local vs = ventanas()
  local out = {}
  for i = 1, #vs do
    for j = i + 1, #vs do
      local a, b = vs[i], vs[j]
      local dx = min(a.l + a.w, b.l + b.w) - max(a.l, b.l)
      local dy = min(a.b + a.h, b.b + b.h) - max(a.b, b.b)
      if dx > 8 and dy > 8 then
        local na, nb = nombre(a.f), nombre(b.f)
        if not (permitidas and (permitidas[na] or permitidas[nb])) then
          out[#out + 1] = ("%s y %s se tapan (%dx%d)"):format(na, nb, dx, dy)
        end
      end
    end
  end
  return out
end
