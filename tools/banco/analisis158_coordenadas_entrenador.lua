-- banco: BANCO_FIEL=1
-- Análisis 1.5.8 (coordenadas): «entrenar» (el paso T de las guías de nivel) manda al instructor de clase
-- más cercano SIN mirar su bando (src/Alfa_Rutas/MotorPasos.lua, deEntrenador: solo e.clase y e.tipo).
-- Un guerrero de la Alianza parado en cada maestro de vuelo de la Alianza: a quién lo manda la flecha.
-- Solo mide e imprime (no es prueba de tools/prueba.py). Datos de verdad: Alfa_Datos y Alfa_Viajes.
-- Corre: ALFA_DIST=dist158-coordenadas python -I tools/escena.py analisis158_coordenadas_entrenador.lua
PRUEBA_AREA("analisis 1.5.8 coordenadas: instructor de clase del otro bando")

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
UnitLevel = function() return 35 end
PRUEBA_ENTRAR()

local N = AlfaNucleo
local AD = AlfaDatos
local V = N.Viaje
local Ru = NS_OF("Alfa_Rutas")
local GP = Ru.GuiaP
local format, sqrt = string.format, math.sqrt
REVISA(AD and AD.Cargar and AD.Cargar() ~= false, "no cargó Alfa_Datos")
if V and V.Cargar then V.Cargar() end

-- Maestros de vuelo de la Alianza (Alfa_Viajes/Nodos.lua, de la Alianza o de los dos) donde un
-- guerrero de la Alianza suele estar.
local DESDE = {
  { "Ventormenta (2)", 0, -8840.6, 489.7 },
  { "Lago Lordamere / Villa del Lago (5)", 0, -9429.1, -2231.4 },
  { "Costasur (14)", 0, -711.5, -515.5 },
  { "Menethil (7)", 0, -3792.3, -783.3 },
  { "Astranaar (28)", 1, 2827.3, -289.2 },
  { "Punta de Nijel (37)", 1, 139.2, 1325.8 },
  { "Theramore (32)", 1, -3825.4, -4516.6 },
  { "Trinquete (80)", 1, -894.6, -3773.0 },
  { "Gadgetzan (39)", 1, -7048.9, -3780.4 },
}
local LADO = { A = "Alianza", H = "Horda" }
local malos = 0
for _, d in ipairs(DESDE) do
  local nombre, c, wx, wy = d[1], d[2], d[3], d[4]
  if FIEL_POSICION then FIEL_POSICION(c, wx, wy) end -- (V.Estimar mide desde el jugador)
  if N.Cliente.OlvidarPosicion then N.Cliente.OlvidarPosicion() end
  if GP.OlvidarEntrenadores then GP.OlvidarEntrenadores() end
  if GP.OlvidarLugares then GP.OlvidarLugares() end
  local p = GP.Lugar({ tipo = "entrenar" }, c, wx, wy)
  if p and p.pnj then
    local i = AD.Info(p.pnj)
    local lado = i and i.lado
    local yd = sqrt((p.wx - wx) ^ 2 + (p.wy - wy) ^ 2)
    if lado == "H" then malos = malos + 1 end
    print(format("MIDE desde %-36s -> instructor %5d (%s) a %5.0f yd en recta%s", nombre, p.pnj,
      LADO[lado] or "de los dos", yd, lado == "H" and "   <-- DEL OTRO BANDO" or ""))
  else
    print(format("MIDE desde %-36s -> sin instructor", nombre))
  end
end
print(format("MIDE %d de %d lugares de la Alianza mandan a un guerrero de la Alianza con un instructor de la Horda", malos, #DESDE))
