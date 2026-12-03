-- banco: BANCO_RECARGA=3
-- Prueba de la 1.5.8 (equipo 7, banco): el testigo de guardado (src/Alfa_Nucleo/Guardado.lua).
--
-- Lo que pasó (docs/notas-1.5.8/analisis-guardado.md): se creyó que «Alfa olvida lo que aprende» y era
-- que el juego no se había abierto; Alfa no sabía distinguir «no jugaste» de «jugaste y no se guardó».
-- Ahora compara el tiempo jugado del servidor (/played, TIME_PLAYED_MSG) con lo que dejó guardado.
-- Tres cargas de Alfa con lo guardado en medio (BANCO_RECARGA=3), con un reloj de la PC propio:
--   vuelta 1  juegas 10 min (el /played y la sesión quedan guardados) y sales bien
--   vuelta 2  una hora después entras: el testigo dice «se guardó bien»; juegas 3 min y el juego se
--             cierra SIN guardar (lo guardado se queda como estaba al entrar: se cayó)
--   vuelta 3  entras: el testigo dice que no vio ~3 min de juego, y el punto de /alfa confirmar lo dice
-- Y el guardián (N.RevisarGuardado): nada de lo que Alfa guarda es algo que el juego no pueda guardar,
-- y sí ve una función, una metatabla, un NaN y un ciclo cuando los hay.
PRUEBA_AREA("1.5.8 guardado")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
local format, floor = string.format, math.floor

-- El reloj de la PC (time()) avanza con el del juego; entre una vuelta y otra pasa una hora (saliste).
local T0 = 1796180000 + (VUELTA - 1) * 3600
time = function(t) if t then return os.time(t) end return T0 + floor(NOW - 1000) end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = N.Guardado

local function played(total) FIRE_EVENT("TIME_PLAYED_MSG", total, 1000) RUN_TIMERS(1) end
-- Lo que el servidor diría ahora: lo esperado por lo guardado + lo jugado desde que cargó Alfa + `extra`
local function servidor(extra)
  local p, carga = G and G.Previo and G.Previo()
  if not p then return nil end
  return p.total + (p.fin - p.en) + (time() - (carga or time())) + extra
end

local function existe()
  return REVISA(N.UltimoGuardado ~= nil and G ~= nil and G.Previo ~= nil, "no existe el testigo de guardado (N.UltimoGuardado)")
end

if VUELTA == 1 then
  PASO("vuelta 1: juegas 10 min y sales bien", function()
    -- (lo que guarda Alfa_Inicio: el /played al entrar; aquí a mano, sin esperar sus 12 s)
    played(600000)
    local ini = N.DatosPersonaje("inicio")
    REVISA(type(ini.jugado) == "table" and ini.jugado.total == 600000, "Alfa_Inicio no anotó el /played")
    if existe() then
      local r = N.UltimoGuardado()
      print("PRUEBA: vuelta 1 (nada con qué comparar): " .. tostring(r.estado))
      REVISA(r.estado == "sinDatos", "la primera vez el testigo no puede saber nada: " .. tostring(r.estado))
    end
    TIEMPO(600)
  end)
  PRUEBA_FIN("1.5.8 guardado (vuelta 1)")
  return
end

if VUELTA == 2 then
  PASO("vuelta 2: entras y el testigo dice que se guardó bien", function()
    if not existe() then return end
    local p = G.Previo()
    print(format("PRUEBA: vuelta 2, lo guardado: %s", p and format("/played %d a las %d, te vio hasta las %d", p.total, p.en, p.fin) or "nada"))
    REVISA(p ~= nil, "el testigo no leyó lo guardado de la vuelta 1")
    played(servidor(8)) -- (8 s de pantalla de carga)
    local r = N.UltimoGuardado()
    print(format("PRUEBA: vuelta 2: %s, hueco %s s · %s", tostring(r.estado), tostring(r.hueco and floor(r.hueco)), tostring(r.texto)))
    REVISA(r.estado == "bien", "tras salir bien, el testigo no dice que se guardó bien: " .. tostring(r.estado))
    TIEMPO(180)
  end)
  PASO("el juego se cierra sin guardar (se cayó)", function()
    -- Lo guardado queda como estaba al entrar: se vuelve a leer el archivo de lo guardado y nada de
    -- esta vuelta se escribe (ni PLAYER_LOGOUT, que el juego no manda si se cae).
    local ruta = os.getenv("BANCO_GUARDADAS")
    local f = ruta and io.open(ruta, "rb")
    REVISA(f ~= nil, "no encuentro el archivo de lo guardado (BANCO_GUARDADAS)")
    if not f then return end
    local src = f:read("*a")
    f:close()
    local env = {}
    local fn = loadstring(src, "@guardadas.lua")
    setfenv(fn, env)
    fn()
    for k, v in pairs(env) do rawset(_G, k, v) end
    FIRE_EVENT = function() end
  end)
  PRUEBA_FIN("1.5.8 guardado (vuelta 2)")
  return
end

PASO("vuelta 3: el testigo dice cuánto no vio", function()
  if not existe() then return end
  -- (el servidor sí contó los ~205 s de la vuelta 2 que no se guardaron)
  played(servidor(8 + 205))
  local r = N.UltimoGuardado()
  print(format("PRUEBA: vuelta 3: %s, hueco %s s · %s", tostring(r.estado), tostring(r.hueco and floor(r.hueco)), tostring(r.texto)))
  REVISA(r.estado == "perdido", "tras cerrarse sin guardar, el testigo no lo nota: " .. tostring(r.estado))
  REVISA(r.hueco and r.hueco >= 180 and r.hueco <= 260, format("el testigo no vio %s s (debían ser ~213)", tostring(r.hueco)))
  local punto
  for _, x in ipairs(N.PuntosConfirmar()) do if x.id == "nucleo.guardado" then punto = x end end
  REVISA(punto ~= nil, "no hay punto «¿Se guardó tu última salida?» en /alfa confirmar")
  REVISA(punto and punto.texto:find(r.texto, 1, true) ~= nil, "el punto de /alfa confirmar no dice lo que vio el testigo")
end)

PASO("el guardián: nada que el juego no pueda guardar", function() REVISA_GUARDADO("vuelta 3") end)

PASO("el guardián ve lo que el juego no puede guardar", function()
  if not N.RevisarGuardado then return end
  local raro = { f = function() end, m = setmetatable({}, {}), n = 0 / 0 }
  raro.ciclo = raro
  AlfaNucleoDB.banco158 = raro
  local g = N.RevisarGuardado()
  AlfaNucleoDB.banco158 = nil
  local tipos = {}
  for _, x in ipairs(g.problemas) do tipos[x.tipo] = true end
  REVISA(tipos.funcion and tipos.metatabla and tipos.numero and tipos.ciclo,
    "el guardián no ve una función, una metatabla, un NaN o un ciclo en lo guardado")
end)

PRUEBA_FIN("1.5.8 guardado")
