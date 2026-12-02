-- Medida 1.5.6 (equipo mapa): con el mapa de Alfa abierto y quieto, qué capas de N.Pines se vuelven a
-- publicar y cuántas veces se recolocan los pines (Mc.Colocar), en 30 s.
-- banco: BANCO_FIEL=1
--   ALFA_DIST=dist156-mapa python -I tools/escena.py medida156_mapa_capas.lua
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local intro = rawget(_G, "AlfaIntro")
if intro and intro.Hide then intro:Hide() end
N.Datos("mundo").atajosVistos = true
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
Mu.Ventana.Abrir()
for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
for _ = 1, 60 do TIEMPO_CORTO(0.05) end
local Pn = N.Pines
local capa0, limpiar0, colocar0 = Pn.Capa, Pn.Limpiar, Mu.Marcas.Colocar
local porCapa, colocadas = {}, 0
Pn.Capa = function(nombre, ...) porCapa[nombre] = (porCapa[nombre] or 0) + 1 return capa0(nombre, ...) end
Pn.Limpiar = function(nombre, ...) porCapa["(limpiar) " .. tostring(nombre)] = (porCapa["(limpiar) " .. tostring(nombre)] or 0) + 1 return limpiar0(nombre, ...) end
Mu.Marcas.Colocar = function(...) colocadas = colocadas + 1 return colocar0(...) end
for c = 1, 30 * 20 do
  NOW = (NOW or 0) + 0.05
  for _, f in ipairs(ALL_FRAMES()) do
    local s, h = rawget(f, "_scripts"), rawget(f, "_hooks")
    if ((s and s.OnUpdate) or (h and h.OnUpdate)) and f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end
  end
  if c % 20 == 0 then RUN_TIMERS(1) NOW = NOW - 1 end
end
Pn.Capa, Pn.Limpiar, Mu.Marcas.Colocar = capa0, limpiar0, colocar0
print("MEDIDA en 30 s con el mapa abierto y quieto: Mc.Colocar x" .. colocadas)
local l = {}
for k, v in pairs(porCapa) do l[#l + 1] = { k, v } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for _, x in ipairs(l) do print(string.format("   capa publicada %-34s x%d", x[1], x[2])) end
print("errors: " .. #ERRORS)
