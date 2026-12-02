-- Análisis 1.5.6 (rendimiento): cuántas veces por cuadro pregunta Alfa dónde está el jugador.
-- banco: BANCO_FIEL=1
--
-- C_Map.GetPlayerMapPosition arma un vector nuevo en cada llamada (en el juego también: lo da el
-- cliente como tabla nueva) y C_Map.GetBestMapForUnit recorre los mapas. Aquí se cuentan las
-- llamadas en 30 s a 20 cuadros por segundo (quieto y caminando), y quién las hace (el primer
-- archivo de Alfa en la pila que no es la base: Base\Cliente.lua solo reparte).
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end

local quien, total = {}, { pos = 0, mapa = 0, unidad = 0 }
local function llamante()
  for nivel = 3, 12 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    local s = i.short_src or ""
    if s:find("Alfa") and not s:find("Base[/\\]Cliente%.lua") and not s:find("Base[/\\]Base%.lua") then
      return s:gsub("^.-(Alfa[^/\\]*[/\\])", "%1") .. ":" .. tostring(i.currentline)
    end
  end
  return "?"
end
local function espiar(tabla, nombre, cual)
  local f = tabla and tabla[nombre]
  if type(f) ~= "function" then return end
  tabla[nombre] = function(...)
    total[cual] = total[cual] + 1
    local k = cual .. " " .. llamante()
    quien[k] = (quien[k] or 0) + 1
    return f(...)
  end
end
espiar(C_Map, "GetPlayerMapPosition", "pos")
espiar(C_Map, "GetBestMapForUnit", "mapa")
espiar(_G, "UnitPosition", "unidad")

local SEG = 30
local function correr(nombre, porCuadro)
  for k in pairs(quien) do quien[k] = nil end
  total.pos, total.mapa, total.unidad = 0, 0, 0
  for c = 1, SEG * 20 do
    NOW = (NOW or 0) + 0.05
    if porCuadro then porCuadro(c) end
    for _, f in ipairs(ALL_FRAMES()) do
      local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
      if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
    end
    if c % 20 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
  end
  local cuadros = SEG * 20
  print(string.format("== %s: por cuadro GetPlayerMapPosition %.1f · GetBestMapForUnit %.1f · UnitPosition %.1f",
    nombre, total.pos / cuadros, total.mapa / cuadros, total.unidad / cuadros))
  local l = {}
  for k, v in pairs(quien) do l[#l + 1] = { k, v } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(14, #l) do print(string.format("   %6.2f por cuadro  %s", l[i][2] / cuadros, l[i][1])) end
end
correr("quieto")
do
  local pos0 = C_Map.GetPlayerMapPosition
  local k = 0
  C_Map.GetPlayerMapPosition = function(m, u)
    local p = pos0(m, u)
    if p and p.x then p.x = p.x + k * 0.00002 end
    return p
  end
  correr("caminando", function(c) k = c end)
  C_Map.GetPlayerMapPosition = pos0
end
print("errors: " .. #ERRORS)
