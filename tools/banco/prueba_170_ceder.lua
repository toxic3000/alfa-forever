-- Prueba de la 1.7.0: lo de fondo cede a la ventana que el jugador abrió.
-- banco: BANCO_FIEL=1
--
-- Lo que salió (al cerrar el botín, docs/notas-1.7.0/ceder.md): prueba_156_datos (R2) fallaba a ratos
-- («la lista de objetos tardó 47-52 cuadros», tope 45) con la 1.6.1 publicada igual que con la 1.6.2: no era
-- un commit. Medido por quién gasta el cuadro de fondo (analisis170_tarea.lua): con el mapa CERRADO, los
-- índices que el mapa se arma «en un rato libre» (raros y peligros, servicios) seguían ~2 ms de cada cuadro
-- de 8 mientras la Enciclopedia armaba la lista que el jugador estaba esperando.
-- Ahora la Enciclopedia abierta lo dice (N.Tarea.Urgente) y lo de un rato libre espera (N.Tarea.Cede).
PRUEBA_AREA("1.7.0 lo de fondo cede")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")
local MU = NS_OF("Alfa_Mundo")
local Pe, Sv = MU and MU.Peligros, MU and MU.Servicios
local T = N.Tarea

-- Cuántos pedazos de N.Tarea abrió cada índice del mapa (por el archivo que llama a T.Abrir).
local pedazos = { Peligros = 0, Servicios = 0 }
local abrir = T.Abrir
T.Abrir = function(...)
  for nivel = 2, 4 do
    local i = debug.getinfo(nivel, "S")
    local s = i and (i.short_src or i.source) or ""
    if s:find("Peligros.lua", 1, true) then pedazos.Peligros = pedazos.Peligros + 1 break end
    if s:find("Servicios.lua", 1, true) then pedazos.Servicios = pedazos.Servicios + 1 break end
  end
  return abrir(...)
end
local function cuadro() RUN_TIMERS(1) RATON_ADELANTAR(0.05, 0.05, true) end

local listo = REVISA(T.Urgente and T.Cede, "N.Tarea no sabe de lo urgente (N.Tarea.Urgente / N.Tarea.Cede)")
  and REVISA(Pe and Pe.Indexar and Sv and Sv.Indexar and E and E.Cat, "faltan los índices del mapa o la Enciclopedia")
if not listo then PRUEBA_FIN() return end

PASO("con el mapa cerrado, los índices de un rato libre avanzan", function()
  AD.Cargar()
  if AD.CargarObjetos then AD.CargarObjetos() end
  if WorldMapFrame and WorldMapFrame:IsShown() then WorldMapFrame:Hide() end -- (como el juego al entrar)
  REVISA(not (MU.MapaAbierto and MU.MapaAbierto()), "el mapa está abierto en el banco")
  Pe.Olvidar()
  Sv.Olvidar()
  Pe.Indexar(nil, true)
  Sv.Indexar(nil, true)
  for _ = 1, 4 do cuadro() end
  REVISA(pedazos.Peligros > 0 and pedazos.Servicios > 0, "los índices de un rato libre no avanzan solos (Peligros "
    .. pedazos.Peligros .. ", Servicios " .. pedazos.Servicios .. ")")
  REVISA(not Pe.Listo(), "el índice de raros se armó en 4 cuadros: la prueba no ve nada")
end)

PASO("abrir la Enciclopedia: mientras arma su lista, ellos esperan", function()
  SlashCmdList.ALFA("enciclopedia")
  cuadro() -- (en el primer cuadro aún no lo sabe nadie)
  local antes = { Peligros = pedazos.Peligros, Servicios = pedazos.Servicios }
  local n, lista = 0, nil
  for i = 1, 300 do
    cuadro()
    n = i
    if not lista and E.Cat.Listo("objeto") then lista = i end
    if next(E.tareas) == nil then break end
  end
  local p, s = pedazos.Peligros - antes.Peligros, pedazos.Servicios - antes.Servicios
  print(string.format("MEDIDA CEDER: lista de objetos en el cuadro %s; Enciclopedia lista en %d; mientras, Peligros %d y Servicios %d pedazos",
    tostring(lista), n, p, s))
  REVISA(lista ~= nil, "la lista de objetos no salió")
  REVISA(p == 0 and s == 0, string.format("con la Enciclopedia armándose, los índices de un rato libre gastaron %d + %d pedazos del cuadro", p, s))
  REVISA(T.Cede() == true, "la Enciclopedia abierta no dice que es urgente")
end)

PASO("al terminar la Enciclopedia, los índices siguen solos y acaban", function()
  local antes = pedazos.Peligros
  local n = 0
  for i = 1, 900 do
    cuadro()
    n = i
    if Pe.Listo() then break end
  end
  REVISA(pedazos.Peligros > antes, "el índice de raros no volvió a avanzar")
  REVISA(Pe.Listo(), "el índice de raros nunca terminó (" .. n .. " cuadros)")
  -- 1.7.4: «para siempre», no «en este cuadro». Con la PC llena, una ventana que aún se arma pide lo urgente en el
  -- mismo cuadro en que el índice acabó (fallaba 1-2 de 20 veces, igual con la 1.7.3): vale URGENTE_CUADROS cuadros
  -- y se suelta; lo que no se suelta en 10 cuadros sí es el error.
  local cede, quien = T.Cede()
  local espera = 0
  while cede and espera < 10 do
    cuadro()
    espera = espera + 1
    cede = T.Cede()
  end
  if espera > 0 then
    print(string.format("MEDIDA CEDER: al acabar, %s seguía urgente; %s %d cuadros", tostring(quien),
      cede and "no se soltó en" or "se soltó en", espera))
  end
  REVISA(not cede, "algo se quedó urgente para siempre (" .. tostring(quien) .. "): lo de fondo nunca vuelve")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
