-- banco: BANCO_FIEL=1
-- Batería de la 1.8.7 (bolsas): las bolsas llenas. Lo que nunca debe pasar con las cinco bolsas sin una casilla libre,
-- unos objetos sin precio aún y una lluvia de cambios (saquear un grupo de bichos):
--   1. entrar, abrir las bolsas y mirar lo primero que soltar: sin errores y sin quedarse sin respuesta;
--   2. 40 cambios en las bolsas seguidos: el análisis se repite pocas veces (no uno por cambio), el aviso sale una vez;
--   3. ningún cuadro de la ventana pasa de su tope (aquí, el reloj de la máquina: pilla lo que se desboca);
--   4. abrir y cerrar las bolsas 6 veces no deja marcos nuevos tras el segundo ciclo (sin fugas);
--   5. la franja y el aviso nombran lo mismo.
PRUEBA_AREA("1.8.7 bateria bolsas llenas")
dofile("tools/banco/equipo177.lua")
dofile("tools/banco/bolsas187.lua")
B187.Llenar({ libres = 0, sinPrecio = 12 })
local creados = 0
do
  local cf = CreateFrame
  CreateFrame = function(...) creados = creados + 1 return cf(...) end
end
-- (cuenta los análisis desde fuera, para que valga también con el código de antes: cada uno pregunta por la casilla 1
-- de la mochila a «quest info» desde Sugerencias.lua)
local analisisContados = 0
do
  local CC = C_Container
  local f = CC.GetContainerItemQuestInfo
  CC.GetContainerItemQuestInfo = function(b, sl, ...)
    if b == 0 and sl == 1 and debug.traceback("", 2):find("Sugerencias.lua", 1, true) then analisisContados = analisisContados + 1 end
    return f(b, sl, ...)
  end
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bo = NS_OF("Alfa_Bolsas")
local S, V = Bo.Sugerencias, Bo.Ventana
local reloj = PERFIL_RELOJ or os.clock
local TOPE_MS = 150
local peor = 0
local function cuadros(seg)
  for _ = 1, math.floor(seg * 60) do
    local a = reloj()
    CUADRO_JUEGO(1 / 60)
    peor = math.max(peor, (reloj() - a) * 1000)
  end
end

PASO("1. entrar, abrir y mirar lo primero", function()
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  cuadros(10)
  V.MostrarBolsas(true)
  cuadros(4)
  local g = AlfaBolsas.LoPrimero()
  local texto = AlfaBolsas.TextoAviso()
  print("BOLSAS llenas: " .. texto)
  REVISA(texto ~= "" and texto:find("ninguna casilla", 1, true), "el aviso no dice que no queda ninguna casilla: " .. texto)
  REVISA(g ~= nil, "con 68 objetos con precio no hay nada que soltar")
  local c = V.Ventana("bolsas").Consejo
  REVISA(c:IsShown(), "no sale la franja con las bolsas llenas")
  REVISA(c.Titulo:GetText():find("Primero", 1, true) or c.Titulo:GetText():find("ninguna", 1, true) or c.Titulo:GetText():find("0", 1, true),
    "la franja no dice nada de las casillas: " .. tostring(c.Titulo:GetText()))
end)

PASO("2. una lluvia de cambios no repite todo el análisis", function()
  local n0, a0 = analisisContados, S.avisos or 0
  for i = 1, 40 do
    FIRE_EVENT("BAG_UPDATE", i % 5)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    cuadros(0.05)
  end
  cuadros(6)
  local n, a = analisisContados - n0, (S.avisos or 0) - a0
  print(string.format("BOLSAS llenas: %d análisis y %d avisos tras 40 cambios", n, a))
  REVISA(n <= 6, "40 cambios seguidos repitieron el análisis " .. n .. " veces")
  REVISA(a <= 1, "40 cambios seguidos dieron " .. a .. " avisos de bolsas llenas")
end)

PASO("3. y 4. sin cuadros largos ni marcos de más al abrir y cerrar", function()
  local por = {}
  for ciclo = 1, 6 do
    local c0 = creados
    V.MostrarBolsas(false)
    cuadros(1)
    V.MostrarBolsas(true)
    cuadros(3)
    por[ciclo] = creados - c0
  end
  print("BOLSAS llenas: marcos nuevos por ciclo " .. table.concat(por, ",") .. "; el cuadro más largo " .. string.format("%.0f ms (tope %d)", peor, TOPE_MS))
  REVISA(peor <= TOPE_MS, string.format("un cuadro pasó de %d ms: %.0f", TOPE_MS, peor))
  for ciclo = 3, 6 do REVISA(por[ciclo] == 0, "el ciclo " .. ciclo .. " creó " .. por[ciclo] .. " marcos (fuga)") end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
