-- Alfa - Núcleo: los comandos de /alfa a la mano (1.4.0, 110 y 111).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- 110. Un comando con un error de dedo (/alfa pantalas) ya no llena el chat
--      con la lista entera: Alfa dice «¿Quisiste decir /alfa pantallas?» y
--      dónde ver todos. Nunca corre el parecido por su cuenta.
-- 111. /alfa comandos: una ventana con todos los comandos y su ayuda, con
--      buscador; un clic deja el comando escrito en tu chat, listo para Enter
--      (o para agregarle lo que pida).
--
-- La lista sale de la base (N.ListaDeComandos, 1.4.7): se lee una vez y se
-- vuelve a leer si llega uno que no estaba (un módulo lo registró después).
-- Así un comando nuevo sale solo.
--   N.Comandos.Lista() -> { { nombre, ayuda }, ... }   (en el orden en que se registraron)
--   N.Comandos.Existe(nombre) -> bool
--   N.Comandos.Parecido(nombre) -> nombre | nil
--   N.Comandos.Abrir([texto])
--   N.Comandos.SePuedeCorrer(nombre) / N.Comandos.Correr(nombre)   (1.4.8, U33: Ctrl+clic)

local _, N = ...
local L = N.Textos(N.EN) -- (el Kit carga después: se pide al usarlo)
local K = setmetatable({}, { __index = function(_, k) return N.Kit[k] end })

local type, ipairs, pairs, tostring, pcall, format = type, ipairs, pairs, tostring, pcall, string.format
local min, max, floor = math.min, math.max, math.floor

local Co = {}
N.Comandos = Co

local cache -- { lista, porNombre }

