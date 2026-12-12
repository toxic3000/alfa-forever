-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (10): las casillas de curación no se arman de un jalón al entrar.
--   1. En el cuadro en que entras, jugando solo, ninguna (eran 80: 53-61 ms en el juego de Toxic).
--   2. A los segundos, en el fondo, unas pocas por cuadro, y quedan todas: 40 y 5 por grupo de banda, cada una una vez.
--   3. En combate se espera; con la pelea acabada, sigue. Con Curación apagada, ninguna.
--   4. Si ya estás en grupo, las de tu gente salen al momento (las pide la cabecera del juego) y tienen sus clics.
PRUEBA_AREA("1.7.2 casillas")
JUGADOR_TOXIC()
local fmt = string.format
-- La cabecera de grupo del juego, en lo que aquí importa: con «startingIndex» en 1 - n arma n botones que aún no tiene,
-- y por cada uno avisa (initialConfigFunction -> alfaNuevoBoton).
local hechos, porCuadro, enUno = 0, {}, 0
do
  local crear = CreateFrame
  CreateFrame = function(tipo, nombre, padre, plantilla, ...)
    local h = crear(tipo, nombre, padre, plantilla, ...)
    if plantilla == "SecureGroupHeaderTemplate" then
      local poner = h.SetAttribute
      local mios = 0
      local function armar(n)
        while mios < n do
          mios = mios + 1
          hechos = hechos + 1
          porCuadro[NOW] = (porCuadro[NOW] or 0) + 1
          local b = crear("Button", nombre .. "UnitButton" .. mios, h, "SecureActionButtonTemplate")
          poner(h, "child" .. mios, b)
          if h.alfaNuevoBoton then h:alfaNuevoBoton(b:GetName()) end
        end
      end
      h.Gente = armar
      h.SetAttribute = function(self, k, v)
        poner(self, k, v)
        if k == "startingIndex" and type(v) == "number" and v < 1 and self:IsVisible() then armar(1 - v) end
      end
    end
    return h
  end
end
RegisterStateDriver, UnregisterStateDriver = function() end, function() end -- (como el juego: con ellas, un marco por grupo)
local pelea = false
InCombatLockdown = function() return pelea end
ENTRAR_FIEL({})
local N = AlfaNucleo
local Cu = NS_OF("Alfa_Curacion")
local function elMayor() local m = 0 for _, v in pairs(porCuadro) do m = math.max(m, v) end return m end
local function listas()
  local n, dos, sin = 0, {}, 0
  for _, b in ipairs(Cu.botones) do
    n = n + 1
    if dos[b] then REVISA(false, "una casilla se preparó dos veces") end
    dos[b] = true
    if not b.cuerpo then sin = sin + 1 end
  end
  return n, sin
end

PASO("en el cuadro de la entrada, ninguna", function()
  REVISA(Cu.cabecera ~= nil, "no hay cabecera de curación")
  REVISA(hechos == 0, fmt("al entrar se armaron %d casillas", hechos))
  CUADROS_JUEGO(6, 30)
  REVISA(hechos == 0, fmt("a los 7 s, jugando solo, ya iban %d", hechos))
end)

PASO("en el fondo, unas pocas por cuadro, esperando a que acabe la pelea", function()
  for _ = 1, 600 do CUADRO_JUEGO(1 / 60) if hechos >= 10 then break end end
  REVISA(hechos >= 10, "nunca empezaron: " .. hechos)
  pelea = true
  CUADROS_JUEGO(0.2, 60)
  local iban = hechos
  CUADROS_JUEGO(3, 60)
  REVISA(hechos == iban, "siguió armando casillas en plena pelea")
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  CUADROS_JUEGO(5, 60)
  local n, sin = listas()
  print(fmt("CASILLAS: %d en total, %d por cuadro como mucho", n, elMayor()))
  REVISA(n == 80 and sin == 0, fmt("quedaron %d casillas listas (%d sin cuerpo), y eran 80", n, sin))
  REVISA(elMayor() <= (Cu.CASILLAS or 2), fmt("un cuadro armó %d", elMayor()))
  REVISA(Cu.CasillasPendientes and Cu.CasillasPendientes() == 0, "dice que faltan")
  for _, h in ipairs(Cu.cabeceras) do REVISA(h:GetAttribute("startingIndex") == 1, "la cabecera quedó corrida: " .. tostring(h:GetAttribute("startingIndex"))) end
end)

PASO("cambiar un ajuste no las arma otra vez", function()
  N.PonerAjuste("curacion.ancho", 90)
  CUADROS_JUEGO(15, 30)
  local n = listas()
  REVISA(n == 80 and hechos == 80, fmt("%d listas, %d armadas", n, hechos))
end)

PASO("con alguien en tu grupo, la suya sale al momento", function()
  local cab = Cu.cabecera
  REVISA(cab.Gente ~= nil, "la cabecera no es la de la prueba")
  local antes = hechos
  cab.Gente(41) -- (uno más de los que había: como si llegara gente)
  REVISA(hechos == antes + 1, "no se armó la de quien llegó")
  local b = rawget(_G, "AlfaCuracionGrupoUnitButton41")
  REVISA(b and b.cuerpo and b.alfaListo, "la de quien llegó no quedó lista")
end)
PRUEBA_FIN()
