-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, nº 5): pides un viaje que sale de la zona con misiones listas aquí: «Antes de irte».
-- Desde la 1.5.0 esperaba un mensaje que ya nadie manda. Con el viaje de verdad (la ruta la arma Alfa).
PRUEBA_AREA("antes de irte")
JUGADOR_TOXIC()
local FILAS = { { title = "Los Humedales", isHeader = true }, { questID = 471, title = "Prueba de colmillos", isHeader = false } }
C_QuestLog.GetNumQuestLogEntries = function() return #FILAS, #FILAS end
C_QuestLog.GetInfo = function(i) return FILAS[i] end
GetRealZoneText = function() return "Los Humedales" end
FIEL_POSICION(0, -3809, -829) -- Puerto de Menethil
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local K, V = N.Kit, N.Viaje
local listas = { [471] = true }
N.Cliente.ListaParaEntregar = function(q) return listas[q] == true end
local avisos = {}
K.Aviso = function(o) avisos[#avisos + 1] = tostring(o.titulo) return nil end
K.PorLya = function() return false end
local function cuantos() local n = 0 for _, t in ipairs(avisos) do if t:find("Antes de irte", 1, true) then n = n + 1 end end return n end
local Sz = NS_OF("Alfa_Rutas").SalirZona

PASO("con un viaje tuyo lejos, avisa una vez", function()
  Sz.Olvidar()
  V.Destino(1434, 27, 77, "Bahía del Botín")
  CUADROS_JUEGO(4, 30)
  RUN_TIMERS(3)
  local legs = V.Tramos()
  REVISA(Sz.SaleDeLaZona(legs, 1), "el viaje de prueba no vuela: no prueba nada")
  REVISA(cuantos() == 1, "avisó " .. cuantos() .. " veces, no una")
  Sz.Olvidar()
  V.Destino(1434, 27, 77, "Bahía del Botín") -- otro viaje igual: otra vez se mira
  CUADROS_JUEGO(4, 30) RUN_TIMERS(3)
  REVISA(cuantos() == 2, "el segundo viaje no avisó")
end)

PASO("cerca, o sin nada que entregar aquí, nada", function()
  avisos = {}
  Sz.Olvidar()
  V.Destino(1437, 15, 55, "Aquí cerca")
  CUADROS_JUEGO(4, 30) RUN_TIMERS(3)
  REVISA(cuantos() == 0, "avisó con un viaje dentro de la zona")
  listas = {}
  V.Destino(1434, 27, 77, "Bahía del Botín")
  CUADROS_JUEGO(4, 30) RUN_TIMERS(3)
  REVISA(cuantos() == 0, "avisó sin misiones listas")
end)

PRUEBA_FIN()
