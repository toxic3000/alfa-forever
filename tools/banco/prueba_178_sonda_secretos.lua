-- Prueba de la 1.7.8: la sonda de lo que llega en secreto dentro de las mazmorras de Forever.
--
-- El banco no sabía qué da en secreto Forever FUERA de pelea en sus mazmorras: el 14/12 fue el texto
-- del globo de una criatura (DatosPropios.lua:3646), desde una cola que solo se frenaba en pelea.
-- Ahora, dentro de una instancia, N.Secreto que dice «sí» anota quién preguntó (archivo:línea de
-- Alfa, sin nombres) y si había pelea, en AlfaNucleoDB.medidas.secretos (los 20 primeros lugares).
-- Aquí: 3 lecturas secretas desde 3 líneas de un archivo de Alfa: dentro, 3 lugares; fuera, 0.
PRUEBA_AREA("1.7.8 sonda de secretos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = N.Medidas

-- (la pila como la da el juego: el banco da "" de fábrica)
local ds = debugstack
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
local dentro, pelea = false, false
local II, ICL = IsInInstance, InCombatLockdown
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
InCombatLockdown = function() return pelea end

-- Tres lugares de «un archivo de Alfa» que preguntan por un secreto.
local leer = loadstring(table.concat({
  "local N, s = ...",
  "local a = N.Secreto(s)",
  "local b = N.Secreto(s)",
  "local c = N.Secreto(s)",
  "return a and b and c",
}, "\n"), "@Alfa_Prueba/Sonda.lua")

local function lugares()
  if not (type(M) == "table" and type(M.Secretos) == "function") then return nil end
  local n = 0
  for _, e in ipairs(M.Secretos()) do if tostring(e.d):find("^Alfa_Prueba/Sonda%.lua:") then n = n + 1 end end
  return n
end

PASO("fuera de una mazmorra no se anota nada", function()
  REVISA(leer(N, SECRETO("Señor feudal")) == true, "N.Secreto no reconoció el secreto")
  local n = lugares()
  if not REVISA(n ~= nil, "no existe N.Medidas.Secretos (la sonda)") then return end
  REVISA(n == 0, "fuera de una mazmorra se anotaron " .. n .. " lugares")
end)

PASO("dentro: 3 lecturas secretas dan 3 lugares, sin nombres", function()
  dentro = true
  leer(N, SECRETO("Señor feudal"))
  leer(N, SECRETO("Señor feudal"))
  local n = lugares()
  if not REVISA(n ~= nil, "no existe N.Medidas.Secretos (la sonda)") then return end
  REVISA(n == 3, "dentro se anotaron " .. n .. " lugares (debían ser 3)")
  for _, e in ipairs(M.Secretos()) do
    REVISA(not tostring(e.d):find("feudal", 1, true), "la sonda guardó un nombre: " .. tostring(e.d))
    if tostring(e.d):find("^Alfa_Prueba/") then
      REVISA(e.c == 0, "fuera de pelea se anotó como pelea")
      REVISA(e.n == 2, "el mismo lugar se contó " .. tostring(e.n) .. " veces (debían ser 2)")
    end
  end
  REVISA(N.FaltaProbar and not N.FaltaProbar("nucleo.secretos"), "la sonda no marcó «nucleo.secretos» en /alfa confirmar")
end)

PASO("llena, se apaga sola", function()
  pelea = true
  for i = 1, 30 do
    local f = loadstring("local N, s = ... local r = N.Secreto(s) return r", "@Alfa_Prueba/Mas" .. i .. ".lua")
    f(N, SECRETO("x"))
  end
  pelea = false
  print(("PRUEBA: la sonda guardó %d lugares"):format(#M.Secretos()))
  REVISA(#M.Secretos() <= M.SECRETOS_TOPE, "la sonda guardó " .. #M.Secretos() .. " lugares (tope " .. M.SECRETOS_TOPE .. ")")
  REVISA(N.AlSecreto == nil, "llena, la sonda sigue mirando la pila")
end)

debugstack, IsInInstance, InCombatLockdown = ds, II, ICL
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
