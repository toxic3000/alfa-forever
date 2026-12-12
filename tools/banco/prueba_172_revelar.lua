-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (31): «Zonas sin descubrir: Reveladas» revela todas las zonas, también las que ningún personaje
-- tuyo ha pisado (antes, solo lo que Alfa había aprendido de tus personajes).
--   1. El mapa del juego (M): una zona que nadie ha pisado sale entera (también las nuevas de Forever), en «Reveladas» y en
--      «Reveladas con otro tono»; «Ocultas» no pone nada; lo que ya exploraste no se pone encima.
--   2. Cada archivo se recorta a su medida de verdad (uno de 100 puntos mide 128, no 256: casi la mitad salía deforme).
--   3. Nunca de un jalón: unas cuantas texturas por cuadro, menos en combate; volver a abrir el mismo mapa no pone nada.
--   4. El mapa de Alfa (estilo clásico): igual, con lo tuyo encima de lo que te falta.
--   5. Tu archivo guardado: lo aprendido que ya viene en la lista se quita; lo que la lista no trae se queda.
--   6. Si el juego cambió de versión, se vuelven a mirar las zonas; si cambió el arte de un mapa, no se pinta lo viejo.
--   7. «Modo explorador»: una zona sin pisar dice 0 de las suyas, y una entera sale completa.
PRUEBA_AREA("1.7.2 revelar")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ex, Im, Lz, Ds = Mu.Exploracion, Mu.InfoMapa, Mu.Lienzo, Mu.Descubrir
local fmt = string.format

-- Lo que trae la lista, contado aparte de Exploracion.lua: mapa -> piezas, archivos
local function cuenta(mapa)
  local t = type(Mu.PIEZAS) == "table" and Mu.PIEZAS[mapa]
  if type(t) ~= "string" then return 0, 0 end
  local piezas, archivos = 0, 0
  for w, h in t:gmatch(";(%d+),(%d+),") do
    piezas = piezas + 1
    archivos = archivos + math.ceil(w / 256) * math.ceil(h / 256)
  end
  return piezas, archivos
end

-- El juego: qué tiene explorado este personaje en cada mapa (nada: no devuelve nada, como dice su documentación).
local explorado, preguntas = {}, 0
C_MapExplorationInfo = { GetExploredMapTextures = function(z)
  preguntas = preguntas + 1
  if explorado[z] then return explorado[z] end
end }
local function delJuego(p)
  return { textureWidth = p[1], textureHeight = p[2], offsetX = p[3], offsetY = p[4], fileDataIDs = p.archivos,
    isShownByMouseOver = false, isDrawOnTopLayer = p.arriba or false }
end

-- Un mapa del juego de mentira, con su lienzo del tamaño de verdad del arte.
local function mapaFalso(id)
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(1002, 668)
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.id = id
  mapa.GetMapID = function(self) return self.id end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  mapa.GetNormalizedCursorPosition = function() return 0.5, 0.5 end
  mapa.ScrollContainer = CreateFrame("Frame", nil, mapa)
  mapa.ScrollContainer:SetSize(1002, 668)
  mapa:Show()
  return mapa, lienzo
end
Mu.Geo.Capa = function() return { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 }, { 1 } end

