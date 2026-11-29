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
local function delMotor(nombre) return ns[nombre] end
B.GuiaAbierta = function()
	local f = delMotor("GuideWindowOn")
	return f == nil or f()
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
end)
