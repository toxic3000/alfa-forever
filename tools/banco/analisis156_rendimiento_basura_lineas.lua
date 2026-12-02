-- Análisis 1.5.6 (rendimiento): qué LÍNEAS de Alfa dejan la basura de cada cuadro.
-- banco: BANCO_FIEL=1
--
-- analisis156_rendimiento_quieto.lua da la basura por manejador (la flecha ~1,1 KB por cuadro
-- siguiendo una ruta de Senderos, la línea del juego, los pines). Aquí, con un gancho de línea
-- (debug.sethook), la memoria nueva de cada línea de los archivos de Alfa durante 10 s de cuadros
-- (20 por segundo): quieto y caminando. La basura dentro de funciones del banco se le cuenta a la
-- última línea de Alfa que llamó (así se ve qué llamada al «juego» deja basura).
-- MEDIR_SEG=10 por omisión.
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local SEG = tonumber(os.getenv("MEDIR_SEG") or "") or 10

local function medir(nombre, porCuadro)
  local porLinea = {}
  local ultima, cuenta = nil, nil
  local getinfo, count = debug.getinfo, collectgarbage
  collectgarbage("collect")
  collectgarbage("stop")
  local total0 = count("count")
  -- (lo que el gancho mismo arma —getinfo, la clave— no cuenta: se mide antes y después)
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
    if porCuadro then porCuadro(c) end
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
    end
    if c % 20 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
  end
  debug.sethook()
  local total = count("count") - total0
  collectgarbage("restart")
  local l = {}
  for k, v in pairs(porLinea) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  print(string.format("== %s: %d s, %.0f KB en total (con lo del banco y el gancho)", nombre, SEG, total))
  for i = 1, math.min(25, #l) do print(string.format("   %7.1f KB/min  %s", l[i][2] * 60 / SEG, l[i][1])) end
end
medir("quieto")
do
  local C = C_Map
  local pos0 = C and C.GetPlayerMapPosition
  local k = 0
  if pos0 then
    C.GetPlayerMapPosition = function(m, u)
      local p = pos0(m, u)
      if p and p.x then p.x = p.x + k * 0.00002 end
      return p
    end
  end
  medir("caminando", function(c) k = c end)
  if pos0 then C.GetPlayerMapPosition = pos0 end
end
print("errors: " .. #ERRORS)
