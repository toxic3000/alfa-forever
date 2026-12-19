-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (recuadro, mejoras 5 y 6): «Tu registro va lleno» y «Nivel N: misiones nuevas» son una línea
-- del recuadro cuando lo ves.
--
-- Igual que «¡Lista para entregar!» (prueba_185_lista_linea): avisos de misiones que iban a la campanita y se iban
-- solos. Con el recuadro a la vista son su línea de sugerencia («Tu registro va 19 de 20 · Ver cuáles»); con el
-- recuadro plegado, el aviso de siempre.
--   R1  registro a 2 del tope: una línea con «Ver cuáles» y ningún aviso; plegado, el aviso
--   R2  la línea se va cuando sueltas misiones y ya no estás cerca del tope
--   R3  al subir de nivel sin guía: una línea «Nivel N: misiones nuevas» con «Ver cuáles»; se va si cambias de nivel
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 registro y nivel como línea")
local T = R170
T.Poner({ { 322, true }, 691, 642 })
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
local Rs, Di, Su = Ru.Rastreador, Ru.Diario, Ru.AlSubir
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9
local avisos = {}
local av, pl = K.Aviso, K.PorLya
K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
K.PorLya = function() return false end
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function linea()
  local d = Rs.AvisoDeAhora()
  return d and tostring(d.titulo) or nil, d
end
local cuantas = 18
Di.Cuantas = function() return cuantas end
Di.Tope = function() return 20 end

PASO("R1: el registro a 2 del tope es una línea; plegado, el aviso", function()
  REVISA(Ru.Lineas, "no existe Rutas/Lineas.lua")
  cuantas = 19
  local n0 = #avisos
  Di.Revisar() RUN_TIMERS(2) pintar()
  local t, d = linea()
  print("   línea: " .. tostring(t))
  REVISA(#avisos == n0, "con el recuadro a la vista salió un aviso")
  REVISA(t and t:find("Tu registro va 19 de 20", 1, true), "el recuadro no lo dice: " .. tostring(t))
  REVISA(d and d.uno and d.uno[1] == "Ver cuáles" and not d.texto, "no es una línea con «Ver cuáles»")
  -- plegado: el aviso de siempre
  if Ru.Lineas then Ru.Lineas.Olvidar() end
  Rs.Plegar(true) pintar()
  cuantas = 20
  n0 = #avisos
  Di.Revisar() RUN_TIMERS(2)
  Rs.Plegar(false) pintar()
  REVISA(#avisos == n0 + 1 and tostring(avisos[#avisos].titulo):find("Tu registro va 20 de 20", 1, true), "plegado, no salió el aviso")
end)

PASO("R2: al soltar misiones la línea se va", function()
  if not Ru.Lineas then return end
  Ru.Lineas.Olvidar()
  cuantas = 15
  Di.Revisar() -- (lejos del tope: Alfa olvida lo ya avisado)
  cuantas = 19
  Di.Revisar() RUN_TIMERS(2) pintar()
  REVISA((linea() or ""):find("Tu registro va", 1, true), "no hay línea que ver")
  cuantas = 15
  pintar()
  REVISA(not (linea() or ""):find("Tu registro va", 1, true), "con 15 de 20 sigue diciendo que va lleno")
end)

PASO("R3: al subir de nivel sin guía, una línea; se va al cambiar de nivel", function()
  if not Ru.Lineas then return end
  Ru.Lineas.Olvidar()
  local gt = Ru.GuiaTerminada
  Ru.GuiaTerminada = function() return true end
  local nivel = UnitLevel("player")
  local n0 = #avisos
  Su.AlSubir(nivel) RUN_TIMERS(2) pintar()
  Ru.GuiaTerminada = gt
  local t, d = linea()
  print("   línea: " .. tostring(t))
  local ok = false
  for i = n0 + 1, #avisos do if tostring(avisos[i].titulo):find("misiones nuevas", 1, true) then ok = true end end
  REVISA(not ok, "salió el aviso con el recuadro a la vista")
  REVISA(t and t:find("Nivel " .. nivel, 1, true) and t:find("nueva", 1, true), "el recuadro no lo dice: " .. tostring(t))
  REVISA(d and d.uno and d.uno[1] == "Ver cuáles", "sin «Ver cuáles»")
  local ul = UnitLevel
  UnitLevel = function() return nivel + 1 end
  pintar()
  REVISA(not (linea() or ""):find("Nivel " .. nivel, 1, true), "subiendo otro nivel sigue diciendo el anterior")
  UnitLevel = ul
end)

K.Aviso, K.PorLya = av, pl
PRUEBA_FIN()
