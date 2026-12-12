-- banco: BANCO_FIEL=1
-- Medida de la 1.7.2 (31): qué cuesta enseñar las piezas que te faltan en el mapa del juego y en el de Alfa. No es una prueba.
--   ALFA_DIST=<build> python -I tools/escena.py analisis172_revelar.lua
-- Con un build de antes (sin RevelarDatos.lua) se le guarda a la cuenta lo que trae la lista de hoy, como si tus personajes
-- hubieran pisado todo: es lo más que podía enseñar.
PRUEBA_AREA("medida revelar")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ex, Im, Lz = Mu.Exploracion, Mu.InfoMapa, Mu.Lienzo
local fmt = string.format
local reloj = os.clock
C_MapExplorationInfo = { GetExploredMapTextures = function() return {} end }

-- La lista de hoy, aunque el build sea de antes.
local antes = Mu.PIEZAS == nil
local lista = {}
do
  local f = io.open("src/Alfa_Mundo/RevelarDatos.lua", "rb")
  local t = f:read("*a") f:close()
  for mapa, cuerpo in t:gmatch('\n\t%[(%d+)%] = "%d+;([^"]+)"') do
    lista[tonumber(mapa)] = cuerpo
  end
end
if antes then
  local g = {}
  for mapa, cuerpo in pairs(lista) do
    g[mapa] = {}
    for parte in cuerpo:gmatch("[^;]+") do
      local w, h, x, y, ids = parte:match("^(%d+),(%d+),(%-?%d+),(%-?%d+),(.+)$")
      local n = math.ceil(w / 256) * math.ceil(h / 256)
      if not ids:find(",") then local a = tonumber(ids) local l = {} for i = 1, n do l[i] = a + i - 1 end ids = table.concat(l, ",") end
      g[mapa][fmt("%s:%s:%s:%s", w, h, x, y)] = fmt("%s,%s,%s,%s,0,%s", w, h, x, y, ids)
    end
  end
  N.Datos("mundo").piezas = g
end
print("MEDIDA build " .. (antes and "de antes (todo aprendido por la cuenta)" or "de ahora"))

Mu.Geo.Capa = function() return { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 }, { 1 } end
local lienzo = CreateFrame("Frame", nil, UIParent)
lienzo:SetSize(1002, 668)
local mapa = CreateFrame("Frame", nil, UIParent)
mapa.id = 1411
mapa.GetMapID = function(self) return self.id end
mapa.GetCanvas = function() return lienzo end
mapa.GetCanvasScale = function() return 1 end
mapa.GetGlobalPinScale = function() return 1 end
mapa.GetGlobalAlpha = function() return 1 end
mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
mapa.GetNormalizedCursorPosition = function() return 0.5, 0.5 end
mapa.ScrollContainer = CreateFrame("Frame", nil, mapa)
mapa.ScrollContainer:SetSize(1002, 668)
N.PonerAjuste("maps.reveal", "tint")
Im._Instalar(mapa)
for _ = 1, 30 do CUADRO_JUEGO(1 / 60) end

-- Cada textura que cambia de imagen (es lo que cuesta en el juego: pedir el archivo).
local puesto = setmetatable({}, { __mode = "k" })
local function vigilar()
  local n = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if f._kind == "Texture" then
      local t = f:GetTexture()
      if tonumber(t) and t > 1000000 and puesto[f] ~= t then n = n + 1 end
      puesto[f] = t
    end
  end
  return n
end
vigilar()
local function abrir(id, combate)
  local icl = InCombatLockdown
  if combate then InCombatLockdown = function() return true end end
  mapa.id = id
  local masTex, masMs, total, cuadros = 0, 0, 0, 0
  for c = 1, 60 do
    local a = reloj()
    CUADRO_JUEGO(1 / 60)
    local ms = (reloj() - a) * 1000
    local n = vigilar()
    total = total + n
    if n > 0 then cuadros = c end
    masTex, masMs = math.max(masTex, n), math.max(masMs, ms)
  end
  InCombatLockdown = icl
  return masTex, masMs, total, cuadros
end
for _, id in ipairs({ 1434, 1423, 1413, 2482, 2521 }) do
  abrir(1411) -- (otro mapa antes)
  local t, ms, total, q = abrir(id)
  abrir(1411)
  local tc, _, totalc = abrir(id, true)
  print(fmt("MEDIDA M %d: %d archivos, %d a lo más en un cuadro (%.1f ms), listo en %d cuadros; en combate %d de %d", id, total, t, ms, q, tc, totalc))
end

-- El mapa de Alfa, estilo clásico: abrirlo y pasar por todo el continente.
N.PonerAjuste("mundo.estiloMapa", "clasico")
N.Datos("mundo").atajosVistos = true
collectgarbage() collectgarbage("stop")
local peor, peorTex, suma = 0, 0, 0
local function cuadro()
  local a = reloj()
  CUADRO_JUEGO(1 / 60)
  local ms = (reloj() - a) * 1000
  local n = vigilar()
  suma = suma + n
  peor, peorTex = math.max(peor, ms), math.max(peorTex, n)
end
Mu.Ventana.Abrir()
vigilar()
for _ = 1, 30 do cuadro() end
peor, peorTex, suma = 0, 0, 0
for _, id in ipairs({ 1429, 1434, 1413, 1411, 1423 }) do
  if Mu.Ventana.IrAZona then Mu.Ventana.IrAZona(id) end
  for _ = 1, 60 do cuadro() end
end
collectgarbage("restart")
print(fmt("MEDIDA Alfa clásico: %d archivos, %d a lo más en un cuadro, %.1f ms el peor cuadro", suma, peorTex, peor))

-- Leer la lista: todos los mapas, uno por uno, y el modo explorador de un continente.
local a = reloj()
local n, mas = 0, 0
for id in pairs(lista) do
  local b = reloj()
  n = n + #Ex.Todas(id)
  mas = math.max(mas, (reloj() - b) * 1000)
end
print(fmt("MEDIDA lista: %d piezas en %.1f ms, el mapa más caro %.2f ms", n, (reloj() - a) * 1000, mas))
local Ds = Mu.Descubrir
Ds.OlvidarExplorador()
local b = reloj()
pcall(Ds.Explorador, 1415)
print(fmt("MEDIDA explorador de un continente: %.1f ms", (reloj() - b) * 1000))
local peso = 0
for _, m in pairs(N.Datos("mundo").piezas or {}) do for k, v in pairs(m) do peso = peso + #k + #v + 14 end end
print(fmt("MEDIDA guardado: %.1f KB de piezas en la cuenta", peso / 1024))
PRUEBA_FIN()
