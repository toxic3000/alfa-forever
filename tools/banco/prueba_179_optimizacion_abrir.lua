-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejora 20): abrir Alfa al instante.
--
-- En el juego, abrir o tocar la ventana dio 5 tirones de 32-60 ms (1.7.6 a 1.7.8) y ninguno dijo de qué: lo que corre
-- fuera del armado por partes (el armazón, mostrar la ventana, la barra, el pie, el índice del buscador, los avisos de
-- la página) no lo medía nadie. Aquí:
--   1. con un clic, lo que no se ve al abrir (los avisos de la página y el índice del buscador) va al cuadro siguiente;
--   2. cada fase lenta se dice como causa («ventana de Alfa ...»), y el cuadro del clic no pasa de 25 ms;
--   3. si al abrir ya se gastó el tope de la página, la página empieza en el cuadro siguiente;
--   4. el buscador nunca lee un índice a medias: si buscas antes del cuadro siguiente, lo junta primero.
-- El reloj no es el de la máquina: cada marco que se crea cuesta siempre lo mismo (como en prueba_172_paginas).
PRUEBA_AREA("1.7.9 optimizacion, abrir Alfa")
local fmt = string.format
local gasto = 0
debugprofilestop = function() return gasto end
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end -- (como en el juego: la pila de verdad)
JUGADOR_TOXIC()
-- (el perfilador del juego, para que las medidas vigilen los cuadros como en el juego)
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
C_AddOnProfiler = { IsEnabled = function() return true end, GetOverallMetric = function() return 1 end, GetAddOnMetric = function() return 0 end }
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 60)
local cf = CreateFrame
CreateFrame = function(...) gasto = gasto + 0.12 return cf(...) end
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local N = AlfaNucleo
local B = AlfaBase
AlfaNucleo.PonerAjuste("bienvenida.modo", "completo")

-- Las causas que llegan a las medidas (lo que dice el tirón en /alfa rendimiento)
local causas = {}
local causa0 = N.Medidas.Causa
N.Medidas.Causa = function(que, ms)
  causas[#causas + 1] = { tostring(que), ms }
  return causa0(que, ms)
end
-- Quien recibe la página es lento (PrimeraVez, Uso: 18 ms en el juego)
local avisos = {}
N.Escuchar("ALFA_PAGINA", function(clave)
  avisos[#avisos + 1] = { clave, gasto }
  gasto = gasto + 18
end)

local function abrirConClic(pagina)
  local g0 = gasto
  causas, avisos = {}, {}
  B.Emitir("SHOW_OPTIONS", pagina, true)
  return gasto - g0
end
local function hasta(fn, n)
  for _ = 1, n or 120 do
    if fn() then return true end
    CUADROS_JUEGO(1 / 60, 60)
  end
  return fn()
end
local function hay(texto)
  for _, c in ipairs(causas) do if c[1]:find(texto, 1, true) then return c end end
  return nil
end

PASO("20: con un clic, los avisos de la página van al cuadro siguiente y dicen su causa", function()
  local ms = abrirConClic("inicio")
  print(fmt("MEDIDA abrir Alfa (primera vez): %.1f ms en el cuadro del clic", ms))
  REVISA(#avisos == 0, "los avisos de la página corrieron en el cuadro del clic (18 ms de más al abrir)")
  REVISA(ms <= 25, fmt("abrir Alfa con un clic tardó %.1f ms en un cuadro (tope 25)", ms))
  hasta(function() return #avisos > 0 and not O.ArmandoPagina() end)
  REVISA(#avisos == 1 and avisos[1][1] == "inicio", "la página no recibió su aviso después: " .. #avisos)
  local c = hay("avisos de la página")
  REVISA(c ~= nil and c[1]:find("ventana de Alfa", 1, true) and c[1]:find("inicio", 1, true),
    "los avisos lentos de la página no salen como causa del tirón: " .. tostring(c and c[1]))
  for _, x in ipairs(O.fases or {}) do print(fmt("  fase %s %.1f ms (%s)", tostring(x[1]), x[2] or 0, tostring(x[3]))) end
end)

PASO("20: cambiar de página con un clic, igual", function()
  local g0 = gasto
  causas, avisos = {}, {}
  O.Select("bolsas", nil, true)
  local ms = gasto - g0
  REVISA(#avisos == 0, "al cambiar de página, sus avisos corrieron en el cuadro del clic")
  hasta(function() return #avisos > 0 and not O.ArmandoPagina() end)
  REVISA(#avisos == 1 and avisos[1][1] == "bolsas", "la página nueva no recibió su aviso")
  print(fmt("MEDIDA cambiar a Bolsas: %.1f ms en el cuadro del clic", ms))
end)

PASO("20: dos clics seguidos: solo avisa la página que se queda", function()
  causas, avisos = {}, {}
  O.Select("combate", nil, true)
  O.Select("pesca", nil, true)
  hasta(function() return not O.ArmandoPagina() and #avisos > 0 end)
  CUADROS_JUEGO(0.2, 60)
  local claves = {}
  for _, a in ipairs(avisos) do claves[#claves + 1] = a[1] end
  REVISA(#avisos == 1 and avisos[1][1] == "pesca", "una página que dejaste al instante también avisó: " .. table.concat(claves, ", "))
end)

PASO("20: una fase lenta al abrir dice su causa, y la página espera al cuadro siguiente", function()
  local W = rawget(_G, "AlfaOptions")
  if W then W:Hide() end
  CUADROS_JUEGO(0.2, 60)
  -- (algo pesado al mostrar la ventana: 14 ms, más que el tope de la página)
  local enganche = function() gasto = gasto + 14 end
  W:HookScript("OnShow", function() if enganche then enganche() end end)
  local antes = O.view
  local ms = abrirConClic("mundo")
  enganche = nil
  local c = hay("mostrar la ventana")
  REVISA(c ~= nil and c[1]:find("ventana de Alfa", 1, true), "mostrar la ventana lento no salió como causa")
  print(fmt("MEDIDA abrir con 14 ms al mostrar la ventana: %.1f ms en el cuadro del clic", ms))
  REVISA(ms <= 14 + 4, fmt("la página se armó en el mismo cuadro aunque ya se habían gastado 14 ms: %.1f ms", ms))
  REVISA(O.ArmandoPagina(), "la página no esperó al cuadro siguiente")
  hasta(function() return not O.ArmandoPagina() and O.page and O.page.key == "mundo" end)
  REVISA(O.page and O.page.key == "mundo" and O.view and O.view:IsShown(), "la página no quedó a la vista")
  REVISA(O.view ~= antes, "no se mostró la página pedida")
end)

PASO("20: el buscador no lee un índice a medias", function()
  local W = rawget(_G, "AlfaOptions")
  W:Hide()
  CUADROS_JUEGO(0.2, 60)
  B.Emitir("SHOW_OPTIONS", "pesca", true)
  -- (sin dejar pasar un cuadro: buscar ya)
  local filas = O.FilasKit and O.FilasKit("pesca")
  REVISA(type(filas) == "table" and #filas > 0, "buscar justo después de abrir no encontró las filas de la página")
  hasta(function() return not O.ArmandoPagina() end)
  local ok = pcall(O.Search, "pesca")
  REVISA(ok, "buscar justo después de abrir falló")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
