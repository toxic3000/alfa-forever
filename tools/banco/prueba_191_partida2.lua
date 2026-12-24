-- Prueba de la 1.9.1 (partida del 24/12, lo que reportó Toxic).
--  1. En Forever el botón de filtros del mapa va junto a la barra de navegación: los de Alfa, a su derecha, tapaban el
--     buscador del registro de misiones. Van dentro del mapa.
--  2. El tiempo de la poción («1:32») se salía de su cuadro de 28.
PRUEBA_AREA("1.9.1 partida del 24")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

PASO("1. los botones de Alfa en el mapa del juego no salen del mapa", function()
  local MJ = NS_OF("Alfa_Mundo").MapaJuego
  local W = WorldMapFrame
  W.ScrollContainer = W.ScrollContainer or CreateFrame("Frame", nil, W)
  W.NavBar = W.NavBar or CreateFrame("Frame", nil, W)
  local lupa = CreateFrame("Button", nil, W)
  W.WorldMapTrackingOptionsButton = lupa
  lupa:SetPoint("LEFT", W.NavBar, "RIGHT", 10, -2) -- (Blizzard_WorldMap/Camelot)
  MJ.CrearBarra()
  MJ.ColocarBarra()
  local barra = rawget(_G, "AlfaMundoBotonesMapa")
  REVISA(barra, "no hay barra")
  local p, de, rp = barra:GetPoint(1)
  REVISA(de == W.ScrollContainer and p == "TOPRIGHT" and rp == "TOPRIGHT", "la barra cuelga de otro lado: " .. tostring(p) .. " " .. tostring(rp))
  -- con la lupa dentro del mapa (diseño principal), a su izquierda, como siempre
  lupa:ClearAllPoints()
  lupa:SetPoint("TOPRIGHT", W.ScrollContainer, "TOPRIGHT", -4, -2)
  MJ.ColocarBarra()
  local p2, de2, rp2 = barra:GetPoint(1)
  REVISA(de2 == lupa and p2 == "RIGHT" and rp2 == "LEFT", "con la lupa dentro, la barra va a su izquierda")
end)

PASO("2. el número de la recarga cabe en su cuadro", function()
  for _, lado in ipairs({ 24, 28, 36 }) do
    local tam, umbral
    local fs = { SetFont = function(_, _, t) tam = t return true end }
    local cd = { GetCountdownFontString = function() return fs end, SetCountdownAbbrevThreshold = function(_, s) umbral = s end }
    K.LetraRecarga(cd, lado)
    REVISA(tam and tam * 0.62 * 3 <= lado, "con " .. lado .. " la letra es de " .. tostring(tam))
    REVISA(umbral == 0, "más de un minuto va corto, sin «1:32»")
  end
  K.LetraRecarga(nil, 24) -- (sin Cooldown no truena)
  K.LetraRecarga({}, 24)
end)
PRUEBA_FIN()
