-- Prueba de la 1.8.3 (23): el mapa, con lo que se usa.
--
-- Datos de Toxic: 10 aperturas del mapa de Alfa; solo tocó «cerrar» y dejó 15 botones sin tocar (16 a la vista).
-- Ahora la barra deja capas, «Llévame a…» y buscar, más «Más» (modo limpio, marcadores, seguirme, el mapa del juego y
-- el estilo) y las tres de la esquina (acercar, alejar, centrar): siete o menos. Nada se borra: cambió de lugar.
PRUEBA_AREA("1.8.3 el mapa, con lo que se usa")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local MM = NS_OF("Alfa_Mundo")
local V = MM and MM.Ventana

PASO("siete botones o menos a la vista", function()
  REVISA(V and V.Abrir and V.BotonesAVista, "el mapa no cuenta sus botones (V.BotonesAVista)")
  if not (V and V.BotonesAVista) then return end
  V.Abrir()
  TIEMPO(1)
  local n = V.BotonesAVista()
  print("botones a la vista: " .. n)
  REVISA(n >= 2 and n <= 7, "a la vista hay " .. n .. " botones (7 o menos)")
end)

PASO("lo que se movió sigue a un clic en «Más»", function()
  if not (V and V.Abrir) then return end
  local F = rawget(_G, "AlfaMundoMapa")
  REVISA(F and F.BAjustes, "«Más» no está en la barra del mapa")
  if F and F.BAjustes then
    F.BAjustes:Click()
    TIEMPO(0.5)
    local m = rawget(_G, "AlfaKitMenu")
    REVISA(m and m:IsShown(), "«Más» no abrió su menú")
    if m and m.Hide then m:Hide() end
  end
  local ok, err = pcall(function() MM.Capas.AlternarLimpio() end)
  REVISA(ok, "el modo limpio ya no funciona: " .. tostring(err))
  pcall(function() MM.Capas.AlternarLimpio() end)
end)

PASO("el ratón sigue siendo del jugador", function() if V and V.Cerrar then pcall(V.Cerrar) end TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
