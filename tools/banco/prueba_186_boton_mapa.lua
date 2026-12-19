-- Prueba de la 1.8.6 (mapa, M6): menos botones en el mapa del juego.
--
-- Junto a la lupa del mapa del juego había tres botones: el ícono de capas, «Limpiar mapa» y «Mapa de Alfa». En las
-- sesiones de Toxic (el mapa del juego, abierto 5 veces) no tocó ninguno, y el ícono de capas repetía el menú de la
-- lupa («Capas de Alfa», con las mismas capas) y el panel del mapa de Alfa. Ahora quedan dos; las capas siguen en la
-- lupa. Falla con la 1.8.5 (la barra trae barra.Capas y «juego · capas» en el uso).
PRUEBA_AREA("1.8.6 mapa: botones del mapa del juego")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local MJ = Mu.MapaJuego

PASO("la barra del mapa del juego: solo «Limpiar mapa» y «Mapa de Alfa»", function()
  WorldMapFrame:SetSize(1000, 680)
  WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  WorldMapFrame:Show()
  MJ.CrearBarra()
  local barra = rawget(_G, "AlfaMundoBotonesMapa")
  if not REVISA(barra and barra.Limpio and barra.Abrir, "no está la barra del mapa del juego") then return end
  local botones = 0
  for _, h in ipairs({ barra:GetChildren() }) do
    if h.Click and h.alfaUso then botones = botones + 1 end
  end
  print("PRUEBA: botones con uso en la barra: " .. botones)
  REVISA(barra.Capas == nil, "sigue el ícono de capas en la barra")
  REVISA(botones == 2, "la barra no tiene 2 botones: " .. botones)
  REVISA(barra.Limpio.alfaUso == "juego · limpio" and barra.Abrir.alfaUso == "juego · alfa", "los botones no cuentan su uso")
  -- cabe: sus dos botones dentro de la barra, sin sobrar ni faltar
  MJ.PintarLimpio()
  local ancho = barra:GetWidth()
  local suma = 2 + barra.Limpio:AnchoNatural() + 4 + barra.Abrir:GetWidth() + 3
  REVISA(math.abs(ancho - suma) < 1, "la barra no mide lo que sus botones: " .. ancho .. " / " .. suma)
  local l1, _, w1 = barra.Limpio:GetRect()
  local bl, _, bw = barra:GetRect()
  if l1 and bl then REVISA(l1 >= bl - 0.5, "«Limpiar mapa» se sale de la barra por la izquierda") end
end)

PASO("el menú de la lupa conserva las capas y el mapa de Alfa", function()
  local hechos = {}
  local function menu()
    local m = {}
    function m:CreateButton(t) hechos[#hechos + 1] = t return menu() end
    function m:CreateCheckbox(t) hechos[#hechos + 1] = t return { SetEnabled = function() end } end
    function m:CreateDivider() end
    function m:CreateTitle(t) end
    return m
  end
  MJ.Menu(nil, menu())
  local tiene = {}
  for _, t in ipairs(hechos) do tiene[t] = true end
  REVISA(tiene["Capas de Alfa"] and tiene["Mapa de Alfa"] and tiene["Modo limpio"], "la lupa perdió capas, modo limpio o el mapa de Alfa")
end)

PASO("el uso: ya no hay «Capas de Alfa en el mapa del juego» entre los botones contados", function()
  local hay = false
  for _, x in ipairs(Mu.Ventana.USO_CLAVES or {}) do if x[1] == "juego · capas" then hay = true end end
  REVISA(Mu.Ventana.USO_CLAVES and #Mu.Ventana.USO_CLAVES > 0, "no hay lista de botones contados")
  REVISA(not hay, "el uso sigue contando el ícono de capas que ya no existe")
end)

PRUEBA_FIN("1.8.6 mapa: botones del mapa del juego")
