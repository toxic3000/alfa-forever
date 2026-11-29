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
--   Nav             1.4.9: el destino de la flecha, mientras la flecha sea del motor
--                   (motor/Alfa/Viaje/Viaje.lua le pasa Destino, Soltar, ... tal cual)
local function delMotor(nombre) return ns[nombre] end
B.NavDelMotor = function() return delMotor("Nav") end
B.GuiaAbierta = function()
	local f = delMotor("GuideWindowOn")
	return f == nil or f()
end

---------------------------------------------------------------------------
-- 1.4.9 (paquete E): la entrega de la flecha. La flecha sigue la ruta de Alfa
-- (motor/Alfa/Viaje/Seguir.lua); del motor queda solo lo que Alfa todavía no
-- sabe hacer, y todo se lee aquí, por su nombre (se va con el motor):
--   B.MuestraDirecta()      Nav.Sample del motor yendo DERECHO al destino (sin
--                           seguir su propia ruta): la llegada, el piso, el
--                           camino a pie medido del último tramo
--   B.PisoDelMotor()        "up" | "down" | nil (de esa muestra)
--   B.MotorCaminaA(c, x, y, r) -> bool  la ruta del motor, desde su tramo de
--                           ahora, solo camina (o toma un elevador) hasta ahí:
--                           la caminata la guía él (sus caminos, elevadores,
--                           puertas, puentes, pueblos enemigos)
--   B.HorariosDelMotor()    Nav/Transit.lua (los horarios vistos de barcos y zepelines)
--   B.TransporteDelMotor(kind, desde, hasta) -> id, lado, nombreDesde, nombreHasta
--   B.LugarDelMotor(kind, c, x, y, nodo) -> nombre   (un maestro de vuelo, un portal)
-- Todo pasa por B.NavDelMotor(): si dice nil (el banco «sin motor», la 1.5.0),
-- N.Viaje lo hace todo solo.
-- Y el botón seguro de la piedra (QoL/Buttons.lua) también sale con un tramo
-- de piedra de la ruta de Alfa.
---------------------------------------------------------------------------
do
	local directa = false
	local function envolverAim(Tr)
		if type(Tr) ~= "table" or Tr.alfaDirecta or type(Tr.Aim) ~= "function" then return end
		local aim = Tr.Aim
		Tr.alfaDirecta = true
		Tr.Aim = function(...)
			if directa then return nil end
			return aim(...)
		end
	end
	B.MuestraDirecta = function()
		local Nv = B.NavDelMotor()
		if type(Nv) ~= "table" or type(Nv.Sample) ~= "function" then return nil end
		envolverAim(Nv.travel)
		directa = true
		local ok, s, d, a, dn, dw, m = pcall(Nv.Sample)
		directa = false
		if not ok then error(s, 0) end
		return s, d, a, dn, dw, m
	end
	B.PisoDelMotor = function()
		local Nv = B.NavDelMotor()
		local f = type(Nv) == "table" and Nv.FloorHint
		return type(f) == "function" and f() or nil
	end

	B.MotorCaminaA = function(c, wx, wy, radio)
		local Nv = B.NavDelMotor()
		local Tr = type(Nv) == "table" and Nv.travel
		if not (type(Tr) == "table" and Tr.Active and Nv.GetRoute and c and wx and wy) then return false end
		local okA, activa = pcall(Tr.Active)
		if not (okA and activa) then return false end
		local legs, ci = Nv.GetRoute()
		if type(legs) ~= "table" or not ci then return false end
		local fin
		for k = ci, #legs do
			local l = legs[k]
			if l.kind ~= "walk" and l.kind ~= "lift" then fin = l.from break end
			if k == #legs then fin = l.to end
		end
		if type(fin) ~= "table" or fin.c ~= c or not (fin.wx and fin.wy) then return false end
		local dx, dy = fin.wx - wx, fin.wy - wy
		radio = radio or 60
		return dx * dx + dy * dy <= radio * radio
	end

	B.HorariosDelMotor = function()
		if not B.NavDelMotor() then return nil end
		local X = delMotor("Transit")
		return type(X) == "table" and X or nil
	end

	local function datos()
		local Nv = B.NavDelMotor()
		if type(Nv) ~= "table" or type(Nv.GetTravelData) ~= "function" then return nil, nil end
		local ok, d = pcall(Nv.GetTravelData)
		return ok and type(d) == "table" and d or nil, Nv.travel
	end
	local function cerca(p, c, wx, wy)
		if type(p) ~= "table" or p.c ~= c or not (p.wx and p.wy) then return math.huge end
		local b = p.board
		local dx, dy = p.wx - wx, p.wy - wy
		local d = dx * dx + dy * dy
		if type(b) == "table" and b.wx and b.wy then
			local bx, by = b.wx - wx, b.wy - wy
			local d2 = bx * bx + by * by
			if d2 < d then d = d2 end
		end
		return math.sqrt(d)
	end
	local function nombre(Tr, p)
		local ok, n = false, nil
		if type(Tr) == "table" and Tr.PlaceName then ok, n = pcall(Tr.PlaceName, p) end
		if ok and type(n) == "string" and n ~= "" then return n end
		return type(p) == "table" and p.name or nil
	end

	B.TransporteDelMotor = function(kind, desde, hasta)
		local d, Tr = datos()
		if not (d and type(desde) == "table" and type(hasta) == "table") then return nil end
		local mejor, md, lado = nil, 400, nil
		for _, t in ipairs(d.transports or {}) do
			if t.kind == kind then
				local ab = cerca(t.a, desde.c, desde.wx, desde.wy) + cerca(t.b, hasta.c, hasta.wx, hasta.wy)
				local ba = cerca(t.b, desde.c, desde.wx, desde.wy) + cerca(t.a, hasta.c, hasta.wx, hasta.wy)
				if ab < md then mejor, md, lado = t, ab, "a" end
				if ba < md then mejor, md, lado = t, ba, "b" end
			end
		end
		if not mejor then return nil end
		local de, a = mejor[lado], mejor[lado == "a" and "b" or "a"]
		return mejor.id, lado, nombre(Tr, de), nombre(Tr, a)
	end

	B.LugarDelMotor = function(kind, c, wx, wy, nodo)
		local d, Tr = datos()
		if not d then return nil end
		if kind == "fly" then
			local n = nodo and d.taxiById and d.taxiById[nodo]
			if not n then return nil end
			local ok, s = false, nil
			if Tr and Tr.TaxiName then ok, s = pcall(Tr.TaxiName, n, true) end
			return ok and type(s) == "string" and s ~= "" and s or n.short or n.name
		end
		local mejor, md = nil, 200
		for _, t in ipairs(kind == "portal" and d.portals or {}) do
			local y = cerca(t.b, c, wx, wy)
			if y < md then mejor, md = t.b, y end
		end
		return mejor and nombre(Tr, mejor) or nil
	end

	-- El botón seguro de la piedra (QoL/Buttons.lua) sale con el tramo de
	-- piedra de la ruta que la flecha sigue (la de Alfa), como con el del motor.
	B.AlCargar(function()
		local Q = delMotor("QoL")
		local Bt = type(Q) == "table" and Q.Buttons
		if type(Bt) ~= "table" or type(Bt.WantsHearth) ~= "function" or Bt.alfaPiedra then return end
		local quiere = Bt.WantsHearth
		Bt.alfaPiedra = true
		Bt.WantsHearth = function(view)
			if quiere(view) then return true end
			local V = B.Viaje
			if not (V and V.Fuente and V.Fuente() == "propio" and V.Tramos) then return false end
			local legs, ci = V.Tramos()
			local leg = type(legs) == "table" and ci and legs[ci]
			if not (type(leg) == "table" and leg.kind == "hearth") then return false end
			local Cl = B.Cliente
			return Cl.CuantosObjetos(6948) > 0 and not Cl.EnVuelo()
		end
		-- (sus ganchos se despiertan con FLIGHT_MARK_CHANGED: solo QoL/Buttons.lua lo escucha)
		B.Escuchar("ALFA_VIAJE_RUTA", function() B.Emitir("FLIGHT_MARK_CHANGED") end)
	end)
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
