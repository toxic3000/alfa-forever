-- La ventana principal de Alfa (docs/INTERFAZ.md). Basada en la ventana de
-- opciones de Polestar (GPL-3.0, The Polestar authors); reescrita por toxic3000 /
-- La Jauria. Arriba, en el armazon W.Shell({ top = true }): el lobo, ALFA, tu
-- personaje con su barra de experiencia y el buscador de ajustes; debajo, las
-- seis secciones (Hoy, Aventura, Personaje, Mundo, Oficios, Manada) y Ajustes;
-- bajo la seccion, sus paginas en pildoras, y las pestanas de la pagina si
-- tiene varias. Cada pagina (de un modulo o del motor) vive en una seccion
-- (SECCIONES, abajo); las que no estan en ninguna van a Ajustes.
--
-- What stays Polestar's: the page model (page -> tabs -> sections of setting
-- rows in one column, each row with its description, each section in a
-- panel), the settings search, and a footer with Reset page, Reload UI and
-- Close. Consequential actions ask in the shared dialog (W.Modal).
--
-- Built-in pages come first; other modules add theirs with
-- Polestar.RegisterOptions (docs/ARCHITECTURE.md, UI -> "Options
-- registry"), which may run before this file loads: the registry replays
-- every registration to us. A control whose settings key has no registered
-- default is left out rather than shown dead.
--
-- A Blizzard Settings category ("Polestar") opens this window.

local ADDON, ns = ...
local B = AlfaBase
-- 1.4.8: el Kit de Alfa (src/Alfa_Nucleo/Kit). El núcleo carga después del
-- motor: K lo busca al usarlo (la ventana se arma al abrirla, ya con el Kit).
-- 1.5.0: la ventana entera con las piezas de Alfa (Kit/Piel.lua, Piezas.lua,
-- Armazon.lua): Pi = la piel, P = las piezas, Ar = el armazón. Igual, al usarlas.
local K, Pi, P, Ar
do
	local function kit()
		local Nu = rawget(_G, "AlfaNucleo")
		local Kit = type(Nu) == "table" and rawget(Nu, "Kit")
		return type(Kit) == "table" and Kit or nil
	end
	K = setmetatable({}, { __index = function(_, k) local Kit = kit() return Kit and Kit[k] end })
	local function parte(nombre)
		return setmetatable({}, { __index = function(_, k)
			local Kit = kit()
			local t = Kit and Kit[nombre]
			return type(t) == "table" and t[k] or nil
		end })
	end
	Pi, P, Ar = parte("Piel"), parte("Piezas"), parte("Armazon")
end
local L = ns.L
local floor, max, min, ipairs, pairs, type = math.floor, math.max, math.min, ipairs, pairs, type

-- Las medidas del armazón (Ar.MEDIDAS): se leen al usarlas.
local SH = setmetatable({}, { __index = function(_, k) local m = Ar.MEDIDAS return m and m[k] end })
local GAP = 24 -- between the two columns of the Recorder's and About's tiles
-- Los textos nuevos de la interfaz: claves en espanol (Interfaz/Textos.lua).
local T = B.T

local O = {}

---------------------------------------------------------------------------
-- 1.5.0: COMPATIBILIDAD CON EL MOTOR. Lo que la ventana todavía lee del motor
-- porque aún no tiene pareja propia; todo pasa por aquí y se va con Polestar
-- (docs/notas-1.5.0/ventana.md, «Lo que queda»). Cada uno da nil sin el motor
-- y quien lo usa sigue andando sin él.
--   Motor.Nav()      la flecha del motor: HandoffOption/handoff (Shortest Path
--                    Forever), ToggleArrow (con sus avisos)
--   Motor.Guia()     el motor de guías (Engine): solo si AlfaGuia no está
--   Motor.UI()       las ventanas del motor: Picker, StepSummary/GoalText,
--                    ShowLineStyle, ClassCard, Packs, Thanks (sus páginas)
--   Motor.Rutas()    RouteLines (los estilos de la línea de ruta)
--   Motor.Buscar()   Search + Codex (el buscador «En todo Alfa»)
--   Motor.Mando()    Gamepad (navegar la ventana con el mando, filas de tecla)
-- Y lo que el motor lee de la ventana (UI.Options, UI.ShowOptions,
-- UI.settingsCategory): se publica al final del archivo.
---------------------------------------------------------------------------
local Motor = {}
-- Ayudantes propios de la ventana (en una tabla: el archivo llega al tope de 200 locales).
local Pr = {}
function Motor.Nav() return ns.Nav end
function Motor.Guia() if rawget(_G, "AlfaGuia") then return nil end return ns.Engine end
function Motor.UI() return ns.UI end
function Motor.Rutas() return ns.RouteLines end
function Motor.Buscar() return ns.Search, ns.Codex end
function Motor.Mando() return ns.Gamepad end

-- El motor de guías propio (src/Alfa_Rutas/Motor.lua, AlfaGuia) primero; el
-- del motor solo mientras AlfaGuia no está.
function Pr.alfaGuia()
	local AG = rawget(_G, "AlfaGuia")
	return type(AG) == "table" and AG or nil
end
-- -> { titulo } de la guía que sigues, o nil.
function Pr.guiaActual()
	local AG = Pr.alfaGuia()
	if AG and type(AG.Actual) == "function" then
		local ok, g = pcall(AG.Actual)
		if ok and type(g) == "table" then return { titulo = g.titulo or g.id } end
		return nil
	end
	local E = Motor.Guia()
	if not (E and E.GetGuide) then return nil end
	local ok, g = pcall(E.GetGuide)
	if ok and type(g) == "table" then return { titulo = g.title or g.id } end
end
function Pr.puedeReiniciarGuia()
	local AG = Pr.alfaGuia()
	if AG then return type(AG.Reiniciar) == "function" end
	local E = Motor.Guia()
	return E and E.ResetProgress and true or false
end
function Pr.reiniciarGuia()
	local AG = Pr.alfaGuia()
	if AG then
		if type(AG.Reiniciar) == "function" then pcall(AG.Reiniciar) end
		return
	end
	local E = Motor.Guia()
	if E and E.ResetProgress then E.ResetProgress() end
end
-- La distancia como la lee el jugador (yardas o metros: N.Viaje.Distancia).
function Pr.distancia(yd)
	local V = B.Viaje
	if type(V) == "table" and type(V.Distancia) == "function" then return V.Distancia(yd) end
	return string.format("%d yd", floor((tonumber(yd) or 0) + 0.5))
end
-- Los efectos de sonido del juego están prendidos (para el aviso de las
-- misiones de clase, que suena con ellos).
function Pr.sonidoDelJuego()
	if not GetCVar then return true end
	return GetCVar("Sound_EnableAllSound") ~= "0" and GetCVar("Sound_EnableSFX") ~= "0"
end
-- Lo guardado de la ventana por personaje (AlfaCharDB.ui: la última página y
-- su pestaña). crear: arma las tablas si faltan.
function Pr.estadoVentana(crear)
	local cs = rawget(_G, "AlfaCharDB")
	if type(cs) ~= "table" then
		if not crear then return nil end
		cs = {}
		AlfaCharDB = cs
	end
	if type(cs.ui) ~= "table" then
		if not crear then return nil end
		cs.ui = {}
	end
	return cs.ui
end
-- ¿Este cliente lee una traducción de Alfa hecha con IA? (docs/IDIOMAS.md: las
-- siete que no son español ni inglés). «Acerca de» lo dice, con el Discord.
Pr.TRADUCCION_IA = { deDE = true, frFR = true, koKR = true, ptBR = true, ruRU = true, zhCN = true, zhTW = true }
function Pr.traduccionIA()
	local idioma = rawget(_G, "AlfaIdioma")
	local loc = (type(idioma) == "function" and idioma()) or (GetLocale and GetLocale()) or nil
	return Pr.TRADUCCION_IA[loc] == true
end

local win
local pages, pageList = {}, {} -- name -> page; ordered list
local current, currentTab
local query = ""
-- 1.3.6: lo último tecleado en el buscador y cuánto se espera para buscar.
local pendienteBusqueda, BUSCAR_ESPERA = nil, 0.15
local seq = 0

-- 1.4.8: los textos y texturas de la ventana, con el Kit (Kit/Comun.lua): la
-- letra de un rol del aspecto y un color de la paleta, repintados con cada
-- cambio de aspecto (K.TextoAspecto, K.TexturaAspecto, K.Colorear).
local function texto(...) return K.TextoAspecto(...) end
local function textura(...) return K.TexturaAspecto(...) end
local function colorear(...) return K.Colorear(...) end

local function percent(v) return floor(v * 100 + 0.5) .. "%" end
-- "+20%" / "0%" / "-35%"
function O.Signed(v)
	local p = v < 0 and math.ceil(v * 100 - 0.5) or floor(v * 100 + 0.5)
	return (p > 0 and "+" or "") .. p .. "%"
end

-- The name of the colour scheme in use.
function O.SchemeLabel()
	local key = Pi.Esquema()
	for _, c in ipairs(Pi.Esquemas()) do
		if c.value == key then return c.text end
	end
	return key
end

-- A Hardcore character (C_GameRules): deathskips are off for good.
function O.Hardcore()
	local rules = C_GameRules
	return rules and rules.IsHardcoreActive and rules.IsHardcoreActive() and true or false
end

local function keyOf(name) return (name:lower():gsub("[^%w]+", "")) end

---------------------------------------------------------------------------
-- The page model: page -> tabs -> sections -> controls
---------------------------------------------------------------------------

-- Pages that close the list whatever registers after them: the author's
-- Recorder, then About.
local TAIL = { [L["Recorder"]] = 1, [L["About"]] = 2 }

-- key: the page's stable key (`/polestar options <key>`, O.Select), the
-- spec's own or else made from the name. Built-in pages give theirs, so a
-- translated title does not move them.
-- Alfa: los iconos propios de las paginas (tools/iconos.py, el mismo trazo
-- que las secciones; docs/KIT.md). Mandan sobre el que traiga el registro de
-- la pagina, salvo un icono propio de Alfa ("ic-...") que un modulo elija.
local ICONOS = {
	guia = "ic-guia", guide = "ic-ventana", appearance = "ic-apariencia", map = "ic-mapa",
	questing = "ic-misiones", discovery = "ic-descubrir", qualityoflife = "ic-comodidades",
	integrations = "ic-conexiones", guidepacks = "ic-comunidad", gamepad = "ic-mando",
	recorder = "ic-grabar", about = "ic-info", thanks = "ic-huella",
	inicio = "ic-hoy", rutas = "ic-ruta", mazmorras = "ic-mazmorra", builds = "ic-talentos",
	curacion = "ic-curacion", bolsas = "ic-bolsas", mundo = "ic-mundo", recoleccion = "ic-recoleccion",
	comercio = "ic-comercio", pesca = "ic-pesca", manada = "ic-manada", comodidades = "ic-comodidades",
}
O.ICONOS = ICONOS

local function iconoDe(k, dado)
	if type(dado) == "string" and dado:find("^ic%-") then return dado end
	return ICONOS[k] or dado
end

local function pageOf(name, icon, order, builtin, key)
	local p = pages[name]
	-- Alfa (1.2.0): la misma página por su clave, aunque llegue con otro nombre
	-- (Comodidades absorbe a Calidad de vida; los módulos agregan a Misiones).
	if not p and key then
		local k = keyOf(key)
		for _, q in ipairs(pageList) do
			if q.key == k then
				p = q
				pages[name] = q
				break
			end
		end
	end
	if not p then
		seq = seq + 1
		local k = keyOf(key or name)
		p = { name = name, key = k, icon = iconoDe(k, icon) or "gear", order = order or 100, builtin = builtin, seq = seq, tabs = {} }
		pages[name] = p
		pageList[#pageList + 1] = p
		-- By order (built-in pages first on a tie), Recorder and About last.
		table.sort(pageList, function(a, b)
			local ta, tb = TAIL[a.name] or 0, TAIL[b.name] or 0
			if ta ~= tb then return ta < tb end
			if a.order ~= b.order then return a.order < b.order end
			if (a.builtin and true or false) ~= (b.builtin and true or false) then return a.builtin and true or false end
			return a.seq < b.seq
		end)
	else
		if icon and not p.builtin then p.icon = iconoDe(p.key, icon) end
	end
	return p
end

local function tabOf(p, name)
	name = name or ""
	for _, t in ipairs(p.tabs) do if t.name == name then return t end end
	local t = { name = name, sections = {} }
	p.tabs[#p.tabs + 1] = t
	return t
end

local function sectionOf(t, name)
	name = name or ""
	for _, s in ipairs(t.sections) do if s.name == name then return s end end
	local s = { name = name, controls = {} }
	t.sections[#t.sections + 1] = s
	return s
end

local QOL_UNIDA -- el nombre de Calidad de vida (se llena abajo, con L)
local function add(spec, builtin)
	-- Alfa (1.2.0): Calidad de vida se une a Comodidades (docs/PLAN.md).
	if QOL_UNIDA and (spec.page == QOL_UNIDA or spec.key == "qualityoflife") then
		if spec.tab == L["Quests"] then return end -- ya están en Misiones
		spec.page, spec.key, spec.icon, spec.order, spec.subtitle = "Comodidades", "comodidades", "ic-comodidades", 70, nil
		-- Alfa (1.3.2): la pestaña «Mapa» de Comodidades es la del minimapa y las
		-- coordenadas (el mapa tiene su propia página en Ajustes).
		if spec.tab == L["Map"] then spec.tab = T("Minimapa y coordenadas") end
	end
	-- Alfa (1.3.2): el botón del minimapa sale en un solo lugar: Comodidades ›
	-- Minimapa y coordenadas (antes también en Guía › Ventana y en Mapa).
	if QOL_UNIDA and spec.key ~= "comodidades" and type(spec.controls) == "table" then
		local quedan, habia = {}, false
		for _, c in ipairs(spec.controls) do
			if type(c) == "table" and c.key == "maps.minimapButton" then habia = true else quedan[#quedan + 1] = c end
		end
		if habia then
			if #quedan == 0 then return end
			spec.controls = quedan
		end
	end
	-- Alfa (1.3.9): el diario de encuentros del juego (ENCOUNTER_JOURNAL) no
	-- existe en Forever: su sección lleva el nombre de Alfa (ver BUILTIN).
	if spec.page == L["Discovery"] and spec.tab == L["Dungeons"] and spec.controls and type(spec.section) ~= "string" then
		spec.section = T("Diario de mazmorras")
	end
	local p = pageOf(spec.page, spec.icon, spec.order, builtin, spec.key)
	-- Un módulo que llega a una página ya creada por su clave (Comodidades):
	-- su nombre es el que se ve.
	if spec.custom and not builtin and spec.page ~= p.name and not p.label then p.label = spec.page end
	if spec.subtitle then p.subtitle = spec.subtitle end
	-- Alfa: the section the page lives in (SECCIONES) and the name it shows,
	-- when the spec brings them.
	if type(spec.seccion) == "string" and spec.seccion ~= "" then p.seccion = spec.seccion end
	if type(spec.label) == "string" and spec.label ~= "" then p.label = spec.label end
	if spec.custom then p.custom = spec.custom end
	-- Alfa (1.3.2): «Restablecer página» a la medida de la página:
	-- { texto = fn(etiquetas) -> lo que dice el aviso, fn = lo que además vuelve }.
	if type(spec.restablecer) == "table" then p.restablecer = spec.restablecer end
	if spec.dot then p.dot = spec.dot end
	if spec.empty then p.empty = spec.empty end
	local tab = tabOf(p, spec.tab)
	-- preview(view) -> frame with :Layout(width) -> height: drawn over the
	-- tab's sections (Appearance's live preview).
	if spec.preview then tab.preview = spec.preview end
	local s = sectionOf(tab, spec.section)
	for _, c in ipairs(spec.controls or {}) do
		c.page, c.tab, c.section = p, spec.tab, spec.section
		s.controls[#s.controls + 1] = c
	end
	-- A page or tab already on screen picks up late registrations.
	if win and win:IsShown() then
		if current == p then
			if p.views then for _, v in pairs(p.views) do v:Hide() end end
			p.views = nil
			O.Select(p.key, currentTab and currentTab.name)
		elseif O.RefreshNav then
			O.RefreshNav()
		end
	end
end

---------------------------------------------------------------------------
-- Built-in pages
--
-- The pages follow what the player came to do, not which module owns a
-- setting: follow the guide (Guide), make Polestar look their way
-- (Appearance), choose what the maps show (Map), quest (Questing), find
-- things (Discovery: Lookup, the dungeon journal, rares, your characters), small
-- conveniences (Quality of Life), other addons Polestar works with
-- (Integrations); the author's Recorder and About close the
-- list. Modules still register their own controls; the pages they fill are
-- declared here with their tabs and sections in order, and the modules
-- register into them by name (docs/ARCHITECTURE.md, "Options registry").
---------------------------------------------------------------------------

local GUIDE, LOOK, MAP, QUESTING, DISCOVERY, QOL, REC, ABOUT =
	L["Guide"], L["Appearance"], L["Map"], L["Questing"], L["Discovery"], L["Quality of Life"], L["Recorder"], L["About"]
QOL_UNIDA = QOL

-- La flecha a su lugar de fábrica (Nav/Arrow.lua: N.Viaje.RestablecerFlecha).
function Pr.puedeRestablecerFlecha()
	local V = B.Viaje
	return type(V) == "table" and type(V.RestablecerFlecha) == "function"
end
function Pr.restablecerFlecha()
	if Pr.puedeRestablecerFlecha() then B.Viaje.RestablecerFlecha() end
end

local function resetPositions()
	B.PonerAjuste("ui.pos", nil)
	-- The party panel re-places itself on the change (UI/PartyPanel.lua).
	B.PonerAjuste("party.panelPos", nil)
	Pr.restablecerFlecha()
	if win then
		win:ClearAllPoints()
		win:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end
	local U = Motor.UI()
	local hub = U and U.Picker and U.Picker.frame
	if hub then
		hub:ClearAllPoints()
		hub:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end
end
O.ResetPositions = resetPositions

local function borderOff() return not B.Ajuste("ui.border") end
-- An addon that is loaded now (its options show only then).
local function loaded(name)
	local A = C_AddOns
	return A and A.IsAddOnLoaded and A.IsAddOnLoaded(name) and true or false
end
-- Settings of the house style alone: every other skin brings its own grounds,
-- no starlit band and no drop shadow (Theme.lua, "Skins").
local function houseOnly() return K.Clasico() end
local function px(v) return string.format(L["%d px"], floor(v + 0.5)) end
-- Guidance options with no effect while Shortest Path Forever guides (Nav/Handoff.lua).
local function H(c)
	local N = Motor.Nav()
	return N and N.HandoffOption and N.HandoffOption(c) or c
end
-- Ajustes de la ventana de guía del motor que no hacen nada cuando el
-- seguimiento de Alfa la reemplaza (Alfa_Rutas, Reemplazar "GUIDE_FRAME"):
-- solo se ven si la ventana del motor es la que está en uso.
local function motorVentana()
	local Rz = B.Reemplazos
	return not (type(Rz) == "table" and Rz.Reemplazo and Rz.Reemplazo("GUIDE_FRAME"))
end

-- A page's tabs and sections in their order, for modules to fill.
local function declare(page, key, icon, order, subtitle, tabs)
	local out = {}
	for _, t in ipairs(tabs) do
		for _, section in ipairs(t[2]) do
			out[#out + 1] = { page = page, key = key, icon = icon, order = order, subtitle = subtitle, tab = t[1], section = section, controls = {} }
		end
	end
	return out
end

-- Guide > Automation's trainer reminders, also on Quality of Life > Vendors >
-- Trainers: one setting, a fresh control per page (the registry keeps
-- per-control state).
local function trainReminder()
	return { kind = "dropdown", key = "behavior.trainReminder", label = L["Trainer reminders"], help = L["A note in the guide window, with the nearest trainer of your class, when new skills are waiting."],
		search = "train, trainer, new spells, skills, abilities, level up, class trainer",
		choices = { { value = "2", label = L["Every 2 levels"] }, { value = "1", label = L["Every level"] }, { value = "off", label = L["Off"] } } }
end

local BUILTIN = {
	-- Following the guide: the window, the arrow and routes, automation.
	{ page = GUIDE, key = "guide", icon = "window", order = 10, tab = L["Window"], section = L["What it shows"],
		subtitle = L["The guide window, the arrow and its routes, and what Alfa does for you."], controls = {
		{ kind = "toggle", key = "ui.shown", label = L["Show the window"], help = L["Also /alfa, or the key binding."], search = "show guide, hide guide, toggle window, open window" },
		{ kind = "toggle", key = "ui.compact", label = L["Compact mode"], help = L["Only the header and the current step's goals."], search = "minimal, small, smaller window, simple" },
		{ kind = "toggle", key = "ui.wholeStep", needs = motorVentana, label = L["Show the whole step"],
			help = L["Every goal of the step at once, finished ones kept, instead of one person at a time with the others on one line each."] },
		{ kind = "slider", key = "ui.maxHeight", needs = motorVentana, label = L["Maximum height"], min = 0.3, max = 0.9, step = 0.05, format = percent,
			help = L["How tall the window may grow, as a share of the screen. A longer step scrolls."] },
		{ kind = "toggle", key = "ui.showNotes", label = L["Step tips"], help = L["The author's tip under the goals, one line until clicked."] },
		{ kind = "toggle", key = "ui.notesOpen", needs = motorVentana, label = L["Expand step tips"], help = L["Start each step with its tip in full instead of one line."],
			child = true, disabled = function() return not B.Ajuste("ui.showNotes") end },
		{ kind = "slider", key = "ui.upcoming", needs = motorVentana, label = L["Upcoming steps"], min = 0, max = 6, step = 1, format = "%d", help = L["How many steps the Up next list holds; 0 turns it off."] },
		{ kind = "toggle", key = "ui.upcomingOpen", needs = motorVentana, label = L["Expand Up next"], help = L["Start with the upcoming steps listed instead of collapsed."] },
		{ kind = "toggle", key = "ui.newInForever", label = L["Mark quests new in Forever"],
			help = T("Una marquita de infinito junto al nombre de las misiones que agregó Forever: en la guía, en «Mientras estás aquí», en el buscador y al pasar el ratón por una misión."),
			search = "new in forever, infinity, new quest, forever quest, mark, badge" },
		{ kind = "toggle", key = "update.card", label = L["Tell me when a newer Alfa is out"],
			help = L["At login, a card on the guide window says a newer Alfa is out and how to update; Got it keeps it away for a day. A line in the guide window stays until you update. Two or more updates behind, both show even with this off (the card at most once a day)."],
			search = "update, new version, outdated, old version, release, curseforge, alfa client, upgrade" },
	} },
	-- Core/Engine.lua, Dynamic Questing (Own.hereBuild): quick objectives of later steps close by, in the guide
	-- window's "While you're here" panel. The setting keys keep their behavior.whileHere* names.
	{ page = GUIDE, tab = L["Window"], section = L["Dynamic Questing"], controls = {
		{ kind = "toggle", key = "behavior.whileHere", label = L["Dynamic Questing"],
			help = L["Suggests objectives from later steps when you are near them, from your quest log and what is around you. They show under the step in a \"While you're here\" panel: click one to point the arrow there; right-click to dismiss it around here (dismissed twice, it stays away for the zone)."],
			search = "while you're here, nearby objective, grab it now, on the way, later step, opportunistic, detour" },
		{ kind = "slider", key = "behavior.whileHereRadius", label = L["How close"], min = 60, max = 400, step = 10,
			format = function(v) return Pr.distancia(v) end,
			help = L["How near the middle of its spawn area you must be for a suggestion to show. It goes again a little further out."],
			child = true, disabled = function() return not B.Ajuste("behavior.whileHere") end },
		{ kind = "toggle", key = "behavior.whileHereTurnins", label = L["Include nearby hand-ins"],
			help = L["Also a quest ready to hand in whose NPC is a little out of your way, when the guide hands it in later."],
			child = true, disabled = function() return not B.Ajuste("behavior.whileHere") end },
		{ kind = "slider", key = "behavior.whileHereTurninSeconds", label = L["Hand-ins: how far out of your way"], min = 0, max = 60, step = 5,
			format = function(v) return L["%d s"]:format(v) end,
			help = L["The seconds of extra walking a hand-in may cost, to its NPC and back on your way. One in the town you are in always shows; 0 keeps to those."],
			search = "hand in, turn in, detour, out of the way, seconds, nearby hand-ins",
			child = true, disabled = function() return not (B.Ajuste("behavior.whileHere") and B.Ajuste("behavior.whileHereTurnins")) end },
		{ kind = "toggle", key = "behavior.whileHereFlights", label = L["Flight paths you pass"],
			help = L["Also a friendly flight master near you whose flight path you haven't learned yet. Learning it ticks the guide's later step for it too."],
			search = "flight path, flight master, taxi, learn, discover, getfp",
			child = true, disabled = function() return not B.Ajuste("behavior.whileHere") end },
		{ kind = "toggle", key = "behavior.whileHereSound", label = L["Sound for a new suggestion"],
			help = L["A soft chime for each new suggestion (once when several come together), at the game's sound effects volume."],
			search = "chime, sound, audio, ding, alert",
			child = true, disabled = function() return not B.Ajuste("behavior.whileHere") end },
		{ kind = "toggle", key = "behavior.whileHereStepKey", label = L["Step key targets their mobs"],
			help = L["The step key also targets the mobs of the suggestions, nearest first, after the current step's own. It changes only out of combat."],
			search = "step key, target, targetexact, keybind, binding",
			child = true, disabled = function() return not B.Ajuste("behavior.whileHere") end },
	} },
	{ page = GUIDE, tab = L["Window"], section = L["Combat"], controls = {
		{ kind = "dropdown", key = "ui.combat", label = L["In combat"], help = L["What the window does while you fight."], search = "hide in combat, fade in combat, fighting",
			choices = { { value = "show", label = L["Keep visible"] }, { value = "fade", label = L["Fade out"] }, { value = "hide", label = L["Hide"] } } },
	} },
	{ page = GUIDE, tab = L["Window"], section = L["Dungeons and battlegrounds"], controls = {
		{ kind = "dropdown", key = "ui.instance", label = L["In dungeons and battlegrounds"],
			help = L["What the window, its buttons and alerts do in dungeons, raids, battlegrounds and arenas. Guide window in the minimap button's menu, the key binding or /alfa opens it there until you leave."],
			search = "dungeon, raid, battleground, arena, instance, hide, pvp, healer",
			choices = { { value = "show", label = L["Keep visible"] }, { value = "hide", label = L["Hide"] } } },
	} },
	-- Ways to show and hide Polestar without typing: UI/Launcher.lua's floating button, and the minimap
	-- button (Maps/MinimapButton.lua; also on Map and Quality of Life), next to the rules above. Hiding
	-- Polestar (Core/Init.lua) is per character: so is whether it keeps the arrow.
	{ page = GUIDE, tab = L["Window"], section = L["Show and hide"], controls = {
		{ kind = "toggle", key = "ui.launcher", label = L["Floating button"],
			help = L["A small Alfa button you can put anywhere on the screen. Click to hide or show Alfa, right-click for a menu, drag to move it. It hides with the window in combat and in dungeons when those are set to Hide."],
			search = "launcher, floating icon, floating button, show, hide, toggle, open alfa, quick" },
		{ kind = "toggle", key = "maps.minimapButton", label = L["Minimap button"],
			help = L["A Alfa button on the edge of the minimap. Click to hide or show Alfa, right-click for a menu, drag to move it."],
			search = "minimap icon, minimap button, hide button, launcher" },
		{ kind = "toggle", label = L["Keep the arrow when hidden"],
			help = L["Hiding Alfa leaves the arrow, its travel button and its arrival sound. This character only."],
			search = "hide alfa, hidden, arrow only, keep arrow, minimap button, hide all",
			get = function() return B.OcultoConFlecha() end, set = function(on) B.OcultarConFlecha(on) end },
	} },
	{ page = GUIDE, tab = L["Window"], section = L["Position"], controls = {
		{ kind = "toggle", key = "ui.locked", needs = motorVentana, label = L["Lock window"], help = L["Prevents moving and resizing."], search = "lock, move, drag, resize, unlock" },
		{ kind = "toggle", key = "ui.lockHud", label = L["Lock arrow and buttons"],
			help = L["Stops stray drags on the arrow, the action buttons and the flight and instance timers. Shift-drag still moves them."] },
		{ kind = "toggle", key = "ui.growUp", needs = motorVentana, label = L["Grow upward"], help = L["Keep the bottom edge in place, so longer steps extend the window up."] },
		{ kind = "toggle", key = "ui.barsBottom", needs = motorVentana, label = L["Bar at the bottom"], help = L["With Grow upward, put the tabs and the step bar at the bottom edge, next to where the window is pinned."],
			child = true, disabled = function() return not B.Ajuste("ui.growUp") end },
		{ kind = "button", icon = "reset", button = L["Reset"], label = L["Reset position"], help = L["Put the guide window back in its corner."], needs = motorVentana, onClick = function() B.PonerAjuste("ui.pos", nil) end },
	} },
	{ page = GUIDE, tab = L["Arrow & routes"], section = L["Arrow"], controls = {
		H({ kind = "toggle", key = "nav.arrow", label = L["Show arrow"], help = L["Points to the current goal. Its look and colours are under Appearance, Arrow."],
			search = "arrow, waypoint, pointer, direction, compass, navigation, hud" }),
		H({ kind = "toggle", key = "nav.hideArrowWithGuide", label = L["Hide the arrow with the guide"], help = L["When the guide window is hidden, hide the arrow too."],
			child = true, disabled = function() return not B.Ajuste("nav.arrow") end }),
		H({ kind = "toggle", key = "nav.arrowEta", label = L["Arrival time"], help = L["Estimated time under the distance."], search = "eta, time left, travel time" }),
		-- Alfa 1.3.9: la flecha mínima (Nav/Arrow.lua).
		H({ kind = "toggle", key = "nav.arrowMinimo", label = T("Flecha mínima"), help = T("Solo la flecha y la distancia: sin la meta, sin el tiempo y sin la tarjeta del camino al muelle."),
			search = "minimal arrow, compact, only distance, clean, flecha mínima, sencilla" }),
		-- Alfa 1.4.0 (33): lugar, tamaño y si la escondiste, por personaje (Nav/Arrow.lua).
		H({ kind = "toggle", key = "nav.flechaPorPersonaje", label = T("Flecha de cada personaje"), help = T("Cada personaje recuerda dónde pusiste la flecha, su tamaño y si la escondiste. Apagado: la misma flecha para toda la cuenta."),
			search = "per character, position, size, hidden, por personaje, lugar, tamaño, escondida" }),
		-- Alfa 1.4.0 (69): la tarjeta del viaje en dos renglones (Nav/Arrow.lua).
		H({ kind = "toggle", key = "nav.viajeCompacto", label = T("Tarjeta de viaje compacta"), help = T("Barcos, zepelines, vuelos y portales en dos renglones; el detalle al pasar el ratón. Se cierra con su X o con clic derecho."),
			search = "travel card, boat, zeppelin, flight, compact, small, close, tarjeta, viaje, compacta, barco, vuelo" }),
		{ kind = "dropdown", key = "nav.distanceUnit", label = L["Distances"], help = L["How the arrow, map tooltips, rares and the death helper show distances."], search = "units, yards, metres, metric, distance",
			choices = { { value = "yards", label = L["Yards (the game's unit)"] }, { value = "metres", label = L["Metres"] } } },
		H({ kind = "toggle", key = "nav.arrivalSound", label = L["Arrival sound"], help = L["A soft chime when you reach a waypoint."], search = "sound, chime, audio, ding" }),
		H({ kind = "button", icon = "reset", button = L["Reset"], label = L["Reset arrow position"], help = L["Back to the top of the screen. Drag the arrow to move it."],
			onClick = function() Pr.restablecerFlecha() end,
			needs = Pr.puedeRestablecerFlecha }),
	} },
	{ page = GUIDE, tab = L["Arrow & routes"], section = L["Routes"], controls = {
		H({ kind = "toggle", key = "nav.travel", label = L["Plan travel routes"], help = L["Flights, boats and your hearthstone when they are faster. Off: the arrow points straight at the goal."],
			search = "flight, taxi, flight path, boat, zeppelin, hearth, hearthstone, route planning, fastest way, fps, frame rate, performance, lag, stutter, cpu, slow" }),
		H({ kind = "toggle", key = "nav.teleports", label = L["Class teleports"], help = L["Routes may start with a Teleport spell you know (a mage's city teleports, a druid's Moonglade) when it is faster. A city teleport needs a Rune of Teleportation in your bags."],
			search = "teleport, portal, mage, druid, moonglade",
			child = true, disabled = function() return not B.Ajuste("nav.travel") end }),
		H({ kind = "toggle", key = "nav.detourCaption", label = L["Detour captions"], help = L["Under a walk in the journey, say when it goes round a town of the other faction: \"Detour around Southshore\". It only says so: the route and the arrow stay as they are."],
			search = "detour, enemy town, hostile town, avoid, go round, journey",
			child = true, disabled = function() return not B.Ajuste("nav.travel") end }),
		H({ kind = "toggle", key = "nav.navRouting", label = L["Walk real paths"], help = "La flecha sigue caminos por el suelo alrededor de acantilados, agua y muros, con los mapas para caminar de Alfa. Apagado: apunta directo a cada parada.",
			search = "pathfinding, pathing, router, walking, avoid cliffs, mountains, fps, frame rate, performance, lag, stutter, cpu, slow" }),
		H({ kind = "toggle", key = "nav.routeLines", label = L["Route lines"], help = "El camino a la meta en el mapa del mundo y el minimapa: una línea o puntos donde caminas, líneas donde vuelas, navegas o montas, y los tramos que siguen más tenues.",
			search = "path line, route on map, sparkles, dots",
			gear = { tip = L["Line style"], onClick = function() local U = Motor.UI() if U and U.ShowLineStyle then U.ShowLineStyle() end end } }),
		H({ kind = "dropdown", key = "nav.lineStyle", label = L["Line style"],
			help = L["How the route lines are drawn: one solid line, Alfa's dots, or sparkles that drift along the way to the goal (dots while Reduce motion is on)."],
			search = "route style, solid line, path line, dots, sparkles, breadcrumbs",
			choices = function() local R = Motor.Rutas() return R and R.STYLE_CHOICES or {} end,
			needs = function() return Motor.Rutas() ~= nil end,
			child = true, disabled = function() return not B.Ajuste("nav.routeLines") end }),
		{ kind = "toggle", key = "nav.shareTransit", label = L["Share boat times"], help = L["Riding a boat, zeppelin, tram or lift times it; your guild and group get those times and you get theirs, so the arrow can say when the next one leaves."],
			search = "boat, zeppelin, tram, ship, transport, schedule" },
	} },
	{ page = GUIDE, tab = L["Arrow & routes"], section = L["Other waypoints"], controls = {
		H({ kind = "toggle", key = "nav.blizzardWaypoint", label = L["Blizzard waypoint"], help = L["Also set the game's own map pin and tracking."], search = "map pin, waypoint, user waypoint, supertrack" }),
		-- An addon of waypoints Alfa works with: only while it is loaded.
		H({ kind = "toggle", key = "nav.tomtom", label = L["Mirror to TomTom"], help = L["Adds the target as a TomTom waypoint when TomTom is loaded."], search = "waypoints, tomtom",
			needs = function() return loaded("TomTom") end }),
		H({ kind = "toggle", key = "nav.useTomTomArrow", label = L["Use TomTom's arrow"], help = L["Hides Alfa's arrow in favour of TomTom's, except on the way to another continent, where TomTom's arrow cannot point."],
			needs = function() return loaded("TomTom") end,
			child = true, disabled = function() return not B.Ajuste("nav.tomtom") end }),
	} },
	-- Alfa (1.2.0): las misiones, en un solo lugar (Misiones > Misiones).
	{ page = QUESTING, key = "questing", tab = L["Quests"], section = L["Automation"], controls = {
		{ kind = "toggle", key = "behavior.closeSkipped", label = L["Close offers the guide skips"], help = L["After Alfa accepts or turns in a quest, closes the quest window the NPC opens next when the guide skips its quests. Hold Shift to keep it open."],
			search = "close quest window, auto close, skip quests" },
		{ kind = "toggle", key = "behavior.warnClosing", label = L["Warn about missable quests"], help = L["Before you take a quest that closes another for good, says which in chat and leaves the accept to you."],
			search = "missable, exclusive quests, breadcrumb, warning" },
		{ kind = "toggle", key = "behavior.skipGrey", label = L["Skip grey quests"], help = L["Leaves out grey quests and their turn-ins, unless a later quest needs them first."],
			search = "gray quests, low level quests, trivial, skip easy quests" },
		-- The answer at a group quest (`when group`) not answered one by one
		-- (Discovery > Group quests): ask at each, or do or skip them all.
		{ kind = "dropdown", key = "behavior.groupQuests", label = L["Group quests"],
			help = L["Elite and escort quests the guides mark for a group. Ask at each, or answer them all: with a group (a party levelling together) or skip them (solo). Discovery, Group quests changes one."],
			choices = { { value = "ask", label = L["Ask me at each"] }, { value = "do", label = L["Do them with a group"] }, { value = "skip", label = L["Skip them"] } },
			needs = function() local E = Motor.Guia(); return E and E.GroupQuests and #E.GroupQuests() > 0 end },
		-- A quest the route had passed that leaves the log (Engine Own.holdLost,
		-- #1365): the guide window asks, or the answer is always the same.
		{ kind = "dropdown", key = "behavior.lostQuests", label = L["When you abandon a guide quest"],
			help = L["Ask me: the guide stays on its step, leads you back to the quest giver, and the guide window asks. Or always go back for the quest, or always skip it and the quests that follow from it; chat says which."],
			choices = { { value = "ask", label = L["Ask me"] }, { value = "back", label = L["Always go back for it"] }, { value = "skip", label = L["Always skip it"] } },
			search = "abandon, abandoned quest, dropped quest, failed quest, quest log, go back, skip" },
	} },
	{ page = GUIDE, tab = L["Automation"], section = L["Guides"], controls = {
		{ kind = "toggle", key = "behavior.autoSelectGuide", label = L["Pick a guide for me"], help = L["Opens the suggested guide when no tab is open."], search = "auto guide, choose guide, suggested guide" },
		{ kind = "dropdown", key = "behavior.guideEnd", label = L["When a leveling guide ends"], help = L["Ask me: a window says the guide is done and offers the next one. Continue automatically: the next guide loads in the same tab."],
			choices = { { value = "ask", label = L["Ask me"] }, { value = "continue", label = L["Continue automatically"] } } },
		{ kind = "dropdown", key = "behavior.routeChoice", label = L["Where to level next"], help = L["Where a guide offers more than one zone to continue in (/alfa path)."],
			choices = { { value = "ask", label = L["Let me choose"] }, { value = "recommended", label = L["Take the recommended zone"] } } },
		-- `die` steps (Core/Engine.lua, Own.deathskips): the player's choice, never in Hardcore.
		{ kind = "toggle", key = "behavior.deathskips", label = L["Use deathskips"], search = "death skip, die on purpose, corpse run, spirit healer",
			help = L["Where dying on purpose and taking the Spirit Healer's resurrection gets you there sooner, the guide shows a step for it. It costs durability and, from level 11, resurrection sickness. Always off on Hardcore characters."],
			get = function() return B.Ajuste("behavior.deathskips") and not O.Hardcore() end,
			disabled = function() return O.Hardcore() end },
		trainReminder(),
		{ kind = "toggle", key = "behavior.offerClassQuests", label = L["Offer class quests"],
			help = L["When one of your class's Class guides opens (your level, its first quest), the guide window offers to open it in a tab."] },
		{ kind = "button", icon = "reset", button = L["Reset"], danger = true, label = L["Reset guide progress"], help = L["Manual check-offs and skips, current guide, from your last quest progress on."], confirm = true,
			confirmTitle = L["Reset guide progress?"], confirmAction = L["Reset progress"],
			confirmText = function()
				local g = Pr.guiaActual()
				local name = g and g.titulo
				if name then return string.format(L["Your manual check-offs and skipped steps in %s are cleared from your last quest progress on. Quests you have done stay done, and the guide stays where they put you."], name) end
				return L["Your manual check-offs and skipped steps in the current guide are cleared from your last quest progress on. Quests you have done stay done, and the guide stays where they put you."]
			end,
			onClick = function() Pr.reiniciarGuia() end,
			needs = function() return Pr.puedeReiniciarGuia() end },
	} },

	-- How everything looks: colour and type, the windows' frames and the
	-- guide window's own look, the arrow. Every change repaints live, the
	-- preview over Colour & type with it. The accent's sources sit together
	-- in their own section.
	{ page = LOOK, key = "appearance", icon = "palette", order = 20, tab = L["Colour & type"], section = L["Accent"],
		preview = function(view) return O.LookPreview(view) end,
		subtitle = L["Colours, type, window frames and the arrow. Everything repaints as you change it; right-click a setting to reset it."], controls = {
		{ kind = "color", key = "ui.accent", label = L["Accent colour"], linked = { "ui.matchAccent", "ui.classAccent" }, search = "theme colour, highlight colour, tint",
			help = L["Click to pick your own, right-click to go back to the scheme's."],
			shown = function() return K.Acento() end,
			source = function()
				if K.SigueAcentoClase() then return (UnitClass and UnitClass("player")) or L["Class colour"] end
				return K.SigueAcentoExterno() and "EllesmereUI" or T("Verde de La Jauría")
			end },
		{ kind = "toggle", key = "ui.classAccent", label = L["Class colour"],
			help = L["The accent follows your class: warlock purple, shaman blue, druid orange. Picking your own accent turns this off."] },
	} },
	{ page = LOOK, tab = L["Colour & type"], section = L["Background"], controls = {
		{ kind = "dropdown", key = "ui.scheme", label = L["Colour scheme"], disabled = houseOnly, search = "theme, dark mode, darker",
			help = "El tono de los fondos: Grafito es el de Alfa, Noche el más oscuro y Pizarra un gris neutro.",
			choices = function() return Pi.Esquemas() end },
		{ kind = "color", key = "ui.bgColor", label = L["Background colour"], disabled = houseOnly,
			help = L["The ground of every Alfa window. Right-click to go back to the scheme's. Text always stays legible: a colour too light for it is darkened."],
			shown = function() return K.Color("bg") end,
			source = function() return O.SchemeLabel() end },
		{ kind = "slider", key = "ui.brightness", label = L["Brightness"], disabled = houseOnly, min = -1, max = 1, step = 0.05, format = O.Signed,
			help = L["Lifts or lowers every background together. Right-click to reset."] },
		{ kind = "slider", key = "ui.bgOpacity", label = L["Background opacity"], min = 0, max = 1, step = 0.05, format = percent,
			help = L["The background opacity of every Alfa window: how much of the world shows through. Right-click to reset."] },
	} },
	{ page = LOOK, tab = L["Colour & type"], section = L["Type & motion"], controls = {
		{ kind = "dropdown", key = "ui.font", label = L["Font"], search = "typeface, text, letters", help = "La letra del aspecto (Inter en el de Alfa, Fira Sans en Halo, la del juego en los demás) o la que elijas.",
			choices = function()
				local list = { { value = "skin", label = L["The skin's font"] }, { value = "opensans", label = "Open Sans" }, { value = "game", label = L["Game font"] },
					{ value = "inter", label = "Inter" }, { value = "fira", label = "Fira Sans" } }
				if (K.AspectoExterno() ~= nil) then list[#list + 1] = { value = "ellesmere", label = "EllesmereUI" } end
				return list
			end,
			get = function() return K.SigueLetraExterna() and "ellesmere" or B.Ajuste("ui.font") end,
			set = function(v)
				if v == "ellesmere" then
					B.PonerAjuste("ui.matchFont", true)
					return
				end
				B.PonerAjuste("ui.font", v)
				if (K.AspectoExterno() ~= nil) then B.PonerAjuste("ui.matchFont", false) end
			end },
		{ kind = "slider", key = "ui.textSize", label = L["Text size"], min = 0.8, max = 1.4, step = 0.05, format = percent, search = "font size, bigger text, smaller text, readability",
			help = L["The size of Alfa's text, apart from the window scale. Changes at once. Right-click to reset."] },
		{ kind = "toggle", key = "ui.reduceMotion", label = L["Reduce motion"], help = L["No sliding or popping; fades stay short."],
			search = "animations, motion sickness, fps, frame rate, performance, lag, stutter, cpu, slow" },
		{ kind = "toggle", key = "ui.classCardSound", label = L["Class quest chime"],
			disabled = function() return not Pr.sonidoDelJuego() end,
			help = L["A short chime the first time a class quest chain's card shows. Off while the game's sound effects are off."] },
	} },
	{ page = LOOK, tab = L["Windows"], section = L["Frame"], controls = {
		{ kind = "dropdown", key = "ui.skin", label = L["Skin"], search = "theme, look, style, frame",
			help = T("Alfa (el de siempre), Clásico WoW (marcos y letras del juego), Cristal (transparente), La Jauría nocturno (azul de noche y plata de luna) o Fogata (carbón y brasas). El modo compacto y tus colores funcionan en todos."),
			choices = function()
				local list = {}
				for i, e in ipairs(K.ESTILOS) do list[i] = { value = e.piel, label = K.NombreEstilo(e.id) or T(e.nombre) } end
				return list
			end },
		{ kind = "toggle", key = "ui.border", label = L["Window border"], help = L["The line around every Alfa window."] },
		{ kind = "color", key = "ui.borderColor", label = L["Border colour"], linked = { "ui.borderAccent" }, disabled = borderOff, child = true,
			help = L["Click to pick your own, right-click to go back to the scheme's hairline."],
			shown = function() return K.Color("windowBorder") end,
			source = function() return B.Ajuste("ui.borderAccent") and L["Accent"] or L["Hairline"] end },
		{ kind = "toggle", key = "ui.borderAccent", label = L["Accent border"], disabled = borderOff, child = true,
			help = L["The border takes your accent colour. Picking your own border colour turns this off."] },
		{ kind = "slider", key = "ui.borderSize", label = L["Border thickness"], min = 1, max = 4, step = 1, format = px, disabled = borderOff, child = true,
			help = L["In screen pixels; a thicker border grows outward. Right-click to reset."] },
		{ kind = "toggle", key = "ui.shadow", label = L["Window shadow"], disabled = houseOnly, help = L["The soft shadow under every window."] },
	} },
	{ page = LOOK, tab = L["Windows"], section = L["Guide window"], controls = {
		{ kind = "dropdown", key = "ui.style", label = L["Style"], help = L["Transparent drops every background and border; text is outlined and the controls appear when you hover the window."],
			choices = { { value = "standard", label = L["Standard"] }, { value = "transparent", label = L["Transparent"] } } },
		{ kind = "dropdown", key = "ui.backing", label = L["Backing"], child = true, disabled = function() return B.Ajuste("ui.style") ~= "transparent" end,
			help = L["With Transparent: Soft lays a light shade behind each line of text, Dark a dark backing behind the whole window. Off: the outlined text alone on the world."],
			search = "transparent, background, shade, dark, readable, contrast",
			choices = { { value = "soft", label = L["Soft"] }, { value = "dark", label = L["Dark"] }, { value = "none", label = L["Off"] } } },
		{ kind = "toggle", key = "ui.barShown", label = L["Keep the bar shown"], child = true, disabled = function() return B.Ajuste("ui.style") ~= "transparent" end,
			help = L["With Transparent, the tabs and the step bar stay on screen instead of only under the cursor."],
			search = "transparent, bar, header, readable, always, show" },
		{ kind = "slider", key = "ui.scale", label = L["Window scale"], min = 0.6, max = 1.6, step = 0.05, format = percent, search = "size, bigger, smaller, zoom" },
		{ kind = "slider", key = "ui.width", label = L["Width"], min = 260, max = 560, step = 10, format = "%d", search = "wide, wider, size" },
		{ kind = "slider", key = "ui.opacity", label = L["Window opacity"], min = 0.3, max = 1, step = 0.05, format = percent, search = "transparency, alpha, see through",
			help = L["The whole guide window, text included. The background's own opacity is under Colour & type."] },
	} },
	{ page = LOOK, tab = L["Windows"], section = L["Menus"], controls = {
		{ kind = "slider", key = "ui.menuScale", label = L["Menu scale"], min = 0.7, max = 1.4, step = 0.05, format = percent, release = true,
			help = L["The guide menu and this window; applies when you let go. Right-click to reset."] },
		-- 1.5.0 (U18): las dos escalas juntas (esta y la de las ventanas de Alfa).
		{ kind = "toggle", key = "nucleo.escalaJunta", label = T("Mismo tamaño que las otras ventanas"),
			help = T("Esta ventana y las demás ventanas de Alfa usan un solo tamaño: mover uno mueve el otro. Apagado, cada una lleva el suyo."),
			search = "scale, size, same, together, one scale, escala, tamaño, junta, misma, ventanas" },
		{ kind = "toggle", key = "ui.gameMenuButton", label = L["Button in the game menu"],
			help = T("Un botón «Alfa» en el menú Esc, como el ícono del minimapa: clic, abre la ventana de Alfa; clic derecho, el menú de Alfa."),
			search = "game menu, escape, esc, main menu, button, open alfa" },
	} },
	{ page = LOOK, tab = L["Arrow"], section = L["Arrow"], controls = {
		H({ kind = "dropdown", key = "nav.arrowStyle", label = L["Arrow style"], choices = { { value = "skin", label = L["The skin's arrow"] }, { value = "lobo", label = T("Lobo") },
			{ value = "3d", label = L["3D"] }, { value = "flat", label = L["Flat"] } } }),
		H({ kind = "slider", key = "nav.arrowScale", label = L["Arrow scale"], min = 0.5, max = 2, step = 0.05, format = percent, search = "arrow size, bigger arrow, smaller arrow" }),
		H({ kind = "slider", key = "nav.arrowAlpha", label = L["Arrow opacity"], min = 0.2, max = 1, step = 0.05, format = percent, search = "arrow transparency, alpha" }),
	} },
	{ page = LOOK, tab = L["Arrow"], section = L["Colours"], controls = {
		{ kind = "color", key = "nav.arrowColor", label = L["Arrow colour"],
			help = L["The arrow on its way; the target's pin on the maps and the route's stops wear it too. Right-click to go back to the accent."],
			shown = function() return K.Color("arrow") end,
			source = function() return L["Accent"] end },
		{ kind = "color", key = "nav.arrowNearColor", label = L["Arrival colour"],
			help = L["The arrow as it closes on the target, and the ring when you arrive. Right-click to go back to jade."],
			shown = function() return K.Color("arrowNear") end,
			source = function() return L["Jade"] end },
	} },
	{ page = LOOK, tab = L["Arrow"], section = L["Map icons"], controls = {
		{ kind = "dropdown", key = "nav.mapIcons", label = L["Icon pack"],
			help = T("El medallón bajo cada marca del mapa y del minimapa: el de Alfa o solo el símbolo, sin medallón."),
			choices = { { value = "skin", label = L["The skin's icons"] }, { value = "alfa", label = L["Alfa"] },
				{ value = "bare", label = L["Glyphs only"] } } },
		{ kind = "slider", key = "nav.minimapIconSize", label = L["Minimap icon size"], min = 0.5, max = 1.5, step = 0.05, format = percent,
			help = L["Alfa's marks on the minimap; the world map keeps its own. A mark over your arrow fades so the arrow shows through it. Right-click to reset."] },
	} },

	-- Everything Polestar draws on the world map and the minimap, in one
	-- place. The sections are declared here, in this order; the Quests,
	-- Rares and Maps modules register their controls into them by name.
	{ page = MAP, key = "map", icon = "icon-explore", order = 30, tab = L["Guide & quests"], section = L["Guide"],
		subtitle = L["What Alfa draws on the world map and the minimap. Quest, rare and travel icons start off."], controls = {
		{ kind = "toggle", key = "nav.worldPins", label = L["Guide pins on the world map"], search = "map pins, icons, markers, waypoint, world map",
			help = L["The arrow's target, the stops of its travel route, the step's other goals, the areas their mobs and objects spawn in, and the route lines."] },
		{ kind = "toggle", key = "nav.minimapPins", label = L["Guide pin on the minimap"], help = L["The arrow's target, the areas it spawns in, and the route line."], search = "map pins, icons, markers, waypoint, minimap" },
		H({ kind = "toggle", key = "nav.minimapRoute", label = L["Route line on the minimap"],
			help = L["The way to the goal on the minimap. Off keeps the guide pin there and the line on the world map. Its colour, opacity and size: the gear beside Guide > Arrow & routes > Route lines."],
			search = "route line, path, dots, minimap, herbs, gathering, mining, clutter",
			disabled = function() return not B.Ajuste("nav.minimapPins") end }),
		{ kind = "toggle", key = "nav.upcomingPins", label = L["Numbered pins for the steps ahead"],
			help = L["A small pin with its step number where each of the next steps takes you, fainter the further ahead. As many as Up next shows, else five."] },
		H({ kind = "toggle", key = "nav.trailDots", label = L["Trail dots along the travel route"],
			help = L["Moving dots from you to the target on the world map and the minimap, along the travel route, while route lines are off."],
			disabled = function() return B.Ajuste("nav.routeLines") end }),
	} },
	{ page = MAP, tab = L["Guide & quests"], section = L["Quest markers"], controls = {} },
	{ page = MAP, tab = L["Rares & travel"], section = L["Rares and treasures"], controls = {} },
	{ page = MAP, tab = L["Rares & travel"], section = L["Dungeons and travel"], controls = {} },
	{ page = MAP, tab = L["Rares & travel"], section = L["NPC services"], controls = {} },
	{ page = MAP, tab = L["Zones"], section = L["Zones"], controls = {} },
	{ page = MAP, tab = L["Zones"], section = L["Coordinates"], controls = {} },
}

-- Pages filled by modules alone: Quests, QoL, Gear and Talents on Questing; Lookup,
-- Dungeons, Rares and Characters on Discovery; QoL and Maps on Quality of Life.
for _, list in ipairs({
	declare(QUESTING, "questing", "icon-accept", 40, L["Quest information, rewards and gear advice, and the quest buttons."], {
		{ L["Quests"], { L["Faster questing"], L["Automation"], L["Quest database"], L["Tooltips and quest log"] } },
		{ L["Rewards & gear"], { L["Quest rewards"], L["Loot and merchants"], L["Gear advice"], L["Comparison"] } },
		-- Talents: { L["Talents"], { L["Talent plan"] } } here once the plans are back (Talents.lua, T.SOON).
		{ L["Buttons"], { L["Action buttons"] } },
	}),
	declare(DISCOVERY, "discovery", "search", 50, L["Lookup, the dungeon journal and rares: finding things in the world."], {
		{ L["Lookup"], { L["How to get anything"] } },
		-- 1.3.9: el nombre del juego solo si es un texto (en Forever puede no existir).
		{ L["Dungeons"], { type(rawget(_G, "ENCOUNTER_JOURNAL")) == "string" and ENCOUNTER_JOURNAL or T("Diario de mazmorras"), L["Dungeons in leveling guides"] } },
		{ L["Rares"], { L["When a rare shows up"], L["How rares are noticed"], L["History"] } },
		{ L["Characters"], { L["Characters"] } },
	}),
	declare(QOL, "qualityoflife", "qol-toggles", 60, L["Small conveniences: questing, travel, invitations, merchants, bags, trackers and the map."], {
		-- Conveniences that also live on their home pages (Questing, Guide, Map): players look for them here (Fitz, 2026-11-05).
		{ L["Quests"], { L["Faster questing"], L["Quest rewards"], L["Action buttons"], L["Tooltips and quest log"] } },
		{ L["Travel"], { L["Flight masters"], L["Hearthstone"], L["Flight timer"], L["Along the route"], L["Nearby services"], L["Death"] } },
		{ L["Social"], { L["Requests"], L["Blocking"] } },
		{ L["Vendors"], { L["Merchants"], L["Restock"], L["Bags"], L["Trainers"] } },
		{ L["Trackers"], { L["Experience"], L["Instances"], L["Instance limits"] } },
		{ L["Map"], { L["Minimap"], L["Coordinates"] } },
	}),
}) do
	for _, spec in ipairs(list) do BUILTIN[#BUILTIN + 1] = spec end
end

for _, spec in ipairs(BUILTIN) do add(spec, true) end
add({ page = QOL, tab = L["Vendors"], section = L["Trainers"], controls = { trainReminder() } }, true)

-- Integrations: a section per supported addon, each registered by its
-- module with needs = the addon is present (Compat.AddOnPresent), so only
-- installed addons show. The page stays in the list with none (`empty`:
-- the line it shows then).
add({ page = L["Integrations"], key = "integrations", icon = "plug", order = 65,
	subtitle = L["Settings for other addons Alfa works with, shown when they are installed."],
	empty = L["None of the addons Alfa works with is installed."] }, true)
add({ page = L["Integrations"], section = "EllesmereUI", controls = {
	{ kind = "toggle", key = "ui.matchAccent", label = L["Match EllesmereUI accent"],
		help = L["Follow EllesmereUI's accent, live. Picking your own accent turns this off."],
		needs = function() return (K.AspectoExterno() ~= nil) end },
	{ kind = "toggle", key = "ui.matchFont", label = L["Match EllesmereUI font"],
		help = L["Follow EllesmereUI's font, live. Choosing another font turns this off."],
		needs = function() return (K.AspectoExterno() ~= nil) end },
} }, true)
add({ page = L["Integrations"], section = "Spoken", controls = {
	{ kind = "toggle", key = "behavior.spokenDelay", label = L["Wait for Spoken"],
		help = L["Waits 200 ms before each automatic quest accept, turn-in and reward pick, so Spoken has time to notice the window and read it."],
		search = "voice, narration, read aloud, dialogue, delay",
		needs = function() return loaded("Spoken_Quests") end },
} }, true)

---------------------------------------------------------------------------
-- Custom pages: Recorder status and About
---------------------------------------------------------------------------

-- The Recorder's state from its SavedVariables (schema 2, docs/RECORDING.md):
-- the chunks waiting for the uploader, their size, the last one it confirmed.
local function recorderState()
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Alfa_Recorder")
	local db = AlfaRecorderDB
	if not loaded then return { installed = false } end
	local out = { installed = true, enabled = false, chunks = 0, bytes = 0, acked = 0 }
	if type(db) == "table" then
		out.enabled = db.enabled == true -- opt-in: off until the player starts it
		if type(db.chunks) == "table" then
			for _, text in pairs(db.chunks) do
				out.chunks = out.chunks + 1
				if type(text) == "string" then out.bytes = out.bytes + #text end
			end
		end
		if type(db.acked) == "number" then out.acked = db.acked end
	end
	return out
end
O.RecorderState = recorderState

local function recorderCommand(arg)
	if AlfaRecorder_Command then AlfaRecorder_Command(arg) end
end

-- Two widgets side by side in the body's columns at y, sized by
-- layout(widget, width) -> height and both as tall as the taller. -> height
local function placePair(view, pair, y, cw, layout)
	local h = 0
	for col, w in ipairs(pair) do
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad + (col - 1) * (cw + GAP), -y)
		w:Show()
		h = max(h, layout(w, cw))
	end
	for _, w in ipairs(pair) do w:SetHeight(h) end
	return h
end

local function buildRecorder(view)
	local rows = {
		status = P.FilaInfo(view, L["Status"]),
		chunks = P.FilaInfo(view, L["Waiting to upload"], L["Chunks the Alfa Uploader has not sent yet."]),
		size = P.FilaInfo(view, L["Stored"]),
		acked = P.FilaInfo(view, L["Last uploaded chunk"]),
	}
	local header = P.EncabezadoSeccion(view)
	P.PonerSeccion(header, L["Recordings"])
	local actions = P.EncabezadoSeccion(view)
	P.PonerSeccion(actions, L["Actions"])
	local toggle = P.Mosaico(view, "record", L["Start recording"], L["Write quests, routes and world data for guide authors. Off until you start it."], function(self)
		recorderCommand(self.psOn and "off" or "on")
		view.Refresh()
	end)
	local status = P.Mosaico(view, "info", L["Print status"], L["Chunks waiting, the last upload and the install id, in chat."], function() recorderCommand("status") end)
	local window = P.Mosaico(view, "record", L["Recorder window"], L["Position trails, marks and the list of spots to walk, in a small window."], function() recorderCommand("ui") end)
	local note = texto(view, "note", "textDim")
	note:SetWordWrap(true)
	note:SetSpacing(3)
	note:SetJustifyV("TOP")
	view.Refresh = function()
		local st = recorderState()
		local cw = (win.BodyWidth - GAP) / 2
		local y = 8
		header:ClearAllPoints()
		header:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		header:SetWidth(win.BodyWidth)
		y = y + 44
		if not st.installed then
			for _, r in pairs(rows) do r:Hide() end
			actions:Hide(); toggle:Hide(); status:Hide(); window:Hide()
			note:SetText(L["The Alfa Recorder addon is not loaded. Enable it in the AddOns list on the character screen to record your play for guide authoring."])
			note:SetWidth(win.BodyWidth)
			note:ClearAllPoints()
			note:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y - 6)
			note:Show()
			return y + note:GetStringHeight() + 24
		end
		note:Hide()
		rows.status.Value:SetText(st.enabled and L["Recording"] or L["Off"])
		colorear(rows.status.Value, st.enabled and "success" or "textDim")
		rows.chunks.Value:SetText(st.chunks)
		rows.size.Value:SetText(string.format(L["%d KiB"], floor(st.bytes / 1024 + 0.5)))
		rows.acked.Value:SetText(st.acked > 0 and st.acked or "\226\128\147")
		y = y + placePair(view, { rows.status, rows.chunks }, y, cw, P.AcomodarFila)
		y = y + placePair(view, { rows.size, rows.acked }, y, cw, P.AcomodarFila)
		actions:ClearAllPoints()
		actions:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		actions:SetWidth(win.BodyWidth)
		actions:Show()
		y = y + 44 + 4
		toggle.psOn = st.enabled
		toggle.Title:SetText(st.enabled and L["Stop recording"] or L["Start recording"])
		toggle.psTitle = toggle.Title:GetText()
		toggle.Desc:SetText(st.enabled and L["Nothing more is written until you start it again."] or L["Write quests, routes and world data for guide authors. Off until you start it."])
		y = y + placePair(view, { toggle, status }, y, cw, P.AcomodarMosaico) + 8
		return y + placePair(view, { window }, y, cw, P.AcomodarMosaico) + 24
	end
end

-- The About hero: the sidebar's lockup at full size. The emblem (64, its ink
-- on the 32 edge, in its glow), then the wordmark (Media/UI/wordmark.tga,
-- 1:1, its ink 3px into the box and on rows 4-27), the tagline under it, and
-- the version with the release stage's chip.
local HERO_H = 96
local function buildAbout(view)
	local hero = CreateFrame("Frame", nil, view)
	hero:SetHeight(HERO_H)
	local emblem = textura(hero, "ARTWORK", "emblem", "accent")
	emblem:SetSize(64, 64)
	emblem:SetPoint("TOPLEFT", hero, "TOPLEFT", -9, -16)
	local TEXT_X = 66 -- 20px after the emblem's ink
	-- ALFA in spaced capitals, as in the window's header.
	local word = texto(hero, "hero", "text")
	word:SetText("A L F A")
	word:SetPoint("TOPLEFT", hero, "TOPLEFT", TEXT_X, -12)
	local tag = texto(hero, "note", "textDim")
	tag:SetText(L["A community project"] .. "  \194\183  " .. L["Leveling guides for World of Warcraft: Forever."])
	tag:SetPoint("TOPLEFT", hero, "TOPLEFT", TEXT_X, -45)
	local ver = texto(hero, "small", "textMuted")
	local function versionLine()
		local v = L["Version"] .. " " .. tostring(B.version or "dev")
		local kb = Ar.Memoria()
		if not kb then return v end
		if kb >= 1024 then return v .. "  \194\183  " .. string.format(L["%.1f MB"], kb / 1024) end
		return v .. "  \194\183  " .. string.format(L["%d KB"], floor(kb + 0.5))
	end
	ver:SetText(versionLine())
	ver:SetPoint("TOPLEFT", hero, "TOPLEFT", TEXT_X, -68)
	local stage = P.Chip(hero)
	stage:SetPoint("LEFT", ver, "RIGHT", 8, 0)
	view.Stage = stage
	-- On a client reading an AI-made translation (ns.AITranslation), a line
	-- under the hero says so, with the Discord invite where players help fix it.
	local aiNote = texto(view, "note", "textDim")
	aiNote:SetWordWrap(true)
	aiNote:SetJustifyH("LEFT")
	aiNote:SetText(L["This translation was made with AI. Help improve it on Discord."])
	local aiLink = P.Enlace(view, (B.DISCORD:gsub("^%a+://", "")), function() B.Emitir("SHOW_DISCORD") end)
	view.AINote, view.AILink = aiNote, aiLink
	local function block(title, text)
		local h = P.EncabezadoSeccion(view)
		P.PonerSeccion(h, title)
		local fs = texto(view, "note", "textDim")
		fs:SetWordWrap(true)
		fs:SetSpacing(4)
		fs:SetJustifyV("TOP")
		fs:SetText(text)
		return h, fs
	end
	local hex = "|c" .. K.Hex("text")
	-- Why Polestar: the manifesto, right under the hero. Body type so it reads
	-- as the page's lead; what Polestar does not claim stands out in text
	-- colour; the closing line apart in Title and text. The beta paragraph
	-- goes with the release stage.
	local whyH = P.EncabezadoSeccion(view)
	P.PonerSeccion(whyH, L["Why Alfa"])
	local paras = {
		L["Alfa is La Jauría's all-in-one for WoW Forever: guides, map, bags, builds, fishing, trading and your pack, in one place and with one look."],
		hex .. L["Alfa is free and open source, under the GPL-3.0. The free projects it builds on are credited below, in Credits and licenses."] .. "|r",
		L["Made by toxic3000 and La Jauría. Come play with the pack: our Discord is open to everyone."],
	}
	if Ar.etapa then
		paras[#paras + 1] = L["It is young and still in beta, so expect the odd wrong step, waypoint or quest. Every report and every fix tunes it, and together we'll get it where it should be."]
	end
	local whyText = texto(view, "body", "textDim")
	whyText:SetWordWrap(true)
	whyText:SetSpacing(4)
	whyText:SetJustifyH("LEFT")
	whyText:SetJustifyV("TOP")
	whyText:SetText(table.concat(paras, "\n\n"))
	local whyClose = texto(view, "title", "text")
	whyClose:SetText(L["Lead your pack."])
	-- Alfa (1.2.8): la historia de Alfa y de La Jauría, Lya, y en qué se basa.
	local storyH, storyText = block(T("La historia de Alfa"), T("Alfa nació en La Jauría, la comunidad de Toxic (toxic3000) en WoW Forever: un solo addon con todo lo que la manada necesita para jugar, con un solo estilo.") .. "\n\n"
		.. T("Lya, la loba negra que te acompaña, está en memoria de la perrita de Toxic. Te platica de cada zona, te da consejos y, claro, le encantan las salchichas.") .. "\n\n"
		.. T("Por dentro, Alfa está construido sobre Polestar, de fitzforge y The Polestar authors (GPL-3.0): su motor de guías, flecha y datos. Alfa lo adapta, le suma sus propios módulos y sigue siendo libre."))
	-- El Discord de La Jauría, en un cuadro para copiar (sin abrir nada fuera del juego).
	local discH, discText = block(T("La Jauría en Discord"), T("Ven a jugar con la manada, pregunta lo que quieras o cuéntanos si algo falla. Haz clic en el cuadro y cópialo con Ctrl+C (Cmd+C en Mac)."))
	local discBox = P.CajaCopiar(view)
	P.TextoCopiar(discBox, B.DISCORD or "https://discord.gg/hUNjA6BJwh")
	view.DiscordBox = discBox
	-- 1.3.6: los comandos de Alfa en tu idioma, los que más sirven primero.
	local cmdH, cmdText = block(L["Commands"], hex .. "/alfa|r   " .. T("abrir o cerrar esta ventana") .. "\n"
		.. hex .. "/alfa ayuda|r   " .. T("pregúntale a Lya cómo funciona Alfa") .. "\n"
		.. hex .. "/alfa recorrido|r   " .. T("vuelve a ver el recorrido por Alfa") .. "\n"
		.. hex .. "/alfa guia|r   " .. T("mostrar u ocultar la ventana de guía") .. "\n"
		.. hex .. "/alfa acomodar|r   " .. T("mueve con el ratón lo que Alfa pone en pantalla") .. "\n"
		.. hex .. "/alfa reportar|r   " .. T("cuéntanos si algo falla") .. "\n"
		.. hex .. "/alfa rendimiento|r   " .. T("cuánta memoria y procesador usa Alfa"))
	local welcome = P.Boton(view, L["Show the welcome again"], function() B.Emitir("SHOW_WELCOME") end)
	view.Welcome = welcome
	local whatsNew = P.Boton(view, L["What's new"], function() B.Emitir("SHOW_WHATSNEW") end)
	view.WhatsNew = whatsNew
	-- Alfa: créditos y licencias de lo que usa, y el aviso de marcas
	local credH, credText = block(T("Créditos y licencias"), T("Alfa lo hace toxic3000 para La Jauría. Es software libre (GPL-3.0) y su código está en github.com/toxic3000/alfa-forever.") .. "\n\n"
		.. T("Alfa usa código y datos de estos proyectos libres, con sus avisos de autor y sus licencias incluidos en cada carpeta:") .. "\n"
		.. T("• Polestar, de The Polestar authors (GPL-3.0): el motor de guías, navegación y datos (github.com/fitzforge/polestar).") .. "\n"
		.. T("• Shortest Path Forever, de Cillian Berragan (GPL-3.0-or-later): la navegación y los servicios cercanos.") .. "\n"
		.. T("• pfQuest, de shagu (MIT): datos de misiones, PNJ y objetos.") .. "\n"
		.. T("• VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0): los datos propios de Alfa (misiones, PNJ y objetos), solo números y lugares.") .. "\n"
		.. T("• OpenMap, de OpenMap contributors (MIT): la lógica del mapa continuo y las máscaras de territorio.") .. "\n"

		.. T("• Letras Inter, Fira Sans y Open Sans (SIL Open Font License 1.1).") .. "\n"
		.. T("• Los datos que trae Polestar también vienen de QuestieDB, Efficient Games (CC BY 4.0), VMaNGOS, CMaNGOS y Factoruide (GPL) y de ForeverLevelingBiS de Thunder (MIT); sus avisos están en cada LICENSE-DATA.txt.") .. "\n"
		.. T("• El logo, el lobo, Lya y los módulos propios de Alfa son de toxic3000 / La Jauría (GPL-3.0).") .. "\n\n"
		.. T("Alfa no está afiliado a esos proyectos ni ellos lo respaldan; gracias a todos por compartir su trabajo.") .. "\n\n"
		.. T("World of Warcraft, Warcraft y Blizzard Entertainment son marcas de Blizzard Entertainment, Inc. El arte del juego y del mapa es de Blizzard. Alfa no está afiliado a Blizzard. Discord es marca de Discord Inc."))
	local maintH = P.EncabezadoSeccion(view)
	P.PonerSeccion(maintH, L["Maintenance"])
	local resetAll = P.Mosaico(view, "reset", L["Reset all settings"], L["Every Alfa setting back to default. Progress is kept."],
		function()
			P.Modal({ title = L["Reset all settings?"], icon = "reset", danger = true, action = L["Reset all"],
				text = L["Every Alfa setting goes back to its default. Your guides and progress are kept."],
				onAccept = function() if B.RestablecerAjustes then B.RestablecerAjustes() end end })
		end, { danger = true })
	local resetPos = P.Mosaico(view, "window", L["Reset positions"], L["Guide window, arrow and these windows."], resetPositions)
	view.ResetAll = resetAll
	view.Refresh = function()
		ver:SetText(versionLine())
		Ar.PonerEtapa(stage)
		local width = win.BodyWidth
		local cw = (width - GAP) / 2
		local y = 12
		hero:ClearAllPoints()
		hero:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		hero:SetWidth(width)
		y = y + HERO_H
		local ai = Pr.traduccionIA()
		aiNote:SetShown(ai)
		aiLink:SetShown(ai)
		if ai then
			aiNote:SetWidth(width)
			aiNote:ClearAllPoints()
			aiNote:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			y = y + aiNote:GetStringHeight() + 4
			aiLink:ClearAllPoints()
			aiLink:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			y = y + aiLink:GetHeight() + 12
		end
		whyH:ClearAllPoints()
		whyH:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		whyH:SetWidth(width)
		y = y + 44 + 6
		whyText:SetWidth(width)
		whyText:ClearAllPoints()
		whyText:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		y = y + whyText:GetStringHeight() + 22
		whyClose:ClearAllPoints()
		whyClose:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		y = y + whyClose:GetStringHeight() + 8
		for _, pair in ipairs({ { storyH, storyText }, { discH, discText }, { cmdH, cmdText }, { credH, credText } }) do
			pair[1]:ClearAllPoints()
			pair[1]:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			pair[1]:SetWidth(width)
			y = y + 44 + 6
			pair[2]:SetWidth(width)
			pair[2]:ClearAllPoints()
			pair[2]:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			y = y + pair[2]:GetStringHeight() + 8
			-- Alfa: el cuadro con la invitación, debajo de su texto.
			if pair[1] == discH then
				y = y + 4
				discBox:SetWidth(math.min(width, 320))
				discBox:ClearAllPoints()
				discBox:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
				P.TextoCopiar(discBox, B.DISCORD or "https://discord.gg/hUNjA6BJwh")
				y = y + discBox:GetHeight() + 12
			end
			-- The welcome and what's new again, under the commands that
			-- they introduce.
			if pair[1] == cmdH then
				y = y + 4
				welcome:ClearAllPoints()
				welcome:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
				whatsNew:ClearAllPoints()
				whatsNew:SetPoint("LEFT", welcome, "RIGHT", 8, 0)
				y = y + welcome:GetHeight() + 12
			end
		end
		maintH:ClearAllPoints()
		maintH:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		maintH:SetWidth(width)
		y = y + 44 + 4
		return y + placePair(view, { resetAll, resetPos }, y, cw, P.AcomodarMosaico) + 24
	end
end

---------------------------------------------------------------------------
-- Aventura > Tu guia: la guia que sigues y tu paso de ahora (lo mismo que
-- dibuja la ventana de guia: Engine.GetLiveStep, GetStepView, UI.GoalText),
-- y a un clic la ventana de guia, el selector de guias, el buscador y el
-- diario de mazmorras.
---------------------------------------------------------------------------

local OPEN = { active = true, pending = true }

-- 1.5.0: el tipo de cada objetivo del motor de guías propio -> el ícono de
-- su verbo (Pi.IconoVerbo, los mismos íconos de siempre).
Pr.VERBO_DE_TIPO = { aceptar = "accept", entregar = "turnin", hacer = "complete", ir = "goto", volar = "fly",
	barco = "goto", piedra = "hearth", entrenar = "train", comprar = "buy", subir = "level", nota = "note",
	hablar = "talk", usar = "use", matar = "kill", recoger = "collect", aprender = "learn", fabricar = "craft" }

-- La guía de ahora leída del motor de guías propio (AlfaGuia), con la misma
-- forma que la del motor: title, done, total, finished, num, count, step, goals.
function Pr.guiaPropiaAhora(AG)
	local function llamar(nombre, ...)
		local fn = AG[nombre]
		if type(fn) ~= "function" then return nil end
		local r = { pcall(fn, ...) }
		if not r[1] then return nil end
		return unpack(r, 2, #r)
	end
	local g = llamar("Actual")
	if type(g) ~= "table" then return nil end
	local info = { title = tostring(g.titulo or g.id or "") }
	local hechos, total = llamar("Avance")
	if type(hechos) == "number" and type(total) == "number" then info.done, info.total = hechos, total end
	local i, v = llamar("PasoVivo")
	if type(i) ~= "number" and info.total and info.total > 0 and info.done >= info.total then
		info.finished = true
		return info
	end
	if type(i) ~= "number" then i = llamar("Indice") end
	if type(i) ~= "number" then return info end
	if type(v) ~= "table" then v = llamar("Vista", i) end
	if type(v) ~= "table" then return info end
	info.num = i
	local cuantos = llamar("Total")
	if type(cuantos) == "number" then info.count = cuantos end
	info.step = type(v.texto) == "string" and v.texto or ""
	local goals, used = {}, {}
	local metas = type(v.metas) == "table" and v.metas or {}
	local function tomar(k)
		local m = metas[k]
		if #goals >= 3 or type(m) ~= "table" or used[k] or m.plegada or (m.estado and m.estado ~= "abierta" and m.estado ~= "vivo") then return end
		used[k] = true
		goals[#goals + 1] = { t = Pr.VERBO_DE_TIPO[m.tipo] or "note", text = type(m.texto) == "string" and m.texto or "" }
	end
	if type(v.actual) == "number" then tomar(v.actual) end
	for k, m in ipairs(metas) do if type(m) == "table" and m.tipo ~= "nota" then tomar(k) end end
	info.goals = goals
	return info
end

local function guideNow()
	local AG = Pr.alfaGuia()
	if AG then return Pr.guiaPropiaAhora(AG) end
	local E = Motor.Guia()
	if not (E and E.GetGuide) then return nil end
	local ok, g = pcall(E.GetGuide)
	if not ok or type(g) ~= "table" then return nil end
	local info = { title = g.title or g.id or "" }
	local okp, done, total = pcall(E.GetProgress)
	if okp and type(done) == "number" and type(total) == "number" then info.done, info.total = done, total end
	local live = E.GetLiveStep and E.GetLiveStep() or nil
	local i = type(live) == "number" and live or (E.GetStepIndex and E.GetStepIndex()) or nil
	if type(live) ~= "number" and info.total and info.total > 0 and info.done >= info.total then
		info.finished = true
		return info
	end
	if type(i) ~= "number" then return info end
	local okv, v = pcall(E.GetStepView, i)
	if not okv or type(v) ~= "table" then return info end
	if E.StepNumber then info.num = E.StepNumber(i) end
	if E.StepTotal then info.count = E.StepTotal() end
	local U = Motor.UI()
	info.step = U and U.StepSummary and U.StepSummary(v) or v.title or ""
	local goals, used = {}, {}
	local list = type(v.goals) == "table" and v.goals or {}
	local function take(k)
		local gv = list[k]
		if #goals >= 3 or type(gv) ~= "table" or used[k] or gv.folded or not OPEN[gv.status] then return end
		used[k] = true
		local ok, text = false, nil
		if U and U.GoalText then ok, text = pcall(U.GoalText, gv) end
		if not ok then text = gv.text end
		goals[#goals + 1] = { t = gv.t, text = type(text) == "string" and text or (gv.text or "") }
	end
	if type(v.current) == "number" then take(v.current) end
	for k, gv in ipairs(list) do if type(gv) == "table" and gv.t ~= "note" then take(k) end end
	info.goals = goals
	return info
end

local function buildGuide(view)
	local card = CreateFrame("Frame", nil, view)
	card:SetFrameLevel(view:GetFrameLevel())
	Pi.Pintar(card, "panel")
	card.Head = texto(card, "small", "textMuted")
	card.Head:SetText(T("Guía actual"))
	card.Step = P.Chip(card)
	card.Title = texto(card, "title", "text")
	card.StepTitle = texto(card, "heading", "text")
	card.StepTitle:SetWordWrap(true)
	card.Lines = {}
	for i = 1, 3 do
		local icon = textura(card, "ARTWORK", nil, i == 1 and "accent" or "textDim")
		icon:SetSize(14, 14)
		local text = texto(card, "body", i == 1 and "text" or "textDim")
		card.Lines[i] = { icon = icon, text = text }
	end
	card.Prog = P.Avance(card, 3)
	card.Pct = texto(card, "number", "textDim")
	card.Pct:SetJustifyH("RIGHT")
	card.Empty = texto(card, "note", "textDim")
	card.Empty:SetWordWrap(true)
	card.Empty:SetJustifyV("TOP")
	card.Pick = P.Boton(card, T("Elegir una guía"), function() B.Emitir("SHOW_PICKER") end, { primary = true })

	local head = P.EncabezadoSeccion(view, { plain = true })
	P.PonerSeccion(head, T("A un clic"))
	local window = P.Mosaico(view, "window", "", T("Muéstrala u ocúltala. También con su tecla o con /alfa guia."), function()
		B.Emitir("TOGGLE_FRAME")
		B.Despues(0, function() if view:IsShown() and view.Refresh then view.Refresh() end end)
	end)
	local pick = P.Mosaico(view, "guides", T("Elegir otra guía"), T("Todas las guías por zona y nivel, con la que Alfa te sugiere para ti."), function() B.Emitir("SHOW_PICKER") end)
	local lookup = P.Mosaico(view, "search", T("Buscador"), T("Cómo conseguir cualquier objeto, misión o PNJ, y qué guía te lleva ahí."), function() B.Emitir("SHOW_LOOKUP") end)
	local journal = P.Mosaico(view, "icon-dungeon", T("Diario de mazmorras"), T("Jefes, botín y la entrada de cada mazmorra y banda."), function() B.Emitir("SHOW_DUNGEON") end)

	local function layoutCard(width)
		local info = guideNow()
		local inner = width - 32
		local y = 16
		card.Head:ClearAllPoints()
		card.Head:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
		local hasStep = info and not info.finished and info.num ~= nil
		card.Step:SetShown(hasStep and true or false)
		if hasStep then
			-- Alfa 1.4.0: con el avance de la guía (el del rastreador y Hoy): el paso
			-- que sigue a los hechos, no el número dentro de la parte que se ve.
			if info.total and info.total > 0 and info.done then
				P.PonerChip(card.Step, string.format(T("Paso %d de %d"), math.min(info.done + 1, info.total), info.total), "accent")
			else
				P.PonerChip(card.Step, info.count and string.format(T("Paso %d de %d"), info.num, info.count) or string.format(T("Paso %d"), info.num), "accent")
			end
			card.Step:ClearAllPoints()
			card.Step:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -(y - 3))
		end
		y = y + 20
		card.Title:SetShown(info ~= nil)
		card.Empty:SetShown(not hasStep)
		card.Pick:SetShown(info == nil)
		if info then
			card.Title:SetText(info.title ~= "" and info.title or L["Guide"])
			card.Title:SetWidth(inner)
			card.Title:ClearAllPoints()
			card.Title:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
			y = y + 24
		end
		card.StepTitle:SetShown(hasStep and true or false)
		for _, l in ipairs(card.Lines) do l.icon:Hide(); l.text:Hide() end
		if hasStep then
			card.StepTitle:SetWidth(inner)
			card.StepTitle:SetText(info.step or "")
			card.StepTitle:ClearAllPoints()
			card.StepTitle:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
			y = y + math.ceil(card.StepTitle:GetStringHeight()) + 10
			for i, g in ipairs(info.goals or {}) do
				local l = card.Lines[i]
				l.icon:SetTexture(Pi.IconoVerbo(g.t))
				l.icon:ClearAllPoints()
				l.icon:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -(y + 2))
				l.text:SetText(g.text)
				l.text:SetWidth(inner - 26)
				l.text:ClearAllPoints()
				l.text:SetPoint("TOPLEFT", card, "TOPLEFT", 42, -y)
				l.icon:Show(); l.text:Show()
				y = y + 22
			end
		else
			card.Empty:SetWidth(inner)
			card.Empty:SetText(info and info.finished and T("Terminaste esta guía. Elige la siguiente para seguir subiendo.")
				or T("Todavía no sigues ninguna guía. Elige una y Alfa te lleva paso a paso, con la flecha y la ruta."))
			card.Empty:ClearAllPoints()
			card.Empty:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
			y = y + math.ceil(card.Empty:GetStringHeight()) + 12
			if info == nil then
				card.Pick:ClearAllPoints()
				card.Pick:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
				y = y + card.Pick:GetHeight() + 12
			end
		end
		local hasProg = info and (info.total or 0) > 0
		card.Prog:SetShown(hasProg and true or false)
		card.Pct:SetShown(hasProg and true or false)
		if hasProg then
			y = y + 6
			card.Pct:SetText(string.format("%d %%", floor(info.done / info.total * 100)))
			card.Pct:ClearAllPoints()
			card.Pct:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -(y - 6))
			card.Prog:ClearAllPoints()
			card.Prog:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -y)
			card.Prog:SetWidth(inner - 48)
			P.PonerAvance(card.Prog, info.done / info.total, inner - 48)
			y = y + 14
		end
		return y + 6
	end

	view.Refresh = function()
		local width = win.BodyWidth
		local y = 12
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		card:SetWidth(width)
		local h = layoutCard(width)
		card:SetHeight(h)
		y = y + h + 18
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		head:SetWidth(width)
		y = y + P.ALTO_SECCION + 4
		local shown = B.GuiaVisible and B.GuiaVisible()
		window.psTitle = shown and T("Ocultar la ventana de guía") or T("Mostrar la ventana de guía")
		window.Title:SetText(window.psTitle)
		local cw = (width - GAP) / 2
		y = y + placePair(view, { window, pick }, y, cw, P.AcomodarMosaico) + 10
		return y + placePair(view, { lookup, journal }, y, cw, P.AcomodarMosaico) + 24
	end
	-- The guide moves on, or its window shows or hides: the page follows.
	local function again()
		if view:IsShown() and view.Refresh then
			local h = view.Refresh()
			view:SetHeight(h)
			if win and O.view == view then Ar.Cuerpo(win, h) end
		end
	end
	for _, msg in ipairs({ "GUIDE_CHANGED", "STEP_CHANGED", "STEP_UPDATED", "GUIDE_COMPLETED", "ALFA_HIDDEN" }) do B.Escuchar(msg, again) end
	B.Escuchar("SETTING_CHANGED", function(path) if path == "ui.shown" or path == "ui" or path == "" then again() end end)
end

add({ page = "Tu guía", key = "guia", icon = "guides", order = 3,
	subtitle = "La guía que sigues, tu paso de ahora y todo lo de las guías a un clic.", custom = buildGuide }, true)

-- Las guías de la comunidad y «Guiding Stars» son páginas del motor (sus
-- paquetes de guías y quienes apoyan a Polestar): solo mientras el motor las trae.
do
	local U = Motor.UI()
	if U and U.Packs and U.Packs.Build then
		add({ page = L["Community guides"], key = "guidepacks", icon = "layers", order = 70, subtitle = L["Guides made by other players: switch them on or off, and choose where suggestions come from."],
			custom = U.Packs.Build, dot = U.Packs.HasProblems }, true)
	end
	if U and U.Thanks and U.Thanks.Build then
		add({ page = L["Guiding Stars"], key = "thanks", icon = "star", order = 80, subtitle = T("Quienes apoyan, construyen y reportan errores de Polestar, el motor en el que se basa Alfa."),
			custom = U.Thanks.Build }, true)
	end
end
add({ page = REC, key = "recorder", icon = "record", order = 90, subtitle = L["The data recorder for guide authors."], custom = buildRecorder }, true)
add({ page = ABOUT, key = "about", icon = "info", order = 100, subtitle = T("La historia de Alfa y de La Jauría, el Discord, los comandos y los créditos."), custom = buildAbout }, true)

-- Page keys from before the pages were regrouped (and older section names)
-- reach the page, and the tab, that holds those settings now.
local ALIASES = {
	guidewindow = { "guide", L["Window"] }, general = { "guide", L["Window"] }, window = { "guide", L["Window"] },
	navigation = { "guide", L["Arrow & routes"] }, nav = { "guide", L["Arrow & routes"] }, arrow = { "guide", L["Arrow & routes"] },
	automation = { "guide", L["Automation"] }, behavior = { "guide", L["Automation"] }, behaviour = { "guide", L["Automation"] },
	quests = { "questing", L["Quests"] }, gear = { "questing", L["Rewards & gear"] },
	lookup = { "discovery", L["Lookup"] }, dungeons = { "discovery", L["Dungeons"] }, rares = { "discovery", L["Rares"] },
	characters = { "discovery", L["Characters"] }, alts = { "discovery", L["Characters"] },
	look = { "appearance" }, qol = { "comodidades" }, qualityoflife = { "comodidades" },
}

---------------------------------------------------------------------------
-- Appearance's live preview: a small guide window (its band, a tab, the
-- step's title, a goal done, the current goal on its accent bar, the
-- progress line) and the arrow with its distance, over the night sky. All
-- of it is painted from the theme, so the accent, scheme, skin, ground
-- opacity, band and font show in it as they change.
---------------------------------------------------------------------------

local PREVIEW_H, MINI_W, MINI_PAD = 168, 270, 10

function O.LookPreview(view)
	local f = CreateFrame("Frame", nil, view)
	f:SetHeight(PREVIEW_H)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	-- The sky: the deepest ground, the starlit band (gone with ui.band off),
	-- a soft lift of the sky colour behind the window, the inner hairline.
	-- Alfa: a scrim panel with its corners cut, no sky and no light (the
	-- other skins' band still shows in it).
	local cut = Pi.CORTE.panel
	f.Ground = Pi.Forma(f, cut, cut, "BACKGROUND", -8)
	f.Lift = textura(f, "BACKGROUND", "glow", nil, -7)
	f.Lift:Hide()
	f.Band = Pi.Banda(f, "BACKGROUND", -6)
	f.Band:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.Band:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.Band:SetHeight(Pi.ALTO_BANDA)
	K.Pintar(f, function(self)
		self.Ground:SetColor(K.Color("scrim"))
		local r, g, b, a = K.Color("line")
		Pi.Borde(self, cut, cut, r, g, b, a)
	end)

	local label = texto(f, "caption", "textMuted")
	label:SetText(L["Preview"])
	label:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
	local live = texto(f, "small", "textMuted")
	live:SetText(L["Live"])
	live:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -12)
	local dot = textura(f, "ARTWORK", "circle", "success")
	dot:SetSize(6, 6)
	dot:SetPoint("RIGHT", live, "LEFT", -6, 0)

	-- The guide window, in the window paint of the skin in use.
	local gw = CreateFrame("Frame", nil, f)
	gw:SetWidth(MINI_W)
	Pi.Pintar(gw, "window")
	local band = Pi.Banda(gw, "BACKGROUND", -5)
	band:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, 0)
	band:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, 0)
	band:SetHeight(48)
	band:SetTexCoord(Pi.CoordsBanda(MINI_W, 48))
	local tabGlyph = textura(gw, "ARTWORK", "icon-level", "accent")
	tabGlyph:SetSize(10, 10)
	tabGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD, -12)
	local tab = texto(gw, "small", "text")
	tab:SetText(L["Tirisfal Glades"])
	tab:SetPoint("LEFT", tabGlyph, "RIGHT", 6, 0)
	local range = texto(gw, "small", "textMuted")
	range:SetText("(1\226\128\14713)")
	range:SetPoint("LEFT", tab, "RIGHT", 4, 0)
	local tabRule = P.Divisor(gw)
	tabRule:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, -24)
	tabRule:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, -24)
	local tabBar = textura(gw, "ARTWORK", nil, "accent")
	tabBar:SetHeight(2)
	tabBar:SetPoint("BOTTOMLEFT", gw, "TOPLEFT", MINI_PAD - 2, -24)
	K.Pintar(tabBar, function(t) t:SetWidth(K.AnchoTexto(tab) + 10 + 6 + 4) end)
	local title = texto(gw, "heading", "text")
	title:SetText(L["Garren's Haunt"])
	title:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -32)
	local zone = texto(gw, "small", "textMuted")
	zone:SetText(L["Tirisfal Glades"])
	zone:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
	local function goal(y, glyph, glyphColor, textColor)
		local g = textura(gw, "ARTWORK", glyph, glyphColor)
		g:SetSize(11, 11)
		g:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -y)
		local t = texto(gw, "note", textColor)
		t:SetPoint("LEFT", g, "LEFT", 18, 0)
		t:SetWidth(MINI_W - 2 * MINI_PAD - 20)
		return g, t
	end
	local _, done = goal(76, "check", "success", "textMuted")
	done:SetText(L["Collect Doom Weed"] .. " 10/10")
	local curGlyph, cur = goal(96, "icon-kill", "text", "text")
	K.Pintar(cur, function(fs)
		fs:SetText(string.format(L["Kill %s"], "|c" .. K.Hex("npc") .. L["Rot Hide Mongrel"] .. "|r") .. "  2/5")
	end)
	local curBar = textura(gw, "ARTWORK", nil, "accent")
	curBar:SetSize(2, 16)
	curBar:SetPoint("LEFT", gw, "LEFT", 0, 0)
	curBar:SetPoint("TOP", curGlyph, "CENTER", 0, 8)
	local progress = P.Avance(gw, 3)
	progress:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -112)
	progress:SetPoint("TOPRIGHT", gw, "TOPRIGHT", -MINI_PAD, -112)
	P.PonerAvance(progress, 0.38, MINI_W - 2 * MINI_PAD)
	gw:SetHeight(112 + 3 + 9)

	-- The arrow toward the goal, its distance and where it goes.
	local arrow = textura(f, "ARTWORK", "dart", "arrow")
	arrow:SetSize(56, 56)
	if arrow.SetRotation then arrow:SetRotation(-0.35) end
	local dist = texto(f, "display", "text")
	dist:SetText(L["381 yd"])
	dist:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	local to = texto(f, "small", "textDim")
	to:SetPoint("TOP", dist, "BOTTOM", 0, -2)
	K.Pintar(to, function(fs)
		fs:SetText(string.format(L["Go to %s"], "|c" .. K.Hex("place") .. L["Brill"] .. "|r"))
	end)

	-- -> the preview's height, its parts placed across `width`.
	function f:Layout(width)
		self:SetWidth(width)
		local x = max(110, floor(width * 0.255))
		gw:ClearAllPoints()
		gw:SetPoint("TOPLEFT", self, "TOPLEFT", x, -28)
		local right = x + MINI_W
		arrow:ClearAllPoints()
		arrow:SetPoint("TOP", self, "TOPLEFT", right + floor((width - right) / 2), -28)
		f.Lift:ClearAllPoints()
		f.Lift:SetSize(width * 0.7, PREVIEW_H * 1.6)
		f.Lift:SetPoint("CENTER", self, "TOPLEFT", width * 0.4, -PREVIEW_H * 0.4)
		f.Band:SetTexCoord(Pi.CoordsBanda(width, Pi.ALTO_BANDA))
		return PREVIEW_H
	end
	return f
