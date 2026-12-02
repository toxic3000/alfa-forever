-- Medida 1.5.6 (equipo mapa): qué LÍNEAS de Alfa dejan basura con el mapa de Alfa abierto y quieto,
-- y con todo cerrado (quieto). Como analisis156_rendimiento_basura_lineas.lua (un gancho de línea),
-- con el mapa abierto después de que sus índices terminaron (lo que queda es lo de cada cuadro).
-- banco: BANCO_FIEL=1
--   MEDIR_SEG=10 (por omisión), MEDIR_FASE=abierto|cerrado|ambas (ambas)
--   ALFA_DIST=dist156-mapa python -I tools/escena.py medida156_mapa_lineas.lua
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
N.Datos("mundo").atajosVistos = true
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local SEG = tonumber(os.getenv("MEDIR_SEG") or "") or 10
local FASE = os.getenv("MEDIR_FASE") or "ambas"

local function medir(nombre)
  local porLinea = {}
  local ultima, cuenta = nil, nil
  local getinfo, count = debug.getinfo, collectgarbage
  collectgarbage("collect")
  collectgarbage("stop")
  local total0 = count("count")
  local claves = setmetatable({}, { __mode = "k" })
  debug.sethook(function(_, linea)
    local c = count("count")
    if ultima and cuenta then
      local d = c - cuenta
      if d > 0 then porLinea[ultima] = (porLinea[ultima] or 0) + d end
    end
    local i = getinfo(2, "S")
    local src = i and i.source or ""
    if src:sub(1, 5) == "@Alfa" then
      local porSrc = claves[src]
      if not porSrc then porSrc = {} claves[src] = porSrc end
      local k = porSrc[linea]
      if not k then k = src:sub(2) .. ":" .. linea porSrc[linea] = k end
      ultima = k
    end
    cuenta = count("count")
  end, "l")
  for c = 1, SEG * 20 do
    NOW = (NOW or 0) + 0.05
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
    end
    if c % 20 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
  end
  debug.sethook()
  local total = count("count") - total0
  collectgarbage("restart")
  local l, alfa = {}, 0
  for k, v in pairs(porLinea) do l[#l + 1] = { k, v } alfa = alfa + v end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(string.format("== %s: %d s, %.0f KB en total (con lo del banco y el gancho); de líneas de Alfa %.0f KB/min",
    nombre, SEG, total, alfa * 60 / SEG))
  for i = 1, math.min(25, #l) do print(string.format("   %7.1f KB/min  %s", l[i][2] * 60 / SEG, l[i][1])) end
end

if FASE ~= "abierto" then medir("cerrado quieto") end
if FASE ~= "cerrado" then
  Mu.Ventana.Abrir()
  -- Que terminen los índices del mapa (peligros, servicios, misiones por color) y la recolección.
  for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
  for _ = 1, 60 do TIEMPO_CORTO(0.05) end
  medir("mapa de Alfa abierto quieto")
  Mu.Ventana.Cerrar()
end
print("errors: " .. #ERRORS)