-- 1.4.7: la lista sale de la base (N.ListaDeComandos), en el orden en que se
-- registraron; antes se leía la ayuda del motor tapando el chat.
local function leer()
	local lista, porNombre = {}, {}
	for _, c in ipairs(N.ListaDeComandos()) do
		local nombre = c.nombre:lower()
		if not porNombre[nombre] then
			local x = { nombre = nombre, ayuda = (c.ayuda or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") }
			lista[#lista + 1] = x
			porNombre[nombre] = x
		end
	end
	return { lista = lista, porNombre = porNombre }
end

local function datos()
	if not cache then cache = leer() end
	return cache
end

function Co.Lista() return datos().lista end
function Co.Existe(nombre)
	if type(nombre) ~= "string" then return false end
	nombre = nombre:lower()
	if nombre == "help" or datos().porNombre[nombre] ~= nil then return true end
	cache = nil
	return datos().porNombre[nombre] ~= nil
end
function Co.Olvidar() cache = nil end

-- Distancia de edición (letras cambiadas, de más o de menos), con tope.
local function distancia(a, b, tope)
	local la, lb = #a, #b
	if math.abs(la - lb) > tope then return tope + 1 end
	local prev, cur = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		local mejor = i
		local ca = a:byte(i)
		for j = 1, lb do
			local costo = (ca == b:byte(j)) and 0 or 1
			local v = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + costo)
			cur[j] = v
			if v < mejor then mejor = v end
		end
		if mejor > tope then return tope + 1 end
		prev, cur = cur, prev
	end
	return prev[lb]
end

-- Algunas palabras que se escriben en español y el comando que las hace.
local SINONIMOS = { ajustes = "options", opciones = "options", configuracion = "options", ["configuración"] = "options",
	config = "options", guias = "guides", ["guías"] = "guides", talentos = "talents", mazmorras = "dungeons",
	raros = "rares", ocultar = "hide", mostrar = "show", siguiente = "next", anterior = "prev", reportar = "report",
	lista = "comandos", comando = "comandos", ayudas = "ayuda" }

function Co.Parecido(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	nombre = nombre:lower()
	local d = datos()
	local s = SINONIMOS[nombre]
	if s and d.porNombre[s] then return s end
	-- Lo que empieza igual (y es uno solo).
	if #nombre >= 3 then
		local uno
		for _, c in ipairs(d.lista) do
			if c.nombre:sub(1, #nombre) == nombre then
				if uno then uno = false break end
				uno = c.nombre
			end
		end
		if uno then return uno end
	end
	local tope = #nombre <= 4 and 1 or 2
	local mejor, dm = nil, tope + 1
	for _, c in ipairs(d.lista) do
		local x = distancia(nombre, c.nombre, tope)
		if x < dm then mejor, dm = c.nombre, x end
	end
	return mejor
end

local function tenir(t)
	local Kit = N.Kit
	if Kit and Kit.Tenir then return Kit.Tenir("acento", t) end
	return t
end

local function decir(t)
	if N.Imprimir then N.Imprimir(t) elseif N.Escribir then N.Escribir(t) end
end

-- -> el texto que se dijo (para el banco)
function Co.Desconocido(nombre)
	local p = Co.Parecido(nombre)
	local c = p and datos().porNombre[p]
	local t
	if c then
		t = format(L["No conozco «/alfa %s». ¿Quisiste decir %s?"], nombre, tenir("/alfa " .. p))
		if c.ayuda ~= "" then t = t .. " (" .. c.ayuda .. ")" end
	else
		t = format(L["No conozco «/alfa %s»."], nombre)
	end
	t = t .. " " .. format(L["Todos los comandos: %s."], tenir("/alfa comandos"))
	decir(t)
	Co.ultimo = t
	return t
end

---------------------------------------------------------------------------
-- El despachador: lo desconocido pasa por aquí antes de llegar al motor.
---------------------------------------------------------------------------
-- 1.4.7: un gancho de la base (AlfaBase.AntesDeComando), no un envoltorio del
-- despachador. true = lo atendió aquí (no sigue al comando).
-- 1.5.0 (paridad con la 1.4.6): los nombres en inglés que traía el motor y que la gente
-- ya tecleaba siguen sirviendo: llevan al comando de Alfa que hace lo mismo.
Co.VIEJOS = { bags = "bolsas", near = "cerca", talents = "talentos", dungeons = "mazmorras", instances = "mazmorras",
	welcome = "bienvenida", report = "reportar", gear = "builds", alts = "ficha", lookup = "enciclopedia",
	route = "rutas", path = "rutas" }

-- Los que hacían algo propio en la 1.4.6 (el motor), con las piezas de Alfa:
--   /alfa tabs            tus guías abiertas (la que sigues, con «>»)
--   /alfa tab <número>    cambia a esa guía
--   /alfa where           dónde estás: zona, mapa y coordenadas
--   /alfa update          si la manada sabe de un Alfa más nuevo que el tuyo
local function guias() local G = rawget(_G, "AlfaGuia") return type(G) == "table" and G or nil end
local function listarGuias()
	local G = guias()
	local lista = G and G.Pestanas and G.Pestanas() or {}
	if #lista == 0 then
		N.Imprimir(L["No sigues ninguna guía"])
		return 0
	end
	N.Imprimir(L["Lo que sigues"] .. ":")
	for i, p in ipairs(lista) do
		local t = format(L["%d. %s (%d de %d pasos)"], i, tostring(p.titulo or p.id or "?"), tonumber(p.hechos) or 0, tonumber(p.total) or 0)
		N.LineaChat((p.activa and "  > " or "     ") .. t)
	end
	return #lista
end
local function leerNum(v)
	if N.LeerNumero then return N.LeerNumero(v) end
	return tonumber(v)
end
Co.VIEJOS_PROPIOS = {
	tabs = function() listarGuias() end,
	tab = function(resto)
		local G = guias()
		local lista = G and G.Pestanas and G.Pestanas() or {}
		local n = tonumber((resto or ""):match("%d+"))
		if not (n and lista[n]) then
			N.Imprimir(format(L["No tienes la guía %s abierta: tienes %d."], tostring((resto or ""):match("%S+") or "?"), #lista))
			return
		end
		if G.ElegirPestana then G.ElegirPestana(n) end
		listarGuias()
	end,
	where = function()
		local C = C_Map
		-- (1.7.8: en una mazmorra el nombre puede llegar en secreto: no se prueba con «or»)
		local zona = N.Leer(GetRealZoneText and GetRealZoneText())
		if type(zona) ~= "string" or zona == "" then zona = N.Leer(GetZoneText and GetZoneText()) end
		if type(zona) ~= "string" or zona == "" then zona = "?" end
		local mapa = C and C.GetBestMapForUnit and C.GetBestMapForUnit("player")
		local donde = "—"
		local p = mapa and C.GetPlayerMapPosition and C.GetPlayerMapPosition(mapa, "player")
		if p then
			local x, y
			if p.GetXY then x, y = p:GetXY() else x, y = p.x, p.y end
			x, y = leerNum(x), leerNum(y)
			if x and y then donde = format("%.1f, %.1f", x * 100, y * 100) end
		end
		N.Imprimir(format(L["Estás en %s (mapa %s), en %s."], tostring(zona), tostring(mapa or "?"), donde))
	end,
	update = function()
		local M = rawget(_G, "AlfaManada")
		local v = type(M) == "table" and type(M.VersionNueva) == "function" and M.VersionNueva() or nil
		if v then
			N.Imprimir(format(L["Hay una versión nueva de Alfa: %s"], tostring(v)) .. " "
				.. L["Actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego o usa /reload."])
		else
			N.Imprimir(L["No se conoce ningún Alfa más reciente. La app de CurseForge o la página de versiones lo dicen con seguridad."])
		end
	end,
}
N.Base.AntesDeComando(function(nombre, resto)
	if nombre == "" or Co.Existe(nombre) then return end
	local nuevo = Co.VIEJOS[nombre]
	if nuevo and Co.Existe(nuevo) then
		N.Base.CorrerComando(nuevo .. ((resto and resto ~= "") and (" " .. resto) or ""))
		return true
	end
	local propio = Co.VIEJOS_PROPIOS[nombre]
	if propio then
		local ok, e = pcall(propio, resto)
		if not ok then N.Error(e) end
		return true
	end
	-- (una lista vacía: entonces manda la base, con su ayuda)
	if #datos().lista > 0 then
		Co.Desconocido(nombre)
		return true
	end
end)
-- (Un comando que no está en la lista guardada hace que se vuelva a leer una
-- vez, por si un módulo lo registró después.)

---------------------------------------------------------------------------
-- 111. La ventana de los comandos
---------------------------------------------------------------------------
local v, ui = nil, {}

local function plegar(s)
	s = tostring(s or ""):lower()
	return (s:gsub("á", "a"):gsub("é", "e"):gsub("í", "i"):gsub("ó", "o"):gsub("ú", "u"):gsub("ñ", "n"))
end

-- Deja «/alfa nombre » escrito en el chat (Enter lo corre).
-- 1.7.7 (mejora 9): por N.AbrirChat (ChatFrameUtil.OpenChat, que el juego tiene siempre). ChatFrame_OpenChat
-- solo existe con la opción vieja loadDeprecationFallbacks (Deprecated_ChatFrame.lua): sin ella, no hacía nada.
function Co.Escribir(nombre)
	return N.AbrirChat("/alfa " .. tostring(nombre) .. " ")
end

-- 1.4.8 (U33): Ctrl+clic corre ya un comando que no pide nada. No los que
-- cambian algo tuyo o hablan con otros (ocultar, omitir, borrar, mandar a la
-- hermandad...) ni los que piden algo más (su ayuda dice «<algo>» o no dice
-- nada): esos siempre quedan escritos en tu chat para que los revises.
local CAMBIAN = { hide = true, debug = true, next = true, prev = true, skip = true, reset = true, guide = true,
	tab = true, close = true, reopen = true, report = true, update = true, way = true, skipleg = true, import = true,
	calma = true, limpia = true, revisar = true, seguro = true, basico = true, mapas = true, mentor = true,
	plano = true, encargo = true, cita = true, nota = true, spot = true, copiar = true, silenciar = true,
	sonido = true, audio = true, zen = true, limpio = true, perfil = true, conseguir = true, llevame = true,
	ir = true, reportar = true, path = true, instances = true, restock = true, gear = true, mount = true,
	classtoast = true, dungeontoast = true, where = true, mision = true, recorrido = true }
function Co.SePuedeCorrer(nombre)
	if type(nombre) ~= "string" or nombre == "" or CAMBIAN[nombre] then return false end
	local c = datos().porNombre[nombre]
	if not c or c.ayuda == "" or c.ayuda:find("<", 1, true) then return false end
	return true
end
-- -> true si lo corrió
function Co.Correr(nombre)
	if not Co.SePuedeCorrer(nombre) then return false end
	local run = N.CorrerComando
	if type(run) ~= "function" then return false end
	local ok, err = pcall(run, nombre)
	if not ok then N.Error(err) end
	return ok
end

local function alClicFila(self)
	if not self.alfaNombre then return end
	if IsControlKeyDown and IsControlKeyDown() then
		if Co.Correr(self.alfaNombre) then return end
		if K.Aviso then
			K.Aviso({ titulo = "/alfa " .. self.alfaNombre, texto = L["Este pide algo más o cambia algo tuyo: te lo dejo escrito en el chat para que lo revises."],
				icono = "ic-info", lya = false, duracion = 5 })
		end
	end
	Co.Escribir(self.alfaNombre)
end

-- Las filas: «/alfa nombre» a la izquierda y su ayuda a la derecha (envuelta,
-- nunca cortada); el ratón encima la ilumina y su clic la deja en tu chat.
local COL, FILA_PAD = 150, 6
local function nuevaFila(padre)
	local f = CreateFrame("Button", nil, padre)
	f.Fondo = K.Plano(f, "elevado", "BACKGROUND", 0)
	f.Fondo:SetAllPoints(f)
	f.Fondo:Hide()
	f.Nombre = K.Texto(f, "cuerpo", "acento")
	f.Nombre:SetPoint("TOPLEFT", f, "TOPLEFT", K.ESP.s, -FILA_PAD)
	f.Ayuda = K.Texto(f, "nota", "textoSuave")
	f.Ayuda:SetPoint("TOPLEFT", f, "TOPLEFT", K.ESP.s + COL, -FILA_PAD)
	f:SetScript("OnEnter", function(self) self.Fondo:Show() end)
	f:SetScript("OnLeave", function(self) self.Fondo:Hide() end)
	f:SetScript("OnClick", alClicFila)
	K.ConInfo(f, function(self)
		local t = L["Clic: lo dejo escrito en tu chat; pulsa Enter para usarlo."]
		if Co.SePuedeCorrer(self.alfaNombre) then t = t .. "\n" .. L["Ctrl+clic: lo uso ya."] end
		return "/alfa " .. tostring(self.alfaNombre), t
	end)
	return f
end

local function nuevaLista(padre)
	local l = CreateFrame("Frame", nil, padre)
	l.filas, l.datos = {}, {}
	function l:Llenar(datos) self.datos = datos or {} end
	function l:Acomodar(ancho)
		local y = 0
		for i, c in ipairs(self.datos) do
			local f = self.filas[i] or nuevaFila(self)
			self.filas[i] = f
			f.alfaNombre = c.nombre
			K.Escribir(f.Nombre, "/alfa " .. c.nombre)
			-- (con mayúscula al empezar: la ayuda de unos módulos va en minúscula)
			K.Escribir(f.Ayuda, (c.ayuda:gsub("^%l", string.upper)))
			-- Un nombre que no cabe en su columna se lleva la ayuda abajo.
			local wn = K.AnchoTexto(f.Nombre)
			local abajo = wn > COL - K.ESP.s
			f.Ayuda:ClearAllPoints()
			local h
			if abajo then
				f.Ayuda:SetPoint("TOPLEFT", f.Nombre, "BOTTOMLEFT", 0, -2)
				h = K.Parrafo(f.Nombre, ancho - 2 * K.ESP.s) + 2 + K.Parrafo(f.Ayuda, ancho - 2 * K.ESP.s)
			else
				f.Ayuda:SetPoint("TOPLEFT", f, "TOPLEFT", K.ESP.s + COL, -FILA_PAD)
				h = max(K.Parrafo(f.Nombre, COL - K.ESP.s), K.Parrafo(f.Ayuda, ancho - COL - 2 * K.ESP.s))
			end
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			f:SetSize(ancho, h + 2 * FILA_PAD)
			f:Show()
			y = y + h + 2 * FILA_PAD + 1
		end
		for i = #self.datos + 1, #self.filas do self.filas[i]:Hide() end
		self:SetSize(ancho, max(1, y))
		return y
	end
	return l
end

local function llenar()
	if not (v and ui.rejilla) then return end
	local q = plegar(ui.buscador and ui.buscador:Texto() or "")
	local items = {}
	for _, c in ipairs(Co.Lista()) do
		if c.nombre ~= "debug" and (q == "" or plegar(c.nombre):find(q, 1, true) or plegar(c.ayuda):find(q, 1, true)) then
			items[#items + 1] = c
		end
	end
	table.sort(items, function(a, b) return a.nombre < b.nombre end)
	ui.primero = items[1]
	ui.rejilla:Llenar(items)
	K.Mostrar(ui.rejilla, #items > 0)
	if ui.vacio.Set then
		ui.vacio:Set({ lobo = "vacio", titulo = L["Ningún comando dice eso"], texto = L["Prueba con otra palabra, en español o en inglés."],
			accion = { texto = L["Ver todos"], alClic = function() ui.buscador:SetTexto("") end } })
	end
	K.Mostrar(ui.vacio, #items == 0)
	K.Escribir(ui.cuenta.Texto, N.Plural(#items, L["%d comando"], L["%d comandos"]) .. "  \194\183  " .. L["Clic en uno y queda escrito en tu chat."]
		.. " " .. L["Ctrl+clic usa ya los que no piden nada."])
	if v.alAcomodar then v.alAcomodar() end
end

-- (1.4.3, UX-A3: para el banco) el buscador de la ventana.
function Co.Buscador() return ui.buscador end

local function acomodar()
	if not (v and v:IsShown() and ui.pila) then return end
	local ancho = v:AnchoCuerpo()
	local h = ui.pila:Acomodar(ancho)
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

local function armar()
	v = K.Ventana({ nombre = "AlfaComandos", titulo = L["Comandos de Alfa"], icono = "ic-lista", ancho = 640, alto = 560, desplazar = true })
	v:SetTitulo(L["Comandos de Alfa"], L["Todo lo que puedes escribir después de /alfa"], "ic-lista")
	v.alAcomodar = acomodar
	local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
	ui.pila = p
	-- 1.4.3 (UX-A3): Enter deja escrito en tu chat el primero que salió.
	ui.buscador = p:Agregar(K.Buscador(p, { ayuda = L["Busca un comando o lo que quieres hacer"], alCambiar = llenar,
		alEnter = function() local c = ui.primero if c and c.nombre and ui.buscador:Texto() ~= "" then Co.Escribir(c.nombre) end end }))
	local cuenta = CreateFrame("Frame", nil, p)
	cuenta.Texto = K.Texto(cuenta, "pequeno", "textoTenue")
	cuenta.Texto:SetPoint("TOPLEFT")
	function cuenta:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho) self:SetHeight(h) return h end
	ui.cuenta = p:Agregar(cuenta, { espacio = K.ESP.s })
	ui.rejilla = p:Agregar(nuevaLista(p), { espacio = K.ESP.s })
	ui.vacio = p:Agregar(K.Vacio(p, {}), { espacio = K.ESP.l })
	v:SetPie({ K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "primario" }) })
end

function Co.Abrir(texto)
	if not N.Kit then return nil end
	Co.Olvidar() -- (lo más nuevo: un módulo pudo registrar uno)
	if not v then armar() end
	v:Abrir()
	ui.buscador:SetTexto(type(texto) == "string" and texto or "", true)
	llenar()
	if N.Una then N.Una("nucleo.comandosOtraVez", 0, function() if v and v:IsShown() then llenar() end end) end
	return v
end
function Co.Ventana() return v end

if N.Comando then
	N.Comando("comandos", function(resto)
		local q = type(resto) == "string" and resto:match("^%s*(.-)%s*$") or ""
		Co.Abrir(q)
	end, L["todos los comandos de Alfa en una ventana, con buscador"])
end

---------------------------------------------------------------------------
-- 1.4.3 (85): una tecla para cada ventana de Alfa (Bindings.xml). Salen en
-- las teclas del juego (sección Alfa) y en «Tus atajos» (/alfa teclas), sin
-- tecla de fábrica: cada quien elige la suya. Una tecla corre su comando
-- como si lo escribieras (un comando que no existe en tu copia no hace nada).
---------------------------------------------------------------------------
N.ATAJOS = {
	{ "ALFA_COMANDOS", "comandos", "Los comandos de Alfa" },
	{ "ALFA_FICHA", "ficha", "Tu ficha de cazador" },
	{ "ALFA_CONFIRMAR", "confirmar", "Confirmar en el juego" },
	{ "ALFA_ACOMODAR", "acomodar", "Acomodar la pantalla" },
	{ "ALFA_PERDI", "perdi", "Lo que me perdí" },
	{ "ALFA_RENDIMIENTO", "rendimiento", "Cómo va Alfa" },
	{ "ALFA_SEGURO", "seguro", "Modo seguro (apagar o devolver lo nuevo)" },
	{ "ALFA_REPORTAR", "reportar", "Reportar a Toxic" },
}
for _, x in ipairs(N.ATAJOS) do _G["BINDING_NAME_" .. x[1]] = L[x[3]] end

function N.Atajo(nombre)
	if type(nombre) ~= "string" or not Co.Existe(nombre) then return false end
	local run = N.CorrerComando
	if type(run) ~= "function" then return false end
	local ok, err = pcall(run, nombre)
	if not ok then N.Error(err) end
	return ok
end
