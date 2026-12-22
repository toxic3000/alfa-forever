-- La ventana principal de Alfa (docs/INTERFAZ.md). Basada en la ventana de
-- opciones de Polestar (GPL-3.0, The Polestar authors); reescrita por toxic3000 /
-- La Jauria. Arriba, en el armazon W.Shell({ top = true }): el lobo, ALFA, tu
-- personaje con su barra de experiencia y el buscador de ajustes; debajo, las
-- secciones (SECCIONES) y Ajustes;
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
local floor, max, min, ipairs, pairs, type = math.floor, math.max, math.min, ipairs, pairs, type

-- Las medidas del armazón (Ar.MEDIDAS): se leen al usarlas.
local SH = setmetatable({}, { __index = function(_, k) local m = Ar.MEDIDAS return m and m[k] end })
local GAP = 24 -- between the two columns of About's tiles
-- Los textos nuevos de la interfaz: claves en espanol (Interfaz/Textos.lua).
local T = B.T

local O = {}

-- Ayudantes propios de la ventana (en una tabla: el archivo llega al tope de 200 locales).
-- 1.5.0 (oleada 3): sin nada del motor viejo. La guía es la de Alfa (AlfaGuia),
-- el mando lo pone quien lo maneje (AlfaBase.Mando, si existe) y los textos
-- son claves en español (Interfaz/TextosAjustes.lua).
local Pr = {}

-- El motor de guías propio (src/Alfa_Rutas/Motor.lua, AlfaGuia).
function Pr.alfaGuia()
	local AG = rawget(_G, "AlfaGuia")
	return type(AG) == "table" and AG or nil
end
-- -> { titulo } de la guía que sigues, o nil.
function Pr.guiaActual()
	local AG = Pr.alfaGuia()
	if not (AG and type(AG.Actual) == "function") then return nil end
	local ok, g = pcall(AG.Actual)
	if ok and type(g) == "table" then return { titulo = g.titulo or g.id } end
	return nil
end
function Pr.puedeReiniciarGuia()
	local AG = Pr.alfaGuia()
	return AG ~= nil and type(AG.Reiniciar) == "function"
end
function Pr.reiniciarGuia()
	local AG = Pr.alfaGuia()
	if AG and type(AG.Reiniciar) == "function" then B.Intentar("ventana.guiaReiniciar", AG.Reiniciar) end
end
-- El mando (navegar la ventana con él y sus filas de tecla): lo da quien lo
-- maneje (N.Mando, Alfa_Nucleo/Mando.lua: Register, Within, Collect...); sin él, nada.
function Pr.mando()
	local G = B.Mando
	if type(G) ~= "table" then
		local Nu = rawget(_G, "AlfaNucleo")
		G = type(Nu) == "table" and rawget(Nu, "Mando") or nil -- (Alfa_Nucleo/Mando.lua, N.Mando)
	end
	return type(G) == "table" and G or nil
end
-- La flecha a la vista o fuera (el menú de Alfa): el ajuste nav.arrow.
function Pr.alternarFlecha()
	local ahora = B.Ajuste("nav.arrow") ~= false
	B.PonerAjuste("nav.arrow", not ahora)
	if ahora and B.Escribir then B.Escribir(T("La flecha quedó oculta. La vuelves a ver desde el menú de Alfa.")) end
end

-- Una fila de tecla ({ kind = "binding", action, label, help }): la del mando
-- si la trae; si no, la del Kit (clic y pulsa la tecla; clic derecho la quita).
function Pr.filaTecla(parent, c)
	local G = Pr.mando()
	if G and G.BindingRow then return G.BindingRow(parent, c) end
	local etiqueta = type(c.label) == "function" and c.label() or c.label
	local fila = P.FilaInfo(parent, T(etiqueta or ""), T(c.help))
	local boton = K.Atajo(fila, { accion = c.action, titulo = T(etiqueta or "") })
	boton:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	fila.Value:Hide()
	fila.psSpan = function() return 12 + math.ceil(boton:GetWidth()) + 10 end
	fila.Button = boton
	return fila
end

-- 1.5.0 (oleada 3): los nombres de páginas, pestañas y secciones de antes.
-- Existe para los registros viejos: un módulo que todavía registra con el
-- nombre en inglés del motor («Quests», «Faster questing»...) llega a la
-- misma pestaña que el nombre propio (add() lo traduce aquí).
Pr.NOMBRES_VIEJOS = {
	["Guide"] = "Guía", ["Appearance"] = "Apariencia", ["Map"] = "Mapa", ["Questing"] = "Misiones",
	["Discovery"] = "Descubrir", ["Quality of Life"] = "Calidad de vida", ["About"] = "Acerca de",
	["Integrations"] = "Otros addons", ["Window"] = "Ventana", ["Arrow & routes"] = "Flecha y rutas",
	["Automation"] = "Automático", ["Colour & type"] = "Color y letra", ["Windows"] = "Ventanas",
	["Arrow"] = "Flecha", ["Guide & quests"] = "Guía y misiones", ["Rares & travel"] = "Raros y viajes",
	["Zones"] = "Zonas", ["Quests"] = "Misiones", ["Rewards & gear"] = "Recompensas y equipo",
	["Buttons"] = "Botones", ["Lookup"] = "Buscar", ["Dungeons"] = "Mazmorras", ["Rares"] = "Raros",
	["Characters"] = "Personajes", ["Travel"] = "Viajes", ["Social"] = "Social", ["Vendors"] = "Mercaderes",
	["Trackers"] = "Contadores", ["What it shows"] = "Lo que muestra", ["Dynamic Questing"] = "Mientras estás aquí",
	["Combat"] = "Combate", ["Dungeons and battlegrounds"] = "Mazmorras y campos de batalla",
	["Show and hide"] = "Mostrar y ocultar", ["Position"] = "Lugar", ["Routes"] = "Rutas",
	["Other waypoints"] = "Otros puntos", ["Along the route"] = "Por el camino", ["Guides"] = "Guías",
	["Accent"] = "Acento", ["Background"] = "Fondo", ["Type & motion"] = "Letra y movimiento",
	["Frame"] = "Marco", ["Menus"] = "Menús", ["Colours"] = "Colores", ["Map icons"] = "Íconos del mapa",
	["Quest markers"] = "Marcas de misiones", ["Rares and treasures"] = "Raros y tesoros",
	["Dungeons and travel"] = "Mazmorras y viajes", ["NPC services"] = "Servicios de los PNJ",
	["Coordinates"] = "Coordenadas", ["Faster questing"] = "Misiones más rápidas", ["Quest database"] = "Datos de misiones",
	["Tooltips and quest log"] = "Globos y registro de misiones", ["Quest rewards"] = "Recompensas de misiones",
	["Loot and merchants"] = "Botín y comerciantes", ["Gear advice"] = "Consejos de equipo", ["Comparison"] = "Comparar",
	["Talents"] = "Talentos", ["Talent plan"] = "Plan de talentos", ["Action buttons"] = "Botones de acción",
	["How to get anything"] = "Cómo conseguir cualquier cosa", ["Dungeons in leveling guides"] = "Mazmorras en las guías de nivel",
	["When a rare shows up"] = "Cuando aparece un raro", ["How rares are noticed"] = "Cómo se notan los raros",
	["History"] = "Historial", ["Flight masters"] = "Maestros de vuelo", ["Hearthstone"] = "Piedra de hogar",
	["Flight timer"] = "Reloj de vuelo", ["Nearby services"] = "Servicios cercanos", ["Death"] = "Al morir",
	["Requests"] = "Peticiones", ["Blocking"] = "Bloquear", ["Merchants"] = "Vendedores", ["Restock"] = "Reponer",
	["Bags"] = "Bolsas", ["Trainers"] = "Instructores", ["Experience"] = "Experiencia", ["Instances"] = "Instancias",
	["Instance limits"] = "Límite de instancias", ["Minimap"] = "Minimapa",
}
Pr.DE_LA_PAGINA = { subtitle = "algo", seccion = "texto", label = "texto", custom = "algo",
	restablecer = "tabla", dot = "algo", empty = "algo" }
-- Un nombre de página, pestaña o sección como lo muestra la ventana: el viejo
-- en inglés y su clave en español dan el mismo; lo demás, tal cual.
function Pr.nombre(s)
	if type(s) ~= "string" or s == "" then return s end
	local es = Pr.NOMBRES_VIEJOS[s]
	if es then return T(es) end
	return T(s)
end
O.Nombre = Pr.nombre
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

-- Un valor de 0 a 1 como porcentaje redondeado: 0.94 -> "94%".
local function redondo(x) return x < 0 and math.ceil(x - 0.5) or floor(x + 0.5) end
local function percent(v) return redondo(v * 100) .. "%" end
-- Con su signo: "+20%", "0%", "-35%".
function O.Signed(v)
	local n = redondo(v * 100)
	return string.format("%s%d%%", n > 0 and "+" or "", n)
end

-- El nombre del esquema de color que se usa (o su clave, si no tiene).
function O.SchemeLabel()
	local actual = Pi.Esquema()
	local nombre
	for _, e in ipairs(Pi.Esquemas()) do
		if not nombre and e.value == actual then nombre = e.text end
	end
	return nombre or actual
end

-- La clave estable de una página: su nombre en minúsculas, solo letras y números.
local function keyOf(nombre) return (string.gsub(string.lower(nombre), "[^%w]+", "")) end

---------------------------------------------------------------------------
-- The page model: page -> tabs -> sections -> controls
---------------------------------------------------------------------------

-- The page that closes the list whatever registers after it: About.
local TAIL = { [T("Acerca de")] = 2 }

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

-- El orden de la lista: «Acerca de» al final; luego por su orden, las de la
-- ventana antes que las de un módulo en un empate, y si no, la que llegó antes.
local function vaAntes(a, b)
	local fa, fb = TAIL[a.name] or 0, TAIL[b.name] or 0
	if fa ~= fb then return fa < fb end
	if a.order ~= b.order then return a.order < b.order end
	local ca, cb = a.builtin and 1 or 0, b.builtin and 1 or 0
	if ca ~= cb then return ca > cb end
	return a.seq < b.seq
end

local function paginaConClave(clave)
	for i = 1, #pageList do
		if pageList[i].key == clave then return pageList[i] end
	end
	return nil
end

