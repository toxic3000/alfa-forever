-- Banco 1.5.0 (oleada 3, D): el puente de las pruebas viejas para el build SIN Polestar.
--
-- Solo el banco. En el juego no hay un «Alfa» del motor (salvo Alfa.Bindings de
-- UI/Teclas.lua). Muchas escenas de antes escriben «local A = Alfa» y luego
-- A.Set, A.Get, A.Fire, A.Hidden, A.Compat.X, A.Nav.X, A.UI.Options.X... Aquí cada
-- uno de esos nombres apunta a lo propio (AlfaBase, N.Cliente, N.Viaje, N.Ventana,
-- el Kit), con las mismas firmas. Las tablas de nombres son las de
-- motor/Alfa/Base/Puente.lua y tools/migrar.py.
--
-- Lo que no tiene pareja propia (Engine, Guides, QoL, Gear, Codex, ...) se queda
-- en nil, y su primer uso se anota en BANCO_SIN_MOTOR y sale una vez como
-- «SIN MOTOR: Alfa.X»: es la lista de lo que falta, no se inventa nada.
-- Lo carga tools/banco/run.py después de los addons, solo si el build no trae
-- Alfa_Codex (el build de tools/build.py --sin-polestar).

local B = rawget(_G, "AlfaBase")
local N = rawget(_G, "AlfaNucleo")
if type(B) ~= "table" then return end

local A = rawget(_G, "Alfa")
if type(A) ~= "table" then
	A = {}
	rawset(_G, "Alfa", A)
end

local function poner(t, nombre, valor)
	if rawget(t, nombre) == nil and valor ~= nil then rawset(t, nombre, valor) end
end

-- Lo del núcleo del motor (Puente.lua, MAPA y CAPA).
local NUCLEO = {
	On = "Escuchar", Off = "Soltar", Fire = "Emitir", RegisterEvent = "Evento", UnregisterEvent = "QuitarEvento",
	Get = "Ajuste", Set = "PonerAjuste", GetDefault = "AjusteDeFabrica", RegisterDefaults = "Fabrica",
	ResetSettings = "RestablecerAjustes", DB = "BaseAjustes",
	IsNewAccount = "CuentaNueva", IsNewCharacter = "PersonajeNuevo",
	OnInit = "AlCargar", OnLogin = "AlConectar", IsLoggedIn = "Conectado",
	After = "Despues", NewTicker = "Repetidor", NewTimer = "Temporizador",
	Safe = "Protegido", SafeCall = "LlamarProtegido",
	RegisterCommand = "Comando", RunCommand = "CorrerComando", Print = "Escribir",
	RegisterOptions = "Pagina",
	UIParent = "Capa", Hidden = "Oculto", SetHidden = "Ocultar", ToggleHidden = "AlternarOculto",
	HideKeepsArrow = "OcultoConFlecha", SetHideKeepsArrow = "OcultarConFlecha", ArrowHidden = "FlechaOculta",
	CloseOnEscape = "CerrarConEsc", GamepadUI = "MandoActivo", CreateFrameUnder = "MarcoBajo",
	DragLocked = "ArrastreBloqueado", PlaySound = "SonidoDelMotor", PlaySoundFile = "SonidoDelMotor",
	GuideShown = "GuiaVisible", Reemplazar = "Reemplazar",
}
for viejo, nuevo in pairs(NUCLEO) do poner(A, viejo, B[nuevo]) end
poner(A, "version", B.version)
poner(A, "loadClock", B.medidas)
poner(A, "Reemplazos", B.Reemplazos)
if type(B.Reemplazos) == "table" then poner(A, "Reemplazo", B.Reemplazos.Reemplazo) end
poner(A, "Hooks", {
	ItemLines = B.LineasObjeto, UnitLines = B.LineasUnidad, ObjectLines = B.LineasObjetoMundo,
	ItemClick = B.ClicObjeto, AddLine = B.AgregarLinea,
	-- (B, oleada 3: los que llaman las escenas viejas, como en Puente.lua: el globo de cada tipo)
	OnItemTooltip = B.AlGloboObjeto, OnUnitTooltip = B.AlGloboUnidad, OnObjectTooltip = B.AlGloboMundo,
	OnItemClick = B.AlClicObjeto,
})

-- Una tabla del motor hecha de una propia: cada nombre viejo llama al nuevo
-- (una prueba puede reemplazar el viejo con `A.X.Y = falso`).
local function tablaDe(propia, mapa)
	local t = {}
	if type(propia) ~= "table" then return t end
	for viejo, nuevo in pairs(mapa) do
		local v = propia[nuevo]
		if type(v) == "function" then
			-- Llama a lo propio de ahora (una prueba puede haberlo cambiado), salvo que esa
			-- prueba lo haya apuntado de vuelta al nombre viejo (un «puente 1.4.8»): ahí
			-- se usa el original, para no dar vueltas sin fin (C stack overflow).
			local original, dentro = v, false
			local function fin(ok, ...)
				dentro = false
				if not ok then error((...), 0) end
				return ...
			end
			t[viejo] = function(...)
				if dentro then return original(...) end
				dentro = true
				return fin(pcall(propia[nuevo], ...))
			end
		elseif v ~= nil then
			t[viejo] = v
		end
	end
	return t
