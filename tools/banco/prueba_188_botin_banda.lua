-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.8 (frente grupo): el botín de bandas por jefe, con una banda de 40.
--   BJ1  la línea de lo visto dice cuándo fue la última vez («visto en 1 de 2 veces · hace 3 días»)
--   BJ2  batería: 28 objetos que el juego dice por tres caminos (aviso del juego, historial y chat) cuentan UNA vez por derrota,
--        y el tope de 60 objetos por jefe y de 80 avisos pendientes no pierde la derrota
PRUEBA_AREA("1.8.8 botín de banda")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N = J.N
local Mz = J.Mz
local Be = Mz.BotinEnc
local Jb = J.E.BotinJefe
if not REVISA(Be and Jb and AlfaMazmorras.BotinJefeVisto, "no existe el botín por jefe") then PRUEBA_FIN() return end
local AHORA = 1800000000
local t0 = GetTime()
N.Cliente.Ahora = function() return AHORA + math.floor(GetTime() - t0) end
local ENC = 672
local function cuenta(id)
  local v = AlfaMazmorras.BotinJefeVisto(409, ENC)
  for _, o in ipairs(v and v.objetos or {}) do if o.id == id then return o.n, v.k, o end end
  return nil, v and v.k
end

PASO("BJ2: 28 objetos por tres caminos, una cuenta por derrota", function()
  J.Entrar(409)
  local botin = {}
  for i = 1, 28 do botin[i] = { 245000 + i, 4 } end
  -- (el historial lo dice una vez; el aviso del juego y el chat, otra vez cada uno)
  FIRE_EVENT("ENCOUNTER_START", ENC, "Jefe", 9, 40)
  TIEMPO(5)
  for _, x in ipairs(botin) do x.t = GetTime() end
  J.historial[ENC] = botin
  FIRE_EVENT("ENCOUNTER_END", ENC, "Jefe", 9, 40, 1)
  FIRE_EVENT("BOSS_KILL", ENC, "Jefe")
  for i, x in ipairs(botin) do
    FIRE_EVENT("ENCOUNTER_LOOT_RECEIVED", ENC, x[1], J.Enlace(x[1], 4), 1, "Banda" .. i, "MAGE")
    FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", ENC, i)
    FIRE_EVENT("CHAT_MSG_LOOT", ("Banda%d recibe botín: %s."):format(i, J.Enlace(x[1], 4)), "", "", "", "")
  end
  TIEMPO(8)
  local v = AlfaMazmorras.BotinJefeVisto(409, ENC)
  REVISA(v and v.k == 1, "contó " .. tostring(v and v.k) .. " derrotas en vez de 1")
  local mal = 0
  for i = 1, 28 do if cuenta(245000 + i) ~= 1 then mal = mal + 1 end end
  print(("MEDIDA BANDA: de 28 objetos, %d contados mal (cada uno debe ser 1 de 1)"):format(mal))
  REVISA(mal == 0, mal .. " objetos no cuentan 1 de 1")
end)

PASO("BJ1: la línea dice cuándo fue la última vez", function()
  -- el mismo día: nada de «hace»
  local t = Jb.Extra("m409")
  local o = t[245001]
  REVISA(o and o.visto, "Jb.Extra no trae lo visto")
  local linea = o and Jb.Linea(o) or ""
  REVISA(not linea:find("hace", 1, true), "el mismo día dice «hace»: " .. linea)
  -- tres días después cae otra vez, pero solo 245002
  AHORA = AHORA + 3 * 86400
  TIEMPO(70)
  J.Vencer(ENC, { { 245002, 4 } })
  Jb.Olvidar()
  t = Jb.Extra("m409")
  local o1, o2 = t[245001], t[245002]
  local l1, l2 = o1 and Jb.Linea(o1) or "", o2 and Jb.Linea(o2) or ""
  print("LINEA " .. l1 .. "  //  " .. l2)
  REVISA(l1:find("visto en 1 de 2 veces", 1, true) and l1:find("hace 3 días", 1, true), "lo que no cayó la segunda vez no dice «hace 3 días»: " .. l1)
  REVISA(l2:find("visto en 2 de 2 veces", 1, true) and not l2:find("hace", 1, true), "lo de hoy dice «hace»: " .. l2)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
