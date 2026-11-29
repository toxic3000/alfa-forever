-- Alfa - la interfaz de la guía: sus ajustes y quién atiende cada pedido (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (oleada 3, A): escrito de cero para Alfa. La ventana de guía, el
-- selector y la lista de pasos del motor ya no existen: lo que el jugador ve
-- es el rastreador (src/Alfa_Rutas/Rastreador.lua), la biblioteca
-- (Biblioteca.lua) y «Todos los pasos» (AlfaRuta.VerPasos). Aquí queda lo que
-- todos comparten:
--   * los valores de fábrica de «ui.*» (las mismas rutas y los mismos valores
--     de siempre: lo guardado de cada jugador se lee igual);
--   * los pedidos TOGGLE_FRAME / SHOW_FRAME / HIDE_FRAME (la tecla, /alfa guia,
--     el menú de Alfa): mostrar u ocultar el rastreador, trayendo de vuelta un
--     Alfa oculto;
--   * TOGGLE_OPTIONS / SHOW_OPTIONS los atiende la ventana (UI/Options.lua);
--     SHOW_PICKER / TOGGLE_PICKER, la biblioteca (Core/Reemplazos.lua).
--   AlfaBase.Guia = Gi
--   Gi.Alternar(), Gi.Mostrar(), Gi.Ocultar(), Gi.Visible() -> bool
--
-- Mientras el motor viejo siga en el armado (y con él su propio ruteo), esto
-- calla: nada se atiende dos veces.

local B = AlfaBase
local type, rawget = type, rawget

-- Los de siempre. Los de la ventana de guía del motor (estilo, ancho, escala,
-- opacidad, crecer hacia arriba...) ya no los lee nadie, pero se quedan
-- registrados: así lo que cada jugador guardó no se toca ni se pierde.
B.Fabrica("ui", {
	shown = true, compact = false, showNotes = true,
	combat = "show", instance = "hide",
	locked = false, lockHud = false, growUp = false, barsBottom = false,
	style = "standard", backing = "soft", barShown = false,
	scale = 1, opacity = 1, width = 340, maxHeight = 0.5, wholeStep = false,
	upcoming = 2, upcomingOpen = true, notesOpen = false,
	bgOpacity = 0.94, reduceMotion = false, classCardSound = true,
	skin = "alfa", font = "skin", textSize = 1, scheme = "dusk",
	accent = false, bgColor = false, brightness = 0,
	matchAccent = true, classAccent = false, matchFont = false,
	menuScale = 1, border = true, borderColor = false, borderAccent = false, borderSize = 1,
	band = true, shadow = true, pickerFaction = "auto",
	newInForever = true, launcher = false,
})
B.Fabrica("update", { card = true, probe = true })
-- Lo que la guía hace por ti (antes los registraba el motor de guías viejo;
-- los leen Rutas, Comodidades, Inicio y la ventana de Alfa).
B.Fabrica("behavior", {
	autoAccept = true, autoTurnin = true, autoSelectGuide = true, closeSkipped = true,
	deathskips = false, skipGrey = false, warnClosing = false, spokenDelay = true,
	groupQuests = "ask", guideEnd = "ask", lostQuests = "ask", routeChoice = "ask",
	offerClassQuests = true, suggestFrom = "guides", trainReminder = "2",
	whileHere = true, whileHereFlights = true, whileHereRadius = 180, whileHereSound = true,
	whileHereStepKey = true, whileHereTurninSeconds = 20, whileHereTurnins = true,
})

local Gi = {}
B.Guia = Gi

local function ruta()
	local R = rawget(_G, "AlfaRuta")
	return type(R) == "table" and R or nil
end

-- ¿Está el motor viejo con su propio ruteo? (solo en el armado de transición)
local function delMotor()
	return type(B.MotorTiene) == "function" and B.MotorTiene("UI") or false
end

function Gi.Visible()
	local R = ruta()
	if R and type(R.RastreadorVisible) == "function" then return R.RastreadorVisible() and true or false end
	return false
end

function Gi.Mostrar()
	if B.Oculto() then B.Ocultar(false) end
	local R = ruta()
	-- (el del rastreador: dentro de una mazmorra lo deja abierto ahí)
	if R and type(R.AbrirRastreador) == "function" then R.AbrirRastreador() return end
	B.PonerAjuste("ui.shown", true)
end

function Gi.Ocultar()
	B.PonerAjuste("ui.shown", false)
end

-- La tecla y /alfa guia: con Alfa oculto, lo trae de vuelta (y la guía con
-- él); si no, la muestra u oculta. Dentro de una mazmorra donde se esconde
-- sola, abrirla la deja abierta ahí (el rastreador lo recuerda).
function Gi.Alternar()
	if B.Oculto() then
		B.Ocultar(false)
		if B.Ajuste("ui.shown") == false then B.PonerAjuste("ui.shown", true) end
		return
	end
	if Gi.Visible() then Gi.Ocultar() else Gi.Mostrar() end
end

-- Lo que va con la guía (la flecha con «Ocultar la flecha con la guía», los
-- botones): la guía está «abierta» con ui.shown. El puente del motor lo dice
-- a su modo mientras exista.
if type(B.GuiaAbierta) ~= "function" then
	B.GuiaAbierta = function() return B.Ajuste("ui.shown") ~= false end
	local antes
	B.Escuchar("SETTING_CHANGED", function(r)
		if r ~= "ui.shown" and r ~= "ui" and r ~= "" then return end
		local ahora = B.GuiaVisible()
		if antes ~= nil and ahora ~= antes then B.Emitir("GUIDE_SHOWN", ahora) end
		antes = ahora
	end)
	B.AlConectar(function() antes = B.GuiaVisible() end)
end

B.Escuchar("TOGGLE_FRAME", function() if not delMotor() then Gi.Alternar() end end)
B.Escuchar("SHOW_FRAME", function() if not delMotor() then Gi.Mostrar() end end)
B.Escuchar("HIDE_FRAME", function() if not delMotor() then Gi.Ocultar() end end)

---------------------------------------------------------------------------
-- Los comandos de la guía (/alfa show, hide, guides, options, next, prev, skip,
-- reset, status, reopen, guide <id>): los mismos nombres de siempre, con el
-- motor de guías de Alfa. Se registran al entrar (su ayuda, ya en tu idioma).
---------------------------------------------------------------------------
local function guia()
	local G = rawget(_G, "AlfaGuia")
	return type(G) == "table" and G or nil
end
local function decir(t) if B.Escribir then B.Escribir(t) end end
-- La guía que sigues, o dice que no hay. -> AlfaGuia | nil
local function conGuia()
	local G = guia()
	if G and G.Actual and G.Actual() then return G end
	decir(B.T("No sigues ninguna guía: /alfa guides para elegir una."))
	return nil
end

local GUIA_COMANDOS = {
	{ "show", function() Gi.Mostrar() end, "Mostrar la guía" },
	{ "hide", function(resto)
		if (resto or ""):lower() == "arrow" then
			B.OcultarConFlecha(not B.OcultoConFlecha())
			decir(B.OcultoConFlecha() and B.T("Al ocultar Alfa, la flecha se queda.") or B.T("Al ocultar Alfa, la flecha se va con él."))
			return
		end
		B.AlternarOculto()
		if B.Oculto() then decir(B.T("Alfa quedó escondido. Para volver: clic en el lobo del minimapa o escribe /alfa.")) end
	end, "Ocultar o mostrar todo Alfa (hide arrow: la flecha se queda al ocultarlo)", true },
	{ "guides", function() B.Emitir("SHOW_PICKER") end, "Elegir una guía" },
	{ "options", function(resto) B.Emitir("SHOW_OPTIONS", resto ~= "" and resto or nil) end, "Abrir la ventana de Alfa" },
	{ "next", function() local G = conGuia() if G then G.Siguiente() end end, "Mirar el paso siguiente (no omite nada)" },
	{ "prev", function() local G = conGuia() if G then G.Anterior() end end, "Mirar el paso anterior" },
	{ "skip", function()
		local G = conGuia()
		if G and not G.Omitir() then decir(B.T("No hay paso que omitir: la guía no tiene uno abierto.")) end
	end, "Omitir el paso que ves" },
	{ "reset", function()
		local G = conGuia()
		if not G then return end
		G.Reiniciar()
		decir(B.T("Listo: lo que marcaste y omitiste a mano en esta guía se borró."))
	end, "Borrar lo marcado y omitido a mano en la guía que sigues" },
	{ "reopen", function()
		local Te = B.Teclas
		if Te and Te.ReopenTab then Te.ReopenTab() end
	end, "Reabrir la pestaña cerrada" },
	{ "status", function()
		local G = conGuia()
		if not G then return end
		local g = G.Actual()
		local hechos, total = G.Avance()
		local i = G.PasoVivo()
		if not i then
			decir(string.format(B.T("%s: terminada (%d de %d pasos)."), tostring(g.titulo or g.id), hechos or 0, total or 0))
			return
		end
		decir(string.format(B.T("%s: paso %d de %d (%d hechos)."), tostring(g.titulo or g.id), i, G.Total(), hechos or 0))
	end, "Cómo vas en la guía que sigues" },
	{ "guide", function(resto)
		local G = guia()
		local id = resto and resto:match("^%s*(%S+)")
		if not id then
			local g = G and G.Actual and G.Actual()
			decir(g and string.format(B.T("Sigues: %s (%s)."), tostring(g.titulo or g.id), tostring(g.id)) or B.T("No sigues ninguna guía: /alfa guides para elegir una."))
			return
		end
		if not (G and G.Hay and (G.Hay(id) or G.Hay(id:lower()))) then
			decir(string.format(B.T("No conozco la guía «%s»."), id))
			return
		end
		if not G.Hay(id) then id = id:lower() end
		G.Abrir(id)
		decir(string.format(B.T("Guía: %s"), tostring(G.Titulo and G.Titulo(id) or id)))
	end, "Cambiar a una guía por su id" },
}
B.AlConectar(function()
	for _, c in ipairs(GUIA_COMANDOS) do
		if not (B.ExisteComando and B.ExisteComando(c[1])) then B.Comando(c[1], c[2], B.T(c[3]), c[4]) end
	end
end)
