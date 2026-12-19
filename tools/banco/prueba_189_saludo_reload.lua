-- Prueba de la 1.8.9 (mejora 10): «La manada te saluda» no se repite con /reload.
--
-- «Andan conectados: ...» sale 30 s después de entrar, una vez por sesión... pero la «sesión» era una variable del
-- archivo: con /reload volvía a false y el saludo salía otra vez. Ahora también se anota cuándo se dijo (por personaje)
-- y no se repite en 3 horas. Entrar al día siguiente, sí saluda.
-- KPI: saludos tras un /reload 1 -> 0.
PRUEBA_AREA("1.8.9 el saludo de la manada y el /reload")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mn = NS_OF("Alfa_Manada")
local Sa = Mn.Saludo

IsInGuild = function() return true end
GetNumGuildMembers = function() return 3, 3 end
GetGuildRosterInfo = function(i)
  local f = ({ { "Yo Mismo", true, "Ventormenta" }, { "Ana Smith", true, "Bosque de Elwynn" }, { "Beto Ruiz", true, "Durotar" } })[i]
  if not f then return nil end
  return f[1], "Lobo", 1, 30, "Guerrero", f[3], "", "", f[2], 0, "WARRIOR", 0, 0, false
end
local dichos = {}
local aviso = K.Aviso
K.Aviso = function(o) dichos[#dichos + 1] = o return true end
local reloj = time
local ahora = reloj and reloj() or 1796180000
time = function(t) if t then return os.time(t) end return ahora end

PASO("1. Entras: la primera vez saluda", function()
  Sa.Olvidar()
  REVISA(Sa.Recargar ~= nil, "no existe Saludo.Recargar (la prueba del /reload)")
  REVISA(Sa.Decir() == true, "no saludó con la manada conectada")
end)

PASO("2. /reload a los 5 minutos: no vuelve a saludar", function()
  ahora = ahora + 300
  Sa.Recargar()
  local antes = #dichos
  REVISA(Sa.Decir() == false, "con /reload saludó otra vez")
  REVISA(#dichos == antes, "salió otra tarjeta con /reload")
end)

PASO("3. A las 4 horas (otra sesión) sí saluda", function()
  ahora = ahora + 4 * 3600
  Sa.Recargar()
  REVISA(Sa.Decir() == true, "pasadas 4 horas no saludó")
end)

PASO("4. Un reloj de la PC que retrocede no deja callada para siempre", function()
  ahora = ahora - 10 * 3600
  Sa.Recargar()
  REVISA(Sa.Decir() == true, "con la hora de la PC hacia atrás se quedó callada")
end)

K.Aviso = aviso
time = reloj
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
