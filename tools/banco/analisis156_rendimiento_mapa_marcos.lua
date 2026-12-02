-- Análisis 1.5.6 (rendimiento): ¿el mapa de Alfa arma piezas nuevas cada vez que se abre?
-- En el juego un marco o una textura creados nunca se borran (viven hasta el /reload). Aquí se
-- abre y cierra el mapa de Alfa (/alfa mapa) y el del juego (M) 10 veces cada uno, contando por
-- tipo y por el archivo de Alfa que los creó.
-- banco: BANCO_FIEL=1
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
-- Quién crea: se espía CreateFrame y los Create* de los marcos.
local porArchivo = {}
local function quien()
  for nivel = 3, 10 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    local s = i.short_src or ""
    if s:find("Alfa") and not s:find("Kit[/\\]") then return (s:gsub("^.-(Alfa[^/\\]*[/\\])", "%1")) .. ":" .. tostring(i.currentline) end
  end
  return "?"
end
local espiando = false
do
  local cf = CreateFrame
  CreateFrame = function(...) if espiando then local k = "Frame " .. quien() porArchivo[k] = (porArchivo[k] or 0) + 1 end return cf(...) end
  local mt = getmetatable(cf("Frame"))
  local idx = mt.__index
  local cache = {}
  mt.__index = function(t, k)
    local v = idx(t, k)
    if (k == "CreateTexture" or k == "CreateFontString" or k == "CreateMaskTexture") and type(v) == "function" then
      local w = cache[v]
      if not w then
        w = function(...) if espiando then local kk = k:sub(7) .. " " .. quien() porArchivo[kk] = (porArchivo[kk] or 0) + 1 end return v(...) end
        cache[v] = w
      end
      return w
    end
    return v
  end
end
local function contar() return #ALL_FRAMES() end
local function vuelta(titulo, abrir, cerrar)
  abrir() RUN_TIMERS(3) TIEMPO_CORTO(0.3) cerrar() RUN_TIMERS(3)
  for k in pairs(porArchivo) do porArchivo[k] = nil end
  local a = contar()
  espiando = true
  local serie = {}
  for i = 1, 10 do
    abrir() RUN_TIMERS(3) TIEMPO_CORTO(0.3) cerrar() RUN_TIMERS(3)
    serie[#serie + 1] = contar() - a
  end
  espiando = false
  print(string.format("== %s: 10 vueltas, %d piezas nuevas (acumulado por vuelta: %s)", titulo, contar() - a, table.concat(serie, ", ")))
  local l = {}
  for k, v in pairs(porArchivo) do l[#l + 1] = { k, v } end
  table.sort(l, function(x, y) return x[2] > y[2] end)
  for i = 1, math.min(10, #l) do print(string.format("   %6d  %s", l[i][2], l[i][1])) end
end
vuelta("mapa de Alfa", function() SlashCmdList.ALFA("mapa") end, function() SlashCmdList.ALFA("mapa") end)
vuelta("mapa del juego (M)", function() WorldMapFrame:Show() end, function() WorldMapFrame:Hide() end)
print("errors: " .. #ERRORS)
