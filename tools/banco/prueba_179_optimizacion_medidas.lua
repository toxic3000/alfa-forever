-- Prueba de la 1.7.9 (mejoras 16, 18 y 25): las medidas dicen de dónde viene cada tirón.
--
-- 16: en 4 de 5 sesiones largas había un tirón de 36-50 ms justo a los 30 s de entrar: contar la memoria
--     (22-30 ms, no se parte), la flecha que carga su mapa a pie y un paquete de senderos caían en el mismo
--     cuadro. Ahora la cuenta busca un cuadro donde Alfa aún no hizo nada (N.Tarea.Libre) y lo gasta entero.
-- 18: el juego recogió de 31 a 55 MB de basura de un jalón y nadie sabía qué parte de Alfa la apartaba. Los
--     embudos (eventos, tareas del reloj, temporizadores, scripts medidos) suman los KB por clave.
-- 25: 47 RegisterEvent y 73 OnUpdate propios no pasaban por ningún embudo: un tirón suyo salía sin causa.
--     N.Medir / N.Script los envuelven (y tools/trampas.py --sueltos falla con uno nuevo sin medir).
PRUEBA_AREA("1.7.9 optimizacion, medidas")
local N = AlfaNucleo
local Me = N.Medidas

-- (el reloj de los presupuestos: uno que se mueve a mano, para saber qué gastó cada cuadro)
local falso = 0
debugprofilestop = function() return falso end
local function gastar(ms)
  local T = N.Tarea
  local t0 = T.Abrir()
  falso = falso + ms
  T.Cerrar(t0, "prueba: la flecha carga su mapa a pie")
end

-- Cuándo contó la memoria y cuánto quedaba del cuadro en ese momento.
local cuentas = {}
local UAM = rawget(_G, "UpdateAddOnMemoryUsage")
UpdateAddOnMemoryUsage = function(...)
  cuentas[#cuentas + 1] = { t = NOW, queda = N.Tarea and N.Tarea.Queda and N.Tarea.Queda() or -1 }
  falso = falso + 25 -- (contar la memoria en el juego: 22-30 ms)
  if type(UAM) == "function" then return UAM(...) end
end
if type(rawget(_G, "GetAddOnMemoryUsage")) ~= "function" then GetAddOnMemoryUsage = function() return 1024 end end

ENTRAR_FIEL()

-- (1.7.9, 17: desde la mejora 17 a los 30 s ya no se cuenta por addon: la única cuenta es bajo la pantalla de carga)
PASO("16 y 17: a los 30 s no hay cuenta cara de la memoria", function()
  local desde = ENTRADA_EN or NOW
  -- (la flecha y un paquete gastan los cuadros de 29,9 a 30,3 s: lo que hacía el juego)
  local antes = function()
    local va = NOW - desde
    if va >= 29.9 and va <= 30.3 then gastar(12) end
  end
  for _ = 1, 32 * 60 do CUADRO_JUEGO(1 / 60, antes) end
  local enJuego = 0
  for _, c in ipairs(cuentas) do if c.t - desde > 1 then enJuego = enJuego + 1 end end
  print(("PRUEBA: %d cuentas caras de la memoria; %d jugando"):format(#cuentas, enJuego))
  REVISA(enJuego == 0, ("contó la memoria por addon %d veces jugando (22-30 ms cada una)"):format(enJuego))
end)

PASO("16: lo que se cuenta sola gasta el cuadro: lo de fondo que venga después cede", function()
  if not REVISA(type(Me.EnCuadroSolo) == "function" and N.Tarea.Libre, "no existe N.Medidas.EnCuadroSolo / N.Tarea.Libre") then return end
  local hecho = false
  Me.EnCuadroSolo("prueba", function() falso = falso + 25 hecho = true end)
  for _ = 1, 60 do
    if hecho then break end
    CUADRO_JUEGO(1 / 60)
  end
  REVISA(hecho, "lo que se cuenta sola no corrió")
  local quedaDespues = N.Tarea.Queda() -- (el mismo cuadro: el reloj del juego no se ha movido)
  REVISA(quedaDespues == 0, "tras contar la memoria aún quedaban " .. tostring(quedaDespues) .. " ms de fondo en el mismo cuadro")
end)

PASO("18 y 25: cada embudo dice cuánta memoria aparta (y un OnUpdate propio medido también)", function()
  if not REVISA(type(Me.Apartado) == "function", "no existe N.Medidas.Apartado: nadie mide la memoria que aparta cada parte de Alfa") then return end
  if not REVISA(type(N.Script) == "function" and type(N.Medir) == "function", "no existe N.Script / N.Medir para los OnUpdate propios") then return end
  Me.OlvidarApartado()
  local basura
  -- una tarea del reloj que aparta ~400 KB
  N.Una("prueba.basura", 0, function() basura = {} for i = 1, 6000 do basura[i] = { i, tostring(i) } end end)
  -- un oyente de N.Evento que aparta ~200 KB
  N.Evento("PRUEBA_179_BASURA", function() local t = {} for i = 1, 3000 do t[i] = { i } end basura = t end)
  FIRE_EVENT("PRUEBA_179_BASURA")
  -- un OnUpdate propio puesto con N.Script
  local f = CreateFrame("Frame")
  N.Script(f, "OnUpdate", function() local t = {} for i = 1, 3000 do t[i] = { i } end basura = t end, "OnUpdate prueba179")
  FIRE(f, "OnUpdate", 0.016)
  f:SetScript("OnUpdate", nil)
  RUN_TIMERS(1)
  local l = Me.Apartado(10)
  local por = {}
  for _, x in ipairs(l) do por[x.que] = x.kb print(("PRUEBA: aparta %s %d KB"):format(x.que, x.kb)) end
  REVISA((por["tarea prueba.basura"] or 0) >= 100, "la tarea del reloj que aparta memoria no salió en la cuenta")
  REVISA((por["PRUEBA_179_BASURA #1"] or 0) >= 50, "el oyente que aparta memoria no salió en la cuenta (evento #lugar)")
  REVISA((por["OnUpdate prueba179"] or 0) >= 50, "el OnUpdate medido con N.Script no salió en la cuenta")
  -- y /alfa rendimiento lo dice
  local texto = table.concat(Me.Texto(1), "\n")
  REVISA(texto:find("prueba.basura", 1, true) ~= nil, "/alfa rendimiento no dice qué apartó más memoria")
  basura = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
