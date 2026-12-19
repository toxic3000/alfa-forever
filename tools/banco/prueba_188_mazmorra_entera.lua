-- banco: BANCO_FIEL=1
-- banco: BANCO_COMPARA_SECRETOS=1
-- banco: BANCO_AVISOS_REPETIDOS=1
-- Prueba de la 1.8.8 (batería, mazmorras): UNA MAZMORRA ENTERA con secretos.
--
-- prueba_178_dia_mazmorra juega 30 peleas sueltas; aquí se juega una vuelta como la del juego, jefe por jefe, en una
-- mazmorra de Forever (El Salón de Señores Feudales: el juego da en secreto los nombres, los globos y el texto del botín):
--   entrar, el mapa, enemigos comunes, CADA jefe (el 2.º con un wipe antes de vencerlo), tu muerte en un jefe, el
--   botín con su texto en secreto, la tarjeta del final y salir.
-- Revisa: 0 errores (con BANCO_COMPARA_SECRETOS, comparar un secreto truena como en el juego), 0 bloqueos, ningún
-- aviso repetido, el ratón libre, y que la vuelta cuente cada jefe (Vu.Cuenta) y se cierre completa.
-- (tools/prueba.py la corre también con BANCO_SECRETOS=azar y BANCO_PELEA=azar.)
PRUEBA_AREA("1.8.8 una mazmorra entera con secretos")
BANCO_MOMENTOS = true
JUGADOR({ nivel = 37, clase = "WARRIOR", bando = "Alianza", raza = "Enano" })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local Mz = NS_OF("Alfa_Mazmorras")
local D, Vu, Md = Mz.D, Mz.Vuelta, Mz.MapaDentro
local fmt = string.format
local MAPA = 3065

local m, key
local avisos = 0
N.Escuchar("ALFA_AVISO", function() avisos = avisos + 1 end)

local function rato(i)
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate" .. (i % 5 + 1))
  FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
  if GameTooltip and GameTooltip.SetUnit then pcall(GameTooltip.SetUnit, GameTooltip, "mouseover") end
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
end
local function botin(secreto)
  local texto = "Recibes botín: |cffffffff|Hitem:5523::::::::|h[Objeto 5523]|h|r."
  FIRE_EVENT("CHAT_MSG_LOOT", secreto and SECRETO(texto) or texto, "", "", "", "")
  FIRE_EVENT("BAG_UPDATE_DELAYED")
end

PASO("entrar a la mazmorra de Forever", function()
  m = FIEL_MAZMORRA(MAPA, { nombre = "El Salón de Señores Feudales", enemigo = "Señor feudal" })
  TIEMPO(4)
  key = D.MazmorraActual()
  REVISA(key, "no sabe en qué mazmorra estás")
  REVISA(#m.jefes >= 2, "la mazmorra no trae jefes en el juego: " .. #m.jefes)
end)
if not m then PRUEBA_FIN() return end

PASO("el mapa dentro, con globos secretos", function()
  Md.Abrir()
  TIEMPO(2)
  REVISA(Md.Visible(), "dentro de la mazmorra el mapa de Alfa no abre")
  for i = 1, 4 do rato(i) end
  if Md.Visible() then Md.Ventana():Cerrar() end
  TIEMPO(1)
  REVISA(#m.secreta.lineas > 0, "nadie le pidió al juego un globo en secreto: la escena no prueba el camino del error")
end)

PASO("cada jefe: enemigos comunes, el jefe, botín; el 2.º con wipe; caes en el 3.º", function()
  for i = 1, #m.jefes do
    for p = 1, 2 do
      rato(p)
      m.Pelea(15, { paso = 0.5 })
      botin(p == 2)
      RATON_ADELANTAR(4, 0.5)
    end
    if i == 2 then
      m.Pelea(25, { jefe = i, exito = false, paso = 0.5 })
      RATON_ADELANTAR(5, 0.5)
    end
    if i == 3 or #m.jefes < 3 and i == #m.jefes then
      FIRE_EVENT("PLAYER_REGEN_DISABLED")
      FIRE_EVENT("PLAYER_DEAD")
      TIEMPO(4)
      FIRE_EVENT("PLAYER_ALIVE")
      FIRE_EVENT("PLAYER_UNGHOST")
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      RATON_ADELANTAR(4, 0.5)
    end
    m.Pelea(30, { jefe = i, paso = 0.5 })
    botin(true)
    RATON_ADELANTAR(5, 0.5)
  end
  TIEMPO(8)
  local n, total = Vu.Cuenta(key)
  print(fmt("MEDIDA JEFES VENCIDOS %s de %s", tostring(n), tostring(total)))
  REVISA(tonumber(n) and tonumber(n) >= #m.jefes, fmt("la vuelta cuenta %s jefes vencidos de %d", tostring(n), #m.jefes))
end)

PASO("salir", function()
  FIEL_MAZMORRA_SALIR()
  TIEMPO(20)
  local Re = Mz.Reiniciar
  REVISA(Re.TextoAMedias() == nil, "con todos los jefes vencidos, el aviso de salir dice que la vuelta sigue abierta")
end)

PASO("sin bloqueos, sin avisos repetidos, ratón libre", function()
  local b = rawget(_G, "BLOQUEOS_BANCO") or {}
  REVISA(#b == 0, #b .. " acciones que el juego bloquearía: " .. table.concat(b, " | ", 1, math.min(#b, 5)))
  print(fmt("MEDIDA AVISOS EN TODA LA VUELTA %d", avisos))
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
