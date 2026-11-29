-- Banco 1.5.0 (paquete 5): el puente de las pruebas viejas a la navegación propia.
--
-- Desde la 1.5.0 la flecha, el destino, la ruta, los horarios y los avisos de
-- transporte son de N.Viaje (motor/Alfa/Viaje); ya no le preguntan nada al
-- Nav del motor. Muchas pruebas de antes simulaban al motor («la flecha» era
-- un Nav.SetTarget de mentira, la ruta un Nav.travel, los horarios un
-- Transit). Este puente hace que lo que una prueba le pone al motor lo use
-- también lo propio, igual que el «puente 1.4.9» de cada prueba: cada función
-- de N.Viaje mira, al llamarse, si la prueba le cambió su pareja al motor
-- (con `t[k] = v` o con rawset) y entonces usa esa:
--   Nav.SetTarget / GetTarget / ReleaseTarget / Sample / ...  -> N.Viaje.Destino / DestinoActual / Soltar / Muestra / ...
--   Nav.travel.Active / CurrentLeg / ...                       -> N.Viaje.Seguimiento() (los mismos nombres)
--   Transit.Now / NextDeparture / NextArrival / Riding / Caption -> N.Viaje.Horarios() (los mismos nombres)
-- Una prueba que simula N.Viaje directamente (las nuevas) manda sobre esto.
-- Sin el motor (el banco de la 1.5.1), no hace nada. Lo carga tools/banco/run.py
-- después de los addons y antes de la escena.

local V = rawget(_G, "AlfaViaje")
local A = rawget(_G, "Alfa")
if type(V) ~= "table" or type(A) ~= "table" then return end
local Nav = rawget(A, "Nav")
if type(Nav) ~= "table" then return end

local A_VIAJE = {
	SetTarget = "Destino", GetTarget = "DestinoActual", IsOverride = "DestinoPropio",
	ClearTarget = "Borrar", ReleaseTarget = "Soltar", KeepTarget = "Retener", IsHeld = "Retenido",
	Hold = "Sostener", Unhold = "DejarDeSostener", MoveTarget = "Mover",
	GetTargetWorld = "MundoDestino", GetTargetZoneName = "ZonaDestino", TargetOffset = "Desfase",
	GetDistance = "DistanciaDestino", NextSpot = "OtroPunto",
	StartTrip = "Empezar", Trip = "ViajeActual", EndTrip = "Terminar", BackToGuide = "VolverALaGuia",
	Sample = "Muestra", FloorHint = "Piso", IsHiddenState = "EstadoOculto", GetRoute = "Tramos",
}

-- Cada propia[nuevo] mira si motor[viejo] ya no es lo que había al cargar.
local function puentear(motor, propia, mapa)
	if motor == propia then return end -- (el código de antes da la misma tabla: nada que puentear)

	for viejo, nuevo in pairs(mapa) do
		local delMotor, mio = rawget(motor, viejo), propia[nuevo]
		if type(mio) == "function" then
			propia[nuevo] = function(...)
				local m = rawget(motor, viejo)
				if type(m) == "function" and m ~= delMotor then return m(...) end
				return mio(...)
			end
		end
	end
end

puentear(Nav, V, A_VIAJE)

local S = V.Seguimiento and V.Seguimiento()
local T = rawget(Nav, "travel")
if type(S) == "table" and type(T) == "table" then
	local m = {}
	for _, k in ipairs({ "Active", "CurrentLeg", "NextLeg", "CurrentLabel", "Remaining", "PlaceName", "TakeWarning" }) do m[k] = k end
	puentear(T, S, m)
end

local X = V.Horarios and V.Horarios()
local Tr = rawget(A, "Transit")
if type(X) == "table" and type(Tr) == "table" then
	local m = {}
	for _, k in ipairs({ "Now", "NextDeparture", "NextArrival", "Riding", "Caption" }) do m[k] = k end
	puentear(Tr, X, m)
end

-- Lo que la navegación lee del juego (N.Cliente): lo que una prueba vieja le
-- pone a Compat (el mundo de mentira de la prueba) lo ve también N.Cliente.
local Cp, Cl = rawget(A, "Compat"), rawget(_G, "AlfaBase") and AlfaBase.Cliente
if type(Cp) == "table" and type(Cl) == "table" then
	puentear(Cp, Cl, {
		MapToWorld = "MapaAMundo", WorldToMap = "MundoAMapa", GetPlayerWorldPosition = "PosicionJugador",
		IsInInstance = "EnInstancia", IsOnTaxi = "EnVuelo", GetPlayerFacing = "Orientacion", InCombat = "EnCombate",
	})
end