end

-- A.Compat -> N.Cliente (tools/migrar.py, CLIENTE)
local CLIENTE = {
	GetLogQuests = "MisionesDelDiario", IsQuestReadyForTurnIn = "ListaParaEntregar",
	IsOnQuest = "EnMision", IsQuestCompleted = "MisionHecha", IsQuestFailed = "MisionFallida",
	IsQuestTrivial = "Trivial", GetQuestLevel = "NivelMision", GetQuestTitle = "TituloMision",
	GetQuestObjectives = "ObjetivosMision", ObjectiveLabel = "EtiquetaObjetivo",
	GetLogCap = "TopeDiario", RequestQuest = "PedirMision",
	GetPlayerInfo = "Jugador", GetPlayerFaction = "Faccion", GetSkillRank = "RangoOficio",
	GetSkillLineName = "NombreOficio", SKILL_LINES = "OFICIOS", IsSpellKnown = "ConoceHechizo",
	IsPlayerSpell = "HechizoDelJugador", GetFactionStanding = "Reputacion",
	GetBindLocation = "Hogar", GetMoney = "Dinero", InCombat = "EnCombate",
	MapToWorld = "MapaAMundo", WorldToMap = "MundoAMapa", GetPlayerWorldPosition = "PosicionJugador",
	GetPlayerMapPosition = "PosicionEnMapa", GetUnitMapPosition = "PosicionUnidad",
	GetUnitZone = "ZonaUnidad", GetContinentMap = "Continente", MapName = "NombreMapa",
	GetMapName = "NombreMapaJuego", GetAreaName = "NombreArea", GetPlayerFacing = "Orientacion",
	CanOpenWorldMap = "PuedeAbrirMapa", OpenWorldMap = "AbrirMapa", IsInInstance = "EnInstancia",
	GetInstanceMapID = "MapaInstancia", IsOnTaxi = "EnVuelo",
	RequestItem = "PedirObjeto", GetItemName = "NombreObjeto", GetItemQuality = "CalidadObjeto",
	GetItemCount = "CuantosObjetos", ItemLink = "EnlaceObjeto", ItemIcon = "IconoObjeto",
	ItemUsable = "ObjetoUsable", SpellIcon = "IconoHechizo", SpellLink = "EnlaceHechizo",
	GetSpellCooldown = "RecargaHechizo", RequestSpell = "PedirHechizo",
	UnitFullName = "NombreCompleto", GetNpcID = "IdPnj", SenderIsMe = "SoyYo",
	SenderIsUnit = "RemitenteEs", SenderName = "NombreRemitente", Now = "Ahora",
	IsSecret = "Secreto", Readable = "Legible", AddOnPresent = "HayAddon",
	IsShiftKeyDown = "Mayus", Supports = "Soporta",
}
poner(A, "Compat", tablaDe(B.Cliente, CLIENTE))

-- A.Nav -> N.Viaje (tools/migrar.py, VIAJE); puente150.lua conecta después lo que una prueba le cambie.
local V = rawget(_G, "AlfaViaje") or (type(N) == "table" and N.Viaje) or B.Viaje
local VIAJE = {
	SetTarget = "Destino", GetTarget = "DestinoActual", IsOverride = "DestinoPropio",
	ReleaseTarget = "Soltar", ClearTarget = "Borrar", KeepTarget = "Retener", IsHeld = "Retenido",
	Hold = "Sostener", Unhold = "DejarDeSostener", MoveTarget = "Mover",
	GetTargetZoneName = "ZonaDestino", GetTargetWorld = "MundoDestino", TargetOffset = "Desfase",
	GetDistance = "DistanciaDestino", NextSpot = "OtroPunto",
	StartTrip = "Empezar", EndTrip = "Terminar", Trip = "ViajeActual", BackToGuide = "VolverALaGuia",
	GetRoute = "Tramos", EstimateTravel = "Estimar", GetTaxiNode = "Nodo",
	GetKnownTaxiNodes = "NodosConocidos", UnknownTaxiOn = "NodosPorAprender", BoundInn = "Posada",
	DEFAULT_RADIUS = "RADIO", Sample = "Muestra", FloorHint = "Piso", IsHiddenState = "EstadoOculto",
}
if type(V) == "table" and rawget(A, "Nav") == nil then
	local Nv = tablaDe(V, VIAJE)
	Nv.arrow = V.Flecha and V.Flecha() or nil
	Nv.alerts = V.Avisos
	Nv.ResetArrowPosition = V.RestablecerFlecha
	if V.Seguimiento then Nv.travel = V.Seguimiento() end
	if V.Horarios then Nv.Transit = V.Horarios() end
	rawset(A, "Nav", Nv)
