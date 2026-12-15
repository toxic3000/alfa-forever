-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: lo que espera a que termine la pelea (N.FueraDeCombate, src/Alfa_Nucleo/Nucleo.lua).
--
-- Lo medido en el juego de Toxic (14/12, sesión de las 10:02): cinco tirones de 361 a 624 ms al terminar la
-- pelea («PLAYER_REGEN_ENABLED #6») y un trabajo de fondo de 621 ms que el informe cargó a «Nucleo.lua:966»,
-- el que reparte la cola, en vez de a quien tardaba. Era el ciclo de «Qué lleva tu grupo» (arreglado en la
-- 1.7.8, prueba_178_sin_ciclo), pero quedaban huecos por donde podía volver:
--   1. el tirón dice quién fue (la clave o el archivo que la pidió), no «Nucleo.lua»;
--   2. lo que se vuelve a pedir sin fin (su bandera de pelea se atora) se repite unas pocas veces con respiro
--      y luego se suelta, anotado en «/alfa errores»: antes se repetía hasta 20 veces por cuadro;
--   3. un cierre nuevo sin clave que se pide a sí mismo no se anida sin fin;
--   4. lo que tardó mucho la vez pasada corre solo en su cuadro, no junto con lo demás.
PRUEBA_AREA("1.7.9 fuera de combate")
local pelea = false
InCombatLockdown = function() return pelea end
PRUEBA_ENTRAR()
local N = AlfaNucleo

-- (gasta ms de verdad: en el banco fiel debugprofilestop() es el reloj de verdad)
local function gastar(ms)
  local t = os.clock()
  while (os.clock() - t) * 1000 < ms do end
end
local function terminarPelea()
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end
local function empezarPelea()
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
end

PASO("1. el tirón al terminar la pelea dice quién fue", function()
  empezarPelea()
  N.FueraDeCombate("prueba.pesada", function() gastar(150) end)
  terminarPelea()
  RUN_TIMERS(1)
  local m = N.Tarea and N.Tarea.Medidas and N.Tarea.Medidas() or {}
  REVISA(tostring(m.quien):find("prueba.pesada", 1, true) ~= nil,
    "el trabajo de fondo más largo se carga a «" .. tostring(m.quien) .. "» y no a quien tardó (prueba.pesada)")
end)

PASO("2. lo que se vuelve a pedir sin fin se suelta y queda anotado", function()
  local veces = 0
  local function atorada()
    veces = veces + 1
    if veces > 500 then return end
    -- (su propia bandera dice «pelea» aunque ya terminó)
    N.FueraDeCombate("prueba.atorada", atorada)
  end
  empezarPelea()
  N.FueraDeCombate("prueba.atorada", atorada)
  terminarPelea()
  for _ = 1, 20 do TIEMPO(0.6) RUN_TIMERS(1) end
  REVISA(veces <= 6, "se repitió " .. veces .. " veces (debía soltarse tras unas pocas)")
  local anotada = false
  for _, e in ipairs(N.FallasEnSilencio and N.FallasEnSilencio() or {}) do
    if type(e) == "table" and e.clave == "nucleo.cicloFueraDeCombate" and tostring(e.msg):find("prueba.atorada", 1, true) then anotada = true end
  end
  REVISA(anotada, "no quedó anotado en /alfa errores quién se volvía a pedir sin fin")
  -- (una pelea nueva: puede volver a pedirse)
  veces = 499
  empezarPelea()
  N.FueraDeCombate("prueba.atorada", atorada)
  terminarPelea()
  RUN_TIMERS(1)
  REVISA(veces >= 500, "tras una pelea nueva ya no corre lo que se soltó")
end)

PASO("3. un cierre nuevo sin clave que se pide a sí mismo no se anida sin fin", function()
  local n, hondo, maxHondo = 0, 0, 0
  local f
  f = function()
    n = n + 1
    hondo = hondo + 1
    if hondo > maxHondo then maxHondo = hondo end
    if n < 300 then N.FueraDeCombate(function() f() end) end
    hondo = hondo - 1
  end
  pelea = false
  local ok, err = pcall(f)
  REVISA(ok, "reventó: " .. tostring(err))
  REVISA(maxHondo <= 4, "se anidó " .. maxHondo .. " veces en la misma llamada")
  for _ = 1, 400 do TIEMPO(0.6) RUN_TIMERS(1) if n >= 300 then break end end
  REVISA(n >= 300, "lo que esperaba no siguió después (" .. n .. " de 300)")
end)

PASO("4. lo que tardó mucho la vez pasada corre solo en su cuadro", function()
  local orden = {}
  local function pesada() orden[#orden + 1] = "pesada" gastar(40) end
  local function ligera() orden[#orden + 1] = "ligera" end
  -- (la primera vez se aprende lo que tarda)
  empezarPelea()
  N.FueraDeCombate("prueba.cuadroPesada", pesada)
  terminarPelea()
  RUN_TIMERS(1)
  orden = {}
  empezarPelea()
  N.FueraDeCombate("prueba.cuadroLigera", ligera)
  N.FueraDeCombate("prueba.cuadroPesada", pesada)
  terminarPelea()
  REVISA(orden[1] == "ligera" and orden[2] == nil,
    "en el cuadro en que termina la pelea corrió: " .. table.concat(orden, ", ") .. " (la pesada debía esperar al siguiente)")
  RUN_TIMERS(1)
  REVISA(orden[2] == "pesada", "la pesada no corrió después: " .. table.concat(orden, ", "))
end)

PASO("5. lo de siempre sigue igual: fuera de pelea corre al momento y en pelea espera", function()
  pelea = false
  local hecho = false
  N.FueraDeCombate("prueba.normal", function() hecho = true end)
  REVISA(hecho, "fuera de pelea no corrió al momento")
  empezarPelea()
  hecho = false
  N.FueraDeCombate("prueba.normal", function() hecho = true end)
  REVISA(not hecho and N.PendientesDeCombate() >= 1, "en pelea no esperó")
  terminarPelea()
  RUN_TIMERS(1)
  REVISA(hecho and N.PendientesDeCombate() == 0, "al terminar la pelea no corrió")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
