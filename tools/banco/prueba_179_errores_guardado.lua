-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9 (errores, mejora 1): «Lo guardado es de antes» salía sin razón.
--
-- El 14/12 Alfa anotó «otro (-26228 s)»: 7 h 17 min, justo el hueco entre dos sesiones. El testigo de guardado
-- (Alfa_Nucleo/Guardado.lua) comparaba el /played de una sesión (A) con el fin de otra posterior (B): entre las dos
-- cabía todo el tiempo que no jugaste. Pasa cuando en B el /played no se pidió (saliste antes de 12 s, o con
-- «Tiempo jugado» apagado). Dos cargas de Alfa con lo guardado en medio:
--   vuelta 1  sesión A: el /played se anota; juegas ~17 min y sales. 7 h 17 min después, sesión B de una hora
--             sin /played (se arma a mano: es lo que dejó guardado)
--   vuelta 2  entras: el /played del servidor cuenta A y B. El testigo NO debe decir «lo guardado es de antes»
--             (ni anotarlo en la caja negra): no tiene con qué comparar, y lo dice así.
PRUEBA_AREA("1.7.9 errores: el testigo de guardado y dos sesiones")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
local format, floor = string.format, math.floor

local T0 = 1796180000
local HUECO, B = 26228, 3600
local salto = 0
-- El reloj de la PC: en la vuelta 2, ya pasó todo lo de la vuelta 1 (A, el hueco y B).
local base = VUELTA == 1 and T0 or (T0 + 40000)
time = function(t) if t then return os.time(t) end return base + floor(NOW - 1000) + salto end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = N.Guardado

if VUELTA == 1 then
  PASO("vuelta 1: la sesión A con su /played, y la B sin él", function()
    FIRE_EVENT("TIME_PLAYED_MSG", 600000, 1000) RUN_TIMERS(1)
    local ini = N.DatosPersonaje("inicio")
    REVISA(type(ini.jugado) == "table" and ini.jugado.total == 600000, "Alfa_Inicio no anotó el /played")
    TIEMPO(1000)
    -- Se cierra A (como lo haría Sesion.lua al entrar la próxima vez) y B queda como la sesión de ahora.
    local a = ini.actual
    ini.sesiones = type(ini.sesiones) == "table" and ini.sesiones or {}
    ini.sesiones[#ini.sesiones + 1] = { inicio = a.inicio, fin = time(), dur = time() - a.inicio, xp = 0, misiones = 0 }
    salto = HUECO + B
    ini.actual = { inicio = time() - B, visto = time(), xp = 0, bono = 0, oro0 = 0, oro = 0, ganado = 0, gastado = 0,
      misiones = 0, niveles = 0, muertes = 0 }
    AlfaNucleoCharDB.banco179 = { a = a.inicio, en = ini.jugado.en, finA = ini.sesiones[#ini.sesiones].fin }
    print(format("PRUEBA: A desde %d (/played a las %d) hasta %d; B de %d a %d", a.inicio, ini.jugado.en,
      ini.sesiones[#ini.sesiones].fin, ini.actual.inicio, ini.actual.visto))
  end)
  PRUEBA_FIN("1.7.9 guardado (vuelta 1)")
  return
end

PASO("vuelta 2: el /played de A no se compara con el fin de B", function()
  local b = AlfaNucleoCharDB.banco179
  REVISA(type(b) == "table", "no quedó lo de la vuelta 1")
  if type(b) ~= "table" then return end
  local p = G and G.Previo and G.Previo()
  REVISA(p ~= nil, "el testigo no leyó lo guardado de la vuelta 1")
  -- Lo que el servidor diría: el /played de A + lo que jugaste de A después + B + lo de ahora (8 s de carga)
  local _, carga = G.Previo()
  local servidor = 600000 + (b.finA - b.en) + B + (time() - (carga or time())) + 8
  local antes = #(N.FallasEnSilencio and N.FallasEnSilencio() or {})
  FIRE_EVENT("TIME_PLAYED_MSG", servidor, 1000) RUN_TIMERS(1)
  local r = N.UltimoGuardado()
  print(format("PRUEBA: vuelta 2: %s, hueco %s s · %s", tostring(r.estado), tostring(r.hueco and floor(r.hueco)), tostring(r.texto)))
  REVISA(r.estado ~= "otro", format("con el /played de otra sesión dice «lo guardado es de antes» (hueco %s s)", tostring(r.hueco and floor(r.hueco))))
  REVISA(r.estado == "sinDatos", "con el /played de otra sesión debía decir que aún no tiene con qué comparar: " .. tostring(r.estado))
  local despues = #(N.FallasEnSilencio and N.FallasEnSilencio() or {})
  REVISA(despues == antes, "anotó un aviso falso del testigo en la caja negra")
end)

PRUEBA_FIN("1.7.9 guardado")
