-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (1): la tanda en Mis misiones, donde estaba «Misiones cerca».
--
-- La tanda de la 1.9.3 solo se veía en «Para ti». Ahora, sin nada listo, la línea de arriba de Mis misiones es ella: ya
-- pensada, con «Empezar la tanda»; si no, «Armar mi tanda». «Entregar lo listo» va primero. Antes: «Misiones cerca».
--   M1  recién entras, sin datos leídos: «Armar mi tanda»; abrir no piensa la tanda ni lee los datos, y ningún cuadro pasa de 16 ms
--   M2  un clic: se arma y se empieza sola; mientras, lo dice
--   M3  en marcha dice en qué parada vas, sin otra oferta igual
--   M4  ya pensada, sale con su zona, su experiencia y su tiempo, y el riesgo en su globo
--   M5  con algo listo, «Entregar lo listo» primero y la tanda debajo (1.9.5); «Misiones cerca» siempre una sola vez
--   M6  en el nivel más alto o adentro, «Misiones cerca» como antes
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.4 tanda en Mis misiones")
local T = R170
T.Poner({ { 691, false }, { 642, false } })
-- (sin leer los datos: R170.Entrar los carga; aquí se quiere ver que abrir no los lee)
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
T.N, T.K, T.Ru = N, N.Kit, Ru
if N.Entrando then N.Entrando = function() return false end end
T.Ir(1417, 0.506, 0.450)
local Pt, Td = Ru.ParaTi, Ru.Tanda
local ui
local function linea() return ui.linea:IsShown() and tostring(ui.linea.Texto:GetText()) or nil end
local function boton() return ui.linea:IsShown() and ui.linea.Boton:IsShown() and tostring(ui.linea.Boton.Texto:GetText()) or nil end
local function cuantasCerca()
  local n = boton() == "Misiones cerca" and 1 or 0
  for _, o in ipairs(Ru.OpcionesPagina()) do if o.titulo == "Misiones cerca" then n = n + 1 end end
  return n
end

PASO("M1: abrir no piensa ni lee", function()
  local armo, cargo = 0, 0
  local armar, cargar = Td.Armar, Ru.BD.Cargar
  Td.Armar = function(...) armo = armo + 1 return armar(...) end
  -- (como recién entras: los datos del mundo sin leer; leerlos aparte, en su tarea, sí se vale)
  local pila, listo = {}, Ru.BD.Listo
  Ru.BD.Listo = function() return false end
  Ru.BD.Cargar = function(...)
    local de = debug.traceback()
    if de:find("Pagina.lua", 1, true) then cargo = cargo + 1 pila[#pila + 1] = de end
    return cargar(...)
  end
  N.Emitir("SHOW_OPTIONS", "rutas")
  local _, peor = T.Cuadros(function() ui = Ru.PaginaUI return ui and ui.linea and ui.linea:IsShown() end, 5, 60)
  Ru.BD.Listo = listo
  REVISA(cargo == 0, "abrir la página leyó los datos del mundo: " .. tostring(pila[1]))
  REVISA(armo == 0, "abrir la página pensó la tanda")
  print(string.format("MEDIDA abrir Mis misiones: el cuadro más largo, %.1f ms", peor))
  REVISA(peor < 16, "un cuadro de " .. peor .. " ms al abrir")
  REVISA(boton() == "Armar mi tanda", "no ofrece armar la tanda: " .. tostring(boton()))
  REVISA(cuantasCerca() == 1, "«Misiones cerca» sale " .. cuantasCerca() .. " veces")
  Td.Armar, Ru.BD.Cargar = armar, cargar
end)
if not (ui and ui.linea) then PRUEBA_FIN() return end

PASO("M2: un clic la arma y la empieza", function()
  ui.linea.Boton:Click("LeftButton")
  T.Cuadros(function() return linea() == "Armando tu tanda…" end, 5, 30)
  REVISA(linea() == "Armando tu tanda…" and not boton(), "mientras se arma no lo dice: " .. tostring(linea()) .. " / " .. tostring(boton()))
  T.Cuadros(function() return Ru.Hacer._.ruta() ~= nil end, 120, 30)
  local r = Ru.Hacer._.ruta()
  REVISA(r and r.tanda, "el clic no la empezó")
end)

PASO("M3: en marcha dice la parada", function()
  N.Emitir("SHOW_OPTIONS", "rutas")
  T.Cuadros(nil, 3, 30)
  REVISA(tostring(linea()):find("Tu tanda va en marcha: parada 1 de", 1, true), "no dice dónde vas: " .. tostring(linea()))
  REVISA(not boton(), "en marcha ofrece " .. tostring(boton()))
  Ru.Hacer.Terminar(true)
end)

PASO("M4: ya pensada, un renglón con todo y su botón", function()
  T.Cuadros(function() return Td.Hecha() ~= nil and boton() == "Empezar la tanda" end, 120, 30)
  local res = Td.Hecha()
  if not REVISA(res and res.pasos, "con «Para ti» al día no se pensó en el fondo") then return end
  local a = Ru.AccionPagina()
  print("   " .. tostring(linea()))
  for _, algo in ipairs({ Ru.Zona(res.mapa), Ru.Miles(res.xp), Ru.Minutos(res.seg), tostring(res.n) }) do
    REVISA(a.titulo:find(algo, 1, true), "no dice " .. algo .. ": " .. a.titulo)
  end
  REVISA(a.texto:find("Te arriesgas a", 1, true) or a.texto:find("Sin élites", 1, true), "el globo no dice el riesgo")
  REVISA(boton() == "Empezar la tanda", "sin botón para empezarla: " .. tostring(boton()))
  REVISA(cuantasCerca() == 1, "«Misiones cerca» sale " .. cuantasCerca() .. " veces")
  ui.linea.Boton:Click("LeftButton")
  T.Cuadros(function() return Ru.Hacer._.ruta() ~= nil end, 20, 30)
  REVISA(Ru.Hacer._.ruta() and Ru.Hacer._.ruta().tanda, "el clic no la empezó")
  Ru.Hacer.Terminar(true)
end)

PASO("M5: lo listo va primero", function()
  T.Poner({ { 322, true }, { 691, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE")
  N.Emitir("SHOW_OPTIONS", "rutas") -- (empezar una ruta cierra la ventana)
  T.Cuadros(function() return ui.barra:IsShown() end, 10, 30)
  local a = Ru.AccionPagina()
  REVISA(a.titulo:find("lista para entregar", 1, true) and a.accion.texto == "Entregar lo listo", "con una lista no va primero entregarla: " .. a.titulo .. " / " .. a.accion.texto)
  -- (1.9.5: la tanda y su rato ya no se esconden por tener algo listo: van en su línea, debajo de esa tarjeta)
  REVISA(ui.barra:IsShown() and ui.linea:IsShown() and ui.linea.Rato:IsShown(), "con una lista se pierde la línea de la tanda")
  REVISA(cuantasCerca() == 1, "«Misiones cerca» sale " .. cuantasCerca() .. " veces")
end)

PASO("M6: nivel más alto o adentro: «Misiones cerca»", function()
  T.Poner({ { 691, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  local aqui = Ru.Aqui
  Ru.Aqui = function() return nil end
  REVISA(Ru.AccionPagina().accion.texto == "Misiones cerca" and cuantasCerca() <= 2, "adentro ofrece una tanda que no puede armar")
  Ru.Aqui = aqui
  T.nivel = Ru.XP.Max()
  REVISA(Ru.AccionPagina().accion.texto == "Misiones cerca", "en el nivel más alto ofrece una tanda")
  T.nivel = 37
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