end

---------------------------------------------------------------------------
-- Controls and the grid
---------------------------------------------------------------------------

local function available(c)
	if c.needs and not c.needs() then return false end
	if c.kind == "button" then return true end
	if c.kind == "binding" then local G = Motor.Mando() return G ~= nil and G.BindingRow ~= nil end
	-- A toggle or slider with get/set and no key holds state that is no setting (per character).
	if (c.kind == "toggle" or c.kind == "slider") and not c.key and c.get and c.set then return true end
	return B.AjusteDeFabrica and B.AjusteDeFabrica(c.key) ~= nil
end

-- A control's label: a string, or a function that names it when it is drawn
-- (a name in the client's language that is not loaded at registration).
local function labelOf(c)
	if type(c.label) == "function" then return T(c.label() or "") end
	return T(c.label)
end

-- A control's description in the client's language. The guidance options
-- name the guiding addon they defer to (Nav.HandoffOption) only while it is
-- there to guide.
local HANDOFF_WHY = L["Greyed out while Shortest Path Forever guides: it does this itself."]
-- Alfa 1.4.3 (99): «Llegó en la 1.4.2»: cada ajuste dice en qué versión
-- llegó (src/Alfa_Nucleo/Llegadas.lua, AlfaNucleo.TextoLlegada).
local function llegada(c)
	local Nu = rawget(_G, "AlfaNucleo")
	if not (type(Nu) == "table" and type(Nu.TextoLlegada) == "function" and type(c.key) == "string") then return nil end
	local ok, t = pcall(Nu.TextoLlegada, c.key)
	return ok and type(t) == "string" and t or nil
end
local function helpOf(c)
	local help = T(c.help)
	local nota = llegada(c)
	if type(help) ~= "string" then
		if help == nil and nota then return nota end
		return help
	end
	local Nv = Motor.Nav()
	local H = Nv and Nv.handoff
	if not (H and H.Available and H.Available()) then
		local at = help:find(HANDOFF_WHY, 1, true)
		if at then help = help:sub(1, at - 1):gsub("%s+$", "") end
		if help == "" then help = nil end
	end
	if nota then help = help and (help .. " " .. nota) or nota end
	return help
end

-- Alfa 1.4.3: el nombre de un ajuste como lo dice su fila («Mostrar la
-- flecha»), para /alfa seguro y el reporte. -> nombre | nil
function O.EtiquetaDe(key)
	if type(key) ~= "string" then return nil end
	for _, p in ipairs(pageList) do
		for _, t in ipairs(p.tabs or {}) do
			for _, s in ipairs(t.sections or {}) do
				for _, c in ipairs(s.controls or {}) do
					if c.key == key then
						local ok, n = pcall(labelOf, c)
						if ok and type(n) == "string" and n ~= "" then return n end
					end
				end
			end
		end
	end
	return nil
end

local function choicesOf(c)
	local out = {}
	local list = c.choices
	if type(list) == "function" then list = list() end
	for i, ch in ipairs(list or {}) do out[i] = { value = ch.value, text = ch.text or ch.label or tostring(ch.value) } end
	return out
end

local function makeControl(parent, c)
	local w
	if c.kind == "toggle" then
		w = P.Interruptor(parent, labelOf(c), c.key, helpOf(c), nil, (c.gear or c.get or c.set) and { gear = c.gear, get = c.get, set = c.set } or nil)
	elseif c.kind == "slider" then
		local opts
		if c.release or c.get or c.set then opts = { release = c.release, get = c.get, set = c.set } end
		w = P.Deslizador(parent, labelOf(c), c.key, c.min or 0, c.max or 1, c.step or 0.1, c.format, helpOf(c), nil, opts)
	elseif c.kind == "dropdown" then
		local choices = type(c.choices) == "function" and function() return choicesOf(c) end or choicesOf(c)
		w = P.Desplegable(parent, labelOf(c), c.key, choices, helpOf(c), nil, (c.get or c.set) and { get = c.get, set = c.set } or nil)
	elseif c.kind == "color" then
		w = P.Muestra(parent, labelOf(c), c.key, helpOf(c), { shown = c.shown, source = c.source, linked = c.linked })
	elseif c.kind == "button" then
		-- A row with its button at the right; a consequential one (confirm)
		-- asks first, in the shared dialog.
		w = P.FilaAccion(parent, labelOf(c), helpOf(c), T(c.button) or L["Run"], function()
			if not c.confirm then return c.onClick() end
			local text = c.confirmText
			if type(text) == "function" then text = text() end
			P.Modal({ title = T(c.confirmTitle) or labelOf(c), text = T(text) or helpOf(c), icon = c.icon or "reset",
				action = T(c.confirmAction or c.button) or labelOf(c), danger = true, onAccept = c.onClick })
		end, { icon = c.icon, danger = c.danger })
	elseif c.kind == "binding" then
		w = Motor.Mando().BindingRow(parent, c)
		w.psControl = c
		return w
	end
	if c.disabled then P.ApagarCuando(w, c.disabled) end
	w.psControl = c
	return w
end
-- A control from its spec, as the pages make them (UI/LineStyle.lua).
O.Control = makeControl

-- A section's controls in one column from y, each row showing its
-- description under its label and marking a setting off its default. In the
-- house style they sit in one panel (its ground and inner hairline, a
-- hairline between rows). A child (c.child: a setting that depends on the
-- one above it) is indented on a connector, dimmed while that one is off.
-- `cache` maps control spec -> widget; `panel` is the section's (W.RowPanel)
-- or nil. -> new y
local ROW_INSET, CHILD_INSET, SECTION_GAP = 16, 40, 22
function O.Rows(view, controls, y, cache, panel)
	local width = win.BodyWidth
	local top = y
	for i, c in ipairs(controls) do
		local w = cache[c]
		if not w then
			w = makeControl(view, c)
			P.DetallesFila(w, { inset = c.child and CHILD_INSET or ROW_INSET, child = c.child })
			cache[c] = w
		end
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		w:Show()
		if w.Refresh then w:Refresh() end
		y = y + P.AcomodarFila(w, width)
		if w.Rule then w.Rule:SetShown(i < #controls) end
	end
	if panel then
		panel:ClearAllPoints()
		panel:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -top)
		panel:SetSize(width, max(1, y - top))
		panel:SetShown(not K.Clasico())
	end
	return y
end

-- The visible controls of a section.
local function visible(section)
	local out = {}
	for _, c in ipairs(section.controls) do
		if available(c) then out[#out + 1] = c end
	end
	return out
end

-- Sections top down from y: each its plain heading over its panel of rows.
-- groups: { { name, controls }, ... }; the view keeps its headers and
-- panels (view.headers, view.panels). Controls not placed are hidden.
-- -> new y
local function layoutSections(view, groups, y)
	for _, w in pairs(view.cache) do w:Hide() end
	local n = 0
	for gi, g in ipairs(groups) do
		n = n + 1
		local h = view.headers[n]
		if not h then
			h = P.EncabezadoSeccion(view, { plain = true })
			view.headers[n] = h
		end
		local panel = view.panels[n]
		if not panel then
			panel = P.PanelFila(view)
			view.panels[n] = panel
		end
		if g.name ~= "" then
			P.PonerSeccion(h, T(g.name))
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			h:SetWidth(win.BodyWidth)
			h:Show()
			y = y + P.ALTO_SECCION
		else
			h:Hide()
		end
		y = O.Rows(view, g.controls, y, view.cache, panel)
		if gi < #groups then y = y + SECTION_GAP end
	end
	for i = n + 1, #view.headers do view.headers[i]:Hide() end
	for i = n + 1, #view.panels do view.panels[i]:Hide() end
	return y
end

-- A view = one page tab rendered into its own frame (built once).
local function buildView(p, t)
	local view = CreateFrame("Frame", nil, win.Body)
	view:SetPoint("TOPLEFT", win.Body, "TOPLEFT", 0, 0)
	view:SetPoint("RIGHT", win.Body, "RIGHT", 0, 0)
	view.cache, view.headers, view.panels = {}, {}, {}
	if p.custom and t.name == "" then
		p.custom(view)
	else
		view.Refresh = function()
			local y = 16
			local groups = {}
			for _, s in ipairs(t.sections) do
				local list = visible(s)
				if #list > 0 then groups[#groups + 1] = { name = s.name, controls = list } end
			end
			if #groups == 0 then
				for _, w in pairs(view.cache) do w:Hide() end
				for _, h in ipairs(view.headers) do h:Hide() end
				for _, pn in ipairs(view.panels) do pn:Hide() end
				if rawget(view, "Preview") then view.Preview:Hide() end
				if not rawget(view, "Empty") then
					view.Empty = texto(view, "note", "textMuted")
					view.Empty:SetWordWrap(true)
				end
				view.Empty:SetText(p.empty or L["Nothing to set here yet: the module behind this page is not loaded."])
				view.Empty:SetWidth(win.BodyWidth)
				view.Empty:ClearAllPoints()
				view.Empty:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -24)
				view.Empty:Show()
				view.empty = true
				return 80
			end
			view.empty = false
			if rawget(view, "Empty") then view.Empty:Hide() end
			-- The tab's preview over its sections.
			if t.preview then
				if not rawget(view, "Preview") then view.Preview = t.preview(view) end
				view.Preview:ClearAllPoints()
				view.Preview:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
				view.Preview:Show()
				y = y + view.Preview:Layout(win.BodyWidth) + SECTION_GAP
			end
			y = layoutSections(view, groups, y)
			return y + 24
		end
	end
	return view
end

---------------------------------------------------------------------------
-- Search: every searchable control across pages, as one page of results.
--
-- Forgiving, so a vague or misspelled hint still finds the setting
-- (docs/ARCHITECTURE.md, "Options registry"). A control's words are worked
-- out once (searchTokens): its label; its `search` terms (English synonyms)
-- and its key's words ("autoAccept": auto, accept), with the English label
-- on a translated client; its section, tab and page; its help. They are
-- folded (lower case, accents off) and each two neighbours are also joined
-- ("auto loot" gives "autoloot"). Every query word must match one of them, as
-- the whole word, its start, a typo off (one letter for 4-7 letters, two for
-- 8 or more) or inside it (4 bytes for ASCII: "lag" is not in "flag"; a
-- query word still holding non-ASCII text after folding, such as one Chinese
-- character, has no floor); filler words ("the", "turn", "off") only add to a
-- match. The label counts most, then the search terms and key, then the
-- section, tab and page, then the help; typos and inside-a-word matches least.
---------------------------------------------------------------------------

local searchView
local byte, find = string.byte, string.find

-- Folding: ASCII lower case, Latin accents dropped (é -> e, ß -> ss), Cyrillic capitals lowered.
local FOLD = {}
do
	local function span(from, to, out)
		for b = from, to do FOLD[string.char(195, b)] = out end
	end
	span(128, 133, "a"); span(134, 134, "ae"); span(135, 135, "c"); span(136, 139, "e"); span(140, 143, "i")
	span(144, 144, "d"); span(145, 145, "n"); span(146, 150, "o"); span(152, 152, "o"); span(153, 156, "u")
	span(157, 157, "y"); span(158, 158, "th"); span(159, 159, "ss")
	span(160, 165, "a"); span(166, 166, "ae"); span(167, 167, "c"); span(168, 171, "e"); span(172, 175, "i")
	span(176, 176, "d"); span(177, 177, "n"); span(178, 182, "o"); span(184, 184, "o"); span(185, 188, "u")
	span(189, 189, "y"); span(190, 190, "th"); span(191, 191, "y")
	FOLD["\197\146"], FOLD["\197\147"] = "oe", "oe"
	for b = 144, 159 do FOLD[string.char(208, b)] = string.char(208, b + 32) end -- А-П
	for b = 160, 175 do FOLD[string.char(208, b)] = string.char(209, b - 32) end -- Р-Я
	FOLD["\208\129"] = "\209\145" -- Ё
end

local function fold(s)
	return (s:lower():gsub("[\195\197\208][\128-\191]", FOLD))
end

-- American spellings and short forms, read as the words the labels use.
local SPELLING = { color = "colour", colors = "colours", gray = "grey", meter = "metre", meters = "metres",
	center = "centre", behavior = "behaviour", favorite = "favourite", coords = "coordinates" }

-- Words a question carries ("how do I turn off the tracker"): they add to a
-- control's score when one of its words is the same, and are not required.
local FILLER = {}
for w in ("a an the of to in on at and or for my me i is it how do can turn off enable disable toggle set setting settings option options where want"):gmatch("%S+") do FILLER[w] = true end

-- Alfa 1.4.0 (60): sinónimos. Una palabra buscada vale también por sus
-- parecidas (en español y en inglés), con un poco menos de puntaje que la
-- palabra misma: «teclas» encuentra los atajos, «mochila» las bolsas,
-- «fuente» la letra, «facción» la temática de tu bando. Las claves y las
-- palabras ya van dobladas (minúsculas, sin acentos).
local SINONIMOS = {}
do
	local grupos = {
		"teclas tecla atajo atajos keybind keybinds binding hotkey shortcut",
		"letra letras fuente font texto tipografia",
		"color colour colores acento tema",
		"tema estilo skin theme apariencia look",
		"tamano escala scale size grande zoom",
		"sonido sonidos audio aullido sound ruido volumen",
		"flecha arrow navegacion brujula",
		"mapa map minimapa minimap",
		"bolsas bags inventario mochila bolsa",
		"oro gold dinero plata money",
		"mision misiones quest quests",
		"guia guias guide ruta rutas route",
		"esconder ocultar hide quitar invisible",
		"avisos aviso alertas notificaciones alerts notifications campanita",
		"lya loba perrita mascota companera",
		"bando faccion faction horda alianza horde alliance",
		"daltonico daltonismo colorblind",
		"contraste contrast accesibilidad accessibility leer",
		"ventana ventanas window pantalla",
		"pesca pescar fishing pez peces",
		"chat mensajes chats",
		"restablecer reset reiniciar fabrica defaults",
		"idioma lenguaje language traduccion",
		"talentos talents builds",
		"curacion curar heal healing sanar",
		"recoleccion recolectar minar mineria herboristeria gathering",
	}
	for _, g in ipairs(grupos) do
		local ws = {}
		for w in g:gmatch("%S+") do ws[#ws + 1] = w end
		for _, w in ipairs(ws) do
			local l = SINONIMOS[w] or {}
			for _, x in ipairs(ws) do if x ~= w then l[#l + 1] = x end end
			SINONIMOS[w] = l
		end
	end
end
O.SINONIMOS = SINONIMOS

local LABEL, KEY, TERMS, PLACE, HELP = 1, 2, 3, 4, 5
-- By field, the score of a match inside a word, a typo off, the word's start, the whole word.
-- Alfa (1.3.2): el nombre de la página, la pestaña o la sección (PLACE) pesa
-- más que las palabras escondidas (TERMS), y la descripción (HELP) lo menos.
local SCORE = { { 12, 30, 80, 100 }, { 10, 25, 65, 75 }, { 10, 25, 60, 70 }, { 10, 25, 70, 85 }, { 3, 0, 20, 25 } }
-- Two query words that are one of the control's joined pairs ("minimap
-- icon" for a "minimap icon" term) add this, by kind of match.
local PHRASE = { 0, 10, 20, 40 }

-- Translated text -> its English (the keys of L), built at the first search.
local english
local function englishOf(s)
	if not english then
		english = {}
		for en, tr in pairs(L) do
			if type(en) == "string" and type(tr) == "string" and tr ~= en then english[tr] = en end
		end
	end
	return s and english[s]
end

local function addWords(words, fields, text, field, join)
	if type(text) ~= "string" or text == "" then return end
	local prev
	for word in fold(text):gmatch("[%w\128-\255]+") do
		local w = SPELLING[word] or word
		words[#words + 1], fields[#fields + 1] = w, field
		if join and prev then words[#words + 1], fields[#fields + 1] = prev .. w, field end
		prev = w
	end
end

-- A control's searchable words and the field of each, kept on the control
-- until its label changes (a label function's name for the client).
local function searchTokens(c)
	local label = labelOf(c) or ""
	local s = c.psFind
	if s and s.label == label then return s end
	s = { label = label, words = {}, fields = {} }
	local w, f = s.words, s.fields
	addWords(w, f, label, LABEL, true)
	addWords(w, f, c.search, TERMS, true)
	if type(c.key) == "string" then addWords(w, f, (c.key:match("[^.]+$"):gsub("(%l)(%u)", "%1 %2")), KEY, true) end
	addWords(w, f, englishOf(label), TERMS, true)
	addWords(w, f, T(c.section), PLACE, true)
	addWords(w, f, T(c.tab), PLACE, true)
	addWords(w, f, c.page and O.PageLabel(c.page), PLACE, true)
	addWords(w, f, helpOf(c), HELP, false)
	c.psFind = s
	return s
end

-- Optimal string alignment distance (a swap of two neighbours is one edit)
-- between the bytes qb[1..lq] and the word t; cap + 1 once it is over cap.
local rowA, rowB, rowC, tb = {}, {}, {}, {}
local function distance(qb, lq, t, cap)
	local lt = #t
	if lt - lq > cap or lq - lt > cap then return cap + 1 end
	for j = 1, lt do tb[j] = byte(t, j) end
	local r0, r1, r2 = rowA, rowB, rowC
	for j = 0, lt do r1[j] = j end
	for i = 1, lq do
		local a, low = qb[i], i
		r2[0] = i
		for j = 1, lt do
			local b = tb[j]
			local v = r1[j - 1] + (a == b and 0 or 1)
			if r1[j] + 1 < v then v = r1[j] + 1 end
			if r2[j - 1] + 1 < v then v = r2[j - 1] + 1 end
			if i > 1 and j > 1 and a == tb[j - 1] and qb[i - 1] == b and r0[j - 2] + 1 < v then v = r0[j - 2] + 1 end
			r2[j] = v
			if v < low then low = v end
		end
		if low > cap then return cap + 1 end
		r0, r1, r2 = r1, r2, r0
	end
	return r1[lt]
end

-- A query word and what it made of each word met so far (kinds), kept
-- across keystrokes: typing on changes only the last word.
local memo, memoCount = {}, 0
local function wordMemo(q)
	local m = memo[q]
	if m then return m end
	if memoCount >= 64 then memo, memoCount = {}, 0 end
	local qb = {}
	for i = 1, #q do qb[i] = byte(q, i) end
	m = { q = q, qb = qb, n = #q, cap = #q >= 8 and 2 or 1, nonAscii = find(q, "[\128-\255]") ~= nil, kinds = {} }
	memo[q], memoCount = m, memoCount + 1
	return m
end

-- 4 the whole word, 3 its start, 2 a typo off, 1 inside it, 0 no match.
local function kindOf(m, t)
	local k = m.kinds[t]
	if k then return k end
	local q, lq = m.q, m.n
	if t == q then
		k = 4
	elseif #t > lq and find(t, q, 1, true) == 1 then
		k = 3
	elseif lq >= 4 and distance(m.qb, lq, t, m.cap) <= m.cap then
		k = 2
	elseif (lq >= 4 or m.nonAscii) and find(t, q, 1, true) then
		k = 1
	else
		k = 0
	end
	m.kinds[t] = k
	return k
end

local qwords, qfiller, qpairs, seen = {}, {}, {}, {}
local qsyn = {} -- Alfa 1.4.0 (60): los sinónimos de cada palabra buscada (memos) o false

-- The query's words into qwords (memos) and qfiller, each word joined to
-- the one before into qpairs. -> count
local function parseQuery(q)
	local n, needed, prev = 0, 0, nil
	for word in fold(q or ""):gmatch("[%w\128-\255]+") do
		local w = SPELLING[word] or word
		n = n + 1
		qwords[n], qfiller[n] = wordMemo(w), FILLER[w] or false
		qpairs[n] = prev and wordMemo(prev .. w) or false
		local sin = SINONIMOS[w]
		if sin then
			local l = {}
			for i, x in ipairs(sin) do l[i] = wordMemo(x) end
			qsyn[n] = l
		else
			qsyn[n] = false
		end
		if not FILLER[w] then needed = needed + 1 end
		prev = w
	end
	if needed == 0 then
		for i = 1, n do qfiller[i] = false end
	end
	return n
end

-- A control's score for the query, 0 when a word it needs matches nothing.
local function scoreOf(c, nw)
	local s = searchTokens(c)
	local tw, tf = s.words, s.fields
	local total = 0
	for i = 1, nw do
		local m, filler, best, phrase = qwords[i], qfiller[i], 0, 0
		local pair = qpairs[i]
		local sin = qsyn[i]
		for j = 1, #tw do
			local k = kindOf(m, tw[j])
			if k == 4 or (k > 0 and not filler) then
				local v = SCORE[tf[j]][k]
				if v > best then best = v end
			end
			-- Alfa 1.4.0 (60): un sinónimo, entero o su comienzo, vale un poco menos.
			if sin and not filler then
				for _, sm in ipairs(sin) do
					local ks = kindOf(sm, tw[j])
					if ks >= 3 then
						local v = floor(SCORE[tf[j]][ks] * 0.85)
						if v > best then best = v end
					end
				end
			end
			if pair and tf[j] ~= HELP then
				local pk = PHRASE[kindOf(pair, tw[j])] or 0
				if pk > phrase then phrase = pk end
			end
		end
		if best == 0 and not filler then return 0 end
		total = total + best + phrase
	end
	return total
end

-- Alfa (1.3.2): cuánto suma a un grupo que su página o su pestaña se llamen
-- como lo buscado (cada palabra que importa, entera o su comienzo).
local function placeBonus(nw, ...)
	local words = {}
	for i = 1, select("#", ...) do
		local text = select(i, ...)
		if type(text) == "string" then
			for w in fold(text):gmatch("[%w\128-\255]+") do words[#words + 1] = SPELLING[w] or w end
		end
	end
	local any = false
	for i = 1, nw do
		if not qfiller[i] then
			local hit = false
			for j = 1, #words do if kindOf(qwords[i], words[j]) >= 3 then hit = true break end end
			if not hit then return 0 end
			any = true
		end
	end
	return any and 40 or 0
end

local function byScore(a, b)
	if a.psScore ~= b.psScore then return a.psScore > b.psScore end
	return a.psOrder < b.psOrder
end

local function byBest(a, b)
	if a.best ~= b.best then return a.best > b.best end
	return a.order < b.order
end

-- Up to three labels nearest a query nothing matched: each word scores as
-- in a search, and a word further off than a typo by how close it comes to
-- one of the control's words (help aside).
local function suggest(nw)
	local list = {}
	for _, p in ipairs(pageList) do
		for _, t in ipairs(p.tabs) do
			for _, sec in ipairs(t.sections) do
				for _, c in ipairs(sec.controls) do
					if available(c) then
						local s = searchTokens(c)
						local total = 0
						for i = 1, nw do
							local m = qwords[i]
							if not qfiller[i] and m.n >= 3 then
								local cap, best = math.max(1, floor(m.n / 2)), 0
								for j = 1, #s.words do
									if s.fields[j] ~= HELP then
										local k, v = kindOf(m, s.words[j]), 0
										if k >= 2 then
											v = SCORE[s.fields[j]][k]
										else
											local d = distance(m.qb, m.n, s.words[j], cap)
											if d <= cap then v = 10 - floor(10 * d / (cap + 1)) end
										end
										if v > best then best = v end
									end
								end
								total = total + best
							end
						end
						if total > 0 then list[#list + 1] = { label = s.label, score = total, order = #list } end
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.order < b.order
	end)
	local out, named = {}, {}
	for _, e in ipairs(list) do
		if #out == 3 then break end
		if e.label ~= "" and not named[e.label] then
			named[e.label] = true
			out[#out + 1] = e.label
		end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.4.8 (U34): las filas del Kit de las páginas propias (K.FilaAjuste,
-- grupo:Fila: Hoy, Estilo y sonido, Ruta...) también se buscan. Al armar una
-- página propia (y cada vez que se abre) se anotan sus filas a la vista con su
-- título, su descripción y la clave de su control; el buscador las puntúa
-- como cualquier ajuste y su «Ver» lleva a la fila (O.IrAlAjuste). Las
-- páginas propias que aún no abriste se arman ocultas, una por cuadro, la
-- primera vez que buscas: nunca en combate ni en el modo ligero.
---------------------------------------------------------------------------
local filasKit = setmetatable({}, { __mode = "k" }) -- página -> { control de búsqueda, ... }

-- El control de búsqueda de una fila (el mismo mientras su título no cambie).
local function controlDeFila(p, fila, d)
	local ctl = rawget(fila, "Control")
	local clave = type(ctl) == "table" and rawget(ctl, "alfaClave") or nil
	if type(clave) ~= "string" then clave = nil end
	local c = rawget(fila, "psBuscar")
	if c and c.label == d.titulo and c.psClave == clave then return c end
	c = { kind = "button", icon = "search", label = d.titulo, button = T("Ver"), page = p, psClave = clave, psFilaKit = true,
		help = type(d.texto) == "string" and d.texto ~= "" and d.texto or nil,
		search = clave and (clave:match("[^.]+$"):gsub("(%l)(%u)", "%1 %2")) or nil }
	c.onClick = function() O.IrAlAjuste({ key = c.psClave, label = c.label }, p.key, "") end
	fila.psBuscar = c
	return c
end

-- Las filas a la vista de una página propia, en su orden.
local function indexarFilas(p, view)
	local lista = {}
	local function bajar(f, hondo)
		if hondo > 14 or not f.GetChildren then return end
		for _, h in ipairs({ f:GetChildren() }) do
			local d = rawget(h, "alfaDatos")
			if type(d) == "table" and type(d.titulo) == "string" and d.titulo ~= "" and type(rawget(h, "Control")) == "table"
				and rawget(h, "Titulo") ~= nil then
				if not rawget(h, "alfaOculto") and h:IsShown() then lista[#lista + 1] = controlDeFila(p, h, d) end
			else
				bajar(h, hondo + 1)
			end
		end
	end
	bajar(view, 0)
	filasKit[p] = lista
	return lista
end
O.FilasKit = function(key)
	for _, p in ipairs(pageList) do if p.key == key then return filasKit[p] end end
	return nil
end

-- Las páginas propias que nunca se abrieron, armadas ocultas una por cuadro.
local preparandoFilas = false
local function prepararFilas(alListo)
	if preparandoFilas or not win then return end
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.Ligero) == "function" and Nu.Ligero() then return end
	preparandoFilas = true
	local function siguiente()
		if not win or (InCombatLockdown and InCombatLockdown()) then preparandoFilas = false return end
		for _, p in ipairs(pageList) do
			if p.custom and not (p.views and p.views[""]) and not p.psSinFilas then
				p.psSinFilas = true -- (una sola vez: si falla, no se reintenta)
				pcall(function()
					local tab
					for _, tt in ipairs(p.tabs) do if tt.name == "" then tab = tt end end
					tab = tab or { name = "", sections = {} }
					local view = buildView(p, tab)
					p.views = p.views or {}
					p.views[""] = view
					view:Hide()
					if view.Refresh then
						local h = view.Refresh()
						if type(h) == "number" then view:SetHeight(h) end
					end
					view:Hide()
					indexarFilas(p, view)
				end)
				B.Despues(0, siguiente)
				return
			end
		end
		preparandoFilas = false
		if alListo then pcall(alListo) end
	end
	B.Despues(0, siguiente)
end

-- -> { { title = "Page · Tab", controls = { ... } }, ... }, count, suggestions
-- Each control once (a setting shown on two pages, under the first), the
-- best first in its group, the group with the best match first. With no
-- match, suggestions: up to three labels near the query.
function O.Search(q)
	local groups, count = {}, 0
	local nw = parseQuery(q)
	if nw == 0 then return groups, 0 end
	for k in pairs(seen) do seen[k] = nil end
	local order = 0
	for _, p in ipairs(pageList) do
		for _, t in ipairs(p.tabs) do
			local list, best
			local function mirar(c)
				order = order + 1
				local clave = c.key or c.psClave
				if available(c) and not (clave and seen[clave]) then
					local score = scoreOf(c, nw)
					if score > 0 then
						if clave then seen[clave] = true end
						c.psScore, c.psOrder = score, order
						list = list or {}
						list[#list + 1] = c
						if not best or score > best then best = score end
					end
				end
			end
			for _, s in ipairs(t.sections) do
				for _, c in ipairs(s.controls) do mirar(c) end
			end
			-- 1.4.8 (U34): y las filas del Kit de la vista propia (pestaña "").
			if t.name == "" and p.custom and filasKit[p] then
				for _, c in ipairs(filasKit[p]) do mirar(c) end
			end
			if list then
				table.sort(list, byScore)
				local pname = O.PageLabel(p)
				-- Alfa (1.3.2): el grupo que se llama como lo que buscas va primero.
				best = best + placeBonus(nw, pname, T(t.name))
				groups[#groups + 1] = { title = t.name ~= "" and (pname .. "  \194\183  " .. T(t.name)) or pname, controls = list, best = best, order = #groups + 1,
					pageKey = p.key, tabName = t.name } -- Alfa 1.4.0 (60): para ir directo al ajuste
				count = count + #list
			end
		end
	end
	if count == 0 then return groups, 0, suggest(nw) end
	table.sort(groups, byBest)
	return groups, count
end

---------------------------------------------------------------------------
-- Alfa (1.2.8): Buscar en todo Alfa. Debajo de los ajustes, las misiones,
-- los raros y los PNJ del Codex que se llaman como lo que escribes (la
-- búsqueda del motor, Search.Query, sobre los índices del Codex: unos
-- string.find, sin leer registros). Con 3 letras o más, un momento después
-- de la última tecla (TODO_ESPERA), hasta TODO_POR_GRUPO por grupo. Un clic:
-- la misión abre su ficha de la Enciclopedia; un raro o un PNJ, la flecha a
-- su lugar más cercano (o su ficha si no se sabe dónde). En combate no se
-- carga el Codex: solo se busca si ya estaba cargado.
---------------------------------------------------------------------------
local TODO_GRUPOS = {
	{ kind = "quest", titulo = "Misiones" },
	{ kind = "rare", titulo = "Raros" },
	{ kind = "npc", titulo = "PNJ" },
}
local TODO_POR_GRUPO, TODO_MIN, TODO_ESPERA = 5, 3, 0.3
local todo = { query = nil, grupos = nil, pendiente = false }
O.Todo = todo

local function encAPI()
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) == "table" and type(E.Abrir) == "function" then return E end
	return nil
end

local function todoDisponible()
	local S, C = Motor.Buscar()
	return encAPI() ~= nil and S and type(S.Query) == "function" and C and C.IsLoaded and true or false
end

-- Letras de lo escrito, sin espacios (una letra con acento cuenta una).
local function letras(q)
	local n = 0
	for _ in tostring(q or ""):gsub("%s", ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
	return n
end

-- Alfa 1.4.3 (86): también los comandos de /alfa (Alfa_Nucleo/Comandos.lua)
-- y tus atajos de teclado de Alfa (los del juego: GetBinding), sin el Codex.
-- Un comando queda escrito en tu chat; un atajo abre «Tus atajos».
local function buscarComandos(q, filas)
	local Nu = rawget(_G, "AlfaNucleo")
	local Co = type(Nu) == "table" and Nu.Comandos
	if not (Co and type(Co.Lista) == "function") then return end
	local ok, lista = pcall(Co.Lista)
	if not ok or type(lista) ~= "table" then return end
	for _, c in ipairs(lista) do
		if #filas >= TODO_POR_GRUPO then break end
		local nombre, ayuda = tostring(c.nombre or ""), tostring(c.ayuda or "")
		if nombre ~= "debug" and (fold(nombre):find(q, 1, true) or fold(ayuda):find(q, 1, true)) then
			filas[#filas + 1] = { kind = "comando", id = nombre, title = "/alfa " .. nombre, subtitle = ayuda ~= "" and ayuda or nil }
		end
	end
end
local function buscarTeclas(q, filas)
	if not (GetNumBindings and GetBinding) then return end
	local okN, total = pcall(GetNumBindings)
	for i = 1, okN and tonumber(total) or 0 do
		if #filas >= TODO_POR_GRUPO then break end
		local ok, accion, _, tecla = pcall(GetBinding, i)
		if ok and type(accion) == "string" and (accion:find("^ALFA_") or accion:find("^CLICK Alfa")) then
			local nombre = rawget(_G, "BINDING_NAME_" .. accion)
			if type(nombre) == "string" and (fold(nombre):find(q, 1, true) or (type(tecla) == "string" and fold(tecla):find(q, 1, true))) then
				filas[#filas + 1] = { kind = "tecla", id = accion, title = nombre,
					subtitle = type(tecla) == "string" and tecla ~= "" and (GetBindingText and GetBindingText(tecla) or tecla) or T("Sin tecla") }
			end
		end
	end
end

-- -> { { kind, titulo, filas = { result, ... } }, ... }
function O.BuscarTodo(q)
	local grupos = {}
	if letras(q) < TODO_MIN then return grupos end
	local fq = fold((tostring(q):gsub("^%s*/?alfa%s+", ""):gsub("^%s+", ""):gsub("%s+$", "")))
	if fq ~= "" then
		local cmds, teclas = {}, {}
		pcall(buscarComandos, fq, cmds)
		pcall(buscarTeclas, fq, teclas)
		if #cmds > 0 then grupos[#grupos + 1] = { kind = "comando", titulo = T("Comandos"), filas = cmds } end
		if #teclas > 0 then grupos[#grupos + 1] = { kind = "tecla", titulo = T("Atajos de teclado"), filas = teclas } end
	end
	if not todoDisponible() then return grupos end
	local S, C = Motor.Buscar()
	if InCombatLockdown and InCombatLockdown() and not C.IsLoaded() then return grupos end
	local kinds = {}
	for _, g in ipairs(TODO_GRUPOS) do kinds[g.kind] = true end
	local ok, res = pcall(S.Query, q, { kinds = kinds, perKind = TODO_POR_GRUPO, limit = TODO_POR_GRUPO * #TODO_GRUPOS })
	if not ok or type(res) ~= "table" then return grupos end
	for _, g in ipairs(TODO_GRUPOS) do
		local filas = {}
		for _, r in ipairs(res) do
			if r.kind == g.kind and #filas < TODO_POR_GRUPO then filas[#filas + 1] = r end
		end
		if #filas > 0 then grupos[#grupos + 1] = { kind = g.kind, titulo = T(g.titulo), filas = filas } end
	end
	return grupos
end

-- Un resultado elegido: la ficha de la misión, la flecha al raro o al PNJ.
function O.AbrirTodo(r)
	if type(r) == "table" and r.kind == "comando" then
		local Nu = rawget(_G, "AlfaNucleo")
		local Co = type(Nu) == "table" and Nu.Comandos
		if Co and type(Co.Escribir) == "function" and Co.Escribir(r.id) and win then win:Hide() end
		return
	elseif type(r) == "table" and r.kind == "tecla" then
		if B.CorrerComando then pcall(B.CorrerComando, "teclas") end
		return
	end
	local E = encAPI()
	if not (E and type(r) == "table") then return end
	if (r.kind == "rare" or r.kind == "npc") and type(E.Flecha) == "function" then
		local ok, puesta = pcall(E.Flecha, r.kind, r.id)
		if ok and puesta then return end
	end
	pcall(E.Abrir, r.kind, r.id)
end

local renderSearch
local SEARCH_PER_GROUP, moreControl

-- Los grupos de lo escrito: ya buscados, o nil mientras espera la búsqueda
-- (que se agenda una sola vez y busca lo que haya escrito al llegar).
local function todoPara(q)
	if letras(q) < TODO_MIN then return nil end
	if todo.query == q then return todo.grupos end
	if not todo.pendiente then
		todo.pendiente = true
		B.Despues(TODO_ESPERA, function()
			todo.pendiente = false
			if not (win and win:IsShown()) or letras(query) < TODO_MIN then return end
			todo.query, todo.grupos = query, O.BuscarTodo(query)
			renderSearch()
		end)
	end
	return nil
end

-- Dibuja los grupos debajo de y. -> la y de abajo
local function layoutTodo(grupos, y)
	local sv = searchView
	sv.todo = sv.todo or { heads = {}, links = {}, subs = {} }
	local pool = sv.todo
	if not pool.header then
		pool.header = P.EncabezadoSeccion(sv)
		P.PonerSeccion(pool.header, T("En todo Alfa"))
	end
	for _, w in ipairs(pool.heads) do w:Hide() end
	for _, w in ipairs(pool.links) do w:Hide() end
	for _, w in ipairs(pool.subs) do w:Hide() end
	pool.header:Hide()
	if not (grupos and #grupos > 0) then return y end
	local width = win.BodyWidth
	pool.header:ClearAllPoints()
	pool.header:SetPoint("TOPLEFT", sv, "TOPLEFT", SH.pad, -y)
	pool.header:SetWidth(width)
	pool.header:Show()
	y = y + 44 + 4
	local nh, nl = 0, 0
	for _, g in ipairs(grupos) do
		nh = nh + 1
		local h = pool.heads[nh]
		if not h then
			h = texto(sv, "small", "textMuted")
			pool.heads[nh] = h
		end
		h:SetText(g.titulo)
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", sv, "TOPLEFT", SH.pad, -y)
		h:Show()
		y = y + 20
		for _, r in ipairs(g.filas) do
			nl = nl + 1
			local link, sub = pool.links[nl], pool.subs[nl]
			if not link then
				link = P.Enlace(sv, "", function(self) O.AbrirTodo(self.psResultado) end)
				sub = texto(sv, "note", "textDim")
				sub:SetWordWrap(false)
				pool.links[nl], pool.subs[nl] = link, sub
			end
			link.psResultado = r
			link.psTip = (r.kind == "quest") and T("Abrir su ficha en la Enciclopedia")
				or (r.kind == "comando") and T("Dejarlo escrito en tu chat: pulsa Enter para usarlo")
				or (r.kind == "tecla") and T("Abrir tus atajos para cambiarla")
				or T("Poner la flecha hasta ahí")
			P.TextoEnlace(link, tostring(r.title or r.id))
			link:ClearAllPoints()
			link:SetPoint("TOPLEFT", sv, "TOPLEFT", SH.pad + 8, -y)
			link:Show()
			local st = type(r.subtitle) == "string" and r.subtitle or nil
			sub:SetText(st or "")
			sub:ClearAllPoints()
			sub:SetPoint("LEFT", link, "RIGHT", 10, 0)
			-- Solo si cabe en la línea: nunca un texto cortado.
			sub:SetShown(st ~= nil and (8 + link:GetWidth() + 10 + sub:GetStringWidth()) <= width)
			y = y + 24
		end
		y = y + 6
	end
	return y
end

-- Alfa (1.3.2): cuántos de cada grupo antes de «N más», y la fila de «N más»
-- (una por grupo y cuenta: su etiqueta no cambia después de armada).
SEARCH_PER_GROUP = 4
local moreRows = {}
moreControl = function(title, rest)
	local k = title .. " #" .. rest
	local c = moreRows[k]
	if not c then
		c = { kind = "button", icon = "search", psMore = true, label = string.format(T("%d más"), rest), button = T("Ver todos"),
			onClick = function()
				if searchView then searchView.psOpen[title] = true end
				renderSearch()
			end }
		moreRows[k] = c
	end
	return c
end

-- 1.4.8 (U35): hasta 2 preguntas de Lya que coincidan con lo que buscas, siempre
-- (AlfaLya.Preguntas(texto, max) -> { { id, pregunta }, ... }); «Ver» abre a
-- Lya contestándola (AlfaLya.Guia(id)).
local LYA_MAX = 2
local filasLya = {}
local function preguntasLya(q)
	local Ly = rawget(_G, "AlfaLya")
	if type(q) ~= "string" or #q < 2 or type(Ly) ~= "table" or type(Ly.Preguntas) ~= "function" or type(Ly.Guia) ~= "function" then return {} end
	local ok, lista = pcall(Ly.Preguntas, q, LYA_MAX)
	local out = {}
	if not ok or type(lista) ~= "table" then return out end
	for _, x in ipairs(lista) do
		if #out >= LYA_MAX then break end
		if type(x) == "table" and type(x.id) == "string" and type(x.pregunta) == "string" and x.pregunta ~= "" then
			local c = filasLya[x.id]
			if not c or c.label ~= x.pregunta then
				local id = x.id
				c = { kind = "button", icon = "info", label = x.pregunta, button = T("Ver"), psLya = id,
					onClick = function()
						local L2 = rawget(_G, "AlfaLya")
						if type(L2) == "table" and type(L2.Guia) == "function" then L2.Guia(id) end
					end }
				filasLya[id] = c
			end
			out[#out + 1] = c
		end
	end
	return out
end
O.PreguntasLya = preguntasLya

renderSearch = function()
	if not searchView then
		searchView = CreateFrame("Frame", nil, win.Body)
		searchView:SetPoint("TOPLEFT", win.Body, "TOPLEFT", 0, 0)
		searchView:SetPoint("RIGHT", win.Body, "RIGHT", 0, 0)
		searchView.cache, searchView.headers, searchView.panels = {}, {}, {}
		searchView.Empty = texto(searchView, "note", "textMuted")
		searchView.Hint = texto(searchView, "note", "textMuted")
		searchView.Hint:SetText(L["Did you mean:"])
		searchView.Links = {}
		-- Sin ajustes que coincidan, quien escribe "cobre" o "lobo de guerra"
		-- quizá busca algo del juego: la Enciclopedia de Alfa (si está).
		searchView.Enciclopedia = P.Enlace(searchView, "", function()
			local E = rawget(_G, "AlfaEnciclopedia")
			if type(E) == "table" and type(E.Buscar) == "function" then pcall(E.Buscar, query) end
		end)
		searchView.Enciclopedia.psTip = nil
	end
	-- 1.3.6: con una sola letra no se busca todavía (pintaba cientos de filas);
	-- un ideograma (coreano, chino) ya son 3 bytes y sí busca.
	local corta = #query < 2
	local groups, count, suggestions
	-- (Lo del juego llega después, TODO_ESPERA, y vuelve a pintar: con el mismo
	-- texto se reusa la búsqueda de ajustes en vez de repetirla.)
	local previa = searchView.psRes
	if corta then groups, count = {}, 0
	elseif previa and previa.q == query then groups, count, suggestions = previa.groups, previa.count, previa.suggestions
	else
		groups, count, suggestions = O.Search(query)
		searchView.psRes = { q = query, groups = groups, count = count, suggestions = suggestions }
	end
	-- Alfa (1.3.2): unos pocos por grupo (los que más coinciden) y «N más».
	if searchView.psQuery ~= query then searchView.psQuery, searchView.psOpen = query, {} end
	local sections = {}
	-- 1.3.6: primero las páginas que se llaman como lo que buscas («pesca»,
	-- «talentos»), con un botón que las abre.
	local paginas = corta and {} or O.SearchPages()
	if #paginas > 0 then
		local fila = {}
		for i, p in ipairs(paginas) do fila[i] = O.PageControl(p) end
		sections[1] = { name = T("Páginas de Alfa"), controls = fila }
	end
	for _, g in ipairs(groups) do
		local i = #sections + 1
		local list = g.controls
		if #list > SEARCH_PER_GROUP + 1 and not searchView.psOpen[g.title] then
			list = {}
			for j = 1, SEARCH_PER_GROUP do list[j] = g.controls[j] end
			list[#list + 1] = moreControl(g.title, #g.controls - SEARCH_PER_GROUP)
		end
		sections[i] = { name = g.title, controls = list }
	end
	-- 1.3.6: «nada» es sin ajustes y sin páginas.
	local nada = count == 0 and #paginas == 0
	-- 1.4.8 (U35): las preguntas de Lya, al final de lo que hay (sin nada, abajo
	-- de «Preguntarle a Lya», como enlaces).
	local lya = corta and {} or preguntasLya(query)
	if not nada and #lya > 0 then sections[#sections + 1] = { name = T("Pregúntale a Lya"), controls = lya } end
	local y = layoutSections(searchView, sections, 16)
	searchView.Empty:SetShown(nada)
	local links = searchView.Links
	local shown = nada and suggestions and #suggestions or 0
	searchView.Hint:SetShown(shown > 0)
	if nada then
		searchView.Empty:SetText(corta and T("Escribe un poco más para buscar.") or string.format(T("No encontré «%s» en Alfa."), query))
		searchView.Empty:ClearAllPoints()
		searchView.Empty:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -24)
		y = 80
		if shown > 0 then
			searchView.Hint:ClearAllPoints()
			searchView.Hint:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -56)
			-- Each suggestion a link that searches for it.
			for i = 1, shown do
				local link = links[i]
				if not link then
					link = P.Enlace(searchView, "", function(self)
						win.Search:SetText(self.psQuery)
						O.SetQuery(self.psQuery)
					end)
					link.psTip = nil
					links[i] = link
				end
				link.psQuery = suggestions[i]
				P.TextoEnlace(link, suggestions[i])
				link:ClearAllPoints()
				link:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -(56 + 24 * i))
				link:Show()
			end
			y = 56 + 24 * shown + 32
		end
		local E = rawget(_G, "AlfaEnciclopedia")
		local enc = searchView.Enciclopedia
		local yEnc = shown > 0 and (y - 8) or 56
		if not corta and type(E) == "table" and type(E.Buscar) == "function" and query and query ~= "" then
			P.TextoEnlace(enc, string.format(T("Buscar «%s» en la Enciclopedia"), query))
			-- Debajo de "¿Quisiste decir?" y sus enlaces, o del aviso si no hay.
			enc:ClearAllPoints()
			enc:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -yEnc)
			enc:Show()
			yEnc = yEnc + 24
			y = yEnc + 16
		else
			enc:Hide()
		end
		-- 1.3.6: y si no está en Alfa, que te lo explique Lya.
		local Lya = rawget(_G, "AlfaLya")
		if not corta and type(Lya) == "table" and type(Lya.Guia) == "function" then
			if not searchView.Lya then
				searchView.Lya = P.Enlace(searchView, "", function()
					local Ly = rawget(_G, "AlfaLya")
					if type(Ly) ~= "table" then return end
					if type(Ly.Buscar) == "function" then Ly.Buscar(query) elseif type(Ly.Guia) == "function" then Ly.Guia() end
				end)
				searchView.Lya.psTip = nil
			end
			P.TextoEnlace(searchView.Lya, string.format(T("Preguntarle a Lya por «%s»"), query))
			searchView.Lya:ClearAllPoints()
			searchView.Lya:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -yEnc)
			searchView.Lya:Show()
			y = yEnc + 24 + 16
		elseif searchView.Lya then
			searchView.Lya:Hide()
		end
		-- 1.4.8 (U35): sus preguntas que coinciden, debajo.
		searchView.LyaPreguntas = searchView.LyaPreguntas or {}
		local lp = searchView.LyaPreguntas
		local yL = y - 16
		for i = 1, math.max(#lya, #lp) do
			local c = lya[i]
			local link = lp[i]
			if c then
				if not link then
					link = P.Enlace(searchView, "", function(self) if self.psControl then self.psControl.onClick() end end)
					link.psTip = T("Pregúntale a Lya")
					lp[i] = link
				end
				link.psControl = c
				P.TextoEnlace(link, c.label)
				link:ClearAllPoints()
				link:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad + 12, -yL)
				link:Show()
				yL = yL + 24
				y = yL + 16
			elseif link then
				link:Hide()
			end
		end
		-- 1.3.7: y las páginas de Alfa a un clic (Alfa_Bienvenida/Ventana.lua).
		if not corta and O.SinResultados then
			local ok, abajo = pcall(O.SinResultados, searchView, y, query)
			if ok and type(abajo) == "number" then y = abajo end
		elseif O.SinResultados then pcall(O.SinResultados, searchView, nil) end
	else
		if searchView.Enciclopedia then searchView.Enciclopedia:Hide() end
		if searchView.Lya then searchView.Lya:Hide() end
		for _, link in ipairs(searchView.LyaPreguntas or {}) do link:Hide() end
		if O.SinResultados then pcall(O.SinResultados, searchView, nil) end
	end
	for i = shown + 1, #links do links[i]:Hide() end
	y = layoutTodo(todoPara(corta and "" or query), y)
	-- 1.3.6: la barra de secciones solo cambia al entrar a la búsqueda, no en
	-- cada búsqueda.
	if not searchView.psEnBusqueda and O.RefreshNav then O.RefreshNav() end
	searchView.psEnBusqueda = true
	if O.LyaHelp then O.LyaHelp(nil) end
	if Ar.IconoPagina then Ar.IconoPagina(win, "search") end
	Ar.Titulo(win, L["Search"], count == 1 and L["1 setting matches"] or string.format(L["%d settings match"], count))
	Ar.Pestanas(win, nil)
	searchView:Show()
	Ar.Cuerpo(win, y + 16)
	O.results = { groups = groups, count = count, suggestions = suggestions }
	if not corta then
		prepararFilas(function()
			if win and win:IsShown() and query ~= "" and searchView and searchView:IsShown() then
				searchView.psRes = nil
				renderSearch()
			end
		end)
	end
	return groups, count
end

---------------------------------------------------------------------------
-- Selection and rendering
---------------------------------------------------------------------------

-- A tab with nothing to show (its module is not loaded, or every control
-- needs something missing) is left out of the tab row, and a page with no
-- such tab out of the sidebar; declared pages fill as modules register.
local function tabHasControls(t)
	for _, s in ipairs(t.sections) do
		for _, c in ipairs(s.controls) do
			if available(c) then return true end
		end
	end
	return false
end

local function shownTabs(p)
	local out = {}
	-- Alfa (1.2.0): la vista propia es la pestaña "" y va primero; junto a
	-- ella, las pestañas normales que tengan algo.
	if p.custom then
		for _, t in ipairs(p.tabs) do if t.name == "" then out[1] = t end end
		if not out[1] then out[1] = { name = "", sections = {} } p.tabs[#p.tabs + 1] = out[1] end
	end
	for _, t in ipairs(p.tabs) do
		if t.name ~= "" or not p.custom then
			if tabHasControls(t) then out[#out + 1] = t end
		end
	end
	if #out == 0 then out[1] = p.tabs[1] end
	return out
end

local function pageShown(p)
	if p.custom or p.empty then return true end
	for _, t in ipairs(p.tabs) do
		if tabHasControls(t) then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Las secciones de la ventana principal (docs/INTERFAZ.md, "Secciones").
-- Cada pagina vive en una seccion por su clave: la de SECCIONES, la que trae
-- su registro (spec.seccion) o la que le asigna O.AsignarSeccion; las demas
-- (las del motor y cualquier pagina desconocida) van a Ajustes. Thanks (los
-- mecenas de Polestar) no se muestra en la navegacion.
---------------------------------------------------------------------------

local SECCIONES = {
	{ key = "hoy", label = "Hoy", icon = "sec-hoy", pages = { "inicio" } },
	-- 1.3.7: las guías y planes que sigues (Alfa_Rutas/PaginaPlanes.lua), con su número cuando está casi llena.
	{ key = "planes", label = "Planes", icon = "ic-lista", pages = { "planes" } },
	{ key = "aventura", label = "Aventura", icon = "sec-aventura", pages = { "rutas", "mazmorras", "enciclopedia" } },
	{ key = "personaje", label = "Personaje", icon = "sec-personaje", pages = { "builds", "combate", "curacion", "bolsas" } },
	{ key = "mundo", label = "Mundo", icon = "sec-mundo", pages = { "mundo", "recoleccion" } },
	{ key = "oficios", label = "Oficios", icon = "sec-oficios", pages = { "comercio", "pesca" } },
	{ key = "manada", label = "Manada", icon = "sec-manada", pages = { "manada" } },
}
local AJUSTES = { key = "ajustes", label = "Ajustes", icon = "sec-ajustes", right = true }
local CAMPANA = "avisos" -- 1.3.7: la campanita de la barra (no es una sección: abre «Avisos»)
O.SECCIONES, O.AJUSTES = SECCIONES, AJUSTES
local OCULTAS = { thanks = true, guia = true } -- "Tu guia" quedo en Ruta (src/Alfa_Rutas)
local seccionDe, posicion = {}, {} -- page key -> section key, its place in the section
local porSeccion = { [AJUSTES.key] = AJUSTES }
for _, s in ipairs(SECCIONES) do
	porSeccion[s.key] = s
	for i, k in ipairs(s.pages) do seccionDe[k], posicion[k] = s.key, i end
end
-- Ajustes, en un orden que junta lo que se parece: tu estilo (Alfa_Bienvenida)
-- y la apariencia fina del motor; las comodidades de Alfa y la calidad de vida
-- del motor; luego la guía, sus misiones, el mapa y lo demás. Una página que
-- no está aquí va al final, en su orden de siempre.
local ORDEN_AJUSTES = { "bienvenida", "appearance", "comodidades", "guide", "questing", "map",
	"discovery", "gamepad", "integrations", "guidepacks", "recorder", "about" }
for i, k in ipairs(ORDEN_AJUSTES) do
	if not posicion[k] then posicion[k] = i end
end
local ultima = {} -- section key -> the page last shown in it

-- The name a page shows: its own label, else its name, through the
-- interface's texts (a module's Spanish name gets the client's language).
function O.PageLabel(p)
	return T(p.label or p.name)
end

-- Put a page (its key) in a section ("hoy", "aventura", "personaje", "mundo",
-- "oficios", "manada", "ajustes"). -> true | false
function O.AsignarSeccion(pageKey, sectionKey)
	if type(pageKey) ~= "string" or not porSeccion[sectionKey] then return false end
	seccionDe[keyOf(pageKey)] = sectionKey
	if O.RefreshNav then O.RefreshNav() end
	return true
end

local function sectionOf(p)
	if not p then return AJUSTES.key end
	if p.seccion and porSeccion[p.seccion] then return p.seccion end
	return seccionDe[p.key] or AJUSTES.key
end
O.SectionOf = function(key)
	for _, p in ipairs(pageList) do if p.key == key then return sectionOf(p) end end
	return nil
end

-- 1.4.0 (82): el ícono de la cabecera de una página: el de su sección (Hoy,
-- Aventura...), y en Ajustes el de la página misma.
function O.IconoDePagina(p)
	if not p then return nil end
	local s = sectionOf(p)
	local sec = s and porSeccion[s]
	if sec and s ~= AJUSTES.key and sec.icon then return sec.icon end
	return p.icon or (sec and sec.icon) or nil
end

-- Alfa 1.2.9: «Alfa sencillo» (AlfaNucleo.PaginaVisible) deja fuera de la
-- barra lo que no es esencial; la página abierta siempre sale.
local function listed(p)
	if p == current then return true end
	local N = rawget(_G, "AlfaNucleo")
	if N and N.PaginaVisible and not N.PaginaVisible(p.key) then return false end
	return pageShown(p) and not OCULTAS[p.key]
end

-- 1.3.6: las páginas cuyo nombre o subtítulo tiene lo que buscas (como el
-- buscador lo entiende: sin acentos, con errores de dedo y sinónimos). El
-- buscador las encuentra aunque Sencillo las tenga fuera de la barra.
local PAGINAS_MAX = 4
function O.SearchPages()
	local out = {}
	local nw = parseQuery(query)
	if nw == 0 then return out end
	for _, p in ipairs(pageList) do
		if pageShown(p) and not OCULTAS[p.key] and placeBonus(nw, O.PageLabel(p), T(p.subtitle)) > 0 then
			out[#out + 1] = p
			if #out == PAGINAS_MAX then break end
		end
	end
	return out
end

-- Una fila del buscador que abre una página (la misma tabla cada vez).
local filasPagina = {}
function O.PageControl(p)
	local c = filasPagina[p.key]
	if not c then
		c = { kind = "button", icon = "search", label = O.PageLabel(p), button = T("Abrir"),
			onClick = function() O.Select(p.key) end }
		filasPagina[p.key] = c
	end
	return c
end

-- The pages of a section in their order: those SECCIONES names first, in
-- its order, then the others by their own order (Ajustes: the engine's).
local function pagesOf(key)
	local out = {}
	for _, p in ipairs(pageList) do
		if sectionOf(p) == key and listed(p) then out[#out + 1] = p end
	end
	table.sort(out, function(a, b)
		local pa, pb = posicion[a.key] or 1000, posicion[b.key] or 1000
		if pa ~= pb then return pa < pb end
		local ia, ib
		for i, p in ipairs(pageList) do
			if p == a then ia = i elseif p == b then ib = i end
		end
		return (ia or 0) < (ib or 0)
	end)
	return out
end
O.PagesOf = pagesOf

local function sectionItems()
	local items = {}
	for _, s in ipairs(SECCIONES) do
		local pages = pagesOf(s.key)
		if #pages > 0 then
			local dot = false
			for _, p in ipairs(pages) do if p.dot and p.dot() then dot = true end end
			items[#items + 1] = { key = s.key, label = T(s.label), icon = s.icon, dot = dot }
			-- 1.3.7: Planes trae «10/12» cuando está casi llena (AlfaRuta.CuentaPlanes).
			local Ru = s.key == "planes" and rawget(_G, "AlfaRuta")
			if type(Ru) == "table" and type(Ru.CuentaPlanes) == "function" then
				local ok, txt, tono = pcall(Ru.CuentaPlanes)
				if ok and type(txt) == "string" then
					local it = items[#items]
					it.cuentaTexto, it.cuentaTono = txt, tono
					it.tip = T("Planes") .. ": " .. string.format(T("sigues %s guías"), txt)
				end
			end
		end
	end
	local dot = false
	for _, p in ipairs(pagesOf(AJUSTES.key)) do if p.dot and p.dot() then dot = true end end
	items[#items + 1] = { key = AJUSTES.key, label = T(AJUSTES.label), icon = AJUSTES.icon, right = true, dot = dot }
	-- 1.3.7: la campanita, junto a Ajustes: abre «Avisos» (Alfa_Nucleo/Momentos.lua)
	-- con la misma cuenta que el globito del minimapa (AlfaNucleo.AvisosSinVer).
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.VerAvisos) == "function" then
		local n = type(Nu.AvisosSinVer) == "function" and Nu.AvisosSinVer() or 0
		local tip = type(Nu.TextoSinVer) == "function" and Nu.TextoSinVer(n) or nil
		items[#items + 1] = { key = CAMPANA, label = T("Avisos"), icon = "ic-aviso", right = true, cuenta = n,
			tip = tip and (tip .. ". " .. T("Clic: ver tus avisos")) or T("Avisos") }
	end
	return items
end

-- El numerito rojo de la campanita (0: no sale).
local function pintarCampana(items)
	if not (win and win.sectionButtons) then return end
	local n = 0
	local porClave = {}
	for _, it in ipairs(items) do
		if it.key == CAMPANA then n = it.cuenta or 0 end
		porClave[it.key] = it
	end
	for _, b in ipairs(win.sectionButtons) do
		local es = b:IsShown() and b.psKey == CAMPANA
		-- 1.3.7: el número de Planes («10/12»), en una pastilla junto al ícono.
		local it = b:IsShown() and porClave[b.psKey]
		local txt = it and it.cuentaTexto
		if txt and not b.psPlanes then
			local c = CreateFrame("Frame", nil, b)
			c:SetHeight(13)
			-- En la orilla de arriba, a la derecha del botón: no tapa el ícono ni el nombre.
			-- (1.4.0, 82: en la barra lateral, a la derecha, a media fila.)
			if win.psLateral then c:SetPoint("RIGHT", b, "RIGHT", -8, 0) else c:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, 1) end
			c:SetFrameLevel(b:GetFrameLevel() + 3)
			c.Fondo = textura(c, "ARTWORK", "white", "warning")
			c.Fondo:SetAllPoints(c)
			c.Texto = texto(c, "caption", "text")
			c.Texto:SetPoint("CENTER", c, "CENTER", 0, 0)
			b.psPlanes = c
		end
		if b.psPlanes then
			if txt then
				b.psPlanes.Texto:SetText(txt)
				b.psPlanes:SetWidth(math.ceil(b.psPlanes.Texto:GetStringWidth() or 20) + 6)
				colorear(b.psPlanes.Fondo, it.cuentaTono == "peligro" and "danger" or "warning")
				b.psPlanes:Show()
			else
				b.psPlanes:Hide()
			end
		end
		if es and n > 0 and not b.psCuenta then
			local c = CreateFrame("Frame", nil, b)
			c:SetSize(16, 16)
			-- 1.3.9 (56): más arriba y a la izquierda: ya no tapa la «A» de Avisos.
			-- (1.4.0, 82: en la barra lateral, a la derecha, a media fila.)
			if win.psLateral then c:SetPoint("RIGHT", b, "RIGHT", -8, 0) else c:SetPoint("CENTER", b.Icon, "TOPRIGHT", -2, 3) end
			c:SetFrameLevel(b:GetFrameLevel() + 3)
			c.Fondo = textura(c, "ARTWORK", "circle", "danger")
			c.Fondo:SetAllPoints(c)
			c.Texto = texto(c, "caption", "text")
			c.Texto:SetPoint("CENTER", c, "CENTER", 0, 0)
			b.psCuenta = c
		end
		-- 1.4.0 (117): su globo dice lo último que no viste y la calma (AlfaNucleo.LineasSinVer).
		local Nu = es and rawget(_G, "AlfaNucleo")
		if es and type(Nu) == "table" and type(Nu.LineasSinVer) == "function" then
			local ok, lineas = pcall(Nu.LineasSinVer, 3)
			b.psTipLines = (ok and type(lineas) == "string") and { lineas } or nil
			b.psLineasCampana = true
		elseif b.psLineasCampana then
			b.psTipLines, b.psLineasCampana = nil, nil
		end
		if b.psCuenta then
			if es and n > 0 then
				b.psCuenta.Texto:SetText(n > 9 and "9+" or tostring(n))
				b.psCuenta:SetWidth(n > 9 and 22 or 16)
				b.psCuenta:Show()
			else
				b.psCuenta:Hide()
			end
		end
	end
end
O.CAMPANA = CAMPANA

-- The page the window opens on: Hoy's, else the first of the first section.
local function defaultPage()
	for _, s in ipairs(SECCIONES) do
		local pages = pagesOf(s.key)
		if pages[1] then return pages[1] end
	end
	return pagesOf(AJUSTES.key)[1] or pageList[1]
end

-- The sections and, under the chosen one, its pages as pills (a section of
-- one page shows its title instead). While searching, no section is marked.
local function renderNav()
	if not win then return end
	local searching = query ~= ""
	local active = (not searching and current) and sectionOf(current) or nil
	local items = sectionItems()
	Ar.Secciones(win, items, active, function(k)
		if k == CAMPANA then
			local Nu = rawget(_G, "AlfaNucleo")
			if type(Nu) == "table" and type(Nu.VerAvisos) == "function" then Nu.VerAvisos() end
			return
		end
		O.SelectSection(k)
	end)
	pintarCampana(items)
	if searching or not current then
		Ar.Pildoras(win, nil)
		return
	end
	local pages = pagesOf(active)
	if #pages <= 1 then
		Ar.Pildoras(win, nil)
		return
	end
	local pills = {}
	for i, p in ipairs(pages) do
		pills[i] = { key = p.key, label = O.PageLabel(p), icon = p.icon, dot = p.dot and p.dot() or nil }
	end
	Ar.Pildoras(win, pills, current.key, function(k) O.Select(k) end)
end

-- Alfa 1.2.5: un «?» junto al título de cada página. Lya (AlfaLya.Guia)
-- explica esa página y empieza por sus preguntas. Sin Lya, no sale.
local function lyaHelp(p)
	if not (win and win.Title) then return end
	local b = win.psLyaHelp
	if not b then
		b = P.BotonIcono(win.Title:GetParent(), "ic-info", 22, T("Pregúntale a Lya"), function()
			local Lya = rawget(_G, "AlfaLya")
			if type(Lya) == "table" and type(Lya.Guia) == "function" then Lya.Guia(nil, win.psLyaKey) end
		end, 14)
		win.psLyaHelp = b
	end
	local Lya = rawget(_G, "AlfaLya")
	win.psLyaKey = p and p.key or nil
	b:ClearAllPoints()
	b:SetPoint("LEFT", win.Title, "LEFT", math.ceil(win.Title:GetStringWidth() or 0) + 8, 0)
	b:SetShown(p ~= nil and type(Lya) == "table" and type(Lya.Guia) == "function")
	-- Alfa 1.3.3: el subtítulo, que va junto al título, se recorre después del
	-- «?» (antes quedaba debajo: «Hoy ⓘu día con la manada…»); si ya no cabe
	-- entero en la fila, no sale (como cuando la fila no tiene lugar).
	local sub = win.Subtitle
	b.psTip, b.psTipLines = T("Pregúntale a Lya"), nil
	-- 1.4.0 (82): con la barra lateral, lo que no cupo en la cabecera sale aquí.
	if rawget(win, "psSubtitleHidden") and b:IsShown() then
		local texto = win.psSubtitle
		if type(texto) == "string" and texto ~= "" then b.psTip, b.psTipLines = texto, { T("Clic: pregúntale a Lya") } end
	end
	if sub and b:IsShown() and win.Title:IsShown() and sub.GetNumPoints then
		for i = 1, sub:GetNumPoints() do
			local pt, rel, _, _, y = sub:GetPoint(i)
			if pt == "LEFT" and rel == win.Title then
				sub:SetPoint("LEFT", b, "RIGHT", 10, y or -1)
				local derecha, desde = sub:GetRight(), b:GetRight()
				local mide = sub.GetUnboundedStringWidth and sub:GetUnboundedStringWidth() or 0
				if type(derecha) == "number" and type(desde) == "number" and mide > derecha - desde - 10 then
					sub:Hide()
					-- 1.3.6: lo que no cabe junto al título (para qué sirve la página)
					-- no se pierde: sale al pasar el ratón por el «?».
					local texto = sub:GetText()
					if type(texto) == "string" and texto ~= "" and not (issecretvalue and issecretvalue(texto)) then
						b.psTip, b.psTipLines = texto, { T("Clic: pregúntale a Lya") }
					end
				end
				break
			end
		end
	end
end
O.LyaHelp = lyaHelp

function O.RefreshNav()
	renderNav()
	if win and current and query == "" then
		if Ar.IconoPagina then Ar.IconoPagina(win, O.IconoDePagina(current)) end
		Ar.Titulo(win, O.PageLabel(current), T(current.subtitle))
		lyaHelp(current)
	end
end

-- A section's page: the one last shown there, else its first.
function O.SelectSection(key)
	local pages = pagesOf(key)
	local want = ultima[key]
	for _, p in ipairs(pages) do
		if p.key == want then return O.Select(p.key) end
	end
	if pages[1] then O.Select(pages[1].key) end
end

-- -> page, the tab an old page key points at (nil: the page's first). A
-- page's own key wins over an alias of the same name.
local function pageByKey(key)
	key = key and keyOf(key)
	for _, p in ipairs(pageList) do
		if p.key == key then return p end
	end
	local alias = key and ALIASES[key]
	if not alias then return nil end
	for _, p in ipairs(pageList) do
		if p.key == alias[1] then return p, alias[2] end
	end
end

-- 1.3.6: `keep` (la vista que se va a mostrar) no se oculta: ocultarla y volver
-- a mostrarla reiniciaba sus relojes (Hoy, La Jauría) y la rehacía otra vez.
local function hideViews(keep)
	for _, p in ipairs(pageList) do
		if p.views then for _, v in pairs(p.views) do if v ~= keep then v:Hide() end end end
	end
	if searchView then searchView:Hide() end
end

-- Alfa (1.3.2): un control con noReset = true no vuelve con «Restablecer
-- página» (Cómo ves Alfa: lo de fábrica es para quien empieza).
local function pageKeys(p)
	local keys, labels = {}, {}
	for _, t in ipairs(p.tabs) do
		for _, s in ipairs(t.sections) do
			for _, c in ipairs(s.controls) do
				if c.key and not c.noReset and available(c) then
					keys[#keys + 1] = c.key
					labels[#labels + 1] = labelOf(c)
				end
			end
		end
	end
	return keys, labels
end
O.PageKeys = function(key) local p = pageByKey(key) if p then return pageKeys(p) end return {}, {} end

-- Lo que dice el aviso de «Restablecer página»: el de la página, o el de siempre.
local function resetText(p)
	local _, labels = pageKeys(p)
	local r = p.restablecer
	if r and type(r.texto) == "function" then
		local ok, t = pcall(r.texto, labels)
		if ok and type(t) == "string" and t ~= "" then return t end
	end
	return string.format(L["Every setting on %s goes back to its default."], p.name)
end
O.ResetText = function(key) local p = pageByKey(key) return p and resetText(p) or nil end

-- Alfa (1.3.9, mejora 39): «Deshacer» el último cambio de un ajuste hecho
-- con la ventana de Alfa abierta. Los cambios del mismo momento (un clic que
-- mueve varios, «Restablecer página») son uno solo; se recuerdan los últimos
-- DESHACER_TOPE. Lo que Alfa cambia sola con la ventana cerrada no cuenta.
local DESHACER_TOPE = 10
local deshacer = {}      -- { { t = GetTime(), cambios = { { path, antes } }, nombre } }
local deshaciendo = false
local pintarDeshacer
-- Alfa 1.4.7: el registro va antes de cada cambio de la base (AlfaBase.AntesDePoner),
-- no envolviendo ns.Set: así cuenta igual lo que se cambia por N.PonerAjuste.
local Base = AlfaBase
Base.AntesDePoner(function(path, value, como)
	if como ~= "poner" then return end
	-- Solo lo que cambiaste tú: un clic en Alfa hace un momento (AlfaNucleo.PidioJugador).
	local Nu = rawget(_G, "AlfaNucleo")
	local tuyo = type(Nu) == "table" and type(Nu.PidioJugador) == "function" and Nu.PidioJugador() == true
	if not deshaciendo and tuyo and win and win:IsShown() and type(path) == "string" and path ~= "" then
		local antes = Base.Ajuste(path)
		if antes ~= value then
			local ahora = GetTime and GetTime() or 0
			local ultimo = deshacer[#deshacer]
			if not (ultimo and ultimo.t == ahora) then
				ultimo = { t = ahora, cambios = {} }
				deshacer[#deshacer + 1] = ultimo
				while #deshacer > DESHACER_TOPE do table.remove(deshacer, 1) end
			end
			local ya = false
			for _, c in ipairs(ultimo.cambios) do if c[1] == path then ya = true end end
			if not ya then ultimo.cambios[#ultimo.cambios + 1] = { path, antes } end
			if pintarDeshacer then Base.Despues(0, pintarDeshacer) end
		end
	end
end)

function O.PuedeDeshacer() return #deshacer > 0 end
-- Devuelve el último cambio. -> cuántos ajustes volvieron (0: nada que deshacer)
function O.Deshacer()
	local ultimo = table.remove(deshacer)
	if not ultimo then return 0 end
	deshaciendo = true
	local ok, err = pcall(function()
		for i = #ultimo.cambios, 1, -1 do
			local c = ultimo.cambios[i]
			Base.PonerAjuste(c[1], c[2])
		end
	end)
	deshaciendo = false
	if not ok and geterrorhandler then geterrorhandler()(err) end
	if pintarDeshacer then pintarDeshacer() end
	return #ultimo.cambios
end
function O.OlvidarDeshacer() deshacer = {} if pintarDeshacer then pintarDeshacer() end end

-- 1.3.6: el pie se arma de nuevo solo si cambia su forma (con o sin
-- «Restablecer página»); al pasar de una página a otra solo cambia a qué
-- página apunta (pieDe), sin rehacer sus botones.
local pieDe, pieForma
local function renderFooter(p)
	pieDe = p
	local forma = (p and (#pageKeys(p) > 0 or p.restablecer)) and "restablecer" or "simple"
	if forma == pieForma and win.psPieHecho then
		if pintarDeshacer then pintarDeshacer() end
		return
	end
	pieForma, win.psPieHecho = forma, true
	local left = {}
	if forma == "restablecer" then
		left[#left + 1] = { label = L["Reset page"], opts = { icon = "reset", ghost = true }, onClick = function()
			local pagina = pieDe
			if not pagina then return end
			P.Modal({ title = L["Reset this page?"], icon = "reset", danger = true, action = L["Reset page"],
				text = resetText(pagina),
				onAccept = function() O.ResetPage(pagina) end })
		end }
	end
	left[#left + 1] = { label = L["Reload UI"], onClick = function() if ReloadUI then ReloadUI() end end, opts = { icon = "reload", ghost = true } }
	-- 1.3.9 (39): «Deshacer», solo cuando hay algo que deshacer.
	left[#left + 1] = { label = T("Deshacer"), onClick = function() O.Deshacer() end, opts = { icon = "reset", ghost = true } }
	win.psDeshacerI = #left
	Ar.Pie(win, left, { { label = L["Close"], onClick = function() win:Hide() end } })
	if pintarDeshacer then pintarDeshacer() end
end

pintarDeshacer = function()
	local b = win and win.footerButtons and win.psDeshacerI and win.footerButtons.left[win.psDeshacerI]
	if not b then return end
	b:SetShown(#deshacer > 0 and win.Footer and win.Footer:IsShown() and true or false)
	local ultimo = deshacer[#deshacer]
	local n = ultimo and #ultimo.cambios or 0
	b.psTip = T("Deshacer")
	b.psTipLines = { n == 1 and T("Vuelve el último ajuste que cambiaste a como estaba.")
		or string.format(T("Vuelven los %d ajustes del último cambio a como estaban."), n) }
end

function O.ResetPage(p, guardar)
	if type(p) == "string" then p = pageByKey(p) end -- Alfa (1.3.2): también por su clave
	if not p then return end
	for _, key in ipairs((pageKeys(p))) do
		if not (guardar and guardar[key]) then B.PonerAjuste(key, nil) end
	end
	-- Toggles and sliders of state that is no setting go back to their default too.
	for _, t in ipairs(p.tabs) do
		for _, s in ipairs(t.sections) do
			for _, c in ipairs(s.controls) do
				if (c.kind == "toggle" or c.kind == "slider") and not c.key and not c.noReset and c.set and available(c) then c.set(nil) end
			end
		end
	end
	-- Alfa (1.3.2): lo que la página pone a mano (el estilo y el acento).
	if p.restablecer and type(p.restablecer.fn) == "function" then
		local ok, err = pcall(p.restablecer.fn)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
	for _, v in pairs(p.views or {}) do
		for _, w in pairs(v.cache or {}) do
			if w.psControl and not w.psControl.key and w.Refresh then w:Refresh() end
		end
	end
end

-- Alfa 1.4.0: «Restablecer todos los ajustes» (Acerca de > Mantenimiento).
-- Antes llamaba a una función que no existía y no hacía nada. Ahora cada
-- página vuelve a lo de fábrica como con su «Restablecer página»: respeta lo
-- marcado noReset (Cómo ves Alfa) y corre lo que la página pone a mano (su
-- restablecer.fn: el estilo y el acento). Se guardan aparte, y no cambian:
--   * la escala de las ventanas de Alfa (nucleo.escalaVentanas, que se
--     recuerda en AlfaNucleoDB «kit»; Kit/Estilos.lua);
--   * tus guías, tu avance y lo que Alfa aprendió (no son ajustes).
-- En combate no se hace (repinta todo Alfa): avisa y espera.
-- -> cuántos ajustes volvieron, o false en combate
local GUARDAR_AL_RESTABLECER = { ["nucleo.escalaVentanas"] = true }
O.GUARDAR_AL_RESTABLECER = GUARDAR_AL_RESTABLECER
-- Alfa 1.4.7: «restablecer todo» de la base (N.RestablecerAjustes() sin sección,
-- y ns.ResetSettings() por el puente) pasa por aquí (AlfaBase.AntesDePoner).
local restablecerTodo
Base.AntesDePoner(function(seccion, _, como)
	if como == "restablecer" and seccion == nil then return true, restablecerTodo() end
end)
function restablecerTodo()
	if InCombatLockdown and InCombatLockdown() then
		if B.Escribir then B.Escribir(T("Restablecer espera a que termine el combate.")) end
		return false
	end
	local n = 0
	for _, p in ipairs(pageList) do
		for _, key in ipairs((pageKeys(p))) do
			if not GUARDAR_AL_RESTABLECER[key] then n = n + 1 end
		end
		local ok, err = pcall(O.ResetPage, p, GUARDAR_AL_RESTABLECER)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
	-- La escala de Alfa, si un ajuste suelto la quitó, vuelve (Kit/Estilos.lua).
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and Nu.Kit
	if K and type(K.RecuperarEscala) == "function" then pcall(K.RecuperarEscala) end
	O.OlvidarDeshacer()
	if B.Emitir then B.Emitir("ALFA_RESTABLECIDO", n) end
	if win and win:IsShown() and current then pcall(O.Select, current.key, currentTab and currentTab.name) end
	if B.Escribir then B.Escribir(string.format(T("Listo: %d ajustes volvieron a como venían. Tus guías y tu avance siguen igual."), n)) end
	return n
end
O.RestablecerTodo = restablecerTodo

-- Alfa 1.4.3 (UX-A1): la pestaña donde te quedaste en la página `key` (sesión,
-- y si no, lo guardado del personaje). nil: la primera.
function O.PestanaRecordada(key)
	local t = O.ultimaPestana and O.ultimaPestana[key]
	if t then return t end
	local u = Pr.estadoVentana(false)
	if type(u) == "table" and type(u.optionsTabs) == "table" then return u.optionsTabs[key] end
end

-- -> la página y la pestaña a la vista (para el banco y quien lo necesite).
function O.PestanaActual() return current and current.key, currentTab and currentTab.name end

-- Show page `key` (and tab name), or the search results when searching.
function O.Select(key, tabName)
	if not win then return end
	local p, aliasTab = pageByKey(key)
	p = p or defaultPage()
	tabName = tabName or aliasTab
	-- 1.3.6: dónde ibas en la página que dejas, para volver ahí mismo.
	if O.view and O.view:IsShown() and win.Scroll and win.Scroll.GetVerticalScroll then
		O.view.psScrollVisto = win.Scroll:GetVerticalScroll()
	end
	current = p
	ultima[sectionOf(p)] = p.key
	O.ultimaVista = p.key
	P.CerrarMenu()
	local desdeBusqueda = query ~= ""
	-- 1.3.6: elegir una página cancela lo que estaba por buscarse (lo tecleado
	-- hace menos de BUSCAR_ESPERA) y deja la caja limpia.
	pendienteBusqueda = nil
	local enCaja = win.Search and win.Search.GetText and win.Search:GetText()
	if query ~= "" or (type(enCaja) == "string" and enCaja ~= "") then
		win.Search:SetText("")
		query = ""
	end
	local list = shownTabs(p)
	if not tabName then tabName = O.PestanaRecordada(p.key) end
	local t
	for _, tt in ipairs(list) do if tt.name == tabName then t = tt end end
	t = t or list[1]
	currentTab = t
	-- Alfa 1.4.3 (UX-A1/A2): la pestaña de cada página y la última página vista
	-- se recuerdan por personaje (también tras /reload): volver a Ajustes > Comodidades
	-- abre en «Viajes» si ahí te quedaste.
	O.ultimaPestana = O.ultimaPestana or {}
	O.ultimaPestana[p.key] = t.name
	local u = Pr.estadoVentana(true)
	if type(u) == "table" then
		u.optionsPage = p.key
		u.optionsTabs = type(u.optionsTabs) == "table" and u.optionsTabs or {}
		u.optionsTabs[p.key] = t.name ~= "" and t.name or nil
	end
	p.views = p.views or {}
	local view = p.views[t.name]
	if not view then
		view = buildView(p, t)
		p.views[t.name] = view
	end
	hideViews(view)
	if searchView then searchView.psEnBusqueda, searchView.psRes = false, nil end
	renderNav()
	local tabs
	if #list > 1 or (list[1] and list[1].name ~= "") then
		tabs = {}
		for i, tt in ipairs(list) do tabs[i] = { key = tt.name, label = tt.name == "" and O.PageLabel(p) or T(tt.name) } end
	end
	Ar.Pestanas(win, tabs, t.name, function(name) O.Select(p.key, name) end)
	if Ar.IconoPagina then Ar.IconoPagina(win, O.IconoDePagina(p)) end
	Ar.Titulo(win, O.PageLabel(p), T(p.subtitle))
	lyaHelp(p)
	local h = view.Refresh()
	view:SetHeight(h)
	view:Show()
	if p.custom and t.name == "" then pcall(indexarFilas, p, view) end
	Ar.Cuerpo(win, h)
	-- 1.3.6: al volver a una página, donde la dejaste (si sigue cabiendo); desde
	-- el buscador o la primera vez, arriba.
	local visto = not desdeBusqueda and view.psScrollVisto or 0
	local alto = win.Scroll.GetHeight and win.Scroll:GetHeight() or 0
	if type(alto) ~= "number" or alto <= 0 or visto > h - alto then visto = 0 end
	P.DesplazarA(win.Scroll, visto)
	renderFooter(p)
	-- Switching pages is frequent: a short fade, no movement.
	-- Alfa 1.4.0 (82): al cambiar de página, la nueva entra con un fundido y
	-- un deslizamiento corto desde la derecha (O.Transicion); ui.reduceMotion
	-- deja solo un fundido breve. Volver a la misma página no se anima.
	O.Transicion(view, O.page ~= p)
	O.page, O.view = p, view
	-- Alfa (1.3.9, mejoras 35 y 53): la primera vez en cada página
	-- (Alfa_Bienvenida/PrimeraVez.lua): su clave, la pestaña y su subtítulo.
	if B.Emitir then B.Emitir("ALFA_PAGINA", p.key, t.name, T(p.subtitle or "")) end
end

-- Alfa 1.4.0 (82): la entrada de una página. La vista lleva dos anclas
-- (arriba a la izquierda y a la derecha del cuerpo): el deslizamiento las
-- corre juntas con K.Animar "valor", que ui.reduceMotion deja en su lugar.
O.TRANSICION = { dx = 14, dur = 0.22 }
function O.Transicion(view, nueva)
	if not (view and win) then return end
	local body = win.Body
	local function colocar(_, x)
		view:ClearAllPoints()
		view:SetPoint("TOPLEFT", body, "TOPLEFT", x, 0)
		view:SetPoint("RIGHT", body, "RIGHT", x, 0)
	end
	view.alfaAlValor = colocar
	if not nueva or K.MenosMovimiento() then
		if K.Animando(view, "valor") then K.PararAnimacion(view, "valor") end
		colocar(view, 0)
		K.Animar(view, "alpha", nueva and 0 or 0.6, 1, K.RAPIDO, "out")
		return
	end
	K.Animar(view, "alpha", 0, 1, O.TRANSICION.dur, "out")
	K.Animar(view, "valor", O.TRANSICION.dx, 0, O.TRANSICION.dur, "out")
end

-- Alfa 1.4.0 (60): ir directo a un ajuste: abre su página y su pestaña, lo
-- trae a la vista y lo resalta un momento. Enter en el buscador va al mejor
-- resultado. -> true si lo encontró en la página
function O.IrAlAjuste(c, pageKey, tabName)
	if not (win and c and pageKey) then return false end
	if win.Search and win.Search.GetText and win.Search:GetText() ~= "" then win.Search:SetText("") end
	query = ""
	O.Select(pageKey, tabName)
	local view = O.view
	local w
	for _, x in pairs(view and view.cache or {}) do
		if type(x) == "table" and x.psControl == c then w = x break end
	end
	-- Una página propia (Estilo y sonido, Hoy...) arma sus filas con el Kit:
	-- la fila cuyo control guarda esa clave, o la que se llama igual.
	if not w and view and view.GetChildren then
		local label = labelOf(c)
		local function buscar(f, prof)
			if w or prof > 12 then return end
			for _, h in ipairs({ f:GetChildren() }) do
				local ctl = rawget(h, "Control")
				local d = rawget(h, "alfaDatos")
				if type(ctl) == "table" and ((c.key and rawget(ctl, "alfaClave") == c.key)
					or (type(d) == "table" and label and d.titulo == label)) then
					w = h
					return
				end
				buscar(h, prof + 1)
			end
		end
		buscar(view, 0)
	end
	if not (w and w.GetTop and view.GetTop) then return false end
	local dy = (view:GetTop() or 0) - (w:GetTop() or 0)
	if type(dy) == "number" and dy > 40 then P.DesplazarA(win.Scroll, math.max(0, dy - 40)) end
	if not w.psResalte then
		w.psResalte = w:CreateTexture(nil, "BACKGROUND", nil, 7)
		w.psResalte:SetAllPoints(w)
		w.psResalte:SetTexture(K.Medio("white"))
	end
	local r, g, b = K.Color("accent")
	w.psResalte:SetVertexColor(r, g, b, 0.18)
	w.psResalte:Show()
	O.resaltado = w
	B.Despues(1.6, function() if w.psResalte then w.psResalte:Hide() end end)
	return true
end

function O.IrAlMejor(q)
	local groups = O.Search(q or query)
	local g = groups and groups[1]
	local c = g and g.controls and g.controls[1]
	if not c then return false end
	return O.IrAlAjuste(c, g.pageKey, g.tabName)
end

-- Alfa 1.4.0 (114): abre la ventana ya buscando `text` (Pregúntale a Lya, sin
-- respuesta, ofrece «Buscar en los ajustes»). -> true si se abrió
function O.BuscarDesdeFuera(text)
	if type(text) ~= "string" or text == "" then return false end
	B.Emitir("SHOW_OPTIONS")
	if not win then return false end
	if win.Search and win.Search.SetText then win.Search:SetText(text) end
	pendienteBusqueda = text
	O.SetQuery(text)
	return true
end

function O.SetQuery(text)
	query = text or ""
	if not win then return end
	if query == "" then
		O.Select(current and current.key, currentTab and currentTab.name)
		return
	end
	hideViews()
	renderSearch()
	renderFooter(nil)
end

-- The next (delta 1) or previous tab, running on into the next page's
-- first tab or the previous page's last (LB / RB on a gamepad).
function O.StepTab(delta)
	if not win then return end
	local list, at = {}, nil
	local order = {}
	for _, s in ipairs(SECCIONES) do order[#order + 1] = s.key end
	order[#order + 1] = AJUSTES.key
	for _, sk in ipairs(order) do
		for _, p in ipairs(pagesOf(sk)) do
			for _, t in ipairs(shownTabs(p)) do
				list[#list + 1] = { p.key, t.name }
				if p == current and t == currentTab then at = #list end
			end
		end
	end
	local to = list[(at or 0) + delta]
	if to then O.Select(to[1], to[2]) end
end

-- The main window: the top shell (W.Shell, opts.top), its search over every
-- setting. The Discord mark sits in its footer.
local function build()
	win = Ar.Ventana("AlfaOptions", {
		-- 1.4.0 (82): con la barra lateral (W.SIDE): secciones en columna y la
		-- cabecera de la página con su ícono y el título en grande.
		top = true, lateral = true, title = "", scalePath = "ui.menuScale", searchPlaceholder = { T("Buscar en Alfa"), L["Search"] },
		-- 1.3.6: busca cuando dejas de teclear (BUSCAR_ESPERA), no en cada letra:
		-- con la primera letra se pintaban cientos de filas y, sin resultados,
		-- las sugerencias recorrían todo en cada tecla. Borrar es al momento.
		onSearch = function(text)
			text = text or ""
			-- (Lo último que hay en la caja manda, aunque sea lo ya buscado: así una
			-- letra escrita y borrada enseguida no deja una búsqueda vieja en espera.)
			pendienteBusqueda = text
			if text == query then return end
			if text == "" then return O.SetQuery(text) end
			B.Despues(BUSCAR_ESPERA, function()
				if pendienteBusqueda ~= text or text == query then return end
				O.SetQuery(text)
			end)
		end,
	})
	O.frame = win
	-- Alfa 1.4.0 (60): Enter en el buscador va directo al mejor ajuste.
	if win.Search and win.Search.HookScript then
		win.Search:HookScript("OnEnterPressed", function(self)
			local q = self.GetText and self:GetText() or ""
			if type(q) == "string" and #q >= 2 then O.IrAlMejor(q) end
		end)
	end
	-- Alfa 1.4.0 (58): la X dice la tecla que abre y cierra esta ventana.
	if win.Close then win.Close.psTecla = "ALFA_OPTIONS" end
	-- 1.5.0 (U25): Tab / Mayús+Tab y Espacio con el ratón sobre la ventana (Kit/Ventanas.lua).
	if K.Teclado then K.Teclado(win) end
	-- A gamepad moves through the page (UI/Gamepad.lua); LB / RB step the tabs.
	local G = Motor.Mando()
	-- 1.5.0: el menú del Kit también se lleva con el mando (P.AlCrearMenu, Kit/Piezas.lua).
	if G and G.Register and P.AlCrearMenu and not O.psMenuMando then
		O.psMenuMando = true
		P.AlCrearMenu(function(m, spec) G.Register(m, spec) end)
	end
	if G and G.Register then
		G.Register(win, {
			initial = function(rows)
				for i, w in ipairs(rows) do if G.Within(w, win.Body) then return i end end
			end,
			prevTab = function() O.StepTab(-1) end,
			nextTab = function() O.StepTab(1) end,
		})
	end
end

-- Open the main window at page `section` (its key; an old key or alias
-- reaches the page that holds it). Without one it opens on Hoy.
local function mostrarVentana(section)
	if not win then build() end
	local U = Motor.UI()
	local hub = U and U.Picker and U.Picker.frame
	if hub and hub:IsShown() then
		if not win:IsShown() and U.Picker.TakePlace then U.Picker.TakePlace(win, hub) end
		hub:Hide()
	end
	win:Show()
	-- 1.3.2: sin página pedida, la última que viste en esta sesión.
	-- 1.4.3 (UX-A2): tras /reload, la que viste la última vez con este personaje.
	if not section and not O.ultimaVista then
		local u = Pr.estadoVentana(false)
		if type(u) == "table" and type(u.optionsPage) == "string" then O.ultimaVista = u.optionsPage end
	end
	local last = not section and O.ultimaVista and pageByKey(O.ultimaVista)
	if last and not listed(last) then last = nil end
	O.Select(section or (last and last.key) or defaultPage().key)
end

---------------------------------------------------------------------------
-- 1.3.2: el menú de Alfa, uno solo para el clic derecho del ícono del
-- minimapa, la lista de addons y el botón Alfa del menú Esc. Trae las mismas
-- secciones de la ventana (nombre, ícono y orden) y respeta Sencillo/Completo
-- (listed). Una sección de varias páginas abre su lista en el mismo menú,
-- con «‹ Volver» arriba; abajo, unas acciones rápidas.
---------------------------------------------------------------------------

-- Por el mismo mensaje que el clic del ícono: la puerta de Alfa_Nucleo manda
-- a la configuración a quien todavía no la termina.
local function abrirPagina(key)
	return function()
		if B.Oculto and B.Oculto() then B.Ocultar(false) end
		B.Emitir("SHOW_OPTIONS", key)
	end
end

-- Una fila que abre algo cierra antes el menú Esc del juego (si el menú se
-- abrió desde su botón Alfa); las que solo cambian de lista, no.
function O.SalirDelEsc(items)
	for _, it in ipairs(items) do
		local fn = it.onClick
		if fn and not it.sub then
			it.onClick = function(...)
				local esc = _G.GameMenuFrame
				if esc and esc:IsShown() then
					if HideUIPanel then HideUIPanel(esc) else esc:Hide() end
				end
				return fn(...)
			end
		end
	end
	return items
end

local MENU_OPTS = { point = "TOPRIGHT", relPoint = "BOTTOMLEFT", x = 4, y = 4 }

local function menuSeccion(anchor, s, opts)
	local items = { { text = "‹ " .. T("Volver"), sub = true, onClick = function() O.MenuAlfa(anchor, opts, true) end }, { separator = true } }
	for _, p in ipairs(pagesOf(s.key)) do
		items[#items + 1] = { text = O.PageLabel(p), icon = p.icon or s.icon, onClick = abrirPagina(p.key) }
	end
	P.Menu(anchor, O.SalirDelEsc(items), opts)
end

-- Lo que trae el menú, en orden (también para las pruebas): una tabla de
-- filas como las de W.ShowMenu.
function O.MenuItems(anchor, opts)
	opts = opts or MENU_OPTS
	local items = {}
	local shown = win and win:IsShown()
	items[#items + 1] = { text = shown and T("Cerrar la ventana de Alfa") or T("Abrir la ventana de Alfa"), icon = "emblem",
		onClick = function()
			if shown then win:Hide() else abrirPagina(nil)() end
		end }
	items[#items + 1] = { separator = true }
	local todas = {}
	for _, s in ipairs(SECCIONES) do todas[#todas + 1] = s end
	todas[#todas + 1] = AJUSTES
	for _, s in ipairs(todas) do
		local pages = pagesOf(s.key)
		if #pages == 1 then
			items[#items + 1] = { text = T(s.label), icon = s.icon, seccion = s.key, onClick = abrirPagina(pages[1].key) }
		elseif #pages > 1 then
			items[#items + 1] = { text = T(s.label) .. "  ›", icon = s.icon, seccion = s.key, sub = true,
				onClick = function() menuSeccion(anchor, s, opts) end }
		end
	end
	items[#items + 1] = { separator = true }
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) == "table" and type(Lya.Guia) == "function" then
		items[#items + 1] = { text = T("Pregúntale a Lya"), icon = "ic-info", onClick = function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			Lya.Guia()
		end }
	end
	-- 1.3.9: «Cerrar mis misiones» con su resumen antes de salir (Alfa_Rutas/CerrarTodo.lua).
	local Ruta = rawget(_G, "AlfaRuta")
	if type(Ruta) == "table" and type(Ruta.CerrarTodo) == "function" and type(Ruta.TextoCerrar) == "function" then
		items[#items + 1] = { text = Ruta.TextoCerrar(), icon = "ic-misiones", onClick = function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			Ruta.CerrarTodo("menu")
		end }
	end
	-- 1.3.7: «Avisos» (la campanita, Alfa_Nucleo/Momentos.lua), con cuántos no viste.
	local Nu = rawget(_G, "AlfaNucleo")
	local menuAvisos = type(Nu) == "table" and (Nu.MenuAvisos or Nu.MenuPerdidos) or nil
	local perdi = type(menuAvisos) == "function" and menuAvisos() or nil
	if type(perdi) == "table" then items[#items + 1] = perdi end
	-- 1.4.7 (U27): la calma (/alfa calma, Alfa_Nucleo/Momentos.lua) a un clic:
	-- «30 min de calma», o «Quitar la calma» si ya la tienes. Con el /dnd del
	-- juego no sale nada: esa calma se quita en el chat, no aquí.
	if type(Nu) == "table" and type(Nu.Calma) == "function" and type(Nu.EnCalma) == "function" then
		local enCalma, modo = Nu.EnCalma()
		if enCalma and modo ~= "dnd" then
			items[#items + 1] = { text = T("Quitar la calma"), icon = "ic-aviso", onClick = function() Nu.Calma("no") end }
		elseif not enCalma then
			items[#items + 1] = { text = T("30 min de calma"), icon = "ic-aviso", onClick = function() Nu.Calma("30") end }
		end
	end
	-- 1.3.7: «Lo que sigues» ya es la sección Planes (arriba, con las demás).
	local Acomodar = rawget(_G, "AlfaAcomodar")
	if type(Acomodar) == "table" and type(Acomodar.Abrir) == "function" then
		items[#items + 1] = { text = T("Acomodar la pantalla"), icon = "compact", onClick = function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			Acomodar.Abrir()
		end }
	end
	-- 1.3.8: Alfa en tu segundo monitor (Alfa_Bienvenida/Escritorio.lua).
	local Escritorio = rawget(_G, "AlfaEscritorio")
	if type(Escritorio) == "table" and type(Escritorio.Abrir) == "function" then
		local puesto = type(Escritorio.Activo) == "function" and Escritorio.Activo() or nil
		items[#items + 1] = { text = T("Dos pantallas"), icon = "window", checked = puesto or nil, onClick = function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			Escritorio.Abrir()
		end }
		-- 1.4.0: «Reparar mi pantalla», solo si usaste Dos pantallas.
		if type(Escritorio.OfrecerReparar) == "function" and Escritorio.OfrecerReparar() and type(Escritorio.Reparar) == "function" then
			items[#items + 1] = { text = T("Reparar mi pantalla"), icon = "window", onClick = function() Escritorio.Reparar() end }
		end
	end
	items[#items + 1] = { text = T("Ventana de guía"), icon = "window", checked = B.GuiaVisible and B.GuiaVisible() or nil,
		onClick = function() B.Emitir("TOGGLE_FRAME") end }
	-- 1.3.7: el medidor de daño (Alfa_Combate), a la vista o fuera.
	local Combate = rawget(_G, "AlfaCombate")
	if type(Combate) == "table" and type(Combate.AlternarMedidor) == "function" then
		items[#items + 1] = { text = T("Medidor de daño"), icon = "window",
			checked = (type(Combate.MedidorAbierto) == "function" and Combate.MedidorAbierto()) or nil,
			onClick = function()
				if B.Oculto and B.Oculto() then B.Ocultar(false) end
				Combate.AlternarMedidor()
			end }
	end
	local Nav = Motor.Nav()
	if Nav and Nav.ToggleArrow then
		items[#items + 1] = { text = B.Ajuste("nav.arrow") and T("Ocultar la flecha") or T("Mostrar la flecha"), icon = "dart", onClick = Nav.ToggleArrow }
	end
	-- 1.3.6: «Esconder todo Alfa» (no solo cerrar la ventana) y, al hacerlo,
	-- cómo volver: quien lo usaba para cerrar la ventana se quedaba sin Alfa.
	items[#items + 1] = { text = (B.Oculto and B.Oculto()) and T("Mostrar Alfa") or T("Esconder todo Alfa"), icon = "emblem",
		onClick = function()
			local estaba = B.Oculto and B.Oculto()
			B.Ocultar(not B.Oculto())
			if not estaba and B.Escribir then B.Escribir(T("Alfa quedó escondido. Para volver: clic en el lobo del minimapa o escribe /alfa.")) end
		end }
	-- 1.3.8: el modo Zen (Alfa_Bienvenida/Zen.lua): todo Alfa fuera menos la flecha.
	local Zen = rawget(_G, "AlfaZen")
	if type(Zen) == "table" and type(Zen.Alternar) == "function" and type(Zen.TextoMenu) == "function" then
		items[#items + 1] = { text = Zen.TextoMenu(), icon = "dart", checked = Zen.Activo() or nil, onClick = function() Zen.Alternar() end }
	end
	items[#items + 1] = { text = T("Reportar un problema"), icon = "bug", onClick = function()
		if B.Oculto and B.Oculto() then B.Ocultar(false) end
		B.Emitir("SHOW_REPORT")
	end }
	return items
end

-- Abre el menú junto a `anchor` (o lo cierra si ya está abierto ahí).
-- volver: viene de «‹ Volver» y se abre aunque el menú esté a la vista.
function O.MenuAlfa(anchor, opts, volver)
	if not (P.Menu and anchor) then return end
	if not volver and P.MenuAbierto(anchor) then return P.CerrarMenu() end
	opts = opts or MENU_OPTS
	return P.Menu(anchor, O.SalirDelEsc(O.MenuItems(anchor, opts)), opts)
end

-- A new font measures every label, value and description anew: the
-- sections, the pills and the page on screen are laid out again.
-- (Al entrar: las piezas son del Kit, que carga después del motor.)
B.AlConectar(function() P.AlCambiarLetra(function()
	if not (win and win:IsShown()) then return end
	if query ~= "" then
		renderSearch()
		return
	end
	O.RefreshNav()
	local view = O.view
	if view and view:IsShown() and view.Refresh then
		local h = view.Refresh()
		view:SetHeight(h)
		Ar.Cuerpo(win, h)
	end
end) end)

-- Late pages (a module's) and their dots show in the sections at once.
B.Escuchar("ALFA_MODULO", function() if win and win:IsShown() then renderNav() end end)
-- 1.3.7: la cuenta de la campanita sigue a la lista de avisos.
B.Escuchar("ALFA_AVISOS", function() if win and win:IsShown() then renderNav() end end)
-- 1.3.7: y el número de Planes («10/12») a las pestañas de guías.
B.Escuchar("TABS_CHANGED", function() if win and win:IsShown() then renderNav() end end)

-- What a page holds (tests): { custom = bool, tabs = { { name, keys = { key = true } } } },
-- or nil if there is no such page (an alias counts). 1.2.0.
function O.Estructura(key)
	local p = pageByKey(key)
	if not p then return nil end
	local out = { key = p.key, custom = p.custom ~= nil, tabs = {} }
	for _, t in ipairs(shownTabs(p)) do
		local keys = {}
		for _, s in ipairs(t.sections) do
			for _, c in ipairs(s.controls) do if c.key then keys[c.key] = true end end
		end
		out.tabs[#out.tabs + 1] = { name = t.name, keys = keys }
	end
	return out
end

-- 1.3.8: un ajuste por su clave, para «Lo más usado» (Alfa_Bienvenida/Usados.lua):
-- -> { kind, key, label, help, choices = { { value, text } }, min, max, step, format,
--      page = clave de la página, pageLabel, tab } | nil (sin página a la vista).
function O.ControlDe(key)
	if type(key) ~= "string" then return nil end
	for _, p in ipairs(pageList) do
		if pageShown(p) and not OCULTAS[p.key] then
			for _, t in ipairs(shownTabs(p)) do
				for _, s in ipairs(t.sections or {}) do
					for _, c in ipairs(s.controls or {}) do
						if c.key == key and available(c) then
							return { kind = c.kind, key = c.key, label = labelOf(c), help = helpOf(c),
								choices = (c.kind == "dropdown") and choicesOf(c) or nil,
								min = c.min, max = c.max, step = c.step, format = c.format,
								page = p.key, pageLabel = O.PageLabel(p), tab = t.name }
						end
					end
				end
			end
		end
	end
	return nil
end

-- The pages the Ajustes section lists, by key, in order (tests). 1.2.0.
function O.PaginasDeAjustes()
	local out = {}
	for _, p in ipairs(pagesOf(AJUSTES.key)) do out[#out + 1] = p.key end
	return out
end

-- The views of a page that has been drawn (Alfa_Nucleo: N.Repintar). 1.1.9.
function O.Views(key)
	local p = pageByKey(key)
	local out = {}
	for _, view in pairs(p and p.views or {}) do out[#out + 1] = view end
	return out
end

-- The widgets on a page tab (tests and preview): key -> widget.
function O.Controls(key, tabName)
	local p = pageByKey(key)
	local out = {}
	if not p or not p.views then return out end
	for name, view in pairs(p.views) do
		if not tabName or name == tabName then
			for c, w in pairs(view.cache) do
				if c.key then out[c.key] = w else out[labelOf(c)] = w end
			end
		end
	end
	return out
end

-- The pages and tabs the sidebar and tab row show, in order.
function O.Pages()
	local out = {}
	for _, p in ipairs(pageList) do
		if pageShown(p) then
			local tabs = {}
			for j, t in ipairs(shownTabs(p)) do tabs[j] = t.name end
			out[#out + 1] = { name = p.name, key = p.key, builtin = p.builtin and true or false, tabs = tabs, seccion = sectionOf(p) }
		end
	end
	return out
end

-- Every module's registrations, now and later.
B.AlRegistrarPagina(function(spec) add(spec, false) end)

---------------------------------------------------------------------------
-- /alfa sin nada abre o cierra la ventana principal (y trae de vuelta un
-- Alfa oculto); /alfa guia muestra u oculta la ventana de guia, como su
-- tecla. El despachador es el de la base (motor/Alfa/Base/Comandos.lua, 1.4.7):
-- aqui solo se le antepone el caso vacio, con su gancho (AlfaBase.AntesDeComando).
---------------------------------------------------------------------------
do
	Base.AntesDeComando(function(nombre)
		if nombre ~= "" then return end
		if Base.Oculto() then
			Base.Ocultar(false)
			Base.Emitir("SHOW_OPTIONS")
		else
			Base.Emitir("TOGGLE_OPTIONS")
		end
		return true
	end)
	B.Comando("guia", function(rest)
		-- Alfa 1.3.9: /alfa guia restablecer (Alfa_Rutas/Restablecer.lua).
		local sub = type(rest) == "string" and rest:match("^%s*(%S+)") or nil
		local Ruta = rawget(_G, "AlfaRuta")
		if sub and (sub:lower() == "restablecer" or sub:lower() == "reset") and type(Ruta) == "table" and type(Ruta.Restablecer) == "function" then
			Ruta.Restablecer()
			return
		end
		B.Emitir("TOGGLE_FRAME")
	end, T("Mostrar u ocultar la ventana de guía"))
end

---------------------------------------------------------------------------
-- 1.4.8: N.Ventana, la ventana principal de Alfa con nombres de Alfa. Los
-- módulos ya no piden A.UI.Options: usan N.Ventana (tools/migrar.py, VENTANA).
--   Abrir(pagina)            abre la ventana (en esa página; sin una, la última vista)
--   Cerrar() / Abierta()     la cierra / ¿está a la vista?
--   Seleccionar(pagina, pestana)   va a una página (y pestaña) con la ventana abierta
--   Buscar(texto)            -> grupos, cuantos (el buscador de ajustes)
--   PaginasDe(seccion)       las páginas de una sección (Hoy, Aventura..., Ajustes)
--   ControlDe(clave)         un ajuste por su clave (O.ControlDe)
--   Repintar()               rehace la barra de secciones y la cabecera
--   MenuAlfa(ancla, op, volver) / MenuItems(ancla, op)   el menú de Alfa
--   SeccionDe(pagina)        la sección donde vive una página
--   EtiquetaDePagina(p)      el nombre de una página para mostrar
--   Marco()                  el marco de la ventana (nil hasta abrirla la primera vez)
-- Se arma al abrirla la primera vez. N.Ventana ES la tabla de la ventana (O, la
-- misma que el motor ve como UI.Options): lo que todavía no tiene nombre de Alfa
-- (O.frame, O.Views...) se lee igual. El paquete F de la 1.4.8 la pasa al Kit
-- (docs/notas-1.4.8/base.md).
---------------------------------------------------------------------------
do
	local V = O
	function V.Abrir(pagina) return mostrarVentana(pagina) end
	function V.Cerrar() if win and win:IsShown() then win:Hide() end end
	function V.Abierta() return win ~= nil and win:IsShown() and true or false end
	function V.Marco() return win end
	function V.Seleccionar(...) return O.Select(...) end
	function V.Buscar(...) return O.Search(...) end
	function V.PaginasDe(...) return O.PagesOf(...) end
	function V.Repintar(...) return O.RefreshNav(...) end
	function V.SeccionDe(...) return O.SectionOf(...) end
	function V.EtiquetaDePagina(...) return O.PageLabel(...) end
	-- ControlDe, MenuAlfa y MenuItems ya se llaman así.
	-- 1.4.8 (F): lo que los módulos todavía leían con su nombre del motor.
	function V.Pagina() return O.page end                  -- (era O.page) la página a la vista
	function V.Vista() return O.view end                   -- (era O.view) su vista
	function V.UltimaVista() return O.ultimaVista end      -- la clave de la última página vista
	function V.Resultados() return O.results end           -- (era O.results) lo último que buscó
	function V.PonerBusqueda(...) return O.SetQuery(...) end
	function V.BuscarPaginas(...) return O.SearchPages(...) end
	function V.SeleccionarSeccion(...) return O.SelectSection(...) end
	function V.Vistas(...) return O.Views(...) end
	function V.Filas(...) return O.Rows(...) end
	function V.Paginas(...) return O.Pages(...) end
	function V.Controles(...) return O.Controls(...) end
	function V.RestablecerPagina(...) return O.ResetPage(...) end
	function V.PestanaSiguiente(...) return O.StepTab(...) end
	B.Ventana = V
	B.Publicar("Ventana")
end

---------------------------------------------------------------------------
-- 1.5.0 (U10): el control de verdad con el que empieza la página a la vista
-- (para «Enséñame», Alfa_Bienvenida/PrimeraVez.lua): el primero en orden de
-- lectura de los que se pueden tocar y se ven dentro del cuerpo (sin bajar).
--   O.ControlPrincipal() -> marco, titulo | nil
---------------------------------------------------------------------------
do
	local function textoDe(f)
		for _, campo in ipairs({ "Texto", "Text", "Label", "Titulo", "Title" }) do
			local fs = rawget(f, campo)
			if type(fs) == "table" and fs.GetText then
				local t = fs:GetText()
				if type(t) == "string" and t ~= "" and not (issecretvalue and issecretvalue(t)) then return t end
			end
		end
	end
	-- El nombre de lo que se señala: el de su fila (del Kit o de un ajuste), o su texto.
	local function tituloDe(b)
		local f = b
		for _ = 1, 5 do
			if not f then break end
			local d = rawget(f, "alfaDatos")
			if type(d) == "table" and type(d.titulo) == "string" and d.titulo ~= "" then return d.titulo end
			local c = rawget(f, "psControl")
			if type(c) == "table" then
				local ok, n = pcall(labelOf, c)
				if ok and type(n) == "string" and n ~= "" then return n end
			end
			f = f.GetParent and f:GetParent() or nil
		end
		return textoDe(b)
	end
	function O.ControlPrincipal()
		local view = O.view
		if not (win and win:IsShown() and view and view:IsShown() and K.Enfocables) then return nil end
		local caja = win.Scroll or win.Body
		local sl, sb, sw, sh = caja:GetRect()
		for _, b in ipairs(K.Enfocables(view)) do
			local l, bb, w, h = b:GetRect()
			if l and sl and bb >= sb - 1 and bb + h <= sb + sh + 1 and l >= sl - 1 and l + w <= sl + sw + 1 then
				return b, tituloDe(b)
			end
		end
		return nil
	end
end

---------------------------------------------------------------------------
-- 1.5.0 (U18): una sola escala para todas las ventanas de Alfa, si quieres.
-- Con nucleo.escalaJunta, la escala de esta ventana (ui.menuScale, 70-140 %)
-- y la de las demás (nucleo.escalaVentanas, 80-130 %, Kit/Estilos.lua) van
-- juntas: mover una mueve la otra (cada una dentro de su tope). Al prenderlo,
-- esta toma la de las demás. Apagado de fábrica: nadie ve un cambio.
--   O.EscalaJunta() -> bool
---------------------------------------------------------------------------
do
	B.Fabrica("nucleo", { escalaJunta = false })
	local ajustando = false
	local function acotar(v, lo, hi)
		v = tonumber(v) or 1
		return math.floor(max(lo, min(hi, v)) * 100 + 0.5) / 100
	end
	function O.EscalaJunta() return B.Ajuste("nucleo.escalaJunta") == true end
	local function poner(ruta, v)
		if ajustando then return end
		ajustando = true
		pcall(B.PonerAjuste, ruta, v)
		ajustando = false
	end
	B.Escuchar("SETTING_CHANGED", function(ruta)
		if ajustando or not O.EscalaJunta() then return end
		if ruta == "nucleo.escalaVentanas" then
			local v = acotar(B.Ajuste("nucleo.escalaVentanas"), 0.7, 1.4)
			if math.abs((tonumber(B.Ajuste("ui.menuScale")) or 1) - v) > 0.001 then poner("ui.menuScale", v) end
		elseif ruta == "ui.menuScale" then
			local v = acotar(B.Ajuste("ui.menuScale"), 0.8, 1.3)
			if math.abs((tonumber(B.Ajuste("nucleo.escalaVentanas")) or 1) - v) > 0.001 then poner("nucleo.escalaVentanas", v) end
		elseif ruta == "nucleo.escalaJunta" then
			poner("ui.menuScale", acotar(B.Ajuste("nucleo.escalaVentanas"), 0.7, 1.4))
		end
	end)
end

---------------------------------------------------------------------------
-- 1.5.0 (U37): «Lo que cambiaste», en Ajustes. Todos los ajustes que no están
-- como venían, juntos por página, para cambiarlos ahí mismo (cada fila con su
-- punto y su cuadrito de restablecer) o volverlos todos a como venían con un
-- clic (con aviso antes, y «Deshacer» después). Las filas del Kit de las
-- páginas propias salen con su «Ver» (te lleva a la fila). No cuentan lo que
-- se guarda aparte al restablecer (GUARDAR_AL_RESTABLECER: la escala).
--   O.Cambiados() -> grupos { { name, controls } }, claves { clave, ... }
--   O.VolverComoVenia() -> cuántos ajustes volvieron (false en combate)
---------------------------------------------------------------------------
do
	local function cambiado(clave)
		return type(clave) == "string" and not GUARDAR_AL_RESTABLECER[clave] and P.Cambiado(clave) and true or false
	end

	function O.Cambiados()
		local grupos, claves, vistas = {}, {}, {}
		for _, p in ipairs(pageList) do
			if p.key ~= "cambios" then
				for _, t in ipairs(p.tabs) do
					local lista
					local function mirar(c, clave)
						if clave and not vistas[clave] and cambiado(clave) and available(c) then
							vistas[clave] = true
							claves[#claves + 1] = clave
							lista = lista or {}
							lista[#lista + 1] = c
						end
					end
					for _, s in ipairs(t.sections) do
						for _, c in ipairs(s.controls) do mirar(c, c.key) end
					end
					if t.name == "" and p.custom and filasKit[p] then
						for _, c in ipairs(filasKit[p]) do mirar(c, c.psClave) end
					end
					if lista then
						local nombre = O.PageLabel(p)
						grupos[#grupos + 1] = { name = t.name ~= "" and (nombre .. "  \194\183  " .. T(t.name)) or nombre, controls = lista }
					end
				end
			end
		end
		return grupos, claves
	end

	function O.VolverComoVenia()
		if InCombatLockdown and InCombatLockdown() then
			if B.Escribir then B.Escribir(T("Restablecer espera a que termine el combate.")) end
			return false
		end
		local _, claves = O.Cambiados()
		for _, clave in ipairs(claves) do B.PonerAjuste(clave, nil) end
		return #claves
	end

	local function construir(view)
		local intro = texto(view, "note", "textDim")
		intro:SetWordWrap(true)
		intro:SetJustifyH("LEFT")
		intro:SetText(T("Los ajustes que ya no están como venían. Cámbialos aquí mismo, o vuélvelos todos a como venían."))
		local vacio = texto(view, "body", "textMuted")
		vacio:SetWordWrap(true)
		vacio:SetJustifyH("LEFT")
		vacio:SetText(T("Todo está como venía: no has cambiado ningún ajuste."))
		local boton
		boton = P.Boton(view, T("Volver a como venía"), function()
			local _, claves = O.Cambiados()
			if #claves == 0 then return end
			P.Modal({ title = T("¿Volver todo a como venía?"), icon = "reset", danger = true, action = T("Volver a como venía"),
				text = string.format(#claves == 1 and T("%d ajuste vuelve a como venía. Si te arrepientes, «Deshacer» lo regresa.")
					or T("%d ajustes vuelven a como venían. Si te arrepientes, «Deshacer» los regresa."), #claves),
				onAccept = function()
					O.VolverComoVenia()
					if view:IsShown() and view.Refresh then
						local h = view.Refresh()
						view:SetHeight(h)
						if win and O.view == view then Ar.Cuerpo(win, h) end
					end
				end })
		end, { icon = "reset" })
		view.Refresh = function()
			local width = win.BodyWidth
			local y = 16
			intro:SetWidth(width)
			intro:ClearAllPoints()
			intro:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			y = y + intro:GetStringHeight() + 12
			local grupos, claves = O.Cambiados()
			boton:ClearAllPoints()
			boton:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			boton:SetShown(#claves > 0)
			vacio:SetShown(#claves == 0)
			if #claves == 0 then
				layoutSections(view, {}, y)
				vacio:SetWidth(width)
				vacio:ClearAllPoints()
				vacio:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
				return y + vacio:GetStringHeight() + 32
			end
			y = y + boton:GetHeight() + 20
			y = layoutSections(view, grupos, y)
			return y + 24
		end
		-- (La lista se arma al abrir la página: una fila que vuelves a como venía
		-- aquí mismo se queda hasta la próxima vez, con su punto apagado, para no
		-- moverse bajo el ratón.)
		-- Las filas del Kit de las páginas que no abriste: se arman y la lista se rehace.
		view:HookScript("OnShow", function()
			prepararFilas(function()
				if view:IsShown() and view.Refresh then
					local h = view.Refresh()
					view:SetHeight(h)
					if win and O.view == view then Ar.Cuerpo(win, h) end
				end
			end)
		end)
	end

	add({ page = "Lo que cambiaste", key = "cambios", icon = "reset", order = 99,
		subtitle = "Los ajustes que ya no están como venían, juntos, y volver a como venía con un clic.", custom = construir }, true)
end

---------------------------------------------------------------------------
-- Blizzard Settings: a "Polestar" entry under AddOns that opens our window.
---------------------------------------------------------------------------

local function registerSettingsCategory()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
	local canvas = CreateFrame("Frame")
	canvas:Hide()
	-- The About lockup at 48: the emblem's ink on the canvas's 16 edge, the
	-- wordmark (1:1) and the tagline centred on it, then the pitch.
	local emblem = textura(canvas, "ARTWORK", "emblem", "accent")
	emblem:SetSize(48, 48)
	emblem:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16 - 7, -16)
	local word = texto(canvas, "hero", "text")
	word:SetText("A L F A")
	word:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66, -16)
	local tag = texto(canvas, "note", "textDim")
	tag:SetText(L["A community project"])
	tag:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66, -48)
	local stage = P.Chip(canvas)
	stage:SetPoint("LEFT", tag, "RIGHT", 8, 0)
	Ar.PonerEtapa(stage)
	local sub = texto(canvas, "note", "textDim")
	sub:SetText(L["Leveling guides for World of Warcraft: Forever."])
	sub:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16, -80)
	local open = P.Boton(canvas, L["Open Alfa settings"], function()
		-- Closing the game's Settings panel is protected in combat: from addon
		-- code it would fail and blame Polestar. Leave it open then, and with
		-- the gamepad interface, whose focus a panel closed from addon code
		-- leaves blocked (ns.GamepadUI): B closes it.
		local panel = SettingsPanel
		if panel and panel.IsShown and panel:IsShown() and HideUIPanel then
			if B.MandoActivo() then
				B.Escribir(L["Close the game menu to see Alfa's settings."])
			elseif InCombatLockdown and InCombatLockdown() then
				B.Escribir(L["Close the game menu to see Alfa's settings (it cannot be closed for you in combat)."])
			else
				HideUIPanel(panel)
			end
		end
		mostrarVentana()
	end, { primary = true })
	open:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
	local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Alfa")
	if ok and category then
		pcall(Settings.RegisterAddOnCategory, category)
		O.categoria = category
		local U = Motor.UI()
		if U then U.settingsCategory = category end -- (compatibilidad: el motor la lee ahí)
	end
end

-- 1.4.8: al entrar (la tarjeta se dibuja con el Kit, que carga después del motor).
B.AlConectar(registerSettingsCategory)

---------------------------------------------------------------------------
-- 1.5.0: abrir y cerrar la ventana por los mensajes de siempre (SHOW_OPTIONS,
-- TOGGLE_OPTIONS). Mientras el motor está, él los atiende con lo que se le
-- publica abajo (UI.ShowOptions); sin él, la ventana los escucha sola.
-- COMPATIBILIDAD CON EL MOTOR: la ventana guía, el selector de guías y la
-- página de Polestar la piden como UI.Options / UI.ShowOptions (se va con él).
---------------------------------------------------------------------------
do
	local U = Motor.UI()
	if U then
		U.Options = O
		U.ShowOptions = mostrarVentana
	else
		B.Escuchar("SHOW_OPTIONS", function(pagina) mostrarVentana(pagina) end)
		B.Escuchar("TOGGLE_OPTIONS", function()
			if win and win:IsShown() then win:Hide() else mostrarVentana() end
		end)
	end
end