-- La página de ese nombre, o la de esa clave (Alfa 1.2.0: la misma página
-- aunque llegue con otro nombre: Comodidades absorbe a Calidad de vida, los
-- módulos agregan a Misiones); si no hay, una nueva en su lugar de la lista.
local function pageOf(name, icon, order, builtin, key)
	local p = pages[name] or (key and paginaConClave(keyOf(key))) or nil
	if p then
		pages[name] = p
		if icon and not p.builtin then p.icon = iconoDe(p.key, icon) end
		return p
	end
	seq = seq + 1
	local clave = keyOf(key or name)
	p = { name = name, key = clave, icon = iconoDe(clave, icon) or "gear", order = order or 100,
		builtin = builtin, seq = seq, tabs = {} }
	pages[name] = p
	pageList[#pageList + 1] = p
	table.sort(pageList, vaAntes)
	return p
end

-- La parte de ese nombre en una lista (una pestaña de la página, una sección
-- de la pestaña); si no está, se agrega al final con su lista vacía.
local function parteDe(lista, nombre, hijos)
	nombre = nombre or ""
	for i = 1, #lista do
		if lista[i].name == nombre then return lista[i] end
	end
	local nueva = { name = nombre }
	nueva[hijos] = {}
	lista[#lista + 1] = nueva
	return nueva
end
local function tabOf(p, name) return parteDe(p.tabs, name, "sections") end
local function sectionOf(t, name) return parteDe(t.sections, name, "controls") end

local QOL_UNIDA -- el nombre de Calidad de vida (se llena abajo)
local function add(spec, builtin)
	-- 1.5.0 (oleada 3): los nombres viejos en inglés llegan al nombre propio.
	if type(spec.page) == "string" then spec.page = Pr.nombre(spec.page) end
	if type(spec.tab) == "string" then spec.tab = Pr.nombre(spec.tab) end
	if type(spec.section) == "string" then spec.section = Pr.nombre(spec.section) end
	-- Alfa (1.2.0): Calidad de vida se une a Comodidades (docs/PLAN.md).
	if QOL_UNIDA and (spec.page == QOL_UNIDA or spec.key == "qualityoflife") then
		if spec.tab == T("Misiones") then return end -- ya están en Misiones
		spec.page, spec.key, spec.icon, spec.order, spec.subtitle = "Comodidades", "comodidades", "ic-comodidades", 70, nil
		-- Alfa (1.3.2): la pestaña «Mapa» de Comodidades es la del minimapa y las
		-- coordenadas (el mapa tiene su propia página en Ajustes).
		-- 1.5.6 (pedido del equipo 7, L6): ya no es una pestaña sino la primera sección
		-- de «Pantalla» (Comodidades baja de 7 pestañas a 6).
		if spec.tab == T("Mapa") then spec.tab, spec.section = T("Pantalla"), T("Minimapa y coordenadas") end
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
	if spec.page == T("Descubrir") and spec.tab == T("Mazmorras") and spec.controls and type(spec.section) ~= "string" then
		spec.section = T("Diario de mazmorras")
	end
	local p = pageOf(spec.page, spec.icon, spec.order, builtin, spec.key)
	-- Un módulo que llega a una página ya creada por su clave (Comodidades):
	-- su nombre es el que se ve.
	if spec.custom and not builtin and spec.page ~= p.name and not p.label then p.label = spec.page end
	-- Lo que la página toma del registro cuando lo trae: su subtítulo, su
	-- sección de la ventana (SECCIONES) y su nombre, la vista propia, el
	-- «Restablecer página» a su medida ({ texto = fn(etiquetas), fn }), el
	-- puntito y lo que dice vacía.
	for campo, como in pairs(Pr.DE_LA_PAGINA) do
		local v = spec[campo]
		if (como == "algo" and v) or (como == "texto" and type(v) == "string" and v ~= "")
			or (como == "tabla" and type(v) == "table") then
			p[campo] = v
		end
	end
	local pestana = tabOf(p, spec.tab)
	-- preview(vista) -> un marco con :Layout(ancho) -> alto, sobre las
	-- secciones de la pestaña (la vista previa de Apariencia).
	if spec.preview then pestana.preview = spec.preview end
	local lista = sectionOf(pestana, spec.section).controls
	for _, c in ipairs(spec.controls or {}) do
		c.page, c.tab, c.section = p, spec.tab, spec.section
		lista[#lista + 1] = c
	end
	-- Lo que llega tarde con la ventana abierta: la página a la vista se vuelve
	-- a armar; si es otra, solo las secciones de arriba.
	if not (win and win:IsShown()) then return end
	if current ~= p then
		if O.RefreshNav then O.RefreshNav() end
		return
	end
	for _, v in pairs(p.views or {}) do v:Hide() end
	p.views = nil
	O.Select(p.key, currentTab and currentTab.name)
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

local GUIDE, LOOK, MAP, QUESTING, DISCOVERY, QOL, ABOUT =
	T("Guía"), T("Apariencia"), T("Mapa"), T("Misiones"), T("Descubrir"), T("Calidad de vida"), T("Acerca de")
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
	-- (el panel del grupo se acomoda solo al cambiar su ajuste)
	for _, ruta in ipairs({ "ui.pos", "party.panelPos" }) do B.PonerAjuste(ruta, nil) end
	Pr.restablecerFlecha()
	if not win then return end
	win:ClearAllPoints()
	win:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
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
local function px(v) return string.format(T("%d px"), floor(v + 0.5)) end

-- A page's tabs and sections in their order, for modules to fill.
local function declare(page, key, icon, order, subtitle, tabs)
	local specs = {}
	for _, t in ipairs(tabs) do
		local pestana, secciones = t[1], t[2]
		for j = 1, #secciones do
			specs[#specs + 1] = { page = page, key = key, icon = icon, order = order, subtitle = subtitle,
				tab = pestana, section = secciones[j], controls = {} }
		end
	end
	return specs
end

-- Guide > Automation's trainer reminders, also on Quality of Life > Vendors >
-- Trainers: one setting, a fresh control per page (the registry keeps
-- per-control state).
local function trainReminder()
	return { kind = "dropdown", key = "behavior.trainReminder", label = T("Recordar al instructor"), help = T("Cuando tienes habilidades nuevas por aprender, la guía te lo dice con el instructor de tu clase más cercano."),
		search = "train, trainer, new spells, skills, abilities, level up, class trainer",
		choices = { { value = "2", label = T("Cada 2 niveles") }, { value = "1", label = T("Cada nivel") }, { value = "off", label = T("Apagado") } } }
end

local BUILTIN = {
	-- Following the guide: the window, the arrow and routes, automation.
	{ page = GUIDE, key = "guide", icon = "window", order = 10, tab = T("Ventana"), section = T("Lo que muestra"),
		subtitle = T("Tu guía en pantalla, la flecha y sus rutas, y lo que Alfa hace por ti."), controls = {
		{ kind = "toggle", key = "ui.shown", label = T("Mostrar la guía"), help = T("También con /alfa guia o con su tecla."), search = "show guide, hide guide, toggle window, open window" },
		{ kind = "toggle", key = "ui.compact", label = T("Modo compacto"), help = T("Solo la cabecera y las metas del paso de ahora. Prender «Mostrar más en el seguimiento» lo apaga."), search = "minimal, small, smaller window, simple" },
		{ kind = "toggle", key = "ui.showNotes", label = T("Notas del paso"), help = T("La nota de cada paso, bajo sus metas.") },
		{ kind = "toggle", key = "ui.newInForever", label = T("Marcar las misiones nuevas de Forever"),
			help = T("Una marquita de infinito junto al nombre de las misiones que agregó Forever: en la guía, en «Mientras estás aquí», en el buscador y al pasar el ratón por una misión."),
			search = "new in forever, infinity, new quest, forever quest, mark, badge" },
	} },
	-- Core/Engine.lua, Dynamic Questing (Own.hereBuild): quick objectives of later steps close by, in the guide
	-- window's "While you're here" panel. The setting keys keep their behavior.whileHere* names.
	{ page = GUIDE, tab = T("Ventana"), section = T("Mientras estás aquí"), controls = {
		{ kind = "toggle", key = "behavior.whileHere", label = T("Mientras estás aquí"),
			help = T("Te sugiere metas de más adelante cuando pasas cerca. Salen bajo el paso, en «Mientras estás aquí»: clic para ir; clic derecho para quitarla (quitada dos veces, no vuelve en esta zona)."),
			search = "while you're here, nearby objective, grab it now, on the way, later step, opportunistic, detour" },
	} },
	{ page = GUIDE, tab = T("Ventana"), section = T("Combate"), controls = {
		{ kind = "dropdown", key = "ui.combat", label = T("En combate"), help = T("Lo que hace la guía mientras peleas."), search = "hide in combat, fade in combat, fighting",
			choices = { { value = "show", label = T("Seguir a la vista") }, { value = "fade", label = T("Atenuar") }, { value = "hide", label = T("Ocultar") } } },
	} },
	{ page = GUIDE, tab = T("Ventana"), section = T("Mazmorras y campos de batalla"), controls = {
		{ kind = "dropdown", key = "ui.instance", label = T("En mazmorras y campos de batalla"),
			help = T("Lo que hacen la guía, sus botones y sus avisos en mazmorras, bandas, campos de batalla y arenas. «Ventana de guía» en el menú del lobo, su tecla o /alfa guia la abren ahí hasta que salgas."),
			search = "dungeon, raid, battleground, arena, instance, hide, pvp, healer",
			choices = { { value = "show", label = T("Seguir a la vista") }, { value = "hide", label = T("Ocultar") } } },
	} },
	-- Ways to show and hide Polestar without typing: UI/Launcher.lua's floating button, and the minimap
	-- button (Maps/MinimapButton.lua; also on Map and Quality of Life), next to the rules above. Hiding
	-- Polestar (Core/Init.lua) is per character: so is whether it keeps the arrow.
	{ page = GUIDE, tab = T("Ventana"), section = T("Mostrar y ocultar"), controls = {
		{ kind = "toggle", key = "ui.launcher", label = T("Botón flotante"),
			help = T("Un botón pequeño con el lobo. Clic: abre Alfa; clic derecho: el menú; arrástralo a donde quieras. Se esconde con la guía en combate y en mazmorras si ahí la ocultas."),
			search = "launcher, floating icon, floating button, show, hide, toggle, open alfa, quick" },
		{ kind = "toggle", key = "maps.minimapButton", label = T("Lobo del minimapa"),
			help = T("El lobo de Alfa en la orilla del minimapa. Clic: abre la ventana de Alfa; clic derecho: el menú; arrástralo para moverlo."),
			search = "minimap icon, minimap button, hide button, launcher" },
		{ kind = "toggle", label = T("Dejar la flecha al ocultar Alfa"),
			help = T("Al ocultar Alfa se quedan la flecha, su botón de viaje y su sonido al llegar. Solo para este personaje."),
			search = "hide alfa, hidden, arrow only, keep arrow, minimap button, hide all",
			get = function() return B.OcultoConFlecha() end, set = function(on) B.OcultarConFlecha(on) end },
	} },
	{ page = GUIDE, tab = T("Ventana"), section = T("Lugar"), controls = {
		{ kind = "toggle", key = "ui.lockHud", label = T("Fijar la flecha y los botones"),
			help = T("Que no se muevan por un arrastre sin querer la flecha, los botones de acción y los relojes de vuelo y de instancias. Con Mayús se siguen moviendo.") },
	} },
	{ page = GUIDE, tab = T("Flecha y rutas"), section = T("Flecha"), controls = {
		{ kind = "toggle", key = "nav.arrow", label = T("Mostrar la flecha"), help = T("Te señala la meta de ahora. Su aspecto y sus colores están en Apariencia › Flecha."),
			search = "arrow, waypoint, pointer, direction, compass, navigation, hud" },
		{ kind = "toggle", key = "nav.hideArrowWithGuide", label = T("Ocultar la flecha con la guía"), help = T("Si ocultas la guía, la flecha se va con ella."),
			child = true, disabled = function() return not B.Ajuste("nav.arrow") end },
		{ kind = "toggle", key = "nav.arrowEta", label = T("Tiempo para llegar"), help = T("Cuánto te falta, bajo la distancia."), search = "eta, time left, travel time" },
		-- Alfa 1.3.9: la flecha mínima (Nav/Arrow.lua).
		{ kind = "toggle", key = "nav.arrowMinimo", label = T("Flecha mínima"), help = T("Solo la flecha y la distancia: sin la meta, sin el tiempo y sin la tarjeta del camino al muelle."),
			search = "minimal arrow, compact, only distance, clean, flecha mínima, sencilla" },
		-- Alfa 1.4.0 (33): lugar, tamaño y si la escondiste, por personaje (Nav/Arrow.lua).
		{ kind = "toggle", key = "nav.flechaPorPersonaje", label = T("Flecha de cada personaje"), help = T("Cada personaje recuerda dónde pusiste la flecha, su tamaño y si la escondiste. Apagado: la misma flecha para toda la cuenta."),
			search = "per character, position, size, hidden, por personaje, lugar, tamaño, escondida" },
		-- Alfa 1.4.0 (69): la tarjeta del viaje en dos renglones (Nav/Arrow.lua).
		{ kind = "toggle", key = "nav.viajeCompacto", label = T("Tarjeta de viaje compacta"), help = T("Barcos, zepelines, vuelos y portales en dos renglones; el detalle al pasar el ratón. Se cierra con su X o con clic derecho."),
			search = "travel card, boat, zeppelin, flight, compact, small, close, tarjeta, viaje, compacta, barco, vuelo" },
		{ kind = "dropdown", key = "nav.distanceUnit", label = T("Distancias"), help = T("Cómo dicen las distancias la flecha, el mapa, los raros y la ayuda al morir."), search = "units, yards, metres, metric, distance",
			choices = { { value = "yards", label = T("Yardas (las del juego)") }, { value = "metres", label = T("Metros") } } },
		{ kind = "toggle", key = "nav.arrivalSound", label = T("Sonido al llegar"), help = T("Un tintineo suave al llegar a cada punto."), search = "sound, chime, audio, ding" },
		{ kind = "button", icon = "reset", button = T("Restablecer"), label = T("Devolver la flecha a su lugar"), help = T("Vuelve arriba al centro de la pantalla. Para moverla, arrástrala."),
			onClick = function() Pr.restablecerFlecha() end,
			needs = Pr.puedeRestablecerFlecha },
	} },
	{ page = GUIDE, tab = T("Flecha y rutas"), section = T("Rutas"), controls = {
		{ kind = "toggle", key = "nav.travel", label = T("Planear el viaje"), help = T("Vuelos, barcos y tu piedra de hogar cuando te llevan más rápido. Apagado: la flecha apunta derecho a la meta."),
			search = "flight, taxi, flight path, boat, zeppelin, hearth, hearthstone, route planning, fastest way, fps, frame rate, performance, lag, stutter, cpu, slow" },
		{ kind = "toggle", key = "nav.teleports", label = T("Teletransportes de tu clase"), help = T("La ruta puede empezar con un teletransporte que conoces (los de ciudad del mago, Claro de la Luna del druida) si es más rápido. El de ciudad pide una runa de teletransporte en tus bolsas."),
			search = "teleport, portal, mage, druid, moonglade",
			child = true, disabled = function() return not B.Ajuste("nav.travel") end },
		{ kind = "toggle", key = "nav.detourCaption", label = T("Avisar los rodeos"), help = T("Bajo un tramo a pie, te dice cuando rodea un pueblo de la otra facción. Solo lo dice: la ruta y la flecha siguen igual."),
			search = "detour, enemy town, hostile town, avoid, go round, journey",
			child = true, disabled = function() return not B.Ajuste("nav.travel") end },
		{ kind = "toggle", key = "nav.navRouting", label = T("Caminar por caminos de verdad"), help = "La flecha sigue caminos por el suelo alrededor de acantilados, agua y muros, con los mapas para caminar de Alfa. Apagado: apunta directo a cada parada.",
			search = "pathfinding, pathing, router, walking, avoid cliffs, mountains, fps, frame rate, performance, lag, stutter, cpu, slow" },
		{ kind = "toggle", key = "nav.routeLines", label = T("Líneas de ruta"), help = "El camino a la meta en el mapa del mundo y el minimapa: una línea o puntos donde caminas, líneas donde vuelas, navegas o montas, y los tramos que siguen más tenues.",
			search = "path line, route on map, sparkles, dots" },
		{ kind = "dropdown", key = "nav.lineStyle", label = T("Estilo de la línea"),
			help = T("Cómo se dibujan las líneas de ruta: una línea seguida, los puntos de Alfa o chispas que avanzan hacia la meta (puntos mientras «Menos movimiento» esté prendido)."),
			search = "route style, solid line, path line, dots, sparkles, breadcrumbs",
			choices = { { value = "line", label = T("Línea") }, { value = "dots", label = T("Puntos") }, { value = "sparkle", label = T("Chispas") } },
			child = true, disabled = function() return not B.Ajuste("nav.routeLines") end },
	} },
	{ page = GUIDE, tab = T("Flecha y rutas"), section = T("Otros puntos"), controls = {
		{ kind = "toggle", key = "nav.blizzardWaypoint", label = T("Punto del juego"), help = T("También pone el marcador del propio juego en el mapa."), search = "map pin, waypoint, user waypoint, supertrack" },
		-- An addon of waypoints Alfa works with: only while it is loaded.
		{ kind = "toggle", key = "nav.tomtom", label = T("Copiar a TomTom"), help = T("Con TomTom cargado, le pasa también la meta como punto suyo."), search = "waypoints, tomtom",
			needs = function() return loaded("TomTom") end },
		{ kind = "toggle", key = "nav.useTomTomArrow", label = T("Usar la flecha de TomTom"), help = T("Oculta la flecha de Alfa y deja la de TomTom, salvo camino a otro continente, adonde la de TomTom no sabe apuntar."),
			needs = function() return loaded("TomTom") end,
			child = true, disabled = function() return not B.Ajuste("nav.tomtom") end },
	} },
	-- Alfa (1.2.0): las misiones, en un solo lugar (Misiones > Misiones).
	{ page = QUESTING, key = "questing", tab = T("Misiones"), section = T("Automático"), controls = {
		{ kind = "toggle", key = "behavior.autoAccept", label = T("Aceptar las misiones de la guía"),
			help = T("Solo las de los pasos que siguen en tus guías abiertas. Mantén Mayús para no aceptar."),
			search = "auto accept, auto quest, accept quests automatically, autoaccept, pick up quests, aceptar" },
		{ kind = "toggle", key = "behavior.autoTurnin", label = T("Entregar las misiones de la guía"),
			help = T("Entrega sola las misiones de tus guías. Mantén Mayús para no entregar."),
			search = "auto turn in, hand in, complete quests automatically, autoturnin, entregar" },
		{ kind = "toggle", key = "behavior.skipGrey", label = T("Saltar las misiones grises"), help = T("Deja fuera las misiones grises y sus entregas, salvo que una de más adelante las pida antes."),
			search = "gray quests, low level quests, trivial, skip easy quests" },
		-- The answer at a group quest (`when group`) not answered one by one
		-- (Discovery > Group quests): ask at each, or do or skip them all.
		{ kind = "dropdown", key = "behavior.groupQuests", label = T("Misiones de grupo"),
			help = T("Las de élite y de escolta que la guía marca para grupo. Que te pregunte en cada una, o una sola respuesta para todas: hacerlas en grupo (si suben juntos) o saltarlas (si vas solo)."),
			choices = { { value = "ask", label = T("Preguntarme en cada una") }, { value = "do", label = T("Hacerlas en grupo") }, { value = "skip", label = T("Saltarlas") } },
			needs = function() local AG = Pr.alfaGuia() return AG ~= nil and type(AG.GruposPendientes) == "function" and #AG.GruposPendientes() > 0 end },
	} },
	{ page = GUIDE, tab = T("Automático"), section = T("Guías"), controls = {
		{ kind = "toggle", key = "behavior.autoSelectGuide", label = T("Elegir una guía por mí"), help = T("Si no tienes ninguna abierta, abre la que Alfa te sugiere."), search = "auto guide, choose guide, suggested guide" },
		{ kind = "dropdown", key = "behavior.guideEnd", label = T("Al terminar una guía de nivel"), help = T("Preguntarme: un aviso te dice que la terminaste y te ofrece la siguiente. Seguir solo: la siguiente se abre en la misma pestaña."),
			choices = { { value = "ask", label = T("Preguntarme") }, { value = "continue", label = T("Seguir solo") } } },
		trainReminder(),
		{ kind = "toggle", key = "behavior.offerClassQuests", label = T("Ofrecer las misiones de clase"),
			help = T("Cuando una misión de tu clase se abre para ti (por tu nivel), Alfa te avisa y te lleva con quien la da.") },
		{ kind = "button", icon = "reset", button = T("Restablecer"), danger = true, label = T("Restablecer el avance de la guía"), help = T("Lo que marcaste y omitiste a mano en la guía que sigues, desde tu último avance de misiones."), confirm = true,
			confirmTitle = T("¿Restablecer el avance de la guía?"), confirmAction = T("Restablecer el avance"),
			confirmText = function()
				local g = Pr.guiaActual()
				local name = g and g.titulo
				if name then return string.format(T("Lo que marcaste y los pasos que omitiste a mano en %s se borran desde tu último avance de misiones. Las misiones que hiciste siguen hechas, y la guía queda donde ellas te dejan."), name) end
				return T("Lo que marcaste y los pasos que omitiste a mano en la guía que sigues se borran desde tu último avance de misiones. Las misiones que hiciste siguen hechas, y la guía queda donde ellas te dejan.")
			end,
			onClick = function() Pr.reiniciarGuia() end,
			needs = function() return Pr.puedeReiniciarGuia() end },
	} },

	-- How everything looks: colour and type, the windows' frames and the
	-- guide window's own look, the arrow. Every change repaints live, the
	-- preview over Colour & type with it. The accent's sources sit together
	-- in their own section.
	{ page = LOOK, key = "appearance", icon = "palette", order = 20, tab = T("Color y letra"), section = T("Acento"),
		preview = function(view) return O.LookPreview(view) end,
		subtitle = T("Colores, letra, marcos de las ventanas y la flecha. Todo se repinta al cambiarlo; clic derecho en un ajuste lo devuelve a como venía."), controls = {
		{ kind = "color", key = "ui.accent", label = T("Color de acento"), linked = { "ui.matchAccent", "ui.classAccent" }, search = "theme colour, highlight colour, tint",
			help = T("Clic para elegir el tuyo; clic derecho para volver al del esquema."),
			shown = function() return K.Acento() end,
			source = function()
				if K.SigueAcentoClase() then return (UnitClass and UnitClass("player")) or T("Color de tu clase") end
				return K.SigueAcentoExterno() and "EllesmereUI" or T("Verde de La Jauría")
			end },
		{ kind = "toggle", key = "ui.classAccent", label = T("Color de tu clase"),
			help = T("El acento sigue a tu clase: morado de brujo, azul de chamán, naranja de druida. Si eliges tu propio acento, esto se apaga.") },
	} },
	{ page = LOOK, tab = T("Color y letra"), section = T("Fondo"), controls = {
		{ kind = "dropdown", key = "ui.scheme", label = T("Esquema de color"), disabled = houseOnly, search = "theme, dark mode, darker",
			help = "El tono de los fondos: Grafito es el de Alfa, Noche el más oscuro y Pizarra un gris neutro.",
			choices = function() return Pi.Esquemas() end },
		{ kind = "color", key = "ui.bgColor", label = T("Color de fondo"), disabled = houseOnly,
			help = T("El fondo de todas las ventanas de Alfa. Clic derecho para volver al del esquema. El texto siempre se lee: un color demasiado claro se oscurece."),
			shown = function() return K.Color("bg") end,
			source = function() return O.SchemeLabel() end },
		{ kind = "slider", key = "ui.brightness", label = T("Brillo"), disabled = houseOnly, min = -1, max = 1, step = 0.05, format = O.Signed,
			help = T("Aclara u oscurece todos los fondos a la vez. Clic derecho: como venía.") },
		{ kind = "slider", key = "ui.bgOpacity", label = T("Opacidad del fondo"), min = 0, max = 1, step = 0.05, format = percent,
			help = T("Qué tanto se ve el mundo a través del fondo de las ventanas de Alfa. Clic derecho: como venía.") },
	} },
	{ page = LOOK, tab = T("Color y letra"), section = T("Letra y movimiento"), controls = {
		{ kind = "dropdown", key = "ui.font", label = T("Letra"), search = "typeface, text, letters", help = "La letra del aspecto (Inter en el de Alfa, Fira Sans en Halo, la del juego en los demás) o la que elijas.",
			choices = function()
				local list = { { value = "skin", label = T("La del aspecto") }, { value = "opensans", label = "Open Sans" }, { value = "game", label = T("La del juego") },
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
		{ kind = "slider", key = "ui.textSize", label = T("Tamaño del texto"), min = 0.8, max = 1.4, step = 0.05, format = percent, search = "font size, bigger text, smaller text, readability",
			help = T("El tamaño de las letras de Alfa, aparte de la escala de la ventana. Cambia al momento. Clic derecho: como venía.") },
		{ kind = "toggle", key = "ui.reduceMotion", label = T("Menos movimiento"), help = T("Sin deslizar ni rebotar; los desvanecidos, cortos."),
			search = "animations, motion sickness, fps, frame rate, performance, lag, stutter, cpu, slow" },
	} },
	{ page = LOOK, tab = T("Ventanas"), section = T("Marco"), controls = {
		{ kind = "dropdown", key = "ui.skin", label = T("Aspecto"), search = "theme, look, style, frame",
			help = T("Alfa, Clásico WoW (marcos y letras del juego), Cristal (transparente), La Jauría nocturno (azul y plata) o Fogata (carbón y brasas). El modo compacto y tus colores funcionan en todos."),
			choices = function()
				local list = {}
				for i, e in ipairs(K.ESTILOS) do list[i] = { value = e.piel, label = K.NombreEstilo(e.id) or T(e.nombre) } end
				return list
			end },
		{ kind = "toggle", key = "ui.border", label = T("Borde de las ventanas"), help = T("La línea alrededor de cada ventana de Alfa.") },
		{ kind = "color", key = "ui.borderColor", label = T("Color del borde"), linked = { "ui.borderAccent" }, disabled = borderOff, child = true,
			help = T("Clic para elegir el tuyo; clic derecho para volver a la línea fina del esquema."),
			shown = function() return K.Color("windowBorder") end,
			source = function() return B.Ajuste("ui.borderAccent") and T("Acento") or T("Línea fina") end },
		{ kind = "toggle", key = "ui.borderAccent", label = T("Borde de acento"), disabled = borderOff, child = true,
			help = T("El borde toma tu color de acento. Si eliges un color propio para el borde, esto se apaga.") },
		{ kind = "slider", key = "ui.borderSize", label = T("Grosor del borde"), min = 1, max = 4, step = 1, format = px, disabled = borderOff, child = true,
			help = T("En píxeles de la pantalla; uno más grueso crece hacia afuera. Clic derecho: como venía.") },
		{ kind = "toggle", key = "ui.shadow", label = T("Sombra de las ventanas"), disabled = houseOnly, help = T("La sombra suave bajo cada ventana.") },
	} },
	{ page = LOOK, tab = T("Ventanas"), section = T("Menús"), controls = {
		{ kind = "slider", key = "ui.menuScale", label = T("Tamaño de esta ventana"), min = 0.7, max = 1.4, step = 0.05, format = percent, release = true,
			help = T("Esta ventana y sus menús; se aplica al soltar. Clic derecho: como venía.") },
		-- 1.5.0 (U18): las dos escalas juntas (esta y la de las ventanas de Alfa).
		{ kind = "toggle", key = "nucleo.escalaJunta", label = T("Mismo tamaño que las otras ventanas"),
			help = T("Esta ventana y las demás ventanas de Alfa usan un solo tamaño: mover uno mueve el otro. Apagado, cada una lleva el suyo."),
			search = "scale, size, same, together, one scale, escala, tamaño, junta, misma, ventanas" },
		{ kind = "toggle", key = "ui.gameMenuButton", label = T("Botón en el menú del juego"),
			help = T("Un botón «Alfa» en el menú Esc, como el ícono del minimapa: clic, abre la ventana de Alfa; clic derecho, el menú de Alfa."),
			search = "game menu, escape, esc, main menu, button, open alfa" },
	} },
	{ page = LOOK, tab = T("Flecha"), section = T("Flecha"), controls = {
		{ kind = "dropdown", key = "nav.arrowStyle", label = T("Estilo de la flecha"), choices = { { value = "skin", label = T("La del aspecto") },
			{ value = "dardo", label = T("Dardo con huella") }, { value = "lobo", label = T("Cabeza de lobo") },
			{ value = "3d", label = T("3D") }, { value = "flat", label = T("Plana") } } },
		{ kind = "slider", key = "nav.arrowScale", label = T("Tamaño de la flecha"), min = 0.5, max = 2, step = 0.05, format = percent, search = "arrow size, bigger arrow, smaller arrow" },
		{ kind = "slider", key = "nav.arrowAlpha", label = T("Opacidad de la flecha"), min = 0.2, max = 1, step = 0.05, format = percent, search = "arrow transparency, alpha" },
	} },
	{ page = LOOK, tab = T("Flecha"), section = T("Colores"), controls = {
		{ kind = "color", key = "nav.arrowColor", label = T("Color de la flecha"),
			help = T("La flecha en camino; también la marca de la meta en los mapas y las paradas de la ruta. Clic derecho para volver al acento."),
			shown = function() return K.Color("arrow") end,
			source = function() return T("Acento") end },
		{ kind = "color", key = "nav.arrowNearColor", label = T("Color al llegar"),
			help = T("La flecha cuando ya estás cerca, y el aro al llegar. Clic derecho para volver al jade."),
			shown = function() return K.Color("arrowNear") end,
			source = function() return T("Jade") end },
	} },
	{ page = LOOK, tab = T("Flecha"), section = T("Íconos del mapa"), controls = {
		{ kind = "dropdown", key = "nav.mapIcons", label = T("Estilo de los íconos"),
			help = T("El medallón bajo cada marca del mapa y del minimapa: el de Alfa o solo el símbolo, sin medallón."),
			choices = { { value = "skin", label = T("Los del aspecto") }, { value = "alfa", label = T("Alfa") },
				{ value = "bare", label = T("Solo el símbolo") } } },
		{ kind = "slider", key = "nav.minimapIconSize", label = T("Tamaño de los íconos del minimapa"), min = 0.5, max = 1.5, step = 0.05, format = percent,
			help = T("Las marcas de Alfa en el minimapa (el mapa del mundo lleva el suyo). Una marca sobre tu flecha se aclara para que la veas. Clic derecho: como venía.") },
	} },

	-- Everything Polestar draws on the world map and the minimap, in one
	-- place. The sections are declared here, in this order; the Quests,
	-- Rares and Maps modules register their controls into them by name.
	{ page = MAP, key = "map", icon = "icon-explore", order = 30, tab = T("Guía y misiones"), section = T("Guía"),
		subtitle = T("Lo que Alfa dibuja en el mapa del mundo y en el minimapa. Los íconos de misiones, raros y viajes vienen apagados."), controls = {
		-- 1.5.9: «Mapa» del menú abre el mapa; su página (capas, marcadores y ajustes) sale de aquí.
		{ kind = "button", icon = "ic-mapa", button = T("Abrir"), label = T("El mapa de Alfa"), help = T("Sus capas, tus marcadores y sus ajustes."),
			search = "alfa map, layers, markers", needs = function() return rawget(_G, "AlfaMundo") ~= nil end, onClick = function() O.Select("mundo") end },
		{ kind = "toggle", key = "nav.worldPins", label = T("Marcas de la guía en el mapa del mundo"), search = "map pins, icons, markers, waypoint, world map",
			help = T("La meta de la flecha, las paradas de su viaje, las otras metas del paso, las zonas donde salen sus enemigos y objetos, y las líneas de ruta.") },
		{ kind = "toggle", key = "nav.minimapPins", label = T("Marca de la guía en el minimapa"), help = T("La meta de la flecha, las zonas donde sale y la línea de ruta."), search = "map pins, icons, markers, waypoint, minimap" },
		{ kind = "toggle", key = "nav.minimapRoute", label = T("Línea de ruta en el minimapa"),
			help = T("El camino a la meta en el minimapa. Apagado, ahí queda la marca de la guía y la línea solo en el mapa del mundo."),
			search = "route line, path, dots, minimap, herbs, gathering, mining, clutter",
			disabled = function() return not B.Ajuste("nav.minimapPins") end },
		{ kind = "toggle", key = "nav.upcomingPins", label = T("Números de los pasos que siguen"),
			help = T("Una marquita con su número donde te lleva cada uno de los cinco pasos que siguen, más tenue entre más adelante.") },
	} },
	{ page = MAP, tab = T("Guía y misiones"), section = T("Marcas de misiones"), controls = {} },
	{ page = MAP, tab = T("Raros y viajes"), section = T("Raros y tesoros"), controls = {} },
	{ page = MAP, tab = T("Raros y viajes"), section = T("Mazmorras y viajes"), controls = {} },
	{ page = MAP, tab = T("Raros y viajes"), section = T("Servicios de los PNJ"), controls = {} },
	{ page = MAP, tab = T("Zonas"), section = T("Zonas"), controls = {} },
	{ page = MAP, tab = T("Zonas"), section = T("Coordenadas"), controls = {} },
}

-- Pages filled by modules alone: Quests, QoL, Gear and Talents on Questing; Lookup,
-- Dungeons, Rares and Characters on Discovery; QoL and Maps on Quality of Life.
for _, list in ipairs({
	declare(QUESTING, "questing", "icon-accept", 40, T("Lo que sabes de cada misión, sus recompensas, consejos de equipo y los botones de misión."), {
		{ T("Misiones"), { T("Misiones más rápidas"), T("Automático"), T("Datos de misiones"), T("Globos y registro de misiones") } },
		{ T("Recompensas y equipo"), { T("Recompensas de misiones"), T("Botín y comerciantes"), T("Consejos de equipo"), T("Comparar") } },
		-- Talents: { T("Talentos"), { T("Plan de talentos") } } here once the plans are back (Talents.lua, T.SOON).
		{ T("Botones"), { T("Botones de acción") } },
	}),
	declare(DISCOVERY, "discovery", "search", 50, T("Buscar, las mazmorras y los raros: encontrar cosas en el mundo."), {
		{ T("Buscar"), { T("Cómo conseguir cualquier cosa") } },
		-- 1.3.9: el nombre del juego solo si es un texto (en Forever puede no existir).
		{ T("Mazmorras"), { type(rawget(_G, "ENCOUNTER_JOURNAL")) == "string" and ENCOUNTER_JOURNAL or T("Diario de mazmorras"), T("Mazmorras en las guías de nivel") } },
		{ T("Raros"), { T("Cuando aparece un raro"), T("Cómo se notan los raros"), T("Historial") } },
		{ T("Personajes"), { T("Personajes") } },
	}),
	declare(QOL, "qualityoflife", "qol-toggles", 60, T("Comodidades pequeñas: misiones, viajes, invitaciones, comerciantes, bolsas, contadores y el mapa."), {
		-- Conveniences that also live on their home pages (Questing, Guide, Map): players look for them here (Fitz, 2026-11-05).
		{ T("Misiones"), { T("Misiones más rápidas"), T("Recompensas de misiones"), T("Botones de acción"), T("Globos y registro de misiones") } },
		{ T("Viajes"), { T("Maestros de vuelo"), T("Piedra de hogar"), T("Reloj de vuelo"), T("Por el camino"), T("Servicios cercanos"), T("Al morir") } },
		{ T("Social"), { T("Peticiones"), T("Bloquear") } },
		-- 1.5.6 (pedido del equipo 7): sin «Mercaderes» (solo traía una copia de «Recordar al
		-- instructor», que vive en Guía > Automático; lo demás está en la vista de Comodidades).
		{ T("Contadores"), { T("Experiencia"), T("Instancias"), T("Límite de instancias") } },
		{ T("Mapa"), { T("Minimapa y coordenadas") } },
	}),
}) do
	for _, spec in ipairs(list) do BUILTIN[#BUILTIN + 1] = spec end
end

for _, spec in ipairs(BUILTIN) do add(spec, true) end

-- 1.5.0 (oleada 3): las filas que vivían en las páginas del motor y ahora son
-- de partes de Alfa (los raros: Alfa_Nucleo/Raros.lua; el clic en el mapa y el
-- botón de viaje: Alfa_Mundo; el grupo: Alfa_Manada/Grupo*.lua; el lobo y las
-- coordenadas del minimapa). Cada una sale solo si su ajuste tiene valor de fábrica.
do
	local function raros() return rawget(_G, "AlfaRaros") end
	local function apagados() return not B.Ajuste("rares.enabled") end
	local function sinAvisos() return apagados() or not B.Ajuste("rares.alerts") end
	local function sinSonido() return sinAvisos() or not B.Ajuste("rares.sound") end
	local function minutos(v) return string.format(T("%d min"), v) end
	local function segundos(v) return string.format(T("%d s"), v) end
	add({ page = DISCOVERY, tab = T("Raros"), section = T("Cuando aparece un raro"), controls = {
		{ kind = "toggle", key = "rares.enabled", label = T("Raros"),
			help = T("Alfa vigila a los raros y los tesoros, y recuerda cuándo te topaste con cada uno. Sus marcas en el mapa están en Mundo › Capas."),
			search = "rare, elite, silver dragon, rare spawn, treasure, chest, raro, tesoro, cofre" },
		{ kind = "toggle", key = "rares.alerts", label = T("Avisar de los raros"), disabled = apagados,
			help = T("Una tarjeta con su nombre, su nivel y lo lejos que está, y la flecha lista para ir."),
			search = "rare alert, notification, popup, aviso, tarjeta" },
		{ kind = "toggle", key = "rares.treasureAlerts", label = T("También de los tesoros"), child = true, disabled = sinAvisos,
			help = T("Los tesoros que el juego marca en el minimapa.") },
		{ kind = "toggle", key = "rares.combatAlerts", label = T("Avisar en combate"), child = true, disabled = sinAvisos,
			help = T("Apagado, el aviso espera a que termine la pelea, si el raro se vio en el último minuto.") },
		{ kind = "toggle", key = "rares.sound", label = T("Con sonido"), child = true, disabled = sinAvisos,
			help = T("Un sonido con cada aviso.") },
		{ kind = "dropdown", key = "rares.soundKit", label = T("Sonido"), child = true, disabled = sinSonido,
			help = T("Suena por el canal general del juego."),
			choices = { { value = "raid", label = T("Alerta de banda") }, { value = "ready", label = T("¿Todos listos?") }, { value = "whisper", label = T("Susurro") } } },
		{ kind = "slider", key = "rares.cooldown", label = T("Un aviso por raro cada"), min = 1, max = 60, step = 1, format = minutos,
			disabled = sinAvisos, help = T("El mismo raro se queda callado este rato después de avisar.") },
		{ kind = "slider", key = "rares.toastSeconds", label = T("El aviso se queda"), min = 5, max = 60, step = 1, format = segundos,
			disabled = sinAvisos, help = T("Con el ratón encima, se queda hasta que lo quites.") },
		{ kind = "toggle", key = "rares.founder", label = T("Avisar cuando el fundador de Alfa anda cerca"), disabled = apagados,
			help = T("Una tarjeta te lo dice y el botón de raros lo selecciona para saludarlo. Una vez al día como mucho, nunca en combate ni en mazmorras."),
			search = "founder, toxic, wave, hello, fundador, saludar" },
		{ kind = "button", icon = "play", button = T("Probar"), label = T("Ver un aviso de prueba"), disabled = sinAvisos,
			help = T("Sale un aviso de muestra, con su sonido, para ver cómo se ve."),
			needs = function() local R = raros() return R ~= nil and type(R.Muestra) == "function" end,
			onClick = function() local R = raros() if R and R.Muestra then R.Muestra() end end },
	} }, true)
	add({ page = DISCOVERY, tab = T("Raros"), section = T("Cómo se notan los raros"), controls = {
		{ kind = "toggle", key = "rares.vignettes", label = T("Marcas del minimapa"), disabled = apagados,
			help = T("Los raros y tesoros que el juego marca en el minimapa, con su distancia exacta.") },
		{ kind = "toggle", key = "rares.nameplates", label = T("Placas de nombre"), disabled = apagados,
			help = T("La placa de un raro al aparecer. Pide las placas de enemigos prendidas.") },
		{ kind = "toggle", key = "rares.target", label = T("Tu objetivo"), disabled = apagados,
			help = T("Cuando seleccionas a un raro.") },
		{ kind = "toggle", key = "rares.mouseover", label = T("Bajo el ratón"), disabled = apagados,
			help = T("Cuando pasas el ratón sobre un raro en el mundo.") },
	} }, true)
	add({ page = DISCOVERY, tab = T("Raros"), section = T("Historial"), controls = {
		{ kind = "button", icon = "reset", button = T("Borrar"), danger = true, label = T("Borrar el historial de raros"),
			help = T("Olvida cuándo viste a cada raro y tesoro (en todos tus personajes)."), confirm = true,
			confirmTitle = T("¿Borrar el historial de raros?"), confirmAction = T("Borrar"),
			confirmText = T("Alfa olvida cuándo viste a cada raro y tesoro. No se puede deshacer."),
			needs = function() local R = raros() return R ~= nil and type(R.Borrar) == "function" end,
			onClick = function() local R = raros() if R and R.Borrar then R.Borrar() end end },
	} }, true)
	-- El mapa y la flecha.
	add({ page = GUIDE, tab = T("Flecha y rutas"), section = T("Otros puntos"), controls = {
		{ kind = "toggle", key = "nav.mapPlan", label = T("Mayús y clic en un mapa para ir ahí"),
			help = T("Mayús y clic en el mapa del mundo o en el minimapa, y la flecha te lleva; sobre un ícono del mapa, Alt y clic. Otro clic en el mismo lugar lo quita."),
			search = "shift click, map, waypoint, go there, mayus, clic, mapa, ir" },
		{ kind = "toggle", key = "nav.nearbyMenu", label = T("Servicios cercanos en el menú del mapa"),
			help = T("El menú de rastreo del mapa y del minimapa te busca el instructor, vendedor, posada, banco y demás más cercanos."),
			search = "nearby, tracking, trainer, vendor, inn, bank, cerca, rastreo" },
	} }, true)
	add({ page = GUIDE, tab = T("Flecha y rutas"), section = T("Flecha"), controls = {
		{ kind = "toggle", key = "nav.castPrompt", label = T("Botón de viaje"),
			help = T("Cuando la ruta pide tu piedra de hogar o un portal, un botón para usarlo de un clic (y su tecla)."),
			search = "travel button, hearthstone, portal, teleport, boton, viaje, piedra" },
	} }, true)
	-- Tu grupo (Ajustes › Misiones › Grupo).
	local function sinChat() return not B.Ajuste("party.chat") end
	add({ page = QUESTING, tab = T("Grupo"), section = T("Tu grupo con Alfa"), controls = {
		{ kind = "toggle", key = "party.share", label = T("Compartir mi avance con mi grupo"),
			help = T("Quien de tu grupo también usa Alfa ve tus cuentas bajo sus metas, tu paso y tu nivel. Son mensajes ocultos solo para tu grupo; nada sale en el chat."),
			search = "party, group, share, progress, grupo, compartir" },
		{ kind = "toggle", key = "party.show", label = T("Ver el avance de mi grupo en la guía"),
			help = T("Sus cuentas bajo tus metas, y quién no tiene una misión que tú sí, con un botón para compartirla.") },
		{ kind = "toggle", key = "party.panel", label = T("Panel del grupo"),
			help = T("Se abre solo cuando alguien de tu grupo usa Alfa: su nivel, su paso y lo que le falta; clic en un nombre y la flecha lo sigue. Si lo cierras, se queda cerrado; /alfa party lo abre.") },
		{ kind = "toggle", key = "party.lootNeeds", label = T("Decir quién necesita un botín de misión"),
			help = T("En el botín o en una tirada, una línea bajo el objeto de misión que alguien de tu grupo necesita y tú no. Alfa no tira ni dice nada por ti.") },
	} }, true)
	add({ page = QUESTING, tab = T("Grupo"), section = T("En el chat del grupo"), controls = {
		{ kind = "toggle", key = "party.chat", label = T("Contarle a mi grupo cómo van mis misiones"),
			help = T("Una línea en el chat del grupo con el enlace de la misión al terminar sus metas y otra al tenerla lista, si alguien más del grupo la lleva. La ve todo tu grupo. Nunca solo ni en banda."),
			search = "party chat, announce, objective, tell, chat, grupo, avisar" },
		{ kind = "toggle", key = "party.chatLoot", label = T("Avisar cuando consigo un objeto que inicia una misión"), child = true, disabled = sinChat,
			help = T("Una línea en el chat del grupo con el objeto y la misión que inicia.") },
		{ kind = "toggle", key = "party.chatEcho", label = T("Ver también mis líneas en mi chat"), child = true, disabled = sinChat,
			help = T("Apagado, tu grupo ve lo que Alfa dice por ti y tu chat queda limpio.") },
		{ kind = "toggle", key = "party.chatOnlyNeeded", label = T("Solo si alguien del grupo no tiene Alfa"), child = true, disabled = sinChat,
			help = T("Mientras todo tu grupo use Alfa, nada sale en el chat: ven tu avance en su guía.") },
		{ kind = "toggle", key = "party.chatHideOthers", label = T("Ocultar las líneas de Alfa de los demás"),
			help = T("Las líneas de Alfa de tu grupo salen de tu chat.") },
	} }, true)
	-- El lobo y las coordenadas del minimapa, en Comodidades › Pantalla › Minimapa y coordenadas.
	add({ page = QOL, tab = T("Mapa"), section = T("Minimapa"), controls = {
		{ kind = "toggle", key = "maps.minimapButton", label = T("Lobo del minimapa"),
			help = T("El lobo de Alfa en la orilla del minimapa. Clic: abre la ventana de Alfa; clic derecho: el menú; arrástralo para moverlo."),
			search = "minimap icon, minimap button, hide button, launcher, lobo, boton" },
	} }, true)
	add({ page = QOL, tab = T("Mapa"), section = T("Coordenadas"), controls = {
		{ kind = "toggle", key = "maps.minimapCoords", label = T("Coordenadas en el minimapa"),
			help = T("Tu posición, abajo en el minimapa."), search = "coordinates, coords, position, minimap, coordenadas" },
	} }, true)
end

-- Integrations: a section per supported addon, each registered by its
-- module with needs = the addon is present (Compat.AddOnPresent), so only
-- installed addons show. The page stays in the list with none (`empty`:
-- the line it shows then).
add({ page = T("Otros addons"), key = "integrations", icon = "plug", order = 65,
	subtitle = T("Ajustes para otros addons con los que Alfa se lleva bien; salen cuando los tienes instalados."),
	empty = T("No tienes instalado ninguno de los addons con los que Alfa se lleva.") }, true)
add({ page = T("Otros addons"), section = "EllesmereUI", controls = {
	{ kind = "toggle", key = "ui.matchAccent", label = T("Acento de EllesmereUI"),
		help = T("Sigue al momento el acento de EllesmereUI. Si eliges tu propio acento, esto se apaga."),
		needs = function() return (K.AspectoExterno() ~= nil) end },
	{ kind = "toggle", key = "ui.matchFont", label = T("Letra de EllesmereUI"),
		help = T("Sigue al momento la letra de EllesmereUI. Si eliges otra letra, esto se apaga."),
		needs = function() return (K.AspectoExterno() ~= nil) end },
} }, true)
---------------------------------------------------------------------------
-- Custom pages: About
---------------------------------------------------------------------------


-- Dos piezas lado a lado en las dos columnas del cuerpo, a la altura y; las
-- dos quedan del alto de la más alta. medir(pieza, ancho) -> alto. -> ese alto
local function placePair(view, pair, y, cw, layout)
	local alto = 0
	for i = 1, #pair do
		local pieza = pair[i]
		pieza:ClearAllPoints()
		pieza:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad + (i - 1) * (cw + GAP), -y)
		pieza:Show()
		alto = max(alto, layout(pieza, cw))
	end
	for i = 1, #pair do pair[i]:SetHeight(alto) end
	return alto
end

-- Un texto largo de una página propia: con salto de línea; lo demás, si se pide.
-- op: { h = "LEFT", v = "TOP", interlinea = 4 }
function Pr.parrafo(padre, rol, color, op)
	local fs = texto(padre, rol, color)
	fs:SetWordWrap(true)
	if op.interlinea then fs:SetSpacing(op.interlinea) end
	if op.h then fs:SetJustifyH(op.h) end
	if op.v then fs:SetJustifyV(op.v) end
	return fs
end

-- Acerca de. Arriba, el lobo (el emblema de 64, con su tinta en la orilla de
-- 32) y ALFA en mayúsculas espaciadas, la línea de la comunidad y la versión
-- con su etapa; con una traducción hecha con IA, una nota y el Discord. Luego
-- «Por qué Alfa», y una pila de bloques (título y texto): la historia, el
-- Discord (con su cuadro para copiar), los comandos (con la bienvenida y las
-- novedades) y los créditos. Al final, el mantenimiento en dos mosaicos.
local HERO_H = 96
local ALTO_TITULO = 44 -- lo que ocupa el encabezado de un bloque
local function buildAbout(view)
	local hero = CreateFrame("Frame", nil, view)
	hero:SetHeight(HERO_H)
	local X_TEXTO = 66 -- a 20 px de la tinta del emblema
	local emblema = textura(hero, "ARTWORK", "emblem", "accent")
	emblema:SetSize(64, 64)
	emblema:SetPoint("TOPLEFT", hero, "TOPLEFT", -9, -16)
	local nombre = texto(hero, "hero", "text")
	nombre:SetText("A L F A")
	nombre:SetPoint("TOPLEFT", hero, "TOPLEFT", X_TEXTO, -12)
	local lema = texto(hero, "note", "textDim")
	lema:SetText(T("Un proyecto de la comunidad") .. "  \194\183  " .. T("Todo lo que la manada necesita en World of Warcraft: Forever."))
	lema:SetPoint("TOPLEFT", hero, "TOPLEFT", X_TEXTO, -45)
	local version = texto(hero, "small", "textMuted")
	version:SetPoint("TOPLEFT", hero, "TOPLEFT", X_TEXTO, -68)
	-- «Versión 1.5.0 · 1,2 MB»: lo que Alfa ocupa ahora, si se sabe.
	local function lineaVersion()
		local partes = { T("Versión") .. " " .. tostring(B.version or "dev") }
		local kb = Ar.Memoria()
		if kb then
			partes[2] = kb >= 1024 and string.format(T("%.1f MB"), kb / 1024) or string.format(T("%d KB"), floor(kb + 0.5))
		end
		return table.concat(partes, "  \194\183  ")
	end
	version:SetText(lineaVersion())
	local etapa = P.Chip(hero)
	etapa:SetPoint("LEFT", version, "RIGHT", 8, 0)
	view.Stage = etapa

	local notaIA = Pr.parrafo(view, "note", "textDim", { h = "LEFT" })
	notaIA:SetText(T("Esta traducción se hizo con IA. Ayúdanos a mejorarla en Discord."))
	local enlaceIA = P.Enlace(view, (B.DISCORD:gsub("^%a+://", "")), function() B.Emitir("SHOW_DISCORD") end)
	view.AINote, view.AILink = notaIA, enlaceIA

	local claro = "|c" .. K.Hex("text")
	-- Por qué Alfa: en letra del cuerpo, lo de la licencia en el color del texto;
	-- la línea de cierre aparte, en grande. El párrafo de la beta va con la etapa.
	local porQue = P.EncabezadoSeccion(view)
	P.PonerSeccion(porQue, T("Por qué Alfa"))
	local hex = claro
	local razones = {
		T("Alfa es el todo en uno de La Jauría para WoW Forever: guías, mapa, bolsas, builds, pesca, comercio y tu manada, en un solo lugar y con un solo estilo."),
		hex .. T("Alfa es libre y de código abierto, bajo la GPL-3.0. Los proyectos libres en los que se apoya tienen su crédito abajo, en Créditos y licencias.") .. "|r",
		T("Hecho por toxic3000 y La Jauría. Ven a jugar con la manada: nuestro Discord está abierto para todos."),
	}
	if Ar.etapa then razones[#razones + 1] = T("Todavía es joven y está en beta: puede salir algún paso, punto o misión fuera de lugar. Cada reporte y cada arreglo lo afina, y juntos lo dejaremos como debe ser.") end
	local textoPorQue = Pr.parrafo(view, "body", "textDim", { h = "LEFT", v = "TOP", interlinea = 4 })
	textoPorQue:SetText(table.concat(razones, "\n\n"))
	local cierre = texto(view, "title", "text")
	cierre:SetText(T("Guía a tu manada."))

	-- La pila de bloques: { titulo, texto, despues = fn(y, ancho) -> y }.
	local bloques = {}
	local function bloque(titulo, cuerpo, despues)
		local enc = P.EncabezadoSeccion(view)
		P.PonerSeccion(enc, titulo)
		local fs = Pr.parrafo(view, "note", "textDim", { v = "TOP", interlinea = 4 })
		fs:SetText(cuerpo)
		bloques[#bloques + 1] = { titulo = enc, texto = fs, despues = despues }
	end
	local function poner(marco, y, ancho)
		marco:ClearAllPoints()
		marco:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		if ancho then marco:SetWidth(ancho) end
	end
	local DISCORD = B.DISCORD or "https://discord.gg/hUNjA6BJwh"

	-- La historia de Alfa y de La Jauría, Lya, y de dónde viene (1.2.8).
	bloque(T("La historia de Alfa"), T("Alfa nació en La Jauría, la comunidad de Toxic (toxic3000) en WoW Forever: un solo addon con todo lo que la manada necesita para jugar, con un solo estilo.") .. "\n\n"
		.. T("Lya, la loba negra que te acompaña, está en memoria de la perrita de Toxic. Te platica de cada zona, te da consejos y, claro, le encantan las salchichas."))
	-- El Discord, en un cuadro para copiar (nada se abre fuera del juego).
	local cajaDiscord = P.CajaCopiar(view)
	P.TextoCopiar(cajaDiscord, DISCORD)
	view.DiscordBox = cajaDiscord
	bloque(T("La Jauría en Discord"), T("Ven a jugar con la manada, pregunta lo que quieras o cuéntanos si algo falla. Haz clic en el cuadro y cópialo con Ctrl+C (Cmd+C en Mac)."), function(y, ancho)
		y = y + 4
		cajaDiscord:SetWidth(math.min(ancho, 320))
		poner(cajaDiscord, y)
		P.TextoCopiar(cajaDiscord, DISCORD)
		return y + cajaDiscord:GetHeight() + 12
	end)
	-- Los comandos que más sirven, en tu idioma (1.3.6); debajo, la bienvenida y las novedades.
	local bienvenida = P.Boton(view, T("Ver la bienvenida otra vez"), function() B.Emitir("SHOW_WELCOME") end)
	local novedades = P.Boton(view, T("Novedades"), function() B.Emitir("SHOW_WHATSNEW") end)
	view.Welcome, view.WhatsNew = bienvenida, novedades
	bloque(T("Comandos"), hex .. "/alfa|r   " .. T("abrir o cerrar esta ventana") .. "\n"
		.. hex .. "/alfa ayuda|r   " .. T("pregúntale a Lya cómo funciona Alfa") .. "\n"
		.. hex .. "/alfa recorrido|r   " .. T("vuelve a ver el recorrido por Alfa") .. "\n"
		.. hex .. "/alfa guia|r   " .. T("mostrar u ocultar la ventana de guía") .. "\n"
		.. hex .. "/alfa acomodar|r   " .. T("mueve con el ratón lo que Alfa pone en pantalla") .. "\n"
		.. hex .. "/alfa reportar|r   " .. T("cuéntanos si algo falla") .. "\n"
		.. hex .. "/alfa rendimiento|r   " .. T("cuánta memoria y procesador usa Alfa"), function(y)
		y = y + 4
		poner(bienvenida, y)
		novedades:ClearAllPoints()
		novedades:SetPoint("LEFT", bienvenida, "RIGHT", 8, 0)
		return y + bienvenida:GetHeight() + 12
	end)
	-- Créditos y licencias de lo que usa, y el aviso de marcas.
	bloque(T("Créditos y licencias"), T("Alfa lo hace toxic3000 para La Jauría. Es software libre (GPL-3.0) y su código está en github.com/toxic3000/alfa-forever.") .. "\n\n"
		.. T("Alfa usa datos y piezas de estos proyectos libres, con sus avisos de autor y sus licencias incluidos en cada carpeta:") .. "\n"
		.. T("• VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (GPL-3.0): los datos de Alfa (misiones, PNJ, objetos, viajes y nodos de recolección), solo números y lugares.") .. "\n"
		.. T("• TerrainWorldMap, de Dramacydal (MIT): la tabla de mosaicos del terreno del mapa.") .. "\n"
		.. T("Alfa nació en 2026 sobre Polestar (GPL-3.0, The Polestar authors). Desde la 1.5.0 todo el código, los datos y el arte de Alfa son propios; gracias a Polestar por el punto de partida.") .. "\n"
		.. T("• OpenMap, de OpenMap contributors (MIT): la forma de reconocer nombres con apellido y reino en La Jauría.") .. "\n"

		.. T("• Letras Inter, Fira Sans y Open Sans (SIL Open Font License 1.1).") .. "\n"
		.. T("• Inspirado en Shortest Path Forever, de Cillian Berragan, y en pfQuest, de shagu: la navegación y los datos de Alfa ahora son propios, hechos de nuevo.") .. "\n"
		.. T("• El logo, el lobo, Lya y los módulos propios de Alfa son de toxic3000 / La Jauría (GPL-3.0).") .. "\n\n"
		.. T("Alfa no está afiliado a esos proyectos ni ellos lo respaldan; gracias a todos por compartir su trabajo.") .. "\n\n"
		.. T("World of Warcraft, Warcraft y Blizzard Entertainment son marcas de Blizzard Entertainment, Inc. El arte del juego y del mapa es de Blizzard. Alfa no está afiliado a Blizzard. Discord es marca de Discord Inc."))

	local mantenimiento = P.EncabezadoSeccion(view)
	P.PonerSeccion(mantenimiento, T("Mantenimiento"))
	local todo = P.Mosaico(view, "reset", T("Restablecer todos los ajustes"), T("Todos los ajustes de Alfa vuelven a como venían. Tu avance se queda."),
		function()
			P.Modal({ title = T("¿Restablecer todos los ajustes?"), icon = "reset", danger = true, action = T("Restablecer todo"),
				text = T("Todos los ajustes de Alfa vuelven a como venían. Tus guías y tu avance se quedan."),
				onAccept = function() if B.RestablecerAjustes then B.RestablecerAjustes() end end })
		end, { danger = true })
	local lugares = P.Mosaico(view, "window", T("Devolver todo a su lugar"), T("La guía, la flecha y estas ventanas."), resetPositions)
	view.ResetAll = todo

	view.Refresh = function()
		version:SetText(lineaVersion())
		Ar.PonerEtapa(etapa)
		local ancho = win.BodyWidth
		local y = 12
		poner(hero, y, ancho)
		y = y + HERO_H
		local conIA = Pr.traduccionIA()
		notaIA:SetShown(conIA)
		enlaceIA:SetShown(conIA)
		if conIA then
			poner(notaIA, y, ancho)
			y = y + notaIA:GetStringHeight() + 4
			poner(enlaceIA, y)
			y = y + enlaceIA:GetHeight() + 12
		end
		poner(porQue, y, ancho)
		y = y + ALTO_TITULO + 6
		poner(textoPorQue, y, ancho)
		y = y + textoPorQue:GetStringHeight() + 22
		poner(cierre, y)
		y = y + cierre:GetStringHeight() + 8
		for _, b in ipairs(bloques) do
			poner(b.titulo, y, ancho)
			y = y + ALTO_TITULO + 6
			poner(b.texto, y, ancho)
			y = y + b.texto:GetStringHeight() + 8
			if b.despues then y = b.despues(y, ancho) end
		end
		poner(mantenimiento, y, ancho)
		y = y + ALTO_TITULO + 4
		return y + placePair(view, { todo, lugares }, y, (ancho - GAP) / 2, P.AcomodarMosaico) + 24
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
	return nil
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
			card.Title:SetText(info.title ~= "" and info.title or T("Guía"))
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
	for _, msg in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_FIN", "ALFA_HIDDEN" }) do B.Escuchar(msg, again) end
	B.Escuchar("SETTING_CHANGED", function(path) if path == "ui.shown" or path == "ui" or path == "" then again() end end)
end

add({ page = "Tu guía", key = "guia", icon = "guides", order = 3,
	subtitle = "La guía que sigues, tu paso de ahora y todo lo de las guías a un clic.", custom = buildGuide }, true)

add({ page = ABOUT, key = "about", icon = "info", order = 100, subtitle = T("La historia de Alfa y de La Jauría, el Discord, los comandos y los créditos."), custom = buildAbout }, true)

-- Page keys from before the pages were regrouped (and older section names)
-- reach the page, and the tab, that holds those settings now.
local ALIASES = {
	guidewindow = { "guide", T("Ventana") }, general = { "guide", T("Ventana") }, window = { "guide", T("Ventana") },
	navigation = { "guide", T("Flecha y rutas") }, nav = { "guide", T("Flecha y rutas") }, arrow = { "guide", T("Flecha y rutas") },
	automation = { "guide", T("Automático") }, behavior = { "guide", T("Automático") }, behaviour = { "guide", T("Automático") },
	quests = { "questing", T("Misiones") }, gear = { "questing", T("Recompensas y equipo") },
	lookup = { "discovery", T("Buscar") }, dungeons = { "discovery", T("Mazmorras") }, rares = { "discovery", T("Raros") },
	characters = { "discovery", T("Personajes") }, alts = { "discovery", T("Personajes") },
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
	label:SetText(T("Vista previa"))
	label:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
	local live = texto(f, "small", "textMuted")
	live:SetText(T("En vivo"))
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
	tab:SetText(T("Valle de la Manada"))
	tab:SetPoint("LEFT", tabGlyph, "RIGHT", 6, 0)
	local range = texto(gw, "small", "textMuted")
	range:SetText("(1\226\128\14710)")
	range:SetPoint("LEFT", tab, "RIGHT", 4, 0)
	local tabRule = P.Divisor(gw)
	tabRule:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, -24)
	tabRule:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, -24)
	local tabBar = textura(gw, "ARTWORK", nil, "accent")
	tabBar:SetHeight(2)
	tabBar:SetPoint("BOTTOMLEFT", gw, "TOPLEFT", MINI_PAD - 2, -24)
	K.Pintar(tabBar, function(t) t:SetWidth(K.AnchoTexto(tab) + 10 + 6 + 4) end)
	local title = texto(gw, "heading", "text")
	title:SetText(T("La loma del lobo"))
	title:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -32)
	local zone = texto(gw, "small", "textMuted")
	zone:SetText(T("Valle de la Manada"))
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
	done:SetText(T("Recoge flores de luna") .. " 10/10")
	local curGlyph, cur = goal(96, "icon-kill", "text", "text")
	K.Pintar(cur, function(fs)
		fs:SetText(string.format(T("Derrota a %s"), "|c" .. K.Hex("npc") .. T("lobos sarnosos") .. "|r") .. "  2/5")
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
	dist:SetText(Pr.distancia(381))
	dist:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	local to = texto(f, "small", "textDim")
	to:SetPoint("TOP", dist, "BOTTOM", 0, -2)
	K.Pintar(to, function(fs)
		fs:SetText(string.format(T("Ve a %s"), "|c" .. K.Hex("place") .. T("la aldea de la manada") .. "|r"))
	end)

	-- Acomoda la vista previa a `ancho`: la ventanita a un cuarto del borde (110
	-- al menos), la flecha al centro de lo que sobra a su derecha y el brillo
	-- detrás. -> su alto
	function f:Layout(ancho)
		local izquierda = max(110, floor(ancho * 0.255))
		local libre = ancho - izquierda - MINI_W
		self:SetWidth(ancho)
		for _, x in ipairs({ gw, arrow, self.Lift }) do x:ClearAllPoints() end
		gw:SetPoint("TOPLEFT", self, "TOPLEFT", izquierda, -28)
		arrow:SetPoint("TOP", self, "TOPLEFT", izquierda + MINI_W + floor(libre / 2), -28)
		self.Lift:SetSize(ancho * 0.7, PREVIEW_H * 1.6)
		self.Lift:SetPoint("CENTER", self, "TOPLEFT", ancho * 0.4, -PREVIEW_H * 0.4)
		self.Band:SetTexCoord(Pi.CoordsBanda(ancho, Pi.ALTO_BANDA))
		return PREVIEW_H
	end
	return f
end

---------------------------------------------------------------------------
-- Los controles y su columna
---------------------------------------------------------------------------

-- ¿Se muestra este control? Lo que pide (needs) tiene que estar; un botón
-- siempre; una fila de tecla si hay con qué; un interruptor o deslizador sin
-- clave con get/set (algo por personaje, no un ajuste), también; los demás,
-- solo si su ajuste tiene valor de fábrica (si no, saldría muerto).
local POR_PERSONAJE = { toggle = true, slider = true }
local function available(c)
	if c.needs and not c.needs() then return false end
	local tipo = c.kind
	if tipo == "button" then return true end
	if tipo == "binding" then return (Pr.mando() and Pr.mando().BindingRow) ~= nil or K.Atajo ~= nil end
	if POR_PERSONAJE[tipo] and c.key == nil and c.get and c.set then return true end
	return B.AjusteDeFabrica ~= nil and B.AjusteDeFabrica(c.key) ~= nil
end

-- El nombre de un control en tu idioma: un texto, o una función que lo da al
-- dibujarse (un nombre del juego que aún no estaba al registrarse).
local function labelOf(c)
	local n = c.label
	if type(n) == "function" then n = n() or "" end
	return T(n)
end

-- Su descripción en tu idioma, con «Llegó en la 1.4.2» al final si se sabe
-- (Alfa 1.4.3: src/Alfa_Nucleo/Llegadas.lua, AlfaNucleo.TextoLlegada).
local function llegada(c)
	local Nu = rawget(_G, "AlfaNucleo")
	local f = type(Nu) == "table" and Nu.TextoLlegada or nil
	if type(f) ~= "function" or type(c.key) ~= "string" then return nil end
	local ok, t = pcall(f, c.key)
	if ok and type(t) == "string" then return t end
	return nil
end
local function helpOf(c)
	local ayuda, nota = T(c.help), llegada(c)
	if type(ayuda) == "string" then return nota and (ayuda .. " " .. nota) or ayuda end
	if ayuda == nil then return nota end
	return ayuda
end

-- Alfa 1.4.3: el nombre de un ajuste como lo dice su fila («Mostrar la
-- flecha»), para /alfa seguro y el reporte. -> nombre | nil
function O.EtiquetaDe(key)
	if type(key) ~= "string" then return nil end
	for _, pg in ipairs(pageList) do
		for _, t in ipairs(pg.tabs or {}) do
			for _, sec in ipairs(t.sections or {}) do
				for _, c in ipairs(sec.controls or {}) do
					local ok, n = false, nil
					if c.key == key then ok, n = pcall(labelOf, c) end
					if ok and type(n) == "string" and n ~= "" then return n end
				end
			end
		end
	end
	return nil
end

-- Las opciones de un desplegable como las pide la pieza: { value, text }.
local function choicesOf(c)
	local fuente = c.choices
	if type(fuente) == "function" then fuente = fuente() end
	local opciones = {}
	for i = 1, #(fuente or {}) do
		local o = fuente[i]
		opciones[i] = { value = o.value, text = o.text or o.label or tostring(o.value) }
	end
	return opciones
end

-- Lo que se le pasa a una pieza cuando el control trae su propio get/set.
local function propio(c, extra)
	if not (c.get or c.set or extra) then return nil end
	local t = { get = c.get, set = c.set }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

-- Cada tipo de control -> la pieza del Kit que lo dibuja.
local PIEZA = {
	toggle = function(padre, c)
		return P.Interruptor(padre, labelOf(c), c.key, helpOf(c), nil, propio(c, c.gear and { gear = c.gear } or nil))
	end,
	slider = function(padre, c)
		return P.Deslizador(padre, labelOf(c), c.key, c.min or 0, c.max or 1, c.step or 0.1, c.format, helpOf(c), nil,
			propio(c, c.release and { release = c.release } or nil))
	end,
	dropdown = function(padre, c)
		local opciones = choicesOf(c)
		if type(c.choices) == "function" then opciones = function() return choicesOf(c) end end
		return P.Desplegable(padre, labelOf(c), c.key, opciones, helpOf(c), nil, propio(c))
	end,
	color = function(padre, c)
		return P.Muestra(padre, labelOf(c), c.key, helpOf(c), { shown = c.shown, source = c.source, linked = c.linked })
	end,
	-- Una fila con su botón a la derecha; uno que pesa (confirm) pregunta antes.
	button = function(padre, c)
		local function alClic()
			if not c.confirm then return c.onClick() end
			local dice = c.confirmText
			if type(dice) == "function" then dice = dice() end
			P.Modal({ title = T(c.confirmTitle) or labelOf(c), text = T(dice) or helpOf(c), icon = c.icon or "reset",
				action = T(c.confirmAction or c.button) or labelOf(c), danger = true, onAccept = c.onClick })
		end
		return P.FilaAccion(padre, labelOf(c), helpOf(c), T(c.button) or T("Hacer"), alClic, { icon = c.icon, danger = c.danger })
	end,
	binding = function(padre, c) return Pr.filaTecla(padre, c) end,
}

local function makeControl(parent, c)
	local hacer = PIEZA[c.kind]
	local w = hacer and hacer(parent, c)
	if not w then return nil end
	if c.disabled and c.kind ~= "binding" then P.ApagarCuando(w, c.disabled) end
	w.psControl = c
	return w
end
-- Un control desde su registro, como lo arman las páginas.
O.Control = makeControl

-- Los controles de una sección en una columna desde y: cada fila con su
-- descripción bajo el nombre y la marca de «no está como venía». En el
-- aspecto de Alfa van en un panel (su fondo y su línea fina, y una línea
-- entre filas); uno hijo (c.child: depende del de arriba) va con sangría y su
-- conector, tenue mientras el de arriba está apagado. cache: control -> fila;
-- panel: el de la sección o nil. -> la y de abajo
local ROW_INSET, CHILD_INSET, SECTION_GAP = 16, 40, 22
local function filaDe(view, c, cache)
	local fila = cache[c]
	if fila then return fila end
	fila = makeControl(view, c)
	P.DetallesFila(fila, { inset = c.child and CHILD_INSET or ROW_INSET, child = c.child })
	cache[c] = fila
	return fila
end
function O.Rows(view, controls, y, cache, panel)
	local ancho = win.BodyWidth
	local arriba = y
	local ultimo = #controls
	local vieja = view.psVieja -- (1.7.3: una búsqueda que ya no es la de ahora se deja a medias)
	for i = 1, ultimo do
		B.Respiro() -- (1.7.2: una página larga se arma en varios cuadros, Base/Pedazos.lua)
		if vieja and vieja() then return y end
		local fila = filaDe(view, controls[i], cache)
		fila:ClearAllPoints()
		fila:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		fila:Show()
		if fila.Refresh then fila:Refresh() end
		y = y + P.AcomodarFila(fila, ancho)
		if fila.Rule then fila.Rule:SetShown(i ~= ultimo) end
	end
	if not panel then return y end
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -arriba)
	panel:SetSize(ancho, max(1, y - arriba))
	panel:SetShown(not K.Clasico())
	return y
end

-- Los controles de una sección que se pueden mostrar.
local function visible(section)
	local quedan = {}
	for _, c in ipairs(section.controls) do
		if available(c) then quedan[#quedan + 1] = c end
	end
	return quedan
end

-- Una pieza de la lista `campo` de la vista (encabezados, paneles), creada la
-- primera vez que se necesita.
local function piezaDeVista(view, campo, n, crear)
	local lista = view[campo]
	if not lista[n] then lista[n] = crear() end
	return lista[n]
end

-- Las secciones de arriba abajo desde y: cada una con su encabezado sencillo
-- sobre su panel de filas. grupos: { { name, controls } }. Lo que no se pone,
-- se esconde. -> la y de abajo
local function layoutSections(view, groups, y)
	for _, fila in pairs(view.cache) do fila:Hide() end
	local total, vieja = #groups, view.psVieja
	for n = 1, total do
		local g = groups[n]
		local enc = piezaDeVista(view, "headers", n, function() return P.EncabezadoSeccion(view, { plain = true }) end)
		local panel = piezaDeVista(view, "panels", n, function() return P.PanelFila(view) end)
		enc:SetShown(g.name ~= "")
		if g.name ~= "" then
			P.PonerSeccion(enc, T(g.name))
			enc:ClearAllPoints()
			enc:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			enc:SetWidth(win.BodyWidth)
			y = y + P.ALTO_SECCION
		end
		y = O.Rows(view, g.controls, y, view.cache, panel)
		if vieja and vieja() then return y end
		if n < total then y = y + SECTION_GAP end
	end
	for _, campo in ipairs({ "headers", "panels" }) do
		local lista = view[campo]
		for i = total + 1, #lista do lista[i]:Hide() end
	end
	return y
end

-- Lo que dice una pestaña sin nada que mostrar (su módulo no está cargado).
local function vistaVacia(view, p)
	for _, fila in pairs(view.cache) do fila:Hide() end
	for _, campo in ipairs({ "headers", "panels" }) do
		for _, x in ipairs(view[campo]) do x:Hide() end
	end
	if rawget(view, "Preview") then view.Preview:Hide() end
	local vacio = rawget(view, "Empty")
	if not vacio then
		vacio = texto(view, "note", "textMuted")
		vacio:SetWordWrap(true)
		view.Empty = vacio
	end
	vacio:SetText(p.empty or T("Aún no hay nada que ajustar aquí: el módulo de esta página no está cargado."))
	vacio:SetWidth(win.BodyWidth)
	vacio:ClearAllPoints()
	vacio:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -24)
	vacio:Show()
	view.empty = true
	return 80
end

-- Un marco para una vista en el cuerpo de la ventana, a todo su ancho, con
-- dónde guardar sus filas, encabezados y paneles.
function Pr.vistaNueva()
	local cuerpo = win.Body
	local v = CreateFrame("Frame", nil, cuerpo)
	if Pr.naceOculta then v:SetAlpha(0) end -- (1.7.2: mientras se arma por partes; luego entra con su fundido)
	v:SetPoint("TOPLEFT", cuerpo, "TOPLEFT", 0, 0)
	v:SetPoint("RIGHT", cuerpo, "RIGHT", 0, 0)
	v.cache, v.headers, v.panels = {}, {}, {}
	return v
end

-- Una vista = una pestaña de una página en su propio marco (se arma una vez).
local function buildView(p, t, hecha)
	local view = hecha or Pr.vistaNueva()
	if p.custom and t.name == "" then
		p.custom(view)
		return view
	end
	view.Refresh = function()
		local grupos = {}
		for _, sec in ipairs(t.sections) do
			local lista = visible(sec)
			if lista[1] then grupos[#grupos + 1] = { name = sec.name, controls = lista } end
		end
		if not grupos[1] then return vistaVacia(view, p) end
		view.empty = false
		if rawget(view, "Empty") then view.Empty:Hide() end
		local y = 16
		-- La vista previa de la pestaña, sobre sus secciones.
		if t.preview then
			local previa = rawget(view, "Preview") or t.preview(view)
			view.Preview = previa
			previa:ClearAllPoints()
			previa:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			previa:Show()
			y = y + previa:Layout(win.BodyWidth) + SECTION_GAP
		end
		return layoutSections(view, grupos, y) + 24
	end
	return view
end

---------------------------------------------------------------------------
-- El buscador de ajustes: cada ajuste a la vista, de todas las páginas, en una
-- sola página de resultados. Perdona: una pista vaga o con un error de dedo
-- igual encuentra el ajuste. Las palabras de un ajuste se arman una vez
-- (palabrasDe): su nombre; sus palabras escondidas (`search`) y las de su
-- clave («autoAccept»: auto, accept), con su nombre en inglés en un cliente
-- traducido; su sección, pestaña y página; su descripción. Cómo se puntúa:
-- UI/BuscarAjustes.lua (AlfaBase.BuscarAjustes).
---------------------------------------------------------------------------

local searchView
local function Ba() return B.BuscarAjustes end
local function fold(s) return Ba().Plegar(s) end
O.SINONIMOS = B.BuscarAjustes and B.BuscarAjustes.SINONIMOS or {}

-- El texto que ves -> su inglés (así «minimap» encuentra «Minimapa» en
-- cualquier idioma). Se arma en la primera búsqueda con el inglés de la
-- interfaz propia (AlfaBase.Ingles, Interfaz/Textos*.lua): la clave en español
-- y su traducción al idioma del cliente dan las dos ese inglés.
local english
local function englishOf(s)
	if not english then
		local juntos, claves = {}, {}
		local EN = type(B.Ingles) == "table" and B.Ingles or {}
		-- (cede entre una y otra: las claves se sacan antes, por si un paquete de idioma agrega textos mientras)
		for es in pairs(EN) do claves[#claves + 1] = es end
		for _, es in ipairs(claves) do
			B.Respiro()
			local en = EN[es]
			if type(es) == "string" and type(en) == "string" then
				if es ~= en then juntos[es] = en end
				local tr = T(es)
				if type(tr) == "string" and tr ~= en then juntos[tr] = en end
			end
		end
		english = juntos
	end
	return s and english[s]
end

-- Las palabras de un ajuste, guardadas en él mientras su nombre no cambie (el
-- de una función de nombre cambia con el idioma).
local function palabrasDe(c)
	local nombre = labelOf(c) or ""
	local g = c.psFind
	if g and g.label == nombre then return g end
	local C = Ba().CAMPO
	local clave = type(c.key) == "string" and (c.key:match("[^.]+$"):gsub("(%l)(%u)", "%1 %2")) or nil
	g = Ba().Palabras({
		{ nombre, C.NOMBRE, true }, { c.search, C.TERMINOS, true }, { clave, C.CLAVE, true },
		{ englishOf(nombre), C.TERMINOS, true }, { T(c.section), C.LUGAR, true }, { T(c.tab), C.LUGAR, true },
		{ c.page and O.PageLabel(c.page), C.LUGAR, true }, { c.page and T(c.page.label or c.page.name), C.LUGAR, true },
		{ helpOf(c), C.AYUDA, false },
	})
	g.label = nombre
	c.psFind = g
	return g
end

-- La consulta de ahora (Ba().Consulta) y cuántas palabras tiene.
local consulta
local function parseQuery(q)
	consulta = Ba().Consulta(q)
	return consulta and consulta.n or 0
end
local function placeBonus(cual, ...) return cual and Ba().BonoLugar(cual, ...) or 0 end

-- Cada ajuste que se puede mostrar, de todas las páginas, una vez: fn(c, página, pestaña).
local function cadaAjuste(fn)
	for _, pg in ipairs(pageList) do
		for _, t in ipairs(pg.tabs) do
			for _, sec in ipairs(t.sections) do
				for _, c in ipairs(sec.controls) do
					if available(c) then fn(c, pg, t) end
				end
			end
		end
	end
end

-- «¿Quisiste decir…?»: hasta tres nombres cerca de lo buscado cuando nada coincide.
local function suggest(mia)
	local cercanos = {}
	cadaAjuste(function(c)
		B.Respiro()
		local g = palabrasDe(c)
		local v = Ba().Cercania(mia, g)
		if v > 0 then cercanos[#cercanos + 1] = { nombre = g.label, v = v, n = #cercanos } end
	end)
	table.sort(cercanos, function(x, y)
		if x.v ~= y.v then return x.v > y.v end
		return x.n < y.n
	end)
	local out, dichos = {}, {}
	for _, e in ipairs(cercanos) do
		if #out >= 3 then break end
		if e.nombre ~= "" and not dichos[e.nombre] then
			dichos[e.nombre] = true
			out[#out + 1] = e.nombre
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
-- filas de las páginas que aún no abriste, del índice (filasDeIndice).
---------------------------------------------------------------------------
local filasKit = setmetatable({}, { __mode = "k" }) -- página -> { control de búsqueda, ... }

local function nuevoDeFila(p, clave, titulo, texto)
	local c = { kind = "button", icon = "search", label = titulo, button = T("Ver"), page = p, psClave = clave, psFilaKit = true,
		help = type(texto) == "string" and texto ~= "" and texto or nil,
		search = clave and (clave:match("[^.]+$"):gsub("(%l)(%u)", "%1 %2")) or nil }
	c.onClick = function() O.IrAlAjuste({ key = c.psClave, label = c.label }, p.key, "") end
	return c
end

-- El control de búsqueda de una fila (el mismo mientras su título no cambie).
local function controlDeFila(p, fila, d)
	local ctl = rawget(fila, "Control")
	local clave = type(ctl) == "table" and rawget(ctl, "alfaClave") or nil
	if type(clave) ~= "string" then clave = nil end
	local c = rawget(fila, "psBuscar")
	if c and c.label == d.titulo and c.psClave == clave then return c end
	c = nuevoDeFila(p, clave, d.titulo, d.texto)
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
-- 1.7.9 (20): al abrir con un clic, las filas de la página para el buscador se juntan en el cuadro siguiente (recorrer la
-- vista entera no se ve). Quien busca las pide antes (filasDeIndice): el buscador nunca lee un índice a medias.
local indexPendiente = setmetatable({}, { __mode = "k" }) -- página -> vista
local function indexarPendientes()
	for p, view in pairs(indexPendiente) do
		indexPendiente[p] = nil
		B.Intentar("ventana.indexarFilas", indexarFilas, p, view)
	end
end
O.IndexarPendientes = indexarPendientes -- (para el banco)

-- 1.7.2 (memoria): las filas de las páginas propias que no has abierto, del índice ya hecho (UI/IndiceFilas.lua,
-- tools/indice_ajustes.py). Antes, la primera búsqueda armaba todas las páginas a escondidas para saberlo: ~8 MB que
-- el juego ya no deja soltar y un cuadro de 25 a 60 ms por página. Al abrir una página mandan sus filas de verdad.
local indiceLeido = false
local function filasDeIndice()
	if next(indexPendiente) ~= nil then indexarPendientes() end
	if indiceLeido or type(AlfaBase.IndiceFilas) ~= "string" then return end
	indiceLeido = true
	local Nu = rawget(_G, "AlfaNucleo")
	local tr = type(Nu) == "table" and Nu.TextoDe or T
	local porPagina = {}
	for _, p in ipairs(pageList) do if p.custom and not filasKit[p] then porPagina[p.key] = p end end
	for pagina, clave, titulo, texto in AlfaBase.IndiceFilas:gmatch("([^\t\n]+)\t([^\t\n]*)\t([^\t\n]+)\t([^\n]*)") do
		local p = porPagina[pagina]
		if p then
			local juntos = titulo:match("^%+(.+)")
			if juntos then -- («+Mayús|clic izquierdo»: varios textos en uno)
				titulo = juntos:gsub("[^|]+", tr):gsub("|", " + "):gsub("^%l", string.upper)
			else titulo = tr(titulo) end
			local l = filasKit[p]
			if not l then l = {} filasKit[p] = l end
			l[#l + 1] = nuevoDeFila(p, clave ~= "" and clave or nil, titulo, texto ~= "" and tr(texto) or nil)
		end
	end
	AlfaBase.IndiceFilas = nil
end
O.FilasKit = function(key)
	filasDeIndice()
	for _, p in ipairs(pageList) do if p.key == key then return filasKit[p] end end
	return nil
end

-- Lo buscado en todos los ajustes -> grupos { { title = "Página · Pestaña",
-- controls, best, pageKey, tabName } }, cuántos, sugerencias. Cada ajuste una
-- vez (uno que sale en dos páginas, en la primera); en cada grupo, el que más
-- se parece primero; y primero el grupo con el mejor (y su página o pestaña
-- llamada como lo buscado). Sin nada: hasta tres sugerencias.
function O.Search(q)
	local grupos, total = {}, 0
	if parseQuery(q) == 0 then return grupos, 0 end
	local mia = consulta
	filasDeIndice()
	local vistos, orden = {}, 0
	for _, pg in ipairs(pageList) do
		for _, t in ipairs(pg.tabs) do
			local lista, mejor = nil, 0
			local function medir(c)
				B.Respiro()
				orden = orden + 1
				local clave = c.key or c.psClave
				if not available(c) or (clave and vistos[clave]) then return end
				local v = Ba().Puntaje(mia, palabrasDe(c))
				if v <= 0 then return end
				if clave then vistos[clave] = true end
				c.psScore, c.psOrder = v, orden
				lista = lista or {}
				lista[#lista + 1] = c
				if v > mejor then mejor = v end
			end
			-- 1.5.6: una sección que se llama como lo buscado también lleva al grupo arriba
			-- («minimapa» → Comodidades › Pantalla › Minimapa y coordenadas, que dejó de ser pestaña).
			local bonoSec, secNombre = 0, nil
			for _, sec in ipairs(t.sections) do
				local antes = lista and #lista or 0
				for _, c in ipairs(sec.controls) do medir(c) end
				if lista and #lista > antes and type(sec.name) == "string" and sec.name ~= "" then
					local b = placeBonus(mia, T(sec.name))
					if b > bonoSec then bonoSec, secNombre = b, T(sec.name) end
				end
			end
			-- 1.4.8 (U34): y las filas del Kit de la vista propia (pestaña "").
			if t.name == "" and pg.custom and filasKit[pg] then
				for _, c in ipairs(filasKit[pg]) do medir(c) end
			end
			if lista then
				table.sort(lista, function(x, y)
					if x.psScore ~= y.psScore then return x.psScore > y.psScore end
					return x.psOrder < y.psOrder
				end)
				local nombre = O.PageLabel(pg)
				local titulo = t.name ~= "" and (nombre .. "  \194\183  " .. T(t.name)) or nombre
				local bono = placeBonus(mia, nombre, T(pg.label or pg.name), T(t.name))
				if bonoSec > bono then bono, titulo = bonoSec, titulo .. "  \226\128\186  " .. secNombre end
				grupos[#grupos + 1] = { title = titulo,
					controls = lista, best = mejor + bono, order = #grupos + 1,
					pageKey = pg.key, tabName = t.name } -- Alfa 1.4.0 (60): para ir directo al ajuste
				total = total + #lista
			end
		end
	end
	if total == 0 then return grupos, 0, suggest(mia) end
	table.sort(grupos, function(x, y)
		if x.best ~= y.best then return x.best > y.best end
		return x.order < y.order
	end)
	return grupos, total
end

---------------------------------------------------------------------------
-- Alfa (1.2.8): Buscar en todo Alfa. Debajo de los ajustes, las misiones,
-- los raros y los PNJ que se llaman como lo que escribes. 1.5.0 (oleada 3):
-- con lo de Alfa: las misiones de AlfaDatos con su nombre del juego, los
-- raros que viste (AlfaRaros) y los PNJ del catálogo de la Enciclopedia (si
-- ya está armado). Con 3 letras o más, un momento después de la última tecla
-- (TODO_ESPERA), hasta TODO_POR_GRUPO por grupo. Un clic: la misión abre su
-- ficha de la Enciclopedia; un raro o un PNJ, la flecha a su lugar más cercano
-- (o su ficha si no se sabe dónde). Nada se carga en combate.
---------------------------------------------------------------------------
local TODO_GRUPOS = {
	{ kind = "quest", tipo = "mision", titulo = "Misiones", datos = true },
	{ kind = "rare", tipo = "raro", titulo = "Raros" },
	{ kind = "npc", tipo = "pnj", titulo = "PNJ", datos = true },
}
local TODO_POR_GRUPO, TODO_MIN, TODO_ESPERA = 5, 3, 0.3
local todo = { query = nil, grupos = nil, pendiente = false }
O.Todo = todo

local function encAPI()
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) == "table" and type(E.Abrir) == "function" then return E end
	return nil
end

local function todoDisponible() return encAPI() ~= nil end

-- Las misiones de AlfaDatos cuyo nombre (el del juego) lleva lo escrito.
local function buscarMisiones(fq, n)
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Cada and AD.Nombre) then return nil end
	if not (AD.Listo and AD.Listo()) and InCombatLockdown and InCombatLockdown() then return nil end
	local filas = {}
	AD.Cada("misiones", function(id)
		B.Respiro()
		-- (1.7.9, 52: las de tu registro ya salen arriba, en «Tus misiones»)
		if Pr.enRegistro and Pr.enRegistro[id] then return false end
		local nombre = AD.Nombre("mision", id)
		if type(nombre) == "string" and fold(nombre):find(fq, 1, true) then
			filas[#filas + 1] = { kind = "quest", id = id, title = nombre, subtitle = Pr.subMision(AD, id) }
		end
		return #filas >= n
	end)
	return filas
end
-- Los raros y tesoros que viste (el historial de AlfaRaros), con su nombre.
local function buscarRaros(fq, n)
	local R = rawget(_G, "AlfaRaros")
	local h = type(R) == "table" and type(R.Historial) == "function" and R.Historial() or nil
	if type(h) ~= "table" then return nil end
	local filas = {}
	for _, e in pairs(h) do
		if #filas >= n then break end
		if type(e) == "table" and type(e.name) == "string" and fold(e.name):find(fq, 1, true) then
			filas[#filas + 1] = { kind = e.kind == "treasure" and "treasure" or "rare", id = e.id, title = e.name,
				map = e.map, x = e.x, y = e.y }
		end
	end
	table.sort(filas, function(a, b) return a.title < b.title end)
	return filas
end
-- Los PNJ: los del catálogo de la Enciclopedia (solo si ya lo armó).
local function buscarPnj(_, n, q)
	local E = encAPI()
	if not (E and type(E.Resultados) == "function") then return nil end
	local ok, filas = pcall(E.Resultados, "pnj", q, n)
	return ok and filas or nil
end
TODO_GRUPOS[1].buscar, TODO_GRUPOS[2].buscar, TODO_GRUPOS[3].buscar = buscarMisiones, buscarRaros, buscarPnj
-- 1.5.6 (A2, pedido del equipo 1): los objetos del catálogo de la Enciclopedia (la primera
-- búsqueda lo arma por partes); su ficha la abre O.AbrirTodo con E.Abrir("item", id).
local function buscarObjetos(_, n, q)
	local E = encAPI()
	if not (E and type(E.Resultados) == "function") then return nil end
	local ok, filas = pcall(E.Resultados, "objeto", q, n)
	return ok and filas or nil
end
TODO_GRUPOS[#TODO_GRUPOS + 1] = { kind = "item", tipo = "objeto", titulo = "Objetos", buscar = buscarObjetos, datos = true }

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

---------------------------------------------------------------------------
-- 1.7.9 (51, 52, 58): «En todo Alfa», sin cargar nada a escondidas y con lo tuyo primero.
--   (52) «Tus misiones», arriba de todo: las de tu registro que llevan lo escrito, con «Nv 32 · zona» (la zona es su
--        encabezado en tu registro). Un clic te lleva (AlfaRuta.LlevameMision); Mayús+clic, su ficha. Las demás de
--        «Misiones» también dicen su nivel y su zona (de los datos de Alfa).
--   (51) Sin los datos de Alfa cargados, buscar un ajuste ya no los carga (antes, 3 letras cualquiera cargaban misiones,
--        PNJ y objetos: ~1 carga por sesión aunque buscaras «sonido»). En su lugar, «Buscar también en las misiones»:
--        tu clic los carga (fuera de pelea) y busca otra vez.
--   (58) «En tus bolsas y banco»: hasta 5 objetos de lo que Alfa guardó de tus personajes (AlfaBolsas.Buscar: solo
--        lee lo guardado), lo tuyo primero. Clic: la página Bolsas con esa búsqueda.
---------------------------------------------------------------------------
do
	local function secreto(v)
		local Cl = B.Cliente
		return Cl and Cl.Secreto and Cl.Secreto(v) or false
	end
	local function numero(v)
		if secreto(v) then return nil end
		v = tonumber(v)
		if v == nil or v ~= v then return nil end
		return v
	end
	local function nivelZona(nivel, zona)
		nivel = numero(nivel)
		if nivel and nivel <= 0 then nivel = nil end
		zona = B.Texto(zona)
		if nivel and zona then return string.format(T("Nv %d · %s"), nivel, zona) end
		if nivel then return string.format(T("Nv %d"), nivel) end
		return zona
	end
	-- Tu registro, en su orden: { { qid, titulo, zona } } (la zona, su encabezado; lo secreto no se lee).
	function Pr.registro()
		local out = {}
		local Q = rawget(_G, "C_QuestLog")
		if not (type(Q) == "table" and Q.GetNumQuestLogEntries and Q.GetInfo) then return out end
		local ok, n = pcall(Q.GetNumQuestLogEntries)
		n = ok and numero(n) or 0
		local cab
		for i = 1, n do
			local ok2, info = pcall(Q.GetInfo, i)
			if ok2 and type(info) == "table" then
				local esCab, oculta = info.isHeader, info.isHidden
				if secreto(esCab) then esCab = false end
				if secreto(oculta) then oculta = false end
				if esCab then
					cab = B.Texto(info.title)
				elseif not oculta then
					local id = numero(info.questID)
					if id and id > 0 then out[#out + 1] = { qid = id, titulo = B.Texto(info.title), zona = cab } end
				end
			end
		end
		return out
	end
	-- (52) las de tu registro que llevan lo escrito; anota cuáles enseña (Pr.enRegistro) para no repetirlas abajo.
	-- (revisión: solo las que enseña; las que pasan del tope de n siguen saliendo en «Misiones»)
	function Pr.buscarTuyas(fq, n)
		local filas, en = {}, {}
		Pr.enRegistro = en
		local Cl = B.Cliente
		for _, m in ipairs(Pr.registro()) do
			if #filas >= n then break end
			local t = m.titulo or (Cl and Cl.TituloMision and Cl.TituloMision(m.qid))
			if type(t) == "string" and fold(t):find(fq, 1, true) then
				en[m.qid] = true
				local nv = Cl and Cl.NivelMision and Cl.NivelMision(m.qid)
				filas[#filas + 1] = { kind = "quest", tuya = true, id = m.qid, title = t, subtitle = nivelZona(nv, m.zona) }
			end
		end
		return filas
	end
	-- (52) «Nv 32 · zona» de una misión de los datos de Alfa (ya cargados: solo se llama desde buscarMisiones).
	function Pr.subMision(AD, id)
		local ok, m = pcall(AD.Mision, id)
		if not (ok and type(m) == "table") then return nil end
		local Cl = B.Cliente
		local zona
		local area = tonumber(m.area)
		if area and area > 0 and Cl then
			local okM, mz = pcall(AD.MazmorraDeArea or function() end, area)
			if okM and mz and Cl.NombreArea then
				local okA, nom = pcall(Cl.NombreArea, area)
				zona = okA and nom or nil
			else
				local okP, mapa = pcall(AD.MapaDeArea or function() end, area)
				if okP and mapa and Cl.NombreMapa then
					local okN, nom = pcall(Cl.NombreMapa, mapa)
					zona = okN and nom or nil
				end
			end
		end
		return nivelZona(m.nivel, zona)
	end
	-- (58) lo de tus bolsas y bancos (lo guardado por Alfa_Bolsas).
	function Pr.buscarBolsas(q, n)
		local Bo = rawget(_G, "AlfaBolsas")
		if not (type(Bo) == "table" and type(Bo.Buscar) == "function") then return nil end
		local lista = Bo.Buscar(q, n)
		local filas = {}
		for _, x in ipairs(type(lista) == "table" and lista or {}) do
			filas[#filas + 1] = { kind = "bolsa", id = x.id, title = tostring(x.nombre or x.id), subtitle = x.texto, banco = x.banco or nil, texto = q }
		end
		return filas
	end
	-- (51) ¿Los datos de Alfa están sin cargar? (entonces misiones, PNJ y objetos esperan tu clic)
	function Pr.sinDatos()
		local AD = rawget(_G, "AlfaDatos")
		return type(AD) == "table" and type(AD.Listo) == "function" and not AD.Listo()
	end
	-- (51) tu clic: los carga (fuera de pelea) y busca otra vez.
	function Pr.cargarDatos()
		if InCombatLockdown and InCombatLockdown() then
			local Nu = rawget(_G, "AlfaNucleo")
			if type(Nu) == "table" and Nu.Imprimir and Nu.FueraDeCombate then
				Nu.Imprimir(T("Lo busco en cuanto termine la pelea."))
				Nu.FueraDeCombate("buscador.datos", Pr.cargarDatos)
			end
			return
		end
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) == "table" and type(AD.Cargar) == "function" then B.Intentar("buscador.datos", AD.Cargar) end
		if Pr.rebuscar then Pr.rebuscar() end
	end
end

-- 1.8.3 (25): los lugares (zonas, ciudades, mazmorras y tus marcadores) en el mismo buscador. Quien sabe de mapas
-- (Alfa_Mundo/Buscar.lua) pone O.FuenteLugares(texto, n) -> { { title, subtitle, ir = fn(verEnMapa) } }; aquí solo se pregunta.
function Pr.buscarLugares(q, n)
	local f = O.FuenteLugares
	if type(f) ~= "function" then return nil end
	local lista = f(q, n)
	local filas = {}
	for _, x in ipairs(type(lista) == "table" and lista or {}) do
		if #filas >= n then break end
		if type(x) == "table" and type(x.ir) == "function" and type(x.title) == "string" then
			filas[#filas + 1] = { kind = "lugar", id = x.title, title = x.title, subtitle = x.subtitle, ir = x.ir }
		end
	end
	return filas
end

-- -> { { kind, titulo, filas = { result, ... } }, ... }
function O.BuscarTodo(q)
	local grupos = {}
	Pr.enRegistro = nil
	if letras(q) < TODO_MIN then return grupos end
	local fq = fold((tostring(q):gsub("^%s*/?alfa%s+", ""):gsub("^%s+", ""):gsub("%s+$", "")))
	if fq ~= "" then
		-- 1.7.9 (52): tus misiones, arriba de todo
		local okT, tuyas = B.Intentar("buscador.tuyas", Pr.buscarTuyas, fq, TODO_POR_GRUPO)
		if okT and type(tuyas) == "table" and #tuyas > 0 then grupos[#grupos + 1] = { kind = "quest", titulo = T("Tus misiones"), filas = tuyas } end
		local okLu, lugares = B.Intentar("buscador.lugares", Pr.buscarLugares, q, TODO_POR_GRUPO)
		if okLu and type(lugares) == "table" and #lugares > 0 then grupos[#grupos + 1] = { kind = "lugar", titulo = T("Lugares"), filas = lugares } end
		local cmds, teclas = {}, {}
		B.Intentar("buscador.comandos", buscarComandos, fq, cmds)
		B.Intentar("buscador.teclas", buscarTeclas, fq, teclas)
		if #cmds > 0 then grupos[#grupos + 1] = { kind = "comando", titulo = T("Comandos"), filas = cmds } end
		if #teclas > 0 then grupos[#grupos + 1] = { kind = "tecla", titulo = T("Atajos de teclado"), filas = teclas } end
	end
	if fq == "" then return grupos end
	if todoDisponible() then
		local sinDatos = Pr.sinDatos()
		for _, g in ipairs(TODO_GRUPOS) do
			B.Respiro()
			if sinDatos and g.datos then
				-- 1.7.9 (51): sin cargar nada: en lugar de las misiones, tu clic para buscar también ahí
				if g.kind == "quest" then
					grupos[#grupos + 1] = { kind = "cargar", titulo = T(g.titulo),
						filas = { { kind = "cargar", id = "datos", title = T("Buscar también en las misiones") } } }
				end
			else
				local ok, filas = B.LlamarCediendo(g.buscar, fq, TODO_POR_GRUPO, q)
				if ok and type(filas) == "table" and #filas > 0 then grupos[#grupos + 1] = { kind = g.kind, titulo = T(g.titulo), filas = filas } end
			end
		end
	end
	-- 1.7.9 (58): lo que llevas guardado
	B.Respiro()
	local okB, bolsas = B.LlamarCediendo(Pr.buscarBolsas, (tostring(q):gsub("^%s+", ""):gsub("%s+$", "")), TODO_POR_GRUPO)
	if okB and type(bolsas) == "table" and #bolsas > 0 then grupos[#grupos + 1] = { kind = "bolsa", titulo = T("En tus bolsas y banco"), filas = bolsas } end
	return grupos
end

-- Un resultado elegido: la ficha de la misión, la flecha al raro o al PNJ.
-- 1.7.9: una de tus misiones te lleva (Mayús: su ficha); «Buscar también en las misiones» carga los datos; un objeto
-- de tus bolsas abre la página Bolsas con esa búsqueda.
function O.AbrirTodo(r)
	if type(r) == "table" and r.kind == "cargar" then
		Pr.cargarDatos()
		return
	elseif type(r) == "table" and r.kind == "bolsa" then
		local Bo = rawget(_G, "AlfaBolsas")
		if type(Bo) == "table" and type(Bo.VerEnPagina) == "function" then B.Intentar("buscador.bolsas", Bo.VerEnPagina, r.title) end
		return
	elseif type(r) == "table" and r.kind == "quest" and r.tuya and not (IsShiftKeyDown and IsShiftKeyDown()) then
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.LlevameMision) == "function" then
			B.Intentar("buscador.llevame", R.LlevameMision, r.id)
			return
		end
	end
	if type(r) == "table" and r.kind == "lugar" and type(r.ir) == "function" then
		-- Clic: la flecha te lleva; Mayús+clic: verlo en el mapa de Alfa.
		B.Intentar("buscador.lugar", r.ir, IsShiftKeyDown and IsShiftKeyDown() and true or false)
		return
	end
	if type(r) == "table" and r.kind == "comando" then
		local Nu = rawget(_G, "AlfaNucleo")
		local Co = type(Nu) == "table" and Nu.Comandos
		if Co and type(Co.Escribir) == "function" and Co.Escribir(r.id) and win then win:Hide() end
		return
	elseif type(r) == "table" and r.kind == "tecla" then
		if B.CorrerComando then B.Intentar("buscador.teclas", B.CorrerComando, "teclas") end
		return
	end
	local E = encAPI()
	if not (E and type(r) == "table") then return end
	if (r.kind == "rare" or r.kind == "npc") and type(E.Flecha) == "function" then
		local ok, puesta = pcall(E.Flecha, r.kind, r.id)
		if ok and puesta then return end
	end
	B.Intentar("buscador.enciclopedia", E.Abrir, r.kind, r.id)
end

local renderSearch, pintarTodo, hideViews
local SEARCH_PER_GROUP, moreControl
-- 1.7.3: lo que escribes se busca por partes (Base/Pedazos.lua): de un jalón eran de 20 a 138 ms. Cada búsqueda
-- lleva su turno: la que se quedó vieja (escribiste otra letra, te fuiste a una página) se deja a medias.
local TOPE_BUSCAR = 10 -- ms por cuadro
local PRIMERAS_FILAS = 14 -- las que caben a la vista: listas antes de pintar
local turno = 0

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
			local mia = query
			B.EnPedazos(function()
				local grupos = O.BuscarTodo(mia)
				if mia ~= query then return end
				todo.query, todo.grupos = mia, grupos
				B.OtroCuadro()
				if mia == query then pintarTodo() end
			end, { tope = TOPE_BUSCAR })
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
			link.psTip = (r.kind == "quest" and r.tuya) and T("Clic: te llevo. Mayús+clic: su ficha.")
				or (r.kind == "quest") and T("Abrir su ficha en la Enciclopedia")
				or (r.kind == "cargar") and T("Carga los datos de Alfa una vez y busca también en misiones, PNJ y objetos.")
				or (r.kind == "bolsa") and (r.banco and T("Lo que viste la última vez en tus bolsas y bancos. Clic: abrir Bolsas.")
					or T("Lo que llevas en tus bolsas. Clic: abrir Bolsas."))
				or (r.kind == "comando") and T("Dejarlo escrito en tu chat: pulsa Enter para usarlo")
				or (r.kind == "tecla") and T("Abrir tus atajos para cambiarla")
				or (r.kind == "lugar") and T("Clic: la flecha te lleva. Mayús+clic: verlo en el mapa.")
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

---------------------------------------------------------------------------
-- 1.5.9: lo que se puede HACER, primero en el buscador (antes «entregar» daba
-- 30 interruptores y «candado», nada). Cada módulo trae las suyas:
--   O.Accion({ clave, texto (o función), icono, boton, palabras, hacer, si?, ayuda? })
-- palabras: con qué otras palabras se busca (español e inglés). si() -> ¿se puede ahora?
---------------------------------------------------------------------------
local ACCIONES_MAX = 5
local acciones, accionDe = {}, {}
function O.Accion(a)
	if type(a) ~= "table" or type(a.clave) ~= "string" or type(a.hacer) ~= "function" then return false end
	local c = { kind = "button", icon = a.icono or "ic-seguir", label = a.texto, button = a.boton or T("Ir"), search = a.palabras, help = a.ayuda,
		psAccion = a.clave, psSi = a.si, onClick = function() return B.Intentar("buscador." .. a.clave, a.hacer) end }
	if accionDe[a.clave] then acciones[accionDe[a.clave]] = c return true end
	acciones[#acciones + 1] = c
	accionDe[a.clave] = #acciones
	return true
end

function O.BuscarAcciones(q)
	local out = {}
	if parseQuery(q) == 0 then return out end
	local puntos, mia = {}, consulta
	for i, c in ipairs(acciones) do
		B.Respiro()
		local v = Ba().Puntaje(mia, palabrasDe(c))
		if v > 0 and (not c.psSi or B.Intentar("buscador.si", c.psSi)) then
			out[#out + 1] = c
			puntos[c] = v - i / 1000
		end
	end
	table.sort(out, function(x, y) return puntos[x] > puntos[y] end)
	for i = #out, ACCIONES_MAX + 1, -1 do out[i] = nil end
	return out
end

-- Lo suelto de la búsqueda de antes (lo que no son filas), fuera mientras se pinta la nueva.
local function esconderSueltos()
	local sv = searchView
	sv.Empty:Hide()
	sv.Hint:Hide()
	for _, w in ipairs(sv.Links) do w:Hide() end
	if sv.Enciclopedia then sv.Enciclopedia:Hide() end
	if sv.Lya then sv.Lya:Hide() end
	for _, w in ipairs(sv.LyaPreguntas or {}) do w:Hide() end
	if O.SinResultados then B.Intentar("buscador.sinResultados", O.SinResultados, sv, nil) end
	layoutTodo(nil, 0)
end

-- Llegó lo de «En todo Alfa»: solo se pinta eso, debajo de lo que ya está.
pintarTodo = function()
	local ya = searchView and searchView.psAbajo
	if not (ya and ya.q == query and ya.turno == turno and searchView:IsShown()) then return end
	Ar.Cuerpo(win, layoutTodo(todoPara(query), ya.y) + 16)
end

-- 1.7.9 (51): buscar otra vez lo escrito (tras cargar los datos con tu clic).
Pr.rebuscar = function()
	todo.query, todo.grupos = nil, nil
	if searchView and searchView:IsShown() then renderSearch() end
end

-- vieja() (solo por partes): ¿esta búsqueda ya no es la de ahora? Entonces se deja: nil.
renderSearch = function(vieja)
	if not vieja then turno = turno + 1 end
	if not searchView then
		searchView = Pr.vistaNueva()
		searchView.Empty = texto(searchView, "note", "textMuted")
		searchView.Hint = texto(searchView, "note", "textMuted")
		searchView.Hint:SetText(T("¿Quisiste decir…?"))
		searchView.Links = {}
		-- Sin ajustes que coincidan, quien escribe "cobre" o "lobo de guerra"
		-- quizá busca algo del juego: la Enciclopedia de Alfa (si está).
		searchView.Enciclopedia = P.Enlace(searchView, "", function()
			local E = rawget(_G, "AlfaEnciclopedia")
			if type(E) == "table" and type(E.Buscar) == "function" then B.Intentar("buscador.enciclopediaBuscar", E.Buscar, query) end
		end)
		searchView.Enciclopedia.psTip = nil
		searchView:Hide()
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
		if vieja and vieja() then return nil end
		searchView.psRes = { q = query, groups = groups, count = count, suggestions = suggestions }
	end
	-- Alfa (1.3.2): unos pocos por grupo (los que más coinciden) y «N más».
	if searchView.psQuery ~= query then searchView.psQuery, searchView.psOpen, searchView.psArriba = query, {}, true end
	local sections = {}
	-- 1.5.9: primero lo que puedes hacer.
	local hacer = corta and {} or O.BuscarAcciones(query)
	if #hacer > 0 then sections[1] = { name = T("Acciones"), controls = hacer } end
	-- 1.3.6: las páginas que se llaman como lo que buscas («pesca», «talentos»),
	-- con un botón que las abre.
	local paginas = corta and {} or O.SearchPages()
	if #paginas > 0 then
		local fila = {}
		for i, p in ipairs(paginas) do fila[i] = O.PageControl(p) end
		sections[#sections + 1] = { name = T("Páginas de Alfa"), controls = fila }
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
	-- 1.3.6: «nada» es sin ajustes, sin páginas y sin nada que hacer.
	local nada = count == 0 and #paginas == 0 and #hacer == 0
	-- 1.4.8 (U35): las preguntas de Lya, al final de lo que hay (sin nada, abajo
	-- de «Preguntarle a Lya», como enlaces).
	local lya = corta and {} or preguntasLya(query)
	if not nada and #lya > 0 then sections[#sections + 1] = { name = T("Pregúntale a Lya"), controls = lya } end
	if vieja then
		-- Las primeras filas se arman escondidas, con lo de antes todavía a la vista; luego se pinta todo junto.
		local listas = 0
		for _, s in ipairs(sections) do
			for _, c in ipairs(s.controls) do
				B.Respiro()
				if vieja() then return nil end
				if listas >= PRIMERAS_FILAS then break end
				if not searchView.cache[c] then filaDe(searchView, c, searchView.cache):Hide() end
				listas = listas + 1
			end
		end
		B.OtroCuadro()
		if vieja() then return nil end
		hideViews()
		searchView:Show()
	end
	-- 1.7.9: otra búsqueda (o recién llegas de una página) empieza arriba: con la página bajada, lo primero no se veía.
	if searchView.psArriba or not searchView.psEnBusqueda then P.DesplazarA(win.Scroll, 0) end
	searchView.psArriba = nil
	esconderSueltos()
	searchView.psAbajo, searchView.psVieja = nil, vieja
	local y = layoutSections(searchView, sections, 16)
	searchView.psVieja = nil
	if vieja and vieja() then return nil end
	searchView.Empty:SetShown(nada)
	local links = searchView.Links
	local shown = nada and suggestions and #suggestions or 0
	searchView.Hint:SetShown(shown > 0)
	local function arriba(marco, alto)
		marco:ClearAllPoints()
		marco:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -alto)
	end
	if nada then
		local dice = corta and T("Escribe un poco más para buscar.") or string.format(T("No encontré «%s» en Alfa."), query)
		searchView.Empty:SetText(dice)
		arriba(searchView.Empty, 24)
		y = 80
		-- «¿Quisiste decir…?» y cada sugerencia, un enlace que la busca.
		if shown > 0 then arriba(searchView.Hint, 56) end
		for i = 1, shown do
			local enlace = links[i] or P.Enlace(searchView, "", function(self)
				win.Search:SetText(self.psQuery)
				O.SetQuery(self.psQuery)
			end)
			if not links[i] then
				enlace.psTip = nil
				links[i] = enlace
			end
			enlace.psQuery = suggestions[i]
			P.TextoEnlace(enlace, suggestions[i])
			arriba(enlace, 56 + 24 * i)
			enlace:Show()
		end
		if shown > 0 then y = 56 + 24 * shown + 32 end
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
		elseif O.SinResultados then B.Intentar("buscador.sinResultados", O.SinResultados, searchView, nil) end
	else
		if searchView.Enciclopedia then searchView.Enciclopedia:Hide() end
		if searchView.Lya then searchView.Lya:Hide() end
		for _, link in ipairs(searchView.LyaPreguntas or {}) do link:Hide() end
		if O.SinResultados then B.Intentar("buscador.sinResultados", O.SinResultados, searchView, nil) end
	end
	for i = shown + 1, #links do links[i]:Hide() end
	searchView.psAbajo = { q = query, turno = turno, y = y }
	y = layoutTodo(todoPara(corta and "" or query), y)
	-- 1.3.6: la barra de secciones solo cambia al entrar a la búsqueda, no en
	-- cada búsqueda.
	if not searchView.psEnBusqueda and O.RefreshNav then O.RefreshNav() end
	searchView.psEnBusqueda = true
	if O.LyaHelp then O.LyaHelp(nil) end
	if Ar.IconoPagina then Ar.IconoPagina(win, "search") end
	Ar.Titulo(win, T("Buscar"), count == 0 and "" or count == 1 and T("1 ajuste coincide") or string.format(T("%d ajustes coinciden"), count))
	Ar.Pestanas(win, nil)
	searchView:Show()
	Ar.Cuerpo(win, y + 16)
	O.results = { groups = groups, count = count, suggestions = suggestions, acciones = hacer }
	return groups, count
end

---------------------------------------------------------------------------
-- Selection and rendering
---------------------------------------------------------------------------

-- A tab with nothing to show (its module is not loaded, or every control
-- needs something missing) is left out of the tab row, and a page with no
-- such tab out of the sidebar; declared pages fill as modules register.
local function tabHasControls(t)
	local hay = false
	for i = 1, #t.sections do
		local lista = t.sections[i].controls
		for j = 1, #lista do
			hay = hay or available(lista[j])
			if hay then return true end
		end
	end
	return false
end

-- Las pestañas que se ven de una página. Alfa (1.2.0): la vista propia es la
-- pestaña "" y va primero (se agrega si la página aún no la tiene); junto a
-- ella, las demás que tengan algo. Sin ninguna, la primera.
local function shownTabs(p)
	local propia
	if p.custom then
		for _, t in ipairs(p.tabs) do
			if t.name == "" and not propia then propia = t end
		end
		if not propia then
			propia = { name = "", sections = {} }
			p.tabs[#p.tabs + 1] = propia
		end
	end
	local lista = { propia }
	for _, t in ipairs(p.tabs) do
		local esPropia = p.custom and t.name == ""
		if not esPropia and tabHasControls(t) then lista[#lista + 1] = t end
	end
	if lista[1] == nil then lista = { p.tabs[1] } end
	return lista
end

-- Una página sale en la ventana si es propia, dice algo vacía o tiene algo que ajustar.
local function pageShown(p)
	if p.custom or p.empty then return true end
	local tiene = false
	for i = 1, #p.tabs do tiene = tiene or tabHasControls(p.tabs[i]) end
	return tiene
end

---------------------------------------------------------------------------
-- Las secciones de la ventana principal (docs/INTERFAZ.md, "Secciones").
-- Cada pagina vive en una seccion por su clave: la de SECCIONES, la que trae
-- su registro (spec.seccion) o la que le asigna O.AsignarSeccion; las demas
-- (las del motor y cualquier pagina desconocida) van a Ajustes. Thanks (los
-- mecenas de Polestar) no se muestra en la navegacion.
---------------------------------------------------------------------------

-- 1.5.9 (el menú simple que aprobó Toxic, y Planes, que él pidió de vuelta): siete nombres. Las claves de sección y de página son las
-- de siempre (enlaces, /alfa, la pestaña recordada y el buscador siguen igual); solo cambia dónde
-- sale cada página y cómo se llama en el menú (nombres: clave de página -> su nombre aquí).
--   abre     = fn() -> true: un clic en la sección hace eso en vez de abrir su página (el mapa)
--   acciones = pastillas que no son páginas (Elegir otra guía)
local function abrirMapaAlfa()
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.Abrir) ~= "function" then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	if win then win:Hide() end
	B.Intentar("ventana.mapa", Mu.Abrir)
	return true
end
O.AbrirMapaAlfa = abrirMapaAlfa
local SECCIONES = {
	{ key = "hoy", label = "Inicio", icon = "sec-hoy", pages = { "inicio" } },
	-- (1.7.1: la Enciclopedia volvió; la 1.5.9 la dejó fuera del menú y el enlace prometido nunca se puso)
	{ key = "aventura", label = "Misiones", icon = "ic-misiones", pages = { "rutas", "parati", "mazmorras", "enciclopedia" }, -- (1.8.1: «Para ti», el lanzador, Alfa_Rutas/VistaParaTi.lua)
		nombres = { rutas = "Mis misiones" },
		acciones = { { key = "elegirGuia", label = "Elegir otra guía", icon = "ic-guia", alClic = function() B.Emitir("SHOW_PICKER") end } } },
	{ key = "planes", label = "Planes", icon = "ic-lista", pages = { "planes" } },
	{ key = "oficios", label = "Oficios y oro", icon = "sec-oficios", pages = { "oficios", "recoleccion", "pesca", "comercio" },
		nombres = { recoleccion = "Juntar", pesca = "Pescar", comercio = "Vender y subastar" } },
	{ key = "personaje", label = "Mi personaje", icon = "sec-personaje", pages = { "builds", "combate", "curacion", "bolsas", "dia" },
		nombres = { curacion = "Grupo y curación" } },
	{ key = "mundo", label = "Mapa", icon = "ic-mapa", pages = { "mundo" }, nombres = { mundo = "Mapa" }, abre = abrirMapaAlfa },
	{ key = "manada", label = "Manada", icon = "sec-manada", pages = { "manada", "lya" }, nombres = { manada = "Mi manada" } },
}
local AJUSTES = { key = "ajustes", label = "Ajustes", icon = "sec-ajustes", right = true }
local CAMPANA = "avisos" -- 1.3.7: la campanita de la barra (no es una sección: abre «Avisos»)
O.SECCIONES, O.AJUSTES = SECCIONES, AJUSTES
local OCULTAS = { thanks = true, guia = true } -- "Tu guia" quedo en Ruta (src/Alfa_Rutas)
local seccionDe, posicion = {}, {} -- page key -> section key, its place in the section
local nombreEn = {} -- 1.5.9: page key -> su nombre en el menú
local porSeccion = { [AJUSTES.key] = AJUSTES }
for _, s in ipairs(SECCIONES) do
	porSeccion[s.key] = s
	for i, k in ipairs(s.pages) do seccionDe[k], posicion[k] = s.key, i end
	for k, nombre in pairs(s.nombres or {}) do nombreEn[k] = nombre end
end
nombreEn.comodidades, nombreEn.discovery = "Ayudas automáticas", "Mazmorras y raros"
seccionDe.vista = AJUSTES.key -- (Paisaje y gráficos: es un ajuste del juego, no un lugar del mapa)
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
-- 1.5.9: en el menú manda el nombre de SECCIONES (nombres); el de su módulo sigue en el buscador.
function O.PageLabel(p)
	return T(nombreEn[p.key] or p.label or p.name)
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
	-- 1.5.9: primero el menú (SECCIONES y AsignarSeccion); luego la que pide el registro de la página.
	if seccionDe[p.key] then return seccionDe[p.key] end
	if p.seccion and porSeccion[p.seccion] then return p.seccion end
	return AJUSTES.key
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
	if parseQuery(query) == 0 then return out end
	local mia = consulta
	for _, p in ipairs(pageList) do
		if pageShown(p) and not OCULTAS[p.key] and placeBonus(mia, O.PageLabel(p), T(p.subtitle), T(p.label or p.name)) > 0 then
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

-- 1.7.9 (65): las páginas del menú que tú puedes esconder (Alfa_Nucleo/Modo.lua, «Tu menú, a tu medida»): las de
-- SECCIONES salvo Inicio (la primera: con ella abre la ventana) y las secciones que abren otra cosa (el mapa); también
-- las que ya escondiste. Esconder solo las quita de la barra: el buscador, N.Abrir y sus comandos las abren igual.
--   O.PaginasDelMenu() -> { { key, nombre, seccion, icono }, ... } en el orden del menú
function O.PaginasDelMenu()
	local out = {}
	for i, s in ipairs(SECCIONES) do
		if i > 1 and not s.abre then
			local lista = {}
			for _, p in ipairs(pageList) do
				if sectionOf(p) == s.key and pageShown(p) and not OCULTAS[p.key] then lista[#lista + 1] = p end
			end
			table.sort(lista, function(a, b) return (posicion[a.key] or 1000) < (posicion[b.key] or 1000) end)
			for _, p in ipairs(lista) do
				out[#out + 1] = { key = p.key, nombre = O.PageLabel(p), seccion = T(s.label), icono = p.icon or s.icon }
			end
		end
	end
	return out
end

local function sectionItems()
	local items = {}
	for _, s in ipairs(SECCIONES) do
		local pages = pagesOf(s.key)
		if #pages > 0 then
			local dot = false
			for _, p in ipairs(pages) do if p.dot and p.dot() then dot = true end end
			items[#items + 1] = { key = s.key, label = T(s.label), icon = s.icon, dot = dot }
			-- 1.3.7: «10/12» cuando sigues casi todas las guías que caben (AlfaRuta.CuentaPlanes).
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

-- 1.9.1 (39): lo que nunca abriste se junta en «Más», al final de la fila; al abrirla vuelve a su lugar (AlfaNucleo.Uso.Plegada).
local MAS = "mas"
local function kitDeAlfa()
	local Nu = rawget(_G, "AlfaNucleo")
	return type(Nu) == "table" and Nu or nil
end
local function sinUsar(clave)
	local Nu = kitDeAlfa()
	if not (Nu and Nu.Kit and Nu.Kit.Menu and Nu.Uso and Nu.Uso.Plegada) then return false end
	local ok, si = pcall(Nu.Uso.Plegada, clave)
	return ok and si == true
end
local function abrirMas(guardadas)
	local Nu = kitDeAlfa()
	for _, b in ipairs(win.pillButtons or {}) do
		if b:IsShown() and b.psKey == MAS then
			return Nu.Kit.Menu(b, guardadas, nil, function(clave) O.Select(clave, nil, true) end)
		end
	end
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
		-- 1.5.9: «Mapa» abre el mapa, sin página en medio (en pelea, su página).
		local s = porSeccion[k]
		if s and s.abre and s.abre() then return end
		O.SelectSection(k, true)
	end)
	pintarCampana(items)
	if searching or not current then
		Ar.Pildoras(win, nil)
		return
	end
	local pages = pagesOf(active)
	local acciones = porSeccion[active] and porSeccion[active].acciones or nil
	if #pages <= 1 and not acciones then
		Ar.Pildoras(win, nil)
		return
	end
	local pills, guardadas = {}, {}
	for i, p in ipairs(pages) do
		local punto = p.dot and p.dot() or nil
		-- (1.9.1, 39: la primera, la que ves y la que trae algo nuevo siempre están a la vista)
		if i > 1 and p ~= current and not punto and sinUsar(p.key) then
			guardadas[#guardadas + 1] = { valor = p.key, texto = O.PageLabel(p), icono = p.icon }
		else
			pills[#pills + 1] = { key = p.key, label = O.PageLabel(p), icon = p.icon, dot = punto }
		end
	end
	-- 1.5.9: pastillas que no son páginas («Elegir otra guía» abre la biblioteca).
	local porClave = {}
	for _, a in ipairs(acciones or {}) do
		pills[#pills + 1] = { key = a.key, label = T(a.label), icon = a.icon }
		porClave[a.key] = a
	end
	if guardadas[1] then pills[#pills + 1] = { key = MAS, label = T("Más"), tip = T("Páginas que no has abierto") } end
	Ar.Pildoras(win, pills, current.key, function(k)
		if k == MAS then return abrirMas(guardadas) end
		if porClave[k] then return B.Intentar("ventana.pastilla", porClave[k].alClic) end
		O.Select(k, nil, true)
	end)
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
					if B.Texto(texto) then -- (1.7.8: el secreto primero)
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
-- 1.8.2 (36): «la última que usaste en ella» también tras /reload o al volver a entrar (AlfaCharDB.ui.optionsSecciones):
-- Mis misiones abrió 88 veces y no siempre donde Toxic la había dejado.
function O.SelectSection(key, porPartes)
	local pages = pagesOf(key)
	local want = ultima[key]
	if not want then
		local u = Pr.estadoVentana(false)
		want = type(u) == "table" and type(u.optionsSecciones) == "table" and u.optionsSecciones[key] or nil
	end
	for _, p in ipairs(pages) do
		if p.key == want then return O.Select(p.key, nil, porPartes) end
	end
	if pages[1] then O.Select(pages[1].key, nil, porPartes) end
end

-- -> page, the tab an old page key points at (nil: the page's first). A
-- page's own key wins over an alias of the same name.
local function pageByKey(key)
	if not key then return nil end
	local clave = keyOf(key)
	local propia = paginaConClave(clave)
	if propia then return propia end
	local vieja = ALIASES[clave]
	if not vieja then return nil end
	local p = paginaConClave(vieja[1])
	if p then return p, vieja[2] end
	return nil
end

-- 1.3.6: `keep` (la vista que se va a mostrar) no se oculta: ocultarla y volver
-- a mostrarla reiniciaba sus relojes (Hoy, La Jauría) y la rehacía otra vez.
hideViews = function(keep)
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
	return string.format(T("Todos los ajustes de %s vuelven a como venían."), p.name)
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
	if not ok then B.Error(err) end
	if pintarDeshacer then pintarDeshacer() end
	return #ultimo.cambios
end
function O.OlvidarDeshacer() deshacer = {} if pintarDeshacer then pintarDeshacer() end end

-- 1.3.6: el pie se arma de nuevo solo si cambia su forma (con o sin
-- «Restablecer página»); al pasar de una página a otra solo cambia a qué
-- página apunta (pieDe), sin rehacer sus botones.
-- 1.5.6 (N9, decisión de Toxic): «Recargar» pregunta antes, y en Hoy y en las
-- páginas de contenido (Planes, Aventura, Personaje, Mundo, Oficios, Manada) el
-- pie lleva solo la versión con el Discord y «Cerrar» («Deshacer» sale solo un
-- momento, tras cambiar algo). «Restablecer página» y «Recargar» quedan en Ajustes.
function O.PreguntarRecargar()
	P.Modal({ title = T("¿Recargar la interfaz?"), icon = "reload", action = T("Recargar"),
		text = T("El juego vuelve a cargar tus addons y verás la pantalla de carga unos segundos. Tus ajustes y tu avance se quedan como están."),
		onAccept = function() if ReloadUI then ReloadUI() end end })
end

local pieDe, pieForma
local function renderFooter(p)
	pieDe = p
	local forma
	if p and sectionOf(p) ~= AJUSTES.key then forma = "contenido"
	elseif p and (#pageKeys(p) > 0 or p.restablecer) then forma = "restablecer"
	else forma = "simple" end
	if forma == pieForma and win.psPieHecho then
		if pintarDeshacer then pintarDeshacer() end
		return
	end
	pieForma, win.psPieHecho = forma, true
	local left = {}
	if forma == "restablecer" then
		left[#left + 1] = { label = T("Restablecer página"), opts = { icon = "reset", ghost = true }, onClick = function()
			local pagina = pieDe
			if not pagina then return end
			P.Modal({ title = T("¿Restablecer esta página?"), icon = "reset", danger = true, action = T("Restablecer página"),
				text = resetText(pagina),
				onAccept = function() O.ResetPage(pagina) end })
		end }
	end
	if forma ~= "contenido" then
		left[#left + 1] = { label = T("Recargar"), onClick = function() O.PreguntarRecargar() end, opts = { icon = "reload", ghost = true } }
	end
	-- 1.3.9 (39): «Deshacer», solo cuando hay algo que deshacer.
	left[#left + 1] = { label = T("Deshacer"), onClick = function() O.Deshacer() end, opts = { icon = "reset", ghost = true } }
	win.psDeshacerI = #left
	Ar.Pie(win, left, { { label = T("Cerrar"), onClick = function() win:Hide() end } })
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
		if not ok then B.Error(err) end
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
		if not ok then B.Error(err) end
		-- 1.8.9 (paginas, bateria): lo que hoy no aplica (una especialización que no es la tuya, una ayuda que tu cliente no
		-- trae) no está a la vista y «Restablecer página» no lo toca; «Restablecer todos» sí: si no, volvía a salir con lo
		-- que habías puesto el día que tu personaje o el juego cambiaran.
		for _, t in ipairs(p.tabs) do
			for _, s in ipairs(t.sections) do
				for _, c in ipairs(s.controls) do
					local k = c.key
					if k and not c.noReset and not GUARDAR_AL_RESTABLECER[k] and not available(c)
						and B.Ajuste(k) ~= B.AjusteDeFabrica(k) then
						n = n + 1
						B.PonerAjuste(k, nil)
					end
				end
			end
		end
	end
	-- 1.7.2 (45): y lo que moviste o acomodaste (la flecha, Lya, los avisos, el orden de Inicio). No están en ninguna
	-- página, así que se quedaban donde estaban aunque pidieras restablecer todo.
	for _, ruta in ipairs(Base.AjustesLibres()) do
		if Base.Ajuste(ruta) ~= nil then
			n = n + 1
			Base.PonerAjuste(ruta, nil)
		end
	end
	-- La escala de Alfa, si un ajuste suelto la quitó, vuelve (Kit/Estilos.lua).
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and Nu.Kit
	if K and type(K.RecuperarEscala) == "function" then B.Intentar("ventana.recuperarEscala", K.RecuperarEscala) end
	O.OlvidarDeshacer()
	if B.Emitir then B.Emitir("ALFA_RESTABLECIDO", n) end
	if win and win:IsShown() and current then B.Intentar("ventana.volverAPagina", O.Select, current.key, currentTab and currentTab.name) end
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
-- 1.7.2 (4): porPartes (un clic tuyo en la barra, en una pestaña o en el lobo): la página se arma o se llena en varios
-- cuadros en vez de en uno (la primera vez eran de 25 a 62 ms de un jalón). Lo que quepa en este cuadro se hace ya: una
-- página corta sale completa aquí mismo. Quien la abre desde el código (N.Abrir, N.Ventana) sigue teniéndola lista al volver.
Pr.TOPE_PAGINA = 10 -- ms por cuadro
Pr.TOPE_PREARMAR = 4
local armando -- el trabajo de la página que se está armando
local function terminarPagina()
	local t = armando
	armando = nil
	if t then t:Terminar() end
end
O.TerminarPagina = terminarPagina
function O.ArmandoPagina() return armando ~= nil end
-- (para el banco: la lista de páginas, y los ms por cuadro -> los de antes)
function O._paginas() return pageList end
function O._topePagina(ms) local antes = Pr.TOPE_PAGINA Pr.TOPE_PAGINA = ms or antes return antes end

---------------------------------------------------------------------------
-- 1.7.9 (20): abrir Alfa, fase por fase. Abrir o tocar la ventana dio 5 tirones de 32-60 ms sin causa: lo que corría
-- fuera del armado por partes (el armazón, mostrar la ventana, la barra y el título, el pie, el índice del buscador,
-- los avisos de la página) no lo medía nadie. Cada fase que tarda B.LENTO ms o más se dice en B.AlLento
-- (Alfa_Nucleo/Medidas.lua): el tirón sale con «ventana de Alfa barra y título «inicio»». Con un clic, lo que no se ve
-- al abrir (el índice del buscador y los avisos de la página) va al cuadro siguiente, y si antes de armar la página ya
-- se gastó su tope, la página empieza en el cuadro siguiente.
--   O.fases -> { { fase, ms, página }, ... } de la última apertura (para el banco)
---------------------------------------------------------------------------
local function relojMs()
	local f = rawget(_G, "debugprofilestop")
	return type(f) == "function" and f() or 0
end
O.fases = {}
Pr.abrirDesde = nil -- el reloj al empezar a abrir (mostrarVentana); vale solo en ese mismo cuadro (Pr.abrirCuadro)
local function cuadroDeAhora() return GetTime and GetTime() or 0 end
local function abriendo() return Pr.abrirDesde ~= nil and Pr.abrirCuadro == cuadroDeAhora() end
local function fase(nombre, desde, p)
	local ahora = relojMs()
	local d = ahora - desde
	local l = O.fases
	if #l < 30 then l[#l + 1] = { nombre, d, p and p.key or nil } end
	if d >= (B.LENTO or 6) and type(B.AlLento) == "function" then
		B.Intentar("ventana.lento", B.AlLento, "ventana de Alfa", nombre .. (p and " «" .. tostring(p.key) .. "»" or ""), d)
	end
	return ahora
end
O.Fase = fase -- (para el banco)

function O.Select(key, tabName, porPartes)
	if not win then return end
	local enApertura = abriendo()
	if not enApertura then O.fases = {} end
	local desdeSelect = relojMs()
	terminarPagina()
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
		-- 1.8.2 (36): la última página de cada sección (una clave por sección: chico)
		u.optionsSecciones = type(u.optionsSecciones) == "table" and u.optionsSecciones or {}
		u.optionsSecciones[sectionOf(p)] = p.key
	end
	p.views = p.views or {}
	local view = p.views[t.name]
	local nueva = view == nil
	local tf = fase("la página de antes", desdeSelect, p)
	if not porPartes then
		view = view or buildView(p, t)
		p.views[t.name] = view
		if nueva then tf = fase("armar la página", tf, p) end
	end
	hideViews(view)
	if searchView then searchView.psEnBusqueda, searchView.psRes = false, nil end
	renderNav()
	local tabs
	if #list > 1 or (list[1] and list[1].name ~= "") then
		tabs = {}
		for i, tt in ipairs(list) do tabs[i] = { key = tt.name, label = tt.name == "" and O.PageLabel(p) or T(tt.name) } end
	end
	Ar.Pestanas(win, tabs, t.name, function(name) O.Select(p.key, name, true) end)
	if Ar.IconoPagina then Ar.IconoPagina(win, O.IconoDePagina(p)) end
	Ar.Titulo(win, O.PageLabel(p), T(p.subtitle))
	lyaHelp(p)
	tf = fase("barra y título", tf, p)
	local otra = O.page ~= p
	-- La página ya armada: su alto, dónde la dejaste, el pie y su entrada.
	local function mostrar(h, conFundido)
		local tm = relojMs()
		view:SetHeight(h)
		view:Show()
		if p.custom and t.name == "" then
			if porPartes then
				-- (1.7.9, 20: el índice del buscador, en el cuadro siguiente; quien busque antes lo pide primero)
				indexPendiente[p] = view
				B.Despues(0, function()
					if indexPendiente[p] ~= view then return end
					local t0 = relojMs()
					indexPendiente[p] = nil
					B.Intentar("ventana.indexarFilas", indexarFilas, p, view)
					fase("índice del buscador", t0, p)
				end)
			else
				B.Intentar("ventana.indexarFilas", indexarFilas, p, view)
			end
		end
		Ar.Cuerpo(win, h)
		-- 1.3.6: al volver a una página, donde la dejaste (si sigue cabiendo); desde
		-- el buscador o la primera vez, arriba.
		local visto = not desdeBusqueda and view.psScrollVisto or 0
		local alto = win.Scroll.GetHeight and win.Scroll:GetHeight() or 0
		if type(alto) ~= "number" or alto <= 0 or visto > h - alto then visto = 0 end
		P.DesplazarA(win.Scroll, visto)
		tm = fase("mostrar la página", tm, p)
		renderFooter(p)
		tm = fase("el pie", tm, p)
		-- Switching pages is frequent: a short fade, no movement.
		-- Alfa 1.4.0 (82): al cambiar de página, la nueva entra con un fundido y
		-- un deslizamiento corto desde la derecha (O.Transicion); ui.reduceMotion
		-- deja solo un fundido breve. Volver a la misma página no se anima.
		if conFundido then O.Transicion(view, otra) end
		O.page, O.view = p, view
		fase("fundido", tm, p)
		-- Alfa (1.3.9, mejoras 35 y 53): la primera vez en cada página
		-- (Alfa_Bienvenida/PrimeraVez.lua): su clave, la pestaña y su subtítulo.
		-- 1.7.9 (20): con un clic, en el cuadro siguiente (si sigues en esa página): lo que la recibe no se ve al abrir.
		if B.Emitir then
			local sub = T(p.subtitle or "")
			if porPartes then
				B.Despues(0, function()
					if O.view ~= view or O.page ~= p or not (win and win:IsShown()) then return end
					local t0 = relojMs()
					B.Emitir("ALFA_PAGINA", p.key, t.name, sub)
					fase("avisos de la página", t0, p)
				end)
			else
				local t0 = relojMs()
				B.Emitir("ALFA_PAGINA", p.key, t.name, sub)
				fase("avisos de la página", t0, p)
			end
		end
	end
	-- 1.7.2: tras un cambio de estilo lo oculto se pinta en el fondo; los textos de esta página, antes de medirlos.
	local Ki = AlfaNucleo and AlfaNucleo.Kit
	if not porPartes then
		if Ki and Ki.DespertarEn then Ki.DespertarEn(view) end
		return mostrar(view.Refresh(), true)
	end
	O.page = p
	-- (una que ya estaba armada se ve desde ya, como la dejaste, mientras se pone al día)
	local yaVisible = not nueva and (tonumber(view:GetHeight()) or 0) > 1
	if yaVisible then
		Ar.Cuerpo(win, view:GetHeight())
		view:Show()
		O.Transicion(view, otra)
		O.view = view
	end
	local acabo
	-- 1.7.9 (20): lo que ya se gastó en este cuadro al abrir (el armazón, mostrar la ventana, la barra) cuenta: si llega al
	-- tope de la página, la página empieza en el cuadro siguiente (la que ya estaba armada se ve desde ya).
	local gastado = relojMs() - (enApertura and Pr.abrirDesde or desdeSelect)
	local tp, enClic = relojMs(), true
	local trabajo = B.EnPedazos(function()
		if gastado >= Pr.TOPE_PAGINA then B.OtroCuadro() end
		if nueva then
			Pr.naceOculta = true
			view = Pr.vistaNueva()
			Pr.naceOculta = nil
			view.alfaArmando = true
			view = buildView(p, t, view)
			p.views[t.name] = view
		end
		-- (mientras se llena, nadie más la llena: N.RehacerPagina lo apunta en alfaOtraVez y se hace al acabar)
		view.alfaArmando = true
		B.Llenando(true)
		if Ki and Ki.DespertarEn then Ki.DespertarEn(view) end
		return view.Refresh()
	end, { tope = Pr.TOPE_PAGINA, primero = math.max(3, Pr.TOPE_PAGINA - gastado), segundo = 3, alAcabar = function(ok, h)
		-- (acabó en el mismo cuadro del clic: lo que tardó armarla, sin lo de mostrarla, que mide sus fases)
		if enClic then fase("armar la página", tp, p) end
		acabo, armando = true, nil
		if view then view.alfaArmando = nil end
		if not ok then return end
		mostrar(h, not yaVisible)
		if view.alfaOtraVez then
			view.alfaOtraVez = nil
			B.Despues(0, function() if AlfaNucleo and AlfaNucleo.RehacerPagina then AlfaNucleo.RehacerPagina(view) end end)
		end
	end })
	enClic = false
	if not acabo then
		armando = trabajo
		fase("primer pedazo de la página", tp, p)
	end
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
		local oculta -- (1.9.1: dos filas con el mismo ajuste, la de la página corta y la de la completa: la que se ve)
		local function buscar(f, prof)
			if w or prof > 12 then return end
			for _, h in ipairs({ f:GetChildren() }) do
				local ctl = rawget(h, "Control")
				local d = rawget(h, "alfaDatos")
				if type(ctl) == "table" and ((c.key and rawget(ctl, "alfaClave") == c.key)
					or (type(d) == "table" and label and d.titulo == label)) then
					if h:IsVisible() then w = h return end
					oculta = oculta or h
				end
				buscar(h, prof + 1)
			end
		end
		buscar(view, 0)
		w = w or oculta
		-- (1.9.1: una página que arma esos ajustes hasta que se abren: los abre y se busca otra vez)
		local abrir = not w and rawget(view, "alfaDesplegar")
		if type(abrir) == "function" then
			abrir(c)
			buscar(view, 0)
			w = w or oculta
		end
	end
	-- 1.7.9 (67): una fila dentro de un grupo plegado (Estilo y sonido: copias, perfiles y errores; sonido, anuncios
	-- y centro con «Más») se despliega antes de buscarle lugar: su grupo, o uno de sus padres, sabe hacerlo.
	if w and view and not w:IsVisible() then
		local f, prof = w, 0
		while f and f ~= view and prof < 14 do
			local g = rawget(f, "alfaGrupo")
			local desplegar = rawget(f, "alfaDesplegar") or (type(g) == "table" and rawget(g, "alfaDesplegar"))
			if type(desplegar) == "function" then
				desplegar()
				break
			end
			f = f.GetParent and f:GetParent()
			prof = prof + 1
		end
	end
	-- 1.7.2: una fila que hoy no se ve (depende de otro ajuste): la de arriba en su grupo, casi siempre la que la prende.
	local filas = w and not w:IsShown() and type(rawget(w, "alfaGrupo")) == "table" and w.alfaGrupo.filas
	if filas then
		local antes
		for _, x in ipairs(filas) do
			if x == w then break end
			if x:IsShown() then antes = x end
		end
		w = antes or w
	end
	if not (w and w.GetTop and view.GetTop) then return false end
	if not w:IsVisible() then -- (1.9.1: plegada: baja hasta su grupo, pero no la da por enseñada)
		local f = w
		while f and f ~= view and not f:IsVisible() do f = f:GetParent() end
		if f and f ~= view then P.DesplazarA(win.Scroll, math.max(0, (view:GetTop() or 0) - (f:GetTop() or 0) - 40)) end
		return false
	end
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
	-- 1.5.9: si hay algo que hacer con ese nombre, es lo primero de la lista: Enter lo hace.
	local primera = O.BuscarAcciones(q or query)[1]
	if primera then
		primera.onClick()
		return true
	end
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

function O.VistaBusqueda() return searchView end -- (para el banco)

-- Al poner el cursor en la caja: las palabras de cada ajuste, en el fondo. Así la primera búsqueda ya las encuentra
-- (eran 100 de sus 138 ms).
local preparada = false
function O.PrepararBusqueda()
	if preparada then return end
	preparada = true
	B.EnPedazos(function()
		B.OtroCuadro()
		filasDeIndice()
		cadaAjuste(function(c) B.Respiro() palabrasDe(c) end)
		local listas = {} -- (cede: las listas se sacan antes, por si una página registra las suyas mientras)
		for _, l in pairs(filasKit) do listas[#listas + 1] = l end
		for _, l in ipairs(listas) do
			for _, c in ipairs(l) do B.Respiro() palabrasDe(c) end
		end
		for _, c in ipairs(acciones) do B.Respiro() palabrasDe(c) end
	end, { tope = Pr.TOPE_PREARMAR })
end

-- porPartes: lo que escribes en la caja (1.7.3). Desde el código, los resultados están al volver, como siempre.
function O.SetQuery(text, porPartes)
	terminarPagina()
	query = text or ""
	turno = turno + 1
	if not win then return end
	if query == "" then
		O.Select(current and current.key, currentTab and currentTab.name)
		return
	end
	if porPartes then
		local mio, mia = turno, query
		local function vieja() return mio ~= turno or mia ~= query end
		B.EnPedazos(function()
			B.Llenando(true) -- (una fila se arma entera: el respiro es entre una y otra)
			if renderSearch(vieja) then renderFooter(nil) end
		end, { tope = TOPE_BUSCAR })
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
	-- Todas las pestañas en el orden de la ventana: sección por sección, y Ajustes al final.
	local recorrido, aqui = {}, 0
	local secciones = {}
	for i, sec in ipairs(SECCIONES) do secciones[i] = sec.key end
	secciones[#secciones + 1] = AJUSTES.key
	for _, clave in ipairs(secciones) do
		for _, pg in ipairs(pagesOf(clave)) do
			for _, t in ipairs(shownTabs(pg)) do
				recorrido[#recorrido + 1] = { pg.key, t.name }
				if pg == current and t == currentTab then aqui = #recorrido end
			end
		end
	end
	local destino = recorrido[aqui + delta]
	if destino then O.Select(destino[1], destino[2]) end
end

-- The main window: the top shell (W.Shell, opts.top), its search over every
-- setting. The Discord mark sits in its footer.
local function build()
	win = Ar.Ventana("AlfaOptions", {
		-- 1.4.0 (82): con la barra lateral (W.SIDE): secciones en columna y la
		-- cabecera de la página con su ícono y el título en grande.
		top = true, lateral = true, title = "", scalePath = "ui.menuScale", searchPlaceholder = { T("Buscar en Alfa"), T("Buscar") },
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
				O.SetQuery(text, true)
			end)
		end,
	})
	O.frame = win
	-- Alfa 1.4.0 (60): Enter en el buscador va directo a lo primero que salió.
	if win.Search and win.Search.HookScript then
		win.Search:HookScript("OnEnterPressed", function(self)
			local q = self.GetText and self:GetText() or ""
			if type(q) == "string" and #q >= 2 then O.IrAlMejor(q) end
		end)
		win.Search:HookScript("OnEditFocusGained", O.PrepararBusqueda)
		-- 1.7.9 (39): cuántas búsquedas terminas aquí (N.Uso: solo la cuenta, nunca lo que escribes)
		local Nu = rawget(_G, "AlfaNucleo")
		local U = type(Nu) == "table" and rawget(Nu, "Uso")
		if type(U) == "table" and U.VigilarBuscador then U.VigilarBuscador(win.Search, "ventana") end
	end
	-- Alfa 1.4.0 (58): la X dice la tecla que abre y cierra esta ventana.
	if win.Close then win.Close.psTecla = "ALFA_OPTIONS" end
	-- 1.5.0 (U25): Tab / Mayús+Tab y Espacio con el ratón sobre la ventana (Kit/Ventanas.lua).
	if K.Teclado then K.Teclado(win) end
	-- A gamepad moves through the page (UI/Gamepad.lua); LB / RB step the tabs.
	local G = Pr.mando()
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
local function mostrarVentana(section, porPartes)
	-- 1.7.9 (20): cada fase de abrir, medida (O.Select sigue con las suyas)
	local anidada = abriendo()
	local t0 = relojMs()
	if not anidada then O.fases, Pr.abrirDesde, Pr.abrirCuadro = {}, t0, cuadroDeAhora() end
	if not win then build() t0 = fase("armazón", t0) end
	win:Show()
	fase("mostrar la ventana", t0)
	-- 1.3.2: sin página pedida, la última que viste en esta sesión.
	-- 1.4.3 (UX-A2): tras /reload, la que viste la última vez con este personaje.
	if not section and not O.ultimaVista then
		local u = Pr.estadoVentana(false)
		if type(u) == "table" and type(u.optionsPage) == "string" then O.ultimaVista = u.optionsPage end
	end
	local last = not section and O.ultimaVista and pageByKey(O.ultimaVista)
	if last and not listed(last) then last = nil end
	O.Select(section or (last and last.key) or defaultPage().key, nil, porPartes)
	if not anidada then Pr.abrirDesde = nil end
end

---------------------------------------------------------------------------
-- 1.5.6 (R7): la ventana de Alfa se arma en un rato libre después de entrar, oculta y
-- en dos partes (el armazón; un momento después, la página que abrirá primero: la
-- última que viste, o Hoy), fuera de combate y sin nada animándose a la vista. Antes
-- se armaba con el primer clic: 46 ms y 12 MB en ese cuadro (perfil.py --paginas).
-- Si abres Alfa antes, no hace falta: se arma como siempre.
-- En el banco solo con BANCO_PREARMAR = true (las escenas viejas cuentan con la
-- ventana sin armar hasta abrirla).
---------------------------------------------------------------------------
O.PREARMAR_S = 20  -- s después de entrar
O.PREARMAR_TOPE = 12 -- intentos (cada 5 s) antes de rendirse: la arma el primer clic
local function paginaDeEntrada()
	local key = O.ultimaVista
	if not key then
		local u = Pr.estadoVentana(false)
		if type(u) == "table" and type(u.optionsPage) == "string" then key = u.optionsPage end
	end
	local p = key and pageByKey(key)
	if p and not listed(p) then p = nil end
	return p or defaultPage()
end
local function sePuedeArmar()
	if InCombatLockdown and InCombatLockdown() then return false end
	if B.HayAnimacion and B.HayAnimacion() then return false end
	return true
end
-- -> "armada" | "espera" | "abierta" (ya la abriste) | "nada"
function O.Prearmar(intento)
	intento = tonumber(intento) or 1
	if win and win:IsShown() then return "abierta" end
	if not sePuedeArmar() then
		if intento < O.PREARMAR_TOPE then B.Despues(5, function() O.Prearmar(intento + 1) end) end
		return "espera"
	end
	-- Primera parte: el armazón.
	if not win then
		local t0 = debugprofilestop and debugprofilestop()
		build()
		win:Hide()
		O.prearmado = { armazon = t0 and debugprofilestop() - t0 or nil }
		B.Despues(0.5, function() O.Prearmar(intento) end)
		return "espera"
	end
	-- Segunda parte: la página que abrirá primero, con su pestaña.
	local p = paginaDeEntrada()
	if not p then return "nada" end
	local list = shownTabs(p)
	local nombre = O.PestanaRecordada(p.key)
	local t
	for _, tt in ipairs(list) do if tt.name == nombre then t = tt end end
	t = t or list[1]
	if not t then return "nada" end
	p.views = p.views or {}
	if p.views[t.name] then return "armada" end
	if armando then return "espera" end
	-- (si la página falla al armarse oculta, no se guarda: el primer clic la arma como siempre)
	-- 1.7.2 (4): de a poco, en varios cuadros (era un jalón de 25 a 60 ms veinte segundos después de entrar). Si la abres a
	-- medio armar, O.Select la termina primero.
	local bien
	local trabajo = B.EnPedazos(function()
		local view = Pr.vistaNueva()
		view.alfaArmando = true
		buildView(p, t, view)
		B.Llenando(true)
		view:SetHeight(view.Refresh() or 1)
		return view
	end, { tope = Pr.TOPE_PREARMAR, alAcabar = function(ok, view)
		bien, armando = ok, nil
		if not ok then return end
		view.alfaArmando, view.alfaOtraVez = nil, nil
		view:Hide()
		p.views[t.name] = view
		O.prearmado = O.prearmado or {}
		O.prearmado.pagina = p.key
	end })
	if not trabajo.acabado then armando = trabajo return "espera" end
	return bien and "armada" or "nada"
end
B.AlConectar(function()
	if rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_PREARMAR") ~= true then return end
	B.Despues(O.PREARMAR_S, function() O.Prearmar(1) end)
end)

---------------------------------------------------------------------------
-- 1.3.2: el menú de Alfa, uno solo para el clic derecho del ícono del
-- minimapa, la lista de addons y el botón Alfa del menú Esc.
---------------------------------------------------------------------------

-- 1.7.9 (39): por dónde abres Alfa (N.Uso, solo en tu PC). Quien la abre lo dice justo antes:
-- «tecla», «minimapa», «esc», «recuadro», «comando», «menu», «addons», «flotante», «juego».
function O.Puerta(nombre)
	local Nu = rawget(_G, "AlfaNucleo")
	local U = type(Nu) == "table" and rawget(Nu, "Uso")
	if type(U) == "table" and type(U.Puerta) == "function" then U.Puerta(nombre) end
end

-- Por el mismo mensaje que el clic del ícono: la puerta de Alfa_Nucleo manda
-- a la configuración a quien todavía no la termina.
local function abrirPagina(key)
	return function()
		O.Puerta("menu")
		if B.Oculto and B.Oculto() then B.Ocultar(false) end
		B.Emitir("SHOW_OPTIONS", key, true)
	end
end

-- Una fila que abre algo cierra antes el menú Esc del juego (si el menú se
-- abrió desde su botón Alfa); las que solo cambian de lista, no.
-- 1.5.0 (la mancha del juego): ya no lo cierra Alfa (HideUIPanel desde Alfa dejaba
-- el administrador de ventanas del juego con su mancha). El clic derecho del botón
-- Alfa del Esc lo cierra con el botón del juego (GameMenu.lua, Be.CerrarDelJuego);
-- si sigue abierto (en combate), Esc lo cierra.
function O.SalirDelEsc(items)
	return items
end

local MENU_OPTS = { point = "TOPRIGHT", relPoint = "BOTTOMLEFT", x = 4, y = 4 }

-- Lo que trae el menú, en orden (también para las pruebas): una tabla de filas como las de W.ShowMenu.
-- 1.5.9 (Toxic, «menos es más»): ocho renglones, sin listas dentro de listas. Lo demás, en la ventana: las
-- secciones en su barra; Acomodar la pantalla, Zen y Dos pantallas en Ajustes; y todo, en el buscador (O.Accion).
function O.MenuItems()
	local items = {}
	local function fila(texto, icono, fn, palomita)
		items[#items + 1] = { text = texto, icon = icono, checked = palomita or nil, onClick = fn }
	end
	local function conAlfa(fn)
		return function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			return fn()
		end
	end
	local Ruta, Nu = rawget(_G, "AlfaRuta"), rawget(_G, "AlfaNucleo")
	fila(T("Mostrar o esconder mi guía"), "ic-guia", conAlfa(function() B.Emitir("TOGGLE_FRAME") end))
	fila(T("Abrir Alfa"), "ic-lobo", abrirPagina(nil))
	fila(T("¿Qué quieres hacer?"), "ic-ruta", abrirPagina("inicio"))
	if type(Ruta) == "table" and type(Ruta.AbrirLlevame) == "function" then
		fila(T("Llévame a…"), "ic-seguir", conAlfa(function() Ruta.AbrirLlevame() end))
	end
	fila(T("Mapa"), "ic-mapa", conAlfa(function() if not O.AbrirMapaAlfa() then abrirPagina("mundo")() end end))
	if B.AjusteDeFabrica and B.AjusteDeFabrica("nav.arrow") ~= nil then
		fila(T("Mostrar u ocultar la flecha"), "ic-flecha", Pr.alternarFlecha)
	end
	-- (con el /dnd del juego no sale: esa calma se quita en el chat, no aquí)
	if type(Nu) == "table" and type(Nu.Calma) == "function" and type(Nu.EnCalma) == "function" then
		local enCalma, modo = Nu.EnCalma()
		if not enCalma or modo ~= "dnd" then
			fila(T("30 min sin avisos"), "ic-aviso", function() Nu.Calma(enCalma and "no" or "30") end, enCalma)
		end
	end
	fila(T("Reportar un problema"), "ic-alerta", conAlfa(function() B.Emitir("SHOW_REPORT") end))
	return items
end

-- Abre el menú junto a `anchor` (o lo cierra si ya está abierto ahí).
function O.MenuAlfa(anchor, opts)
	if not (P.Menu and anchor) then return end
	if P.MenuAbierto(anchor) then return P.CerrarMenu() end
	return P.Menu(anchor, O.SalirDelEsc(O.MenuItems()), opts or MENU_OPTS)
end

-- A new font measures every label, value and description anew: the
-- sections, the pills and the page on screen are laid out again.
-- (Al entrar: las piezas son del Kit, que carga después del motor.)
-- Otra letra mide todo de nuevo: los resultados de la búsqueda, o las
-- secciones, las pastillas y la página a la vista.
local function alCambiarLetra()
	if not (win and win:IsShown()) then return end
	if query ~= "" then return renderSearch() end
	O.RefreshNav()
	local vista = O.view
	if not (vista and vista:IsShown() and vista.Refresh) then return end
	local alto = vista.Refresh()
	vista:SetHeight(alto)
	Ar.Cuerpo(win, alto)
end
B.AlConectar(function() P.AlCambiarLetra(alCambiarLetra) end)

-- Late pages (a module's) and their dots show in the sections at once.
B.Escuchar("ALFA_MODULO", function() if win and win:IsShown() then renderNav() end end)
-- 1.3.7: la cuenta de la campanita sigue a la lista de avisos.
B.Escuchar("ALFA_AVISOS", function() if win and win:IsShown() then renderNav() end end)
-- 1.3.7: y el número de Misiones («10/12») a las pestañas de guías.
B.Escuchar("ALFA_GUIA_PESTANAS", function() if win and win:IsShown() then renderNav() end end)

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
	if armando and current and current.key == key then terminarPagina() end
	local p = pageByKey(key)
	local out = {}
	for _, view in pairs(p and p.views or {}) do out[#out + 1] = view end
	return out
end

-- The widgets on a page tab (tests and preview): key -> widget.
function O.Controls(key, tabName)
	local filas = {}
	local p = pageByKey(key)
	for nombre, vista in pairs(p and p.views or {}) do
		if tabName == nil or tabName == nombre then
			for c, fila in pairs(vista.cache) do filas[c.key or labelOf(c)] = fila end
		end
	end
	return filas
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
		O.Puerta("comando")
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
		-- 1.5.0 (paridad con la 1.4.6): sin ninguna guía, /alfa guia te deja elegir una
		-- (como el selector de la 1.4.6), en vez de esconder el rastreador vacío.
		local G = rawget(_G, "AlfaGuia")
		local sinGuia = type(G) == "table" and type(G.Actual) == "function" and G.Actual() == nil
		if sinGuia and type(Ruta) == "table" and type(Ruta.Asistente) == "function" then
			B.Emitir("SHOW_FRAME")
			Ruta.Asistente()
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
	function V.Nombre(...) return Pr.nombre(...) end -- 1.5.0 (oleada 3): el nombre propio de una página, pestaña o sección (también desde el viejo en inglés)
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
	-- Puerta ya se llama así. (1.7.9: V ES O: una línea «V.X llama a O.X» con el mismo nombre se llama a sí misma y congela el juego.)
	B.Ventana = V
	B.Publicar("Ventana")
end

-- 1.5.9: lo que se hace con la ventana y la pantalla, para el buscador (las misiones y los lugares los pone
-- Alfa_Rutas; los oficios y el oro, Alfa_Comercio). Al entrar: T() ya tiene el idioma del jugador.
B.AlConectar(function()
	local function G(nombre) return rawget(_G, nombre) end
	local function con(global, campo)
		return function()
			local t = G(global)
			return type(t) == "table" and type(t[campo]) == "function"
		end
	end
	local function llamar(global, campo)
		return function()
			if B.Oculto and B.Oculto() then B.Ocultar(false) end
			return G(global)[campo]()
		end
	end
	local function hayPagina(clave) return function() return pageByKey(clave) ~= nil end end
	local function ir(clave) return function() return O.Select(clave) end end
	local function anadir(clave, texto, icono, boton, palabras, hacer, si, ayuda)
		O.Accion({ clave = clave, texto = texto, icono = icono, boton = T(boton), palabras = palabras, hacer = hacer, si = si, ayuda = ayuda and T(ayuda) })
	end
	anadir("mapa", "Abrir el mapa de Alfa", "ic-mapa", "Abrir", "mapa map mundo world zona donde estoy", function() if not O.AbrirMapaAlfa() then O.Select("mundo") end end,
		hayPagina("mundo"))
	anadir("talentos", "Ver qué talento sigue", "ic-talentos", "Abrir", "talentos talento build puntos talents spec rama", ir("builds"), hayPagina("builds"))
	anadir("candado", "Poner o quitar el candado a un objeto", "ic-candado", "Abrir", "candado quitar poner bloquear desbloquear proteger objeto lock unlock item",
		ir("bolsas"), hayPagina("bolsas"), "En tus bolsas: Alt + clic derecho sobre el objeto.")
	anadir("flecha", "Mostrar u ocultar la flecha", "ic-flecha", "Cambiar", "flecha arrow mostrar ocultar esconder quitar poner", Pr.alternarFlecha)
	anadir("verguia", "Mostrar o esconder mi guía", "ic-guia", "Cambiar", "guia seguimiento rastreador tracker guide mostrar ocultar quitar poner", function() B.Emitir("TOGGLE_FRAME") end)
	anadir("medidor", "Mostrar u ocultar el medidor de daño", "ic-jefe", "Cambiar", "medidor dano dps meter damage details recount", llamar("AlfaCombate", "AlternarMedidor"),
		con("AlfaCombate", "AlternarMedidor"))
	anadir("calma", "30 min sin avisos", "ic-aviso", "Listo", "calma silencio callar menos avisos mensajes molestar quiet mute silence lya", function() G("AlfaNucleo").Calma("30") end,
		con("AlfaNucleo", "Calma"))
	anadir("acomodar", "Acomodar la pantalla", "ic-ventana", "Abrir", "mover acomodar pantalla ventanas lugar move layout", llamar("AlfaAcomodar", "Abrir"), con("AlfaAcomodar", "Abrir"))
	anadir("zen", "Modo Zen: esconder todo menos la flecha", "ic-flecha", "Cambiar", "zen limpio esconder ocultar clean hide", llamar("AlfaZen", "Alternar"), con("AlfaZen", "Alternar"))
	anadir("esconder", "Esconder todo Alfa", "ic-lobo", "Esconder", "esconder ocultar apagar quitar alfa hide disable", function()
		B.Ocultar(true)
		if B.Escribir then B.Escribir(T("Alfa quedó escondido. Para volver: clic en el lobo del minimapa o escribe /alfa.")) end
	end)
	anadir("pantallas", "Dos pantallas", "ic-ventana", "Abrir", "dos pantallas monitor segundo second screen", llamar("AlfaEscritorio", "Abrir"), con("AlfaEscritorio", "Abrir"))
	-- 1.7.7 (frente P): las pestañas del chat (el menú de /alfa pestanas)
	anadir("pestanas", "Pestañas del chat", "ic-manada", "Abrir", "pestana pestanas chat tab tabs grupo hermandad susurros canales botin ventana",
		llamar("AlfaComodidades", "Pestanas"), con("AlfaComodidades", "Pestanas"))
	anadir("reportar", "Reportar un problema", "ic-alerta", "Abrir", "reportar problema error bug fallo report", function() B.Emitir("SHOW_REPORT") end)
end)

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
				if B.Texto(t) then return t end -- (1.7.8: el secreto primero)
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
		B.Intentar("ventana.ponerAjuste", B.PonerAjuste, ruta, v)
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
		filasDeIndice()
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
	tag:SetText(T("Un proyecto de la comunidad"))
	tag:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66, -48)
	local stage = P.Chip(canvas)
	stage:SetPoint("LEFT", tag, "RIGHT", 8, 0)
	Ar.PonerEtapa(stage)
	local sub = texto(canvas, "note", "textDim")
	sub:SetText(T("Todo lo que la manada necesita en World of Warcraft: Forever."))
	sub:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16, -80)
	local open = P.Boton(canvas, T("Abrir la ventana de Alfa"), function()
		-- Closing the game's Settings panel is protected in combat: from addon
		-- code it would fail and blame Polestar. Leave it open then, and with
		-- the gamepad interface, whose focus a panel closed from addon code
		-- leaves blocked (ns.GamepadUI): B closes it.
		-- 1.5.0 (la mancha del juego): Alfa nunca cierra la ventana de Ajustes del
		-- juego (HideUIPanel desde Alfa la dejaba con su mancha). Con el ratón encima,
		-- el botón seguro del Kit hace el clic de su botón «Cerrar» y después abre Alfa
		-- (alfaTrasClic); sin él (en combate, con teclado o mando), se pide cerrarla.
		local panel = SettingsPanel
		if panel and panel.IsShown and panel:IsShown() then
			if InCombatLockdown and InCombatLockdown() then
				B.Escribir(T("Cierra el menú del juego para ver la ventana de Alfa (en combate no se puede cerrar por ti)."))
			else
				B.Escribir(T("Cierra el menú del juego para ver la ventana de Alfa."))
			end
		end
		O.Puerta("juego")
		mostrarVentana()
	end, { primary = true })
	O.BotonAjustesJuego = open
	open:HookScript("OnShow", function(self)
		if self.alfaConSeguro then return end
		local Nu = rawget(_G, "AlfaNucleo")
		local Kt = type(Nu) == "table" and Nu.Kit
		if not (Kt and Kt.Seguro) then return end
		Kt.Seguro(self, function()
			local sp = rawget(_G, "SettingsPanel")
			local c = type(sp) == "table" and rawget(sp, "CloseButton")
			if not (type(c) == "table" and c.Click and sp:IsShown() and not B.MandoActivo()) then return nil end
			return { type = "click", clickbutton = c }
		end)
		self.alfaTrasClic = function() O.Puerta("juego") mostrarVentana() end
	end)
	open:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
	local bien, categoria = pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Alfa")
	if not (bien and categoria) then return end
	pcall(Settings.RegisterAddOnCategory, categoria)
	O.categoria = categoria
end

-- 1.4.8: al entrar (la tarjeta se dibuja con el Kit, que carga después del motor).
B.AlConectar(registerSettingsCategory)

---------------------------------------------------------------------------
-- Abrir y cerrar la ventana por los mensajes de siempre (SHOW_OPTIONS,
-- TOGGLE_OPTIONS): el lobo del minimapa, su tecla, /alfa y los módulos.
---------------------------------------------------------------------------
-- (1.7.2: porPartes = la abre un clic tuyo y nadie más la espera lista)
B.Escuchar("SHOW_OPTIONS", function(pagina, porPartes) mostrarVentana(pagina, porPartes) end)
B.Escuchar("TOGGLE_OPTIONS", function()
	if win and win:IsShown() then win:Hide() else mostrarVentana(nil, true) end
end)

---------------------------------------------------------------------------
-- 1.5.6 (B5): el ícono de Discord del pie (Kit/Armazon.lua) y el enlace de
-- «Acerca de» avisan SHOW_DISCORD, que desde la 1.5.0 nadie escuchaba (lo
-- atendía el reporte del motor) y el clic no hacía nada. Nada se abre fuera del
-- juego: el enlace sale en un cuadro, ya seleccionado, para copiarlo con Ctrl+C.
---------------------------------------------------------------------------
function O.MostrarDiscord()
	if type(K.Copiar) ~= "function" then return false end
	K.Copiar(T("La Jauría en Discord"), B.DISCORD or "https://discord.gg/hUNjA6BJwh", { icono = "discord" })
	return true
end
B.Escuchar("SHOW_DISCORD", function() O.MostrarDiscord() end)
