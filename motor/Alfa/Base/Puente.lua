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

-- Lo oculto, mientras sea del motor (Varios.lua).
B.LeerOculto = function() local f = ns.Hidden return f and f() end
B.PonerOculto = function(si) local f = ns.SetHidden if f then f(si) end end
B.LeerConFlecha = function() local f = ns.HideKeepsArrow return f and f() end
B.PonerConFlecha = function(si) local f = ns.SetHideKeepsArrow if f then f(si) end end

-- Los textos que la base toma del motor («Commands», las comillas de cada idioma).
B.Traducir = function(clave)
	local L = ns.L
	return type(L) == "table" and rawget(L, clave) or nil
end

-- Antes de lo de N.AlCargar, el estado oculto del personaje, como lo leía el
-- motor antes de su cola de carga (sin avisar a nadie: así era).
B.AntesDeCargar(function()
	local s = AlfaCharDB
	if type(s) ~= "table" or s.hidden ~= true or B.Oculto() then return end
	B.EnSilencio(function()
		if s.hideKeepsArrow == true then B.OcultarConFlecha(true) end
		B.Ocultar(true)
	end)
end)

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
