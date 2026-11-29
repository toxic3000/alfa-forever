-- Alfa - Base: el puente entre el motor y la base propia de Alfa (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Carga justo después de Core/Init.lua del motor (una línea en Core.xml,
-- tools/parches.py). Desde aquí el motor corre ENCIMA de AlfaBase: sus
-- ns.On/Off/Fire, eventos, ajustes, carga, tiempos, comandos y ganchos de los
-- globos son los de la base. Así hay un solo bus de mensajes, un solo registro
-- de ajustes y un solo /alfa, y lo que hoy es del motor se puede ir quitando
-- módulo por módulo sin que nada se parta.
--
-- Lo que Init.lua registró antes de este archivo (su ADDON_LOADED, su
-- PLAYER_LOGIN, los avisos de acciones bloqueadas) sigue en su propio marco:
-- cuando lo quita, ns.UnregisterEvent lo manda allá. Justo antes de que el
-- motor lea lo guardado (su ADDON_LOADED), la base lo lee primero, así
-- «cuenta nueva» y «personaje nuevo» salen bien en cualquier orden.

local _, ns = ...
local B = AlfaBase
if type(B) ~= "table" then return end

-- Lo del motor que se sigue usando después de tapar sus nombres.
local motorQuitarEvento = ns.UnregisterEvent

-- nombre del motor -> nombre de la base
local MAPA = {
	On = "Escuchar", Off = "Soltar", Fire = "Emitir",
	RegisterEvent = "Evento",
	Get = "Ajuste", Set = "PonerAjuste", GetDefault = "AjusteDeFabrica", RegisterDefaults = "Fabrica",
	ResetSettings = "RestablecerAjustes", DB = "BaseAjustes",
	IsNewAccount = "CuentaNueva", IsNewCharacter = "PersonajeNuevo",
	OnInit = "AlCargar", OnLogin = "AlConectar", IsLoggedIn = "Conectado",
	After = "Despues", NewTicker = "Repetidor", NewTimer = "Temporizador",
	Safe = "Protegido", SafeCall = "LlamarProtegido",
	RegisterCommand = "Comando", RunCommand = "CorrerComando", Print = "Escribir",
	RegisterOptions = "Pagina",
}
for viejo, nuevo in pairs(MAPA) do ns[viejo] = B[nuevo] end

ns.UnregisterEvent = function(ev, fn)
	if B.QuitarEvento(ev, fn) then return end
	-- Uno de Init.lua: su ADDON_LOADED está por leer lo guardado.
	if ev == "ADDON_LOADED" then B.LeerGuardadas() end
	return motorQuitarEvento(ev, fn)
end

-- Los desvíos de mensajes (Core/Reemplazos.lua, el reporte de Alfa): la tabla de la base.
ns.DesviosDeMensajes = B.Desvios

-- La época de las vistas de pasos del motor (Engine.GetStepView) sube con cada reparto.
B.AlRepartir = function() ns.epocaVista = (ns.epocaVista or 0) + 1 end

-- Los errores: también al informe de la sesión del motor (UI/Report.lua).
B.AlAnotar(function(err) local nota = ns.NoteError if nota then nota(err) end end)

-- 1.4.8: lo oculto y la capa son de Alfa (Capa.lua): el motor usa los mismos.
-- Lo que Init.lua guarda en sus locales (su capa vieja, su «oculto») ya no
-- cuenta: cada nombre que lo leía pasa aquí a la base.
local CAPA = {
	UIParent = "Capa", Hidden = "Oculto", SetHidden = "Ocultar", ToggleHidden = "AlternarOculto",
	HideKeepsArrow = "OcultoConFlecha", SetHideKeepsArrow = "OcultarConFlecha", ArrowHidden = "FlechaOculta",
	CloseOnEscape = "CerrarConEsc", GamepadUI = "MandoActivo", CreateFrameUnder = "MarcoBajo",
	DragLocked = "ArrastreBloqueado", PlaySound = "SonidoDelMotor", PlaySoundFile = "SonidoDelMotor",
	GuideShown = "GuiaVisible",
}
for viejo, nuevo in pairs(CAPA) do ns[viejo] = B[nuevo] end

-- Lo que el puente todavía lee del motor, por su nombre (se va con el motor):
--   GuideWindowOn   la ventana de guía prendida (lo que va con la guía la sigue)
--   MapFrames.era   los marcos de la época clásica de las guías (Core/Guides.lua)
--   Codex.Zone      el nombre de una zona que el juego no nombra
--   Nav             1.5.0: solo para saber si el motor sigue cargado (B.NavDelMotor,
--                   Alfa_Comodidades) y pasarle a N.Viaje lo que su código le pide (abajo)
--   Engine          lo que la flecha lee de la guía del motor mientras no haya AlfaGuia

local function delMotor(nombre) return ns[nombre] end
B.NavDelMotor = function() return delMotor("Nav") end
B.GuiaAbierta = function()
	local f = delMotor("GuideWindowOn")
	return f == nil or f()
end

---------------------------------------------------------------------------
-- 1.5.0 (paquete 5): la navegación es toda de Alfa (motor/Alfa/Viaje: el
-- destino, la ruta, la caminata, los horarios, los nombres; la flecha y los
-- avisos de transporte la siguen a ella). Del motor no se lee nada para
-- navegar. Mientras su código siga cargado, dos cosas van por aquí, por
-- nombre (se van con él):
--   * lo que su código todavía le pide a su Nav (la ventana de guía, sus
--     comodidades, /alfa way) va a N.Viaje: un solo destino para todos;
--   * B.GuiaDelMotor(): lo que la flecha lee de una guía (su punto al entrar,
--     el otro lugar de un área, la vista de un paso) mientras no haya AlfaGuia.
---------------------------------------------------------------------------
do
	-- Nav.<nombre del motor> -> N.Viaje.<nombre propio> (las mismas firmas)
	local A_VIAJE = {
		SetTarget = "Destino", GetTarget = "DestinoActual", IsOverride = "DestinoPropio",
		ClearTarget = "Borrar", ReleaseTarget = "Soltar", KeepTarget = "Retener", IsHeld = "Retenido",
		Hold = "Sostener", Unhold = "DejarDeSostener", MoveTarget = "Mover",
		GetTargetWorld = "MundoDestino", GetTargetZoneName = "ZonaDestino", TargetOffset = "Desfase",
		GetDistance = "DistanciaDestino", NextSpot = "OtroPunto",
		StartTrip = "Empezar", Trip = "ViajeActual", EndTrip = "Terminar", BackToGuide = "VolverALaGuia",
	}
	B.AlCargar(function()
		local Nv, V = delMotor("Nav"), B.Viaje
		if type(Nv) ~= "table" or type(V) ~= "table" or Nv.alfaViaje then return end
		Nv.alfaViaje = true
		for viejo, nuevo in pairs(A_VIAJE) do
			local fn = V[nuevo]
			if type(fn) == "function" then Nv[viejo] = function(...) return fn(...) end end
		end
		-- La flecha y sus ranuras, las de N.Viaje (las mismas tablas).
		Nv.arrow = V.Flecha and V.Flecha() or Nv.arrow
		Nv.ResetArrowPosition = V.RestablecerFlecha or Nv.ResetArrowPosition
		Nv.VentanasDeAlfa = V.VentanasDeAlfa or Nv.VentanasDeAlfa
		Nv.alerts = V.Avisos or Nv.alerts


	end)

	-- La guía del motor, para la flecha (V.Guia(), cuando no hay AlfaGuia).
	local guia
	B.GuiaDelMotor = function()
		local E = delMotor("Engine")
		if type(E) ~= "table" then return nil end
		if guia and guia.E == E then return guia end
		guia = {
			E = E,
			Destino = function() return E.GetWaypoint and E.GetWaypoint() or nil end,
			OtroPunto = function(t, i)
				if not (E.CycleSpot and t and t.stepIndex and t.goalIndex) then return false end
				return E.CycleSpot(t.stepIndex, t.goalIndex, i) ~= nil
			end,
			Vista = function(i) return E.GetStepView and E.GetStepView(i) or nil end,
			Guia = function() return E.GetGuide and E.GetGuide() or nil end,
		}
		return guia
	end
end
setmetatable(B.Cliente.MARCOS_ERA, { __index = function(_, mapa)
	local m = delMotor("MapFrames")
	return type(m) == "table" and type(m.era) == "table" and m.era[mapa] or nil
end })
B.Cliente.NombreMapaRespaldo = function(mapa)
	local X = delMotor("Codex")
	if type(X) ~= "table" or not (X.IsLoaded and X.IsLoaded() and X.Zone) then return nil end
	local z = X.Zone(mapa)
	return type(z) == "table" and z.name or nil
end

-- Los textos que la base toma del motor («Commands», las comillas de cada idioma).
B.Traducir = function(clave)
	local L = ns.L
	return type(L) == "table" and rawget(L, clave) or nil
end

-- /alfa rendimiento lee ns.loadClock: las medidas de la base (lo que Init.lua
-- escribe ahí ya no cuenta: sus colas están vacías).
ns.loadClock = setmetatable({}, { __index = B.medidas, __newindex = function() end })

-- /alfa: el de la base (Init.lua lo acaba de poner al del motor).
B.PonerBarra()

-- Los ganchos de los globos (Core/Hooks.lua carga después y se asigna ns.Hooks):
-- se queda con los de la base; los de Hooks.lua no se usan.
local GANCHOS = {
	ItemLines = B.LineasObjeto, UnitLines = B.LineasUnidad, ObjectLines = B.LineasObjetoMundo,
	ItemClick = B.ClicObjeto, AddLine = B.AgregarLinea,
	OnItemTooltip = B.AlGloboObjeto, OnUnitTooltip = B.AlGloboUnidad, OnObjectTooltip = B.AlGloboMundo,
	OnItemClick = B.AlClicObjeto,
}
if getmetatable(ns) == nil then
	setmetatable(ns, { __newindex = function(t, k, v)
		if k == "Hooks" then
			rawset(t, k, GANCHOS)
			setmetatable(t, nil)
			return
		end
		rawset(t, k, v)
	end })
else
	rawset(ns, "Hooks", GANCHOS)
end

-- 1.4.8 (paquete E): las comodidades que Alfa ya hace con código propio
-- (src/Alfa_Comodidades/Calidad.lua, AlfaComodidades.PROPIAS) el motor ya no
-- las hace. Sin Alfa_Comodidades cargado, todo sigue con el motor.
B.ComodidadesCedidas = true
B.AlCargar(function()
	local Q = ns.QoL
	if type(Q) ~= "table" or type(Q.On) ~= "function" or Q.alfaCedido then return end
	local on = Q.On
	Q.alfaCedido = true
	Q.On = function(clave)
		local C = rawget(_G, "AlfaComodidades")
		if type(C) == "table" and type(C.PROPIAS) == "table" and C.PROPIAS[clave] then return false end
		return on(clave)
	end
end)
-- Lo que la guía pide para un paso de más adelante tampoco se vende.
B.AlConectar(function()
	local C, Q = rawget(_G, "AlfaComodidades"), ns.QoL
	if type(C) == "table" and C.Proteger and type(Q) == "table" and type(Q.Kept) == "function" then
		C.Proteger("guia", function(id) return Q.Kept(id) ~= nil end)
	end
	-- 1.5.0 (paquete 4): el botón de raros (AlfaRareButton, de Comodidades) toma
	-- los raros cerca del motor hasta que Alfa tenga los suyos.
	local R = ns.Rares
	if type(C) == "table" and type(C.FuenteRaros) == "function" and type(R) == "table" and type(R.Nearby) == "function" then
		C.FuenteRaros("motor", function() return R.Nearby() end)
	end
end)
-- 1.5.0 (paquete 4): con la bitácora llena, la guía del motor no acepta sola una
-- misión (el parche de la 1.3.7 en Automation.lua pregunta ns.LogFullHold): lo
-- decide Alfa_Comodidades (AlfaComodidades.BitacoraLlena, que avisa una vez).
ns.LogFullHold = function(q)
	local C = rawget(_G, "AlfaComodidades")
	if type(C) == "table" and type(C.BitacoraLlena) == "function" then return C.BitacoraLlena(q) and true or false end
	return false
end

-- 1.5.0 (paquete 6): N.Reemplazar es un registro propio (Alfa_Nucleo/Nucleo.lua);
-- lo que el motor todavía dibuja por su cuenta (tarjetas, avisos de la guía) se
-- le pasa por aquí mientras el motor exista.
B.Reemplazar = function(clave, fn, visible)
	if type(ns.Reemplazar) == "function" then return ns.Reemplazar(clave, fn, visible) end
	return false
end
