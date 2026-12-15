-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: la memoria del Núcleo y los secretos que se leían fuera de pelea en las mazmorras.
--
-- Lo medido en el juego de Toxic (14/12):
--   * «Memoria: de 55 a 76 MB en 1 h 23 min; casi todo en el Núcleo (de 10,2 a 20 MB)». No era una fuga: el juego
--     cuenta también la basura que Lua aún no recoge (en la misma sesión soltó 42,6 MB en un cuadro), y al salir
--     se contaba sin recogerla. Ahora se recoge antes (memFin = lo vivo) y la basura queda aparte (memBasura).
--   * Podio.lua:111/113, 598 veces fuera de pelea: dentro de una mazmorra el medidor da los nombres en secreto y
--     el Podio leía todas sus filas unas 14 veces por vuelta (y tiraba también la tuya).
--   * DatosPropios.lua:3687, 4 veces: un globo secreto por cada PNJ nuevo de la mazmorra.
PRUEBA_AREA("1.7.9 memoria y secretos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local Po = Mz.Podio
local Rs = Mz.ResumenVuelta

-- ¿Quién preguntó por un secreto? (como la sonda del juego: archivo de Alfa que llamó a N.Secreto con «sí»)
local vistos = {}
local secretoReal = N.Secreto
N.Secreto = function(v, ...)
  local si = secretoReal(v, ...)
  if si then
    local src = debug.getinfo(2, "S").source or ""
    local k = src:match("([%w_]+%.lua)$") or src
    vistos[k] = (vistos[k] or 0) + 1
  end
  return si
end

PASO("1. al salir, la memoria se cuenta sin la basura que el juego aún no recoge", function()
  local M = N.Medidas
  if not REVISA(M and M.Entrar and M.Salir, "no hay N.Medidas.Entrar/Salir") then return end
  CON(_G, {
    UpdateAddOnMemoryUsage = function() end,
    GetAddOnMemoryUsage = function(n) if n == "Alfa_Nucleo" then return collectgarbage("count") end return 0 end,
  }, function()
    collectgarbage("collect")
    local vivo0 = collectgarbage("count")
    M.Entrar()
    RUN_TIMERS(1)
    collectgarbage("stop")
    -- (basura como la de los relojes de todos los módulos: ~20 MB que nadie guarda)
    for i = 1, 150000 do local t = { i, tostring(i) .. "x" } end
    M.Salir()
    collectgarbage("restart")
    local l = M.Entradas()
    local e = l[#l]
    REVISA(e and e.memFin and e.memFin - vivo0 < 3 * 1024,
      ("al salir se cuenta la basura como si Alfa creciera: %.1f MB de más"):format(((e and e.memFin or 0) - vivo0) / 1024))
    REVISA(e and e.memBasura and e.memBasura > 10 * 1024, "no se guarda aparte cuánta basura había al salir")
    local texto = table.concat(M.Texto(1), "\n")
    REVISA(texto:find("basura", 1, true) ~= nil, "/alfa rendimiento no dice que había basura sin recoger")
  end)
end)

-- Dentro de una mazmorra: el medidor con los nombres en secreto y tu fila con su número.
local yo = UnitName("player")
local function fila(nombre, valor, clase, mia)
  return { name = nombre, totalAmount = valor, classFilename = clase, isLocalPlayer = mia or false }
end
local FILAS = {
  fila(SECRETO("Sombra"), 48000, "WARLOCK"), fila(SECRETO(yo), 40000, "WARRIOR", true),
  fila(SECRETO("Brisa"), 30000, "ROGUE"), fila(SECRETO("Roca"), 20000, "PALADIN"), fila(SECRETO("Colmillo"), 3000, "PRIEST"),
}
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetCombatSessionFromType = function() return { combatSources = FILAS, maxAmount = 0, totalAmount = 0 } end,
  GetCombatSessionFromID = function() return { combatSources = {} } end,
  GetAvailableCombatSessions = function() return {} end,
  GetSessionDurationSeconds = function() return 40 end,
}
local mz = MAZMORRA_SECRETA({})
FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)

PASO("2. el Podio no relee los nombres secretos del medidor y guarda tu fila", function()
  vistos = {}
  Po.Foto()
  Po.Calcular({}, "El Salón de Señores Feudales", "mazmorra")
  local d = Rs and Rs.Tuyo and Rs.Tuyo("dano")
  local n = vistos["Podio.lua"] or 0
  REVISA(n <= 6, "el Podio preguntó " .. n .. " veces por un nombre secreto (bastaba con la primera lectura)")
  local filas = Po.LeerTipo("DamageDone")
  local mia = filas[yo]
  REVISA(mia and mia.yo and mia.valor == 40000, "tu fila se tira aunque su número sí se puede leer")
  REVISA(d == 40000, "tu daño adentro no sale de tu fila del medidor: " .. tostring(d))
end)

PASO("3. un globo secreto basta: los PNJ nuevos de la mazmorra no se preguntan uno por uno", function()
  local AD = AlfaDatos
  mz.lineas = {}
  for i = 1, 10 do AD.Nombre("pnj", 990100 + i) end
  local n = 0
  for _, l in ipairs(mz.lineas) do if l[1] == "GetHyperlink" then n = n + 1 end end
  REVISA(n <= 1, "se preguntó al servidor por " .. n .. " PNJ en una mazmorra que ya dio su nombre en secreto")
  -- (afuera, tras la pantalla de carga, se vuelve a preguntar)
  mz.Salir()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  RUN_TIMERS(2)
  local pidio = false
  local habia = rawget(_G, "C_TooltipInfo")
  C_TooltipInfo = habia or {}
  local gh = C_TooltipInfo.GetHyperlink
  C_TooltipInfo.GetHyperlink = function(...) pidio = true return gh and gh(...) or nil end
  AD.Nombre("pnj", 990200)
  C_TooltipInfo.GetHyperlink = gh
  C_TooltipInfo = habia
  REVISA(pidio, "afuera ya no se pregunta el nombre de un PNJ nuevo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
