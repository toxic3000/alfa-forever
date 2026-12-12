-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- 1.7.2 (6): los datos de misiones (~50 ms de un jalón en el juego) se leían 5 s después de entrar, ya jugando. Si la vez
-- pasada se usaron, se leen bajo la pantalla de carga, callados: nadie los da por cargados hasta que alguien los pide.
-- Lo mismo la red de viajes (Alfa_Viajes, ~15 ms leerla y armarla en el primer segundo).
PRUEBA_AREA("1.7.2 datos")
local AD, N = AlfaDatos, AlfaNucleo
local viajes = C_AddOns.IsAddOnLoaded("Alfa_Viajes") and true or false
local cargados = C_AddOns.IsAddOnLoaded("Alfa_Datos") and true or false
if BANCO_FASE_RECARGA == 1 then
  PASO("la primera vez, nada se lee por adelantado", function()
    REVISA(not cargados and not viajes, "se leyó sin que nadie lo hubiera usado")
  end)
else
  PASO("la segunda, ya están en memoria antes de entrar, y callados", function()
    REVISA(cargados, "no se leyeron bajo la pantalla de carga")
    REVISA(not AD.Listo(), "se dan por cargados sin que nadie los pida")
    REVISA(AD.Precargado and AD.Precargado(), "no dice que están en memoria")
    REVISA(viajes, "la red de viajes no se leyó bajo la pantalla de carga")
    REVISA(not N.Viaje.Listo(), "la red de viajes se da por cargada sin que nadie la pida")
  end)
end
-- (lo que de verdad llama a LoadAddOn mientras juegas, y cuándo se enteran los demás)
local pedidos, avisos, primero = 0, 0, nil
local avisosViaje = 0
N.Escuchar("ALFA_VIAJES_LISTOS", function() avisosViaje = avisosViaje + 1 end)
local f0 = C_AddOns.LoadAddOn
C_AddOns.LoadAddOn = function(n, ...)
  if (n == "Alfa_Datos" or n == "Alfa_Viajes") and not C_AddOns.IsAddOnLoaded(n) then pedidos = pedidos + 1 end
  return f0(n, ...)
end
N.Escuchar("ALFA_DATOS_LISTOS", function() avisos = avisos + 1 primero = primero or NOW - ENTRADA_EN end)
JUGADOR_TOXIC()
ENTRAR_FIEL()
CUADROS_JUEGO(8, 60)
-- (lo que hace una misión en tu registro a los 5 s: pedirlos)
REVISA(AD.Listo() or AD.Cargar(), "no los da al pedirlos")
CUADROS_JUEGO(1, 60)
PASO("quien los usa los tiene igual, con su aviso, y ya jugando no se lee nada", function()
  REVISA(AD.Listo(), "no están")
  REVISA(avisos == 1, "el aviso salió " .. avisos .. " veces")
  REVISA(AD.Mision(62) ~= nil, "no contesta una misión")
  REVISA(N.Viaje.Cargar() and N.Viaje.Listo(), "la red de viajes no está")
  REVISA(avisosViaje == 1, "el aviso de la red de viajes salió " .. avisosViaje .. " veces")
  local n = N.Viaje.Nodo(2)
  REVISA(n and n.c == 0 and n.wx, "no contesta un maestro de vuelo")
  if BANCO_FASE_RECARGA == 2 then REVISA(pedidos == 0, "se leyeron a los " .. tostring(primero) .. " s, ya jugando") end
end)
print("DATOS: listos a los " .. string.format("%.1f", primero or -1) .. " s; paquetes leídos ya jugando: " .. pedidos)
PASO("si nadie los pide una sesión, la que sigue ya no los lee por adelantado", function()
  REVISA(AlfaNucleoDB.nucleo.usaDatos == true, "no anotó que se usan")
  if BANCO_FASE_RECARGA ~= 2 then return end
  -- (como si el paquete no hubiera llegado: se carga igual que antes)
  AD.Olvidar()
  REVISA(not AD.Precargado() and not AD.Listo(), "olvidar no lo suelta")
end)
PRUEBA_FIN()