-- Las texturas de piezas a la vista en el mapa del juego: lista de { archivo, textura }
local function puestas(lienzo)
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f._kind == "Texture" and f:IsShown() and f:GetParent() and f:GetParent():GetParent() == lienzo and tonumber(f:GetTexture()) then
      out[#out + 1] = f
    end
  end
  return out
end
local function cuadros(n) for _ = 1, n do CUADRO_JUEGO(1 / 60) end end

local mapa, lienzo = mapaFalso(1411)
Im._Instalar(mapa)
cuadros(2)
local ZONAS = { 1411, 1434, 1452, 2482, 2521, 2548, 2652 }

PASO("el mapa del juego enseña enteras las zonas que nadie ha pisado", function()
  N.PonerAjuste("maps.reveal", "tint")
  for _, z in ipairs(ZONAS) do
    local piezas, archivos = cuenta(z)
    REVISA(piezas > 0, fmt("el mapa %d no tiene piezas en la lista", z))
    mapa.id = z
    cuadros(20)
    local l = puestas(lienzo)
    REVISA(#l == archivos and archivos > 0, fmt("el mapa %d: se ven %d archivos y son %d", z, #l, archivos))
    local r, g, b
    if l[1] then r, g, b = l[1]:GetVertexColor() end
    REVISA(r and (r < 0.99 or g < 0.99 or b < 0.99), fmt("el mapa %d: «con otro tono» salió sin tono", z))
  end
  N.PonerAjuste("maps.reveal", "on")
  cuadros(20)
  local l = puestas(lienzo)
  local _, archivos = cuenta(mapa.id)
  local r, g, b
  if l[1] then r, g, b = l[1]:GetVertexColor() end
  REVISA(#l == archivos and r == 1 and g == 1 and b == 1, fmt("«Reveladas»: %d archivos de %d, o con tono", #l, archivos))
  N.PonerAjuste("maps.reveal", "off")
  cuadros(5)
  REVISA(#puestas(lienzo) == 0, "con «Ocultas» siguieron las piezas")
  N.PonerAjuste("maps.reveal", "tint")
end)

PASO("lo que ya exploraste no se tapa", function()
  mapa.id = 1411
  local todas = Ex.Todas(1411)
  REVISA(#todas == (cuenta(1411)) and #todas > 2, "no salió la lista de Durotar: " .. #todas)
  if #todas < 3 then return end
  explorado[1411] = { delJuego(todas[1]), delJuego(todas[2]) }
  FIRE_EVENT("MAP_EXPLORATION_UPDATED")
  cuadros(20)
  local l, mio = puestas(lienzo), {}
  for i = 1, 2 do for _, a in ipairs(todas[i].archivos) do mio[a] = true end end
  local _, archivos = cuenta(1411)
  local suyos, encima = 0, 0
  for _ in pairs(mio) do suyos = suyos + 1 end
  for _, t in ipairs(l) do if mio[tonumber(t:GetTexture())] then encima = encima + 1 end end
  REVISA(encima == 0 and #l == archivos - suyos, fmt("con 2 piezas exploradas se ven %d archivos (son %d), %d de lo explorado", #l, archivos - suyos, encima))
  local nivel = l[1] and l[1]:GetParent():GetFrameLevel()
  REVISA(nivel and nivel < 50, "lo que te falta no va debajo de lo que el juego ya enseña (nivel " .. tostring(nivel) .. ")")
end)

PASO("cada archivo, con su medida de verdad", function()
  local partes = {}
  Ex.Mosaicos(256, 256, { 300, 100, 10, 20, archivos = { 7, 8 } }, function(_, a, x, y, w, h, der, aba) partes[#partes + 1] = { a, x, y, w, h, der, aba } end)
  local a, b = partes[1], partes[2]
  REVISA(a and a[6] == 1 and math.abs(a[7] - 100 / 128) < 1e-6, "un archivo de 100 de alto mide 128: se leyó hasta " .. tostring(a and a[7]))
  REVISA(b and math.abs(b[6] - 44 / 64) < 1e-6 and b[2] == 266, "un archivo de 44 de ancho mide 64: se leyó hasta " .. tostring(b and b[6]))
end)

PASO("unas cuantas por cuadro, y menos en combate", function()
  explorado = {}
  local peor, pelea
  -- (las que cambian de imagen en cada cuadro)
  local function cambios(z, veces)
    local mas = 0
    local antes = {}
    for _, t in ipairs(puestas(lienzo)) do antes[t] = t:GetTexture() end
    mapa.id = z
    for _ = 1, veces do
      cuadros(1)
      local k = 0
      for _, t in ipairs(puestas(lienzo)) do
        if antes[t] ~= t:GetTexture() then k = k + 1 end
        antes[t] = t:GetTexture()
      end
      mas = math.max(mas, k)
    end
    return mas
  end
  local grande, archivos = nil, 0
  for z in pairs(Mu.PIEZAS or {}) do
    local _, a = cuenta(z)
    if a > archivos then grande, archivos = z, a end
  end
  REVISA(grande, "no hay lista")
  if not grande then return end
  mapa.id = 1411 cuadros(20)
  peor = cambios(grande, 30)
  REVISA(#puestas(lienzo) == archivos, fmt("el mapa %d no acabó de ponerse: %d de %d", grande, #puestas(lienzo), archivos))
  mapa.id = 1411 cuadros(20)
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  pelea = cambios(grande, 60)
  InCombatLockdown = icl
  print(fmt("REVELAR M: el mapa más grande (%d) trae %d archivos; por cuadro, %d a lo más; en combate, %d", grande, archivos, peor, pelea))
  REVISA(peor <= 20, fmt("puso %d texturas en un cuadro", peor))
  REVISA(pelea <= 10, fmt("en combate puso %d texturas en un cuadro", pelea))
  REVISA(#puestas(lienzo) == archivos, "en combate no acabó de ponerse")
  -- el mismo mapa otra vez: nada que hacer
  local k = 0
  for _, t in ipairs(puestas(lienzo)) do
    local real = t.SetTexture
    t.SetTexture = function(...) k = k + 1 return real(...) end
  end
  lienzo:Hide() cuadros(2) lienzo:Show() cuadros(5)
  REVISA(k == 0, fmt("al volver a abrir el mismo mapa se pusieron otra vez %d texturas", k))
  for _, t in ipairs(puestas(lienzo)) do t.SetTexture = nil end
end)

PASO("el mapa de Alfa (estilo clásico): las zonas enteras, con lo tuyo encima", function()
  N.PonerAjuste("mundo.estiloMapa", "clasico")
  N.Datos("mundo").atajosVistos = true
  Mu.Ventana.Abrir()
  TIEMPO(2)
  local todas = Ex.Todas(1429)
  if #todas < 3 then REVISA(false, "no salió la lista de Elwynn") return end
  explorado[1429] = { delJuego(todas[1]) }
  Lz.Rehacer()
  Mu.Ventana.IrAZona(1429)
  TIEMPO(3)
  local z
  for _, r in ipairs(Lz.Zonas()) do if r.id == 1429 then z = r end end
  local _, archivos = cuenta(1429)
  REVISA(z and z.armada and z.usadas == archivos, fmt("Elwynn se armó con %s archivos de %d", tostring(z and z.usadas), archivos))
  if not (z and z.armada) then return end
  local mias, frias, bajo = 0, 0, true
  local propio = {}
  for _, a in ipairs(todas[1].archivos) do propio[a] = true end
  local arriba, abajo
  for i = 1, z.usadas do
    local t = z.tex[i]
    local a = tonumber(t:GetTexture() or t.alfaArchivo)
    local r = t:GetVertexColor()
    local _, sub = t:GetDrawLayer()
    if propio[a] then mias = mias + 1 arriba = sub REVISA(r == 1, "lo tuyo salió con el tono de lo no explorado")
    else frias = frias + 1 abajo = math.max(abajo or -8, sub or 0) if r == 1 then bajo = false end end
  end
  REVISA(mias == #todas[1].archivos and frias == archivos - mias and bajo, fmt("%d tuyas y %d por explorar de %d, o sin su tono", mias, frias, archivos))
  REVISA(arriba and abajo and arriba > abajo, "lo que te falta tapa la orilla de lo que ya exploraste")
  N.PonerAjuste("mundo.estiloMapa", nil)
  if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() end
end)

PASO("tu archivo guardado: fuera lo que ya viene en la lista, se queda lo demás", function()
  local dm = N.Datos("mundo")
  REVISA(dm.piezas == nil, "explorar zonas que la lista ya trae anotó algo en tu cuenta")
  local function texto(p) return fmt("%d,%d,%d,%d,0,%s", p[1], p[2], p[3], p[4], table.concat(p.archivos, ",")) end
  local a, b = Ex.Todas(1411), Ex.Todas(1417)
  if #a < 2 or #b < 2 then REVISA(false, "no salieron las listas") return end
  dm.piezas = { [1411] = { [a[1].clave] = texto(a[1]), [a[2].clave] = texto(a[2]) },
    [1417] = { [b[1].clave] = texto(b[1]), ["200:100:300:300"] = "200,100,300,300,0,7" } }
  Ex._OtraSesion()
  Ex.AprenderTodo()
  cuadros(120)
  local g = dm.piezas
  REVISA(g and g[1411] == nil, "siguen guardadas las piezas de Durotar que ya trae la lista")
  local n = 0
  for _ in pairs(g and g[1417] or {}) do n = n + 1 end
  REVISA(n == 1 and g[1417]["200:100:300:300"], "se perdió una pieza que la lista no trae (o se quedó de más): " .. n)
  REVISA(#Ex.Todas(1417) == #b + 1, "la pieza de más no se enseña con las de la lista")
  dm.piezas[1417]["200:100:300:300"] = nil
  Ex._Podar(1417)
  REVISA(dm.piezas == nil, "sin nada que guardar, la tabla vacía se quedó en tu archivo")
end)

PASO("con otra versión del juego se vuelven a mirar las zonas; con la misma, no", function()
  local gbi = GetBuildInfo
  local function vuelta(compilacion)
    GetBuildInfo = function() return "1.60.1", compilacion, "", 16001 end
    preguntas = 0
    Ex._OtraSesion()
    Ex.AprenderTodo()
    cuadros(120)
    return preguntas
  end
  local igual, otra = vuelta(tostring(Mu.PIEZAS_JUEGO):match("(%d+)$")), vuelta("99999")
  GetBuildInfo = gbi
  REVISA(igual == 0, fmt("con la misma versión del juego miró %d zonas", igual))
  REVISA(otra >= 40, fmt("con otra versión del juego solo miró %d zonas", otra))
end)

PASO("si el juego cambió el arte de un mapa, no se pinta lo viejo", function()
  local antes = rawget(C_Map, "GetMapArtID")
  C_Map.GetMapArtID = function(z) return z == 1418 and 99999 or tonumber((Mu.PIEZAS[z] or ""):match("^(%d+)")) end
  REVISA(#Ex.Faltan(1418) == 0, "con otro arte siguió pintando las piezas viejas")
  REVISA(#Ex.Faltan(1419) == (cuenta(1419)), "con su mismo arte no salió la lista")
  C_Map.GetMapArtID = antes
end)

PASO("el modo explorador sabe cuánto es todo", function()
  explorado = {}
  local h, t = Ds.Progreso(1430)
  REVISA(h == 0 and t == (cuenta(1430)), fmt("una zona sin pisar dijo %s de %s", tostring(h), tostring(t)))
  local l = {}
  for i, p in ipairs(Ex.Todas(1430)) do l[i] = delJuego(p) end
  explorado[1430] = l
  h, t = Ds.Progreso(1430)
  REVISA(h == t and t == #l and t > 0, fmt("una zona entera dijo %s de %s", tostring(h), tostring(t)))
  REVISA(#Ds.Rincones(1430) == 0, "en una zona entera quedó un rincón por descubrir")
  REVISA(#Ds.Rincones(1431) == (cuenta(1431)), "en una zona sin pisar no salen sus rincones")
end)

N.PonerAjuste("maps.reveal", nil)
mapa:Hide() lienzo:Hide()
PRUEBA_FIN()
