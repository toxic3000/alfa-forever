-- banco: BANCO_RECARGA=2
-- Prueba de la 1.8.8 (frente grupo): las tiradas en una banda de 40 (M1, M2, M3).
--   M1  el detalle de una tirada de 40 no pinta 40 filas: los que pasaron y los que aún no eligen, una fila cada grupo
--   M2  tu fila siempre se ve: en la tarjeta (no se va a «y N más») y en el detalle («(tú)»)
--   M3  4 tiradas a la vez en una banda de 40 leen la banda una vez (antes: 160 llamadas a UnitName)
PRUEBA_AREA("1.8.8 tiradas de banda")
local FASE = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 0
if FASE > 1 then return end
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local T = dofile("tools/banco/tiradas188.lua")
local Ti, Tt, VT = T.Ti, T.Tt, T.VT
local yo = UnitName("player")
local banda = T.BANDA(40)

local ANILLOS = {}
for i = 1, 4 do ANILLOS[i] = T.enlace(18100 + i, "Anillo " .. i, 4) end

PASO("M3: cuatro tiradas a la vez en una banda de 40 leen la banda una vez", function()
  RUN_TIMERS(2)
  T.llamadas = 0
  for i = 1, 4 do T.abrirVentana(i, 500 + i, ANILLOS[i], 60) end
  TIEMPO_CORTO(0.3)
  print("MEDIDA BANDA: llamadas a UnitName con 4 tiradas a la vez en 40 jugadores = " .. T.llamadas)
  REVISA(T.llamadas <= 40, "se leyó la banda " .. T.llamadas .. " veces (tope 40, antes 160)")
  for i = 1, 4 do
    local n, e = T.entradasDe(ANILLOS[i])
    REVISA(n == 1 and #Ti.Jugadores(e) == 40, "el anillo " .. i .. " no tiene los 40 jugadores")
  end
end)

local link = T.enlace(18200, "Capa de la banda", 4)
PASO("M1: el detalle de una tirada de 40 se resume", function()
  T.abrirVentana(1, 600, link, 60)
  -- 1 ganador, tú tiraste el último, 7 más tiraron, 20 pasaron, 11 siguen sin elegir
  local infos = {}
  infos[#infos + 1] = T.rollInfo("Banda2", "PALADIN", "n", 99, true)
  for j = 3, 9 do infos[#infos + 1] = T.rollInfo("Banda" .. j, "MAGE", "n", 90 - j) end
  infos[#infos + 1] = T.rollInfo(yo, "WARRIOR", "c", 3)
  for j = 11, 30 do infos[#infos + 1] = T.rollInfo("Banda" .. j, "ROGUE", "p") end
  for j = 31, 40 do infos[#infos + 1] = T.rollInfo("Banda" .. j, "ROGUE", nil) end
  T.historial(700, 1, link, infos, { winner = { playerName = "Banda2" } })
  TIEMPO_CORTO(0.3)
  local n, e = T.entradasDe(link)
  REVISA(n == 1 and e, "no hay una sola entrada")
  local filas = VT.FilasDetalle(e)
  print("MEDIDA BANDA: filas del detalle con 40 jugadores = " .. #filas .. " (antes " .. #Ti.Jugadores(e) .. ")")
  REVISA(#filas <= VT.TOPE_FILAS + 2, "el detalle tiene " .. #filas .. " filas")
  local junto = ""
  for _, f in ipairs(filas) do junto = junto .. "|" .. tostring(f.titulo) .. "|" .. tostring(f.texto) end
  REVISA(junto:find("20 pasaron", 1, true), "falta «20 pasaron»")
  REVISA(junto:find("todavía no eligen", 1, true), "falta lo de quienes no eligen")
  -- el detalle se pinta de verdad
  VT.Abrir(e)
  SlashCmdList.ALFA("tiradas")
end)

PASO("M2: tu fila se ve aunque haya 8 que tiraron antes que tú", function()
  local _, e = T.entradasDe(link)
  local filas = VT.FilasDetalle(e)
  local mia = false
  for _, f in ipairs(filas) do if tostring(f.titulo):find("(tú)", 1, true) then mia = true end end
  REVISA(mia, "tu fila no dice «(tú)» en el detalle")
  -- la tarjeta: ninguna de las 4 tarjetas esconde tu fila; la de la capa tiene tu elección
  FIRE_EVENT("CHAT_MSG_LOOT", T.linea("LOOT_ROLL_GREED_SELF", 3, link), "", "", "", "")
  TIEMPO_CORTO(1.2)
  local c = Tt.De(e)
  REVISA(c and c:IsShown(), "no hay tarjeta de la capa")
  local vista = false
  for _, f in ipairs(c.filas or {}) do
    if f.nombre:IsShown() and f.nombre:GetText() == yo then vista = true end
  end
  REVISA(vista, "tu fila no está en la tarjeta de la banda (se fue a «y N más»)")
end)
banda.Salir()

PRUEBA_FIN()
