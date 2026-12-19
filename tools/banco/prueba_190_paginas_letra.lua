-- 1.9.0 (textos, mejora 2): cada página de Alfa con la letra grande y enorme (nucleo.letra), sin textos cortados.
-- Las páginas nuevas de la 1.8.x (Para ti, Cómo voy, Talentos, Combate, Planes...) se pintan tres veces
-- (normal, grande y enorme). El detector del banco (render.py, con las letras de verdad) dice CORTADO / SALE
-- lo que no cabe; esta escena lo cuenta por modo y falla si algo se corta en la letra grande en español.
-- Se corre en las 10 lenguas con: python -I tools/lenguas.py --escenas prueba_190_paginas_letra.lua
-- (BANCO_VISTAS=inicio,rutas prueba solo esas páginas).
SNAPSHOTS = {}
local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
local function paso(nombre, fn, ...)
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paginas_letra " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 500)) end
  end
end
math.randomseed(190)
BANCO_LETRA = 0.64
-- (el cirílico en negrita mide ~0,69 em por letra con la letra de verdad y el banco calcula con 0,64: el título de una sección
-- como «Наборы» salía cortado solo en el dibujo. En el juego GetStringWidth mide con la letra real.)
do
  local loc = type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma or ""
  if loc == "ruRU" then BANCO_LETRA = 0.7 end
end
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
Alfa.Hidden = function() return false end
FIRE_EVENT("PLAYER_LOGIN")
do
  local N, B = AlfaNucleo, AlfaBienvenida
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
end
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(10)
if AlfaBienvenida then AlfaBienvenida.Pendiente = function() return false end end
local N, A = AlfaNucleo, Alfa
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
if AlfaLya and AlfaLya.Callar then pcall(AlfaLya.Callar, true) end
local solo
do
  local s = os.getenv and os.getenv("BANCO_VISTAS")
  if s and s ~= "" then solo = {} for id in s:gmatch("[^,]+") do solo[id] = true end end
end
local MODOS = { "normal", "grande", "enorme" }
local n = 0
for _, modo in ipairs(MODOS) do
  N.PonerAjuste("nucleo.letra", modo)
  N.PonerAjuste("nucleo.letraGrande", modo ~= "normal")
  RUN_TIMERS(3)
  REVISA(K.NivelLetra() == (modo == "normal" and 0 or modo == "grande" and 1 or 2), "el escalón de letra " .. modo .. " no se aplicó")
  for _, spec in ipairs(N.modulos or {}) do
    local id = spec.id
    if not solo or solo[id] then
      paso("abrir " .. id .. " " .. modo, function() A.Fire("SHOW_OPTIONS", id) end)
      RUN_TIMERS(3)
      local f = A.UI.Options.frame or rawget(_G, "AlfaOptions")
      if f and f:IsShown() then SNAP("190-pagina-" .. id .. "-" .. modo, f) n = n + 1 end
    end
  end
  if A.UI.Options.frame then A.UI.Options.frame:Hide() end
end
N.PonerAjuste("nucleo.letra", "normal")
N.PonerAjuste("nucleo.letraGrande", false)
print("PAGINAS con letra: " .. n)
PRUEBA_FIN("1.9.0 paginas con letra grande")
