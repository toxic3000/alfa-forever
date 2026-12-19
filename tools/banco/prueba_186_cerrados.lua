-- Prueba de la 1.8.6 (mapa, M1, M2 y M7): los tramos que la flecha rodea, en el mapa.
--
-- Toxic: la flecha cierra el tramo donde te atoras o caes (Atorado.lua, 30 min) y busca otro camino, pero el mapa no lo
-- decía: «¿por qué rodea?». Ahora la capa «mundo.cerrados» (N.Pines, con «Tu camino de hoy») pone un punto por grupo de
-- celdas cerradas, con cuánto falta para que se abra solo; un clic dice «ya puedo pasar». También en el minimapa.
--   * sin nada cerrado, no hay capa; cerrado, hay un punto por grupo (no por celda: 17 cierres en sus sesiones);
--   * el globo dice los minutos que faltan; el clic abre todo y la capa se va;
--   * sale en el mapa del juego y en el minimapa; apagado «Tu camino de hoy», no sale; nada en pelea.
-- Falla con la 1.8.5 (sin Cerrados.lua).
PRUEBA_AREA("1.8.6 mapa: tramos cerrados")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ce = Mu.Cerrados
local Pn = N.Pines
local V = N.Viaje
local Se = V and V._p and V._p.Senderos

REVISA(Ce ~= nil and Se ~= nil, "falta Cerrados.lua o Senderos")
if not (Ce and Se) then return PRUEBA_FIN("1.8.6 mapa: tramos cerrados") end
Se.OlvidarCierres()
local opCapa
local capaOriginal = Pn.Capa
Pn.Capa = function(nombre, pines, op) if nombre == Ce.CAPA then opCapa = op end return capaOriginal(nombre, pines, op) end

-- 17 celdas pegadas (un tramo) y 3 lejos (otro): dos puntos
local function cerrar(R0, C0, n)
  local lista = {}
  for i = 0, n - 1 do lista[#lista + 1] = R0 + i % 4 lista[#lista + 1] = C0 + math.floor(i / 4) end
  return Se.Cerrar(0, lista, 1800)
end

local function capa() return Ce.Capa() or {} end
local function tip(p)
  local t = { lineas = {} }
  function t:SetText(s) self.lineas[#self.lineas + 1] = s end
  function t:AddLine(s) self.lineas[#self.lineas + 1] = s end
  p.tooltip(t)
  return table.concat(t.lineas, " | ")
end

PASO("M1: sin nada cerrado no hay capa", function()
  Ce.Olvidar()
  RUN_TIMERS(6)
  REVISA(#capa() == 0, "sin cierres hay pines: " .. #capa())
end)

PASO("M1: 20 celdas cerradas son 2 puntos, no 20", function()
  local a = cerrar(1000, 1000, 17)
  local b = cerrar(1300, 1300, 3)
  REVISA(a == 17 and b == 3, "no se cerraron las celdas: " .. tostring(a) .. "," .. tostring(b))
  REVISA(Se.Cierres(0) == 20, "Cierres no cuenta 20")
  RUN_TIMERS(6)
  local l = capa()
  print("PRUEBA: celdas 20, puntos " .. #l)
  REVISA(#l == 2, "esperaba 2 puntos (uno por tramo), hay " .. #l)
  local p = l[1]
  REVISA(p and p.icon == "map:stop" and p.wx and p.wy and p.c == 0, "el punto no está en el mundo del continente 0")
end)

PASO("M2: el globo dice cuánto falta; el clic abre todo", function()
  local p = capa()[1]
  if not REVISA(p and type(p.tooltip) == "function", "el punto no tiene globo") then return end
  local t = tip(p)
  print("PRUEBA: " .. t)
  REVISA(t:find("Aquí te atoraste", 1, true), "el globo no dice que te atoraste")
  REVISA(t:find("30 min", 1, true) or t:find("29 min", 1, true), "el globo no dice los 30 min: " .. t)
  REVISA(t:find("Clic: ya puedo pasar", 1, true), "el globo no ofrece abrirlo")
  p.onClick("RightButton")
  REVISA(Se.Cierres(0) == 20, "el clic derecho abrió los tramos (es del menú)")
  p.onClick("LeftButton")
  REVISA(Se.Cierres(0) == 0, "el clic no abrió los tramos")
  REVISA(#capa() == 0, "abiertos, la capa sigue en el mapa")
end)

PASO("M2: el tiempo baja solo (a los 20 min faltan 10)", function()
  cerrar(1000, 1000, 5)
  RUN_TIMERS(6)
  local p = capa()[1]
  REVISA(p ~= nil, "no hay punto")
  local ahora = GetTime
  local antes = ahora()
  GetTime = function() return antes + 1200 end
  local t = p and tip(p) or ""
  GetTime = ahora
  print("PRUEBA: " .. t)
  REVISA(t:find("10 min", 1, true) or t:find("9 min", 1, true), "el globo no baja con el tiempo: " .. t)
end)

PASO("M7: también en el minimapa y en el mapa del juego", function()
  local l = N.Pines.Capas()
  REVISA(#capa() >= 1, "no hay pines")
  -- el banco guarda las opciones de cada capa en Pn (cp.minimapa / cp.mundo)
  local hay = false
  for _, nombre in ipairs(l) do if nombre == Ce.CAPA then hay = true end end
  REVISA(hay, "la capa no está entre las de N.Pines")
  REVISA(opCapa and opCapa.minimapa == true and opCapa.mundo == true, "la capa no sale en el minimapa y en el mapa del juego")
end)

PASO("apagado «Tu camino de hoy», la capa se va; prendido, vuelve", function()
  N.PonerAjuste("mundo.rastro", false)
  RUN_TIMERS(6)
  REVISA(#capa() == 0, "apagado, los puntos siguen")
  N.PonerAjuste("mundo.rastro", true)
  RUN_TIMERS(6)
  REVISA(#capa() >= 1, "prendido, no volvieron")
end)

PASO("en pelea no se toca la capa", function()
  Se.OlvidarCierres()
  local en = InCombatLockdown
  InCombatLockdown = function() return true end
  RUN_TIMERS(6)
  local n = #capa()
  InCombatLockdown = en
  REVISA(n >= 1, "en pelea se quitó la capa (nada se toca en pelea)")
  RUN_TIMERS(6)
  REVISA(#capa() == 0, "fuera de pelea, ya sin cierres, la capa sigue")
end)

PRUEBA_FIN("1.8.6 mapa: tramos cerrados")
