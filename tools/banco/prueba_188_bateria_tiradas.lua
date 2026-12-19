-- banco: BANCO_FIEL=1
-- Batería de la 1.8.8: las tiradas, todas las formas (necesidad, codicia, pasar, desencantar, empate, todos pasaron,
-- 40 jugadores, líneas repetidas, desordenadas y con texto secreto) sin un solo error y con las cuentas bien.
PRUEBA_AREA("1.8.8 batería de tiradas")
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local T = dofile("tools/banco/tiradas188.lua")
local Ti, Tt, VT = T.Ti, T.Tt, T.VT
local yo = UnitName("player")
local semilla = tonumber(rawget(_G, "BANCO_AZAR")) or 188
local function azar(n) semilla = (semilla * 1103515245 + 12345) % 2147483648 return semilla % n + 1 end

local enviados = 0
SendChatMessage = function() enviados = enviados + 1 end
local banda = T.BANDA(40)

PASO("cada forma de elegir, una por una", function()
  local obj = {
    nec = T.enlace(18301, "Espada de la necesidad", 4), cod = T.enlace(18302, "Anillo de la codicia", 3),
    pas = T.enlace(18303, "Capa del paso", 3), des = T.enlace(18304, "Botas del desencanto", 3),
    emp = T.enlace(18305, "Yelmo del empate", 4), todos = T.enlace(18306, "Gema que nadie quiso", 3),
  }
  T.abrirVentana(1, 801, obj.nec, 60)
  T.chat(T.linea("LOOT_ROLL_NEED", 1, "Banda2", obj.nec))
  T.chat(T.linea("LOOT_ROLL_ROLLED_NEED", 1, 87, obj.nec, "Banda2"))
  T.chat(T.linea("LOOT_ROLL_GREED", 1, "Banda3", obj.nec))
  T.chat(T.linea("LOOT_ROLL_PASSED", 1, "Banda4", obj.nec))
  T.abrirVentana(2, 802, obj.cod, 60)
  T.chat(T.linea("LOOT_ROLL_GREED_SELF", 2, obj.cod))
  T.chat(T.linea("LOOT_ROLL_ROLLED_GREED", 2, 55, obj.cod, yo))
  T.abrirVentana(3, 803, obj.pas, 60)
  T.chat(T.linea("LOOT_ROLL_PASSED_SELF", 3, obj.pas))
  T.abrirVentana(4, 804, obj.des, 60)
  T.chat(T.linea("LOOT_ROLL_DISENCHANT", "Banda5", obj.des))
  T.chat(T.linea("LOOT_ROLL_ROLLED_DE", 61, obj.des, "Banda5"))
  TIEMPO_CORTO(0.4)
  local _, e1 = T.entradasDe(obj.nec)
  local j = {}
  for _, p in ipairs(Ti.Jugadores(e1)) do j[p.n] = p end
  REVISA(j.Banda2 and j.Banda2.el == "n" and j.Banda2.x == 87, "necesidad con 87 no se leyó")
  REVISA(j.Banda3 and j.Banda3.el == "c", "codicia no se leyó")
  REVISA(j.Banda4 and j.Banda4.el == "p", "pasar no se leyó")
  local _, e4 = T.entradasDe(obj.des)
  local d5
  for _, p in ipairs(Ti.Jugadores(e4)) do if p.n == "Banda5" then d5 = p end end
  REVISA(d5 and d5.el == "d" and d5.x == 61, "desencantar con 61 no se leyó")
  REVISA(#Tt.Tarjetas() == 4, "no hay 4 tarjetas: " .. #Tt.Tarjetas())
  -- empate y todos pasaron por el historial
  T.historial(900, 1, obj.emp, { T.rollInfo("Banda2", "PALADIN", "n", 77), T.rollInfo("Banda3", "HUNTER", "n", 77), T.rollInfo("Banda4", "ROGUE", "c", 12) },
    { isTied = true })
  T.historial(900, 2, obj.todos, { T.rollInfo("Banda2", "PALADIN", "p"), T.rollInfo("Banda3", "HUNTER", "p"), T.rollInfo(yo, "WARRIOR", "p") }, { allPassed = true })
  TIEMPO_CORTO(0.4)
  local _, ee = T.entradasDe(obj.emp)
  local _, et = T.entradasDe(obj.todos)
  REVISA(ee and ee.emp, "el empate no se marcó")
  REVISA(et and et.tp or (et and VT.Resumen(et) == "Todos pasaron"), "todos pasaron no se marcó")
end)

PASO("40 jugadores, 60 tiradas al azar, líneas repetidas y desordenadas: sin un error", function()
  local ESTADOS = { "n", "c", "p", nil }
  for i = 1, 60 do
    local link = T.enlace(19000 + i, "Pieza " .. i, 3 + azar(2) - 1)
    local infos = {}
    for k = 1, 40 do
      local el = ESTADOS[azar(4)]
      infos[k] = T.rollInfo(k == 1 and yo or ("Banda" .. k), "MAGE", el, el and el ~= "p" and azar(100) or nil)
    end
    infos[1 + azar(39)].isWinner = true
    T.historial(2000 + i, 1, link, infos)
    T.historial(2000 + i, 1, link, infos) -- repetido
    T.chat(T.linea("LOOT_ROLL_PASSED", 1, "Banda" .. (1 + azar(39)), link))
    if i % 7 == 0 then T.chat(T.linea("LOOT_ROLL_YOU_WON", 1, link)) end
    if i % 10 == 0 then
      -- una línea con texto secreto: no truena ni se guarda
      T.chat(SECRETO and SECRETO("Alguien recibe botín: x") or "x")
    end
  end
  TIEMPO_CORTO(1)
  local l = Ti.Lista()
  REVISA(#l <= Ti.MAX, "pasó el tope: " .. #l)
  for _, e in ipairs(l) do
    local vistos = {}
    for _, p in ipairs(Ti.Jugadores(e)) do
      REVISA(not vistos[p.n], "jugador repetido " .. p.n)
      vistos[p.n] = true
    end
    REVISA(#Ti.Jugadores(e) <= 40, "más de 40 jugadores en una tirada")
    local filas = VT.FilasDetalle(e)
    REVISA(#filas <= VT.TOPE_FILAS + 3, "el detalle de una tirada tiene " .. #filas .. " filas")
    REVISA(type(VT.Resumen(e)) == "string", "el resumen no es un texto")
  end
  -- pintar la lista y un detalle de verdad
  SlashCmdList.ALFA("tiradas")
  TIEMPO(1)
  VT.Abrir(l[#l])
  TIEMPO(1)
  REVISA(#Tt.Tarjetas() <= 6, "más de 6 tarjetas a la vez")
  REVISA(enviados == 0, "salió algo al chat")
end)
banda.Salir()

PRUEBA_FIN()
