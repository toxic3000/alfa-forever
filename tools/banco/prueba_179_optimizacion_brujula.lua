-- Prueba de la 1.7.9 (mejora 22): entrar a una mazmorra sin el tirón de la brújula.
--
-- Las dos sesiones del 14/12 que empezaron dentro de una mazmorra tuvieron 78-80 ms al entrar; la brújula
-- (Brujula.lua, Bj.Pintar) armaba la placa, leía el plano y pintaba todo en un cuadro (50-55 ms). Ahora la primera
-- pintura de cada entrada va en tres cuadros; las siguientes (cada 2 s, con un jefe, tus misiones) siguen en uno.
-- Se mide con el reloj de la máquina (PERFIL_RELOJ) qué cuadro hizo qué, y que la placa sí sale.
PRUEBA_AREA("1.7.9 optimizacion, brujula")
local adentro, instancia, nombreInst = false, 36, "Las Minas de la Muerte"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
local reloj = PERFIL_RELOJ or os.clock
debugprofilestop = function() return reloj() * 1000 end
PRUEBA_ENTRAR()
local Mz = NS_OF("Alfa_Mazmorras")
local Bj = Mz.Brujula
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
local CM = C_Map
local real = CM.GetBestMapForUnit
CM.GetBestMapForUnit = function(u) if adentro then return nil end return real(u) end
local UP0 = UnitPosition
UnitPosition = function(u) if adentro then return nil end return UP0 and UP0(u) end

-- (qué cuadro armó la placa, cuál leyó el plano y cuál la mostró)
local cuadro = 0
local en = {}
local leer = Bj.Leer
Bj.Leer = function(...) en.leer = en.leer or cuadro return leer(...) end
local pintar = Bj.Pintar
local tiempos = {}
Bj.Pintar = function(...)
  local t0 = reloj()
  local r = pintar(...)
  tiempos[#tiempos + 1] = ("%.1f"):format((reloj() - t0) * 1000)
  return r
end

local function cuadros(n)
  for _ = 1, n do
    cuadro = cuadro + 1
    local placa = Bj.Placa()
    if placa and not en.armar then en.armar = cuadro - 1 end
    NOW = NOW + 1 / 60
    RUN_TIMERS(1) -- (una pasada de los temporizadores = un cuadro: lo de N.Despues(0) corre en la siguiente)
    placa = Bj.Placa()
    if placa and not en.armar then en.armar = cuadro end
    if placa and placa:IsShown() and not en.mostrar then en.mostrar = cuadro end
  end
end

PASO("la primera pintura al entrar va en tres cuadros", function()
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cuadros(90)
  print("PRUEBA: cada pintura (ms): " .. table.concat(tiempos, ", ", 1, math.min(#tiempos, 6)))
  print(("PRUEBA: armar en el cuadro %s, leer en %s, mostrar en %s"):format(tostring(en.armar), tostring(en.leer), tostring(en.mostrar)))
  if not REVISA(en.armar and en.leer and en.mostrar, "la brújula no se armó, no leyó el plano o no salió") then return end
  REVISA(en.leer > en.armar, "armar la placa y leer el plano fueron en el mismo cuadro")
  REVISA(en.mostrar > en.leer, "leer el plano y pintar la placa fueron en el mismo cuadro")
  REVISA(en.mostrar - en.armar <= 6, "la placa tardó demasiados cuadros en salir: " .. (en.mostrar - en.armar))
end)

PASO("las pinturas siguientes van en un cuadro", function()
  local placa = Bj.Placa()
  local antes = Bj.partes
  Bj.Pintar()
  REVISA(placa:IsShown(), "la placa se escondió al repintarla")
  REVISA(Bj.partes == 3, "repintar la volvió a partir: " .. tostring(Bj.partes) .. " (antes " .. tostring(antes) .. ")")
end)

PASO("salir y volver a entrar la parte otra vez", function()
  adentro = false
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
  REVISA(not Bj.Placa():IsShown(), "la placa sigue afuera")
  adentro = true
  en = {}
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  en.armar = cuadro
  cuadros(90)
  REVISA(en.leer and en.mostrar and en.mostrar > en.leer, "al volver a entrar, leer y pintar fueron en el mismo cuadro")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