end

-- A.UI -> la ventana de Alfa (B.Ventana ES la tabla de la ventana, motor/Alfa/UI/Options.lua:
-- O.SetQuery, O.ResetPage, O.frame...) y el Kit (tools/migrar.py, UI y VENTANA).
if rawget(A, "UI") == nil and type(N) == "table" then
	local W, K = B.Ventana or N.Ventana, N.Kit
	local UI = {}
	if type(W) == "table" then
		UI.ShowOptions = function(...) return W.Abrir(...) end
		UI.Options = W
	end
	if type(K) == "table" and K.Copiar then UI.ShowCopy = function(...) return K.Copiar(...) end end
	rawset(A, "UI", UI)
end

-- A.Theme -> el Kit (tools/migrar.py, TEMA y ANIM); A.T -> B.T (los textos de la interfaz).
if type(N) == "table" and type(N.Kit) == "table" and rawget(A, "Theme") == nil then
	local K = N.Kit
	local Th = tablaDe(K, {
		Color = "Color", Hex = "Hex", ClassColor = "ColorClase", Accent = "Acento", Legible = "Legible",
		FontSpec = "Letra", Font = "Letra", SetFace = "PonerCara", SetOutline = "Contorno",
		Media = "Medio", Pixel = "Pixel", OnChanged = "AlCambiarEstilo",
		-- 1.5.0 (oleada 3): lo del tema que A pasó al Kit con la misma firma
		Refresh = "Refrescar", Palette = "Paleta", Contrast = "Contraste", Clase = "Clase",
		Retoque = "Retoque", EstiloKey = "Estilo", SkinKey = "ClavePiel",
	})
	Th.RETOQUES = K.RETOQUES
	Th.T = B.T
	rawset(A, "Theme", Th)
	poner(A, "Anim", tablaDe(K, { To = "Animar", Stop = "TerminarAnimacion", IsRunning = "Animando", FAST = "RAPIDO" }))
end
poner(A, "T", B.T)
-- A.Widgets -> el armazón y las piezas del Kit (1.5.0: Kit/Armazon.lua y Kit/Piezas.lua, que
-- reemplazaron a los Widgets del motor con los mismos campos y medidas).
if type(N) == "table" and type(N.Kit) == "table" and rawget(A, "Widgets") == nil then
	local Ar, P = N.Kit.Armazon, N.Kit.Piezas
	local W = {}
	if type(Ar) == "table" then
		W.SIDE, W.TOP, W.SHELL = Ar.LADO, Ar.ARRIBA, Ar.MEDIDAS
	end
	if type(P) == "table" and P.CajaCopiar then W.CopyBox = function(...) return P.CajaCopiar(...) end end
	if type(P) == "table" and P.TeclaDe then W.TeclaDe = function(...) return P.TeclaDe(...) end end
	if type(B.Paginas) == "function" then W.OptionsRegistry = B.Paginas() end
	rawset(A, "Widgets", W)
end
-- A.CharState(): lo guardado del personaje. En el motor era AlfaCharDB tal cual, y lo de
-- Alfa lo lee igual (Options.lua, Capa.lua): la misma tabla, sin el motor.
poner(A, "CharState", function()
	if type(AlfaCharDB) ~= "table" then AlfaCharDB = {} end
	return AlfaCharDB
end)
-- A.Gamepad (el servicio de teclas del motor) -> K.Teclas (Kit/Basicos.lua, las teclas de Alfa)
if type(N) == "table" and type(N.Kit) == "table" and type(N.Kit.Teclas) == "table" then
	poner(A, "Gamepad", tablaDe(N.Kit.Teclas, { Bind = "Poner", Unbind = "Quitar", KeyText = "Texto",
		Keys = "Teclas", WhoUses = "QuienUsa", Conflict = "Conflicto", Capture = "Capturar" }))
end
if type(rawget(A, "Nav")) == "table" then poner(A, "Transit", rawget(A.Nav, "Transit")) end

-- El espacio del addon Alfa (NS_OF("Alfa")): en el build de Polestar era el mismo «Alfa»
-- (Init.lua: Alfa = ns). Las escenas que lo leen encuentran los mismos nombres.
local ns = type(NS_OF) == "function" and NS_OF("Alfa") or nil
if type(ns) == "table" and ns ~= A then
	for k, v in pairs(A) do poner(ns, k, v) end
end

-- Lo que no tiene pareja propia: nil, y se anota una vez.
BANCO_SIN_MOTOR = BANCO_SIN_MOTOR or {}
local mt = getmetatable(A)
if mt == nil then
	setmetatable(A, { __index = function(_, k)
		if type(k) == "string" and not BANCO_SIN_MOTOR[k] then
			BANCO_SIN_MOTOR[k] = true
			print("SIN MOTOR: Alfa." .. k)
		end
		return nil
	end })
end
