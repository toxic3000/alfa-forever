-- Alfa - Rutas: la sección Planes de la ventana de Alfa (1.3.7, toxic3000 /
-- La Jauría). GPL-3.0.
--
-- Va después de Misiones (motor/Alfa/UI/Options.lua, SECCIONES). 1.5.11, «la misma página, menos
-- cosas» (Toxic: «está algo rebuscada, sobre todo el tema de los planes»). De arriba abajo:
--   1. «¿Qué quieres conseguir?»: lo escribes y se arma el plan (VistaConseguir.lua); debajo, las
--      ideas de un clic (las plantillas de Planes.lua y «Un plan en blanco»);
--   2. «Ahora sigues»: lo que sigue la flecha, en grande (tu guía y tu plan, si sigues uno), con un
--      solo botón principal; la guía con «Ver en el mapa», «Saltar este paso» y «Ya no la quiero»;
--   3. «En espera»: las otras guías abiertas y tus otros planes, una fila cada uno, con Seguir y «…»
--      (Ver en el mapa, Fijar/Soltar, Editar, Quitar).
-- Abandonar una misión y Restablecer la guía se mudaron a Mis misiones («Más para tus misiones»,
-- Pagina.lua). Quitar una guía o un plan avisa con su «Deshacer» (EnCurso.lua).

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local EC = M.EnCurso
local Up = M.UsoPlanes -- (1.6.1: cuánto se usa cada botón)
local ESP = K.ESP

local pairs, format, ipairs, max, min, floor, type, pcall = pairs, string.format, ipairs, math.max, math.min, math.floor, type, pcall

local ID = "planes"
local vista, t, ui = nil, nil, {}
local MAS = "\226\128\166" -- «…»

local function filaBotones(p, botones)
	local f = CreateFrame("Frame", nil, p)
	f.botones = botones or {}
	for _, b in ipairs(f.botones) do K.Adoptar(b, f) end
	function f:Acomodar(ancho)
		local x, y, alto = 0, 0, 0
		for _, b in ipairs(self.botones) do
			if b:IsShown() then
				local w = b:AnchoNatural()
				if x > 0 and x + w > ancho then x, y = 0, y + alto + ESP.s end
				b:SetAncho(nil)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
				x = x + w + ESP.s
				alto = max(alto, K.num(b:GetHeight(), 32))
			end
		end
		local h = alto > 0 and (y + alto) or 1
		self:SetHeight(h)
		return h
	end
	return f
end

---------------------------------------------------------------------------
-- 1. Lo que quieres conseguir: el buscador y, debajo, las ideas de un clic.
---------------------------------------------------------------------------
local function buscador(p)
	local f = CreateFrame("Frame", nil, p)
	local function armar()
		Up.Anotar("armar")
		local texto = f.Campo:Texto()
		f.Campo.Campo:ClearFocus()
		if M.VistaConseguir.Abrir(texto) then f.Campo:SetTexto("", true) end
	end
	f.Campo = K.Buscador(f, { ayuda = L["¿Qué quieres conseguir? Ej.: 40 barras de cobre, nivel 40"], alEnter = armar })
	f.Boton = K.Boton(f, L["Armar mi plan"], armar, { tipo = "primario", icono = "ic-seguir" })
	function f:Acomodar(ancho)
		local w = self.Boton:AnchoNatural()
		local alto = max(K.num(self.Boton:GetHeight(), 32), K.num(self.Campo:GetHeight(), 32))
		-- (en una ventana muy angosta, el botón debajo)
		local junto = ancho - w - ESP.s >= 240
		self.Boton:SetAncho(nil)
		self.Boton:ClearAllPoints()
		self.Campo:ClearAllPoints()
		self.Campo:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self.Campo:SetWidth(junto and (ancho - w - ESP.s) or ancho)
		if junto then self.Boton:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, 0)
		else self.Boton:SetPoint("TOPLEFT", self.Campo, "BOTTOMLEFT", 0, -ESP.s) end
		local h = junto and alto or (2 * alto + ESP.s)
		self:SetSize(ancho, h)
		return h
	end
	return f
end

-- Las plantillas como ideas de un clic: la empieza y la sigue ya (luego se edita con «…»).
local function ideas(p)
	local f = filaBotones(p, {})
	f.Blanco = K.Boton(f, L["Un plan en blanco"], Up.Con("blanco", function() M.VistaPlanes.Nuevo() end), { tipo = "secundario", tam = "chico", icono = "ic-mas" })
	K.ConInfo(f.Blanco, L["Un plan en blanco"], L["Tus metas en tu orden: un objeto, oro, una profesión, un lugar…"])
	local plantillas, cuando -- (miden viajes: no en cada repintado)
	function f:Llenar()
		local Pl = M.Planes
		local ahora = GetTime and GetTime() or 0
		if not plantillas or not cuando or ahora - cuando > 30 or Pl.ideasViejas then Pl.ideasViejas = nil plantillas, cuando = Pl.Plantillas(), ahora end
		local lista = {}
		for _, x in ipairs(plantillas) do
			if not Pl.YaLaTienes(x) and Pl.Ofrece(x) then lista[#lista + 1] = x end -- (1.8.2: Pl.Ofrece, en cada repintado)
		end
		self.botones = {}
		self.ideas = self.ideas or {}
		for i, x in ipairs(lista) do
			local b = self.ideas[i]
			if not b then
				b = K.Boton(self, "", function(bt)
					Up.Anotar("idea")
					local pl = bt.alfaClave and Pl.DesdePlantilla(bt.alfaClave)
					if pl then Pl.Seguir(pl.id) end
				end, { tipo = "secundario", tam = "chico", conIcono = true })
				self.ideas[i] = b
			end
			b.alfaClave = x.clave
			b:SetTexto(x.nombre)
			b:SetIcono(x.icono or "ic-lista")
			K.ConInfo(b, x.nombre, x.texto)
			b:Show()
			self.botones[#self.botones + 1] = b
		end
		for i = #lista + 1, #self.ideas do self.ideas[i]:Hide() end
		self.botones[#self.botones + 1] = self.Blanco
	end
	return f
end

---------------------------------------------------------------------------
-- 2. Ahora sigues: tu guía y tu plan, en grande.
---------------------------------------------------------------------------

-- «, a 2 min de aquí»: lo mismo que dice la flecha, o nada si no camina a ningún lado.
local function aCuanto()
	local V = N.Viaje
	if type(V) ~= "table" or type(V.UltimaMuestra) ~= "function" then return "" end
	local ok, estado, _, _, seg = pcall(V.UltimaMuestra, true)
	if not ok or estado ~= "travel" or type(seg) ~= "number" or seg < 45 then return "" end
	return format(L[", a %s de aquí"], N.Duracion(seg, true))
end

local function pasoDeAhora()
	local G = N.Guia
	if not (G and type(G.PasoVivo) == "function") then return nil end
	local ok, _, paso = pcall(G.PasoVivo)
	local tx = ok and G.Texto and G.Texto(paso) or nil
	return type(tx) == "string" and tx ~= "" and tx or nil
end

-- (1.3.9, 77: cambiar el orden de las guías abiertas; la página ya no arrastra, pero sigue a la mano)
function M.MoverPlan(desde, hasta)
	local Gu = M.Guia
	if not (Gu and Gu.MoverPestana) or type(desde) ~= "number" or type(hasta) ~= "number" or desde == hasta then return false end
	local ok = pcall(Gu.MoverPestana, desde, hasta)
	if vista then N.RehacerPagina(vista) end
	return ok
end

function M.VerPlanEnMapa(it)
	if type(it) ~= "table" then return end
	if not it.activa then EC.Seguir(it) end
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.VerEnMapa) == "function" then pcall(R.VerEnMapa) end
end

local function tarjetaGuia(it)
	local ahora = pasoDeAhora()
	local d = {
		icono = "ic-guia", tono = "acento", elegida = true, alfaIt = it,
		titulo = it.nombre,
		texto = ahora and (format(L["Ahora: %s"], ahora) .. aCuanto()) or nil,
		progreso = (it.total and it.total > 0) and { actual = it.hechos or 0, total = it.total, huellas = it.total <= 12, texto = EC.Linea(it, true) } or nil,
		accion = { texto = L["Ver en el mapa"], icono = "ic-mapa", alClic = Up.Con("guia.mapa", function() M.VerPlanEnMapa(it) end) },
		tercera = { texto = L["Ya no lo quiero"], alClic = Up.Con("guia.yaNo", function() EC.Quitar(it, { dueno = ui.secAhora }) end) },
		insignias = { { L["De Alfa"], "acento" } },
	}
	if not d.progreso then d.texto = (d.texto and (d.texto .. "\n") or "") .. EC.Linea(it, true) end
	if ahora and M.Rastreador and M.Rastreador.Omitir then
		d.secundaria = { texto = L["Saltar este paso"], alClic = Up.Con("guia.saltar", function() M.Rastreador.Omitir() end) }
	end
	return d
end

---------------------------------------------------------------------------
-- 3. En espera: una fila por guía o plan, con Seguir y «…».
---------------------------------------------------------------------------
local function filaEspera(p)
	local f = CreateFrame("Frame", nil, p)
	f.Icono = K.Icono(f, "ic-guia", 16, "acento")
	f.Titulo = K.Texto(f, "cuerpo", "texto")
	f.Sub = K.Texto(f, "pequeno", "textoSuave")
	f.Insignia = K.Insignia(f, L["Tuyo"], "neutro")
	f.Pct = K.Texto(f, "pequeno", "textoTenue")
	f.Pct:SetJustifyH("RIGHT")
	f.Seguir = K.Boton(f, L["Seguir"], function(b) Up.Anotar("espera.seguir") K.Llamar(b:GetParent().alfaDatos.seguir) end, { tipo = "secundario", tam = "chico" })
	f.Mas = K.Boton(f, MAS, function(b)
		Up.Anotar("espera.mas")
		local d = b:GetParent().alfaDatos
		local op = {}
		for i, x in ipairs(d.menu) do op[i] = { valor = i, texto = x.texto, icono = x.icono } end
		K.Menu(b, op, nil, function(i) local x = d.menu[i] if x then Up.Anotar(x.uso) K.Llamar(x.alClic) end end, 220)
	end, { tipo = "fantasma", tam = "chico" })
	K.ConInfo(f.Mas, L["Más opciones"], nil)
	f.Linea = K.Plano(f, "linea", "BORDER")
	f.Linea:SetHeight(1)
	f.Linea:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", ESP.m, 0)
	f.Linea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ESP.m, 0)
	function f:Set(d)
		self.alfaDatos = d
		K.SetIcono(self.Icono, d.icono or "ic-guia", "acento")
		K.Escribir(self.Titulo, d.titulo or "")
		K.Escribir(self.Sub, d.texto or "")
		K.Escribir(self.Pct, d.pct or "")
		K.Mostrar(self.Insignia, d.tuyo and true or false)
		K.Mostrar(self.Linea, not d.ultima)
	end
	function f:Acomodar(ancho)
		local pad = ESP.m
		local x = pad + 16 + ESP.m
		self.Mas:SetAncho(nil)
		self.Seguir:SetAncho(nil)
		local wm, ws = self.Mas:AnchoNatural(), self.Seguir:AnchoNatural()
		local wp = (self.Pct:GetText() or "") ~= "" and (K.AnchoTexto(self.Pct) + ESP.m) or 0
		local derecha = wm + ESP.s + ws + ESP.m + wp
		local tw = max(80, ancho - x - pad - derecha)
		local iw = self.Insignia:IsShown() and (K.num(self.Insignia:GetWidth(), 40) + ESP.s) or 0
		local th = K.Parrafo(self.Titulo, max(40, tw - iw), 2)
		if iw > 0 then
			-- (la insignia, al lado del título si cabe en un renglón)
			local real = min(K.AnchoTexto(self.Titulo), tw - iw)
			self.Titulo:SetWidth(max(40, real + 1))
			th = K.AltoTexto(self.Titulo)
		end
		local sh = (self.Sub:GetText() or "") ~= "" and K.Parrafo(self.Sub, tw, 2) or 0
		local bloque = th + (sh > 0 and (2 + sh) or 0)
		local alto = max(K.ALTO.compacta or 44, bloque + 2 * ESP.s, K.num(self.Seguir:GetHeight(), 24) + 2 * ESP.s)
		local y0 = floor((alto - bloque) / 2)
		self.Icono:ClearAllPoints()
		self.Icono:SetPoint("LEFT", self, "LEFT", pad, 0)
		self.Titulo:ClearAllPoints()
		self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y0)
		self.Insignia:ClearAllPoints()
		self.Insignia:SetPoint("LEFT", self.Titulo, "RIGHT", ESP.s, 0)
		self.Sub:ClearAllPoints()
		self.Sub:SetPoint("TOPLEFT", self.Titulo, "BOTTOMLEFT", 0, -2)
		self.Mas:ClearAllPoints()
		self.Mas:SetPoint("RIGHT", self, "RIGHT", -pad + 4, 0)
		self.Seguir:ClearAllPoints()
		self.Seguir:SetPoint("RIGHT", self.Mas, "LEFT", -ESP.s, 0)
		self.Pct:ClearAllPoints()
		self.Pct:SetPoint("RIGHT", self.Seguir, "LEFT", -ESP.m, 0)
		self:SetSize(ancho, alto)
		return alto
	end
	return f
end

local function listaEspera(p)
	local l = CreateFrame("Frame", nil, p)
	l.caja = K.Caja(l, { corte = K.CORTE.tarjeta, rol = "panel" })
	l.caja:Estilo({ fondo = "panel", borde = "linea" })
	l.filas = {}
	function l:Llenar(datos)
		self.datos = datos
		for i, d in ipairs(datos) do
			local f = self.filas[i]
			if not f then
				f = filaEspera(self)
				self.filas[i] = f
			end
			d.ultima = i == #datos
			f:Set(d)
			f:Show()
		end
		for i = #datos + 1, #self.filas do self.filas[i]:Hide() end
	end
	function l:Acomodar(ancho)
		local y = 2
		for i = 1, #(self.datos or {}) do
			local f = self.filas[i]
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
			y = y + f:Acomodar(ancho)
		end
		local h = y + 2
		self:SetSize(ancho, h)
		return h
	end
	return l
end

local function pct(hechos, total)
	if not (total and total > 0) then return nil end
	return format(L["%d %%"], floor(100 * (hechos or 0) / total + 0.5))
end

local function filaGuia(it)
	local sub = EC.Linea({ tocada = it.tocada })
	if it.fijada then sub = L["Fijado"] .. "  \194\183  " .. sub end
	return {
		icono = "ic-guia", titulo = it.nombre, texto = sub, pct = pct(it.hechos, it.total), alfaIt = it,
		seguir = function() EC.Seguir(it) end,
		menu = {
			{ texto = L["Ver en el mapa"], icono = "ic-mapa", uso = "espera.mapa", alClic = function() M.VerPlanEnMapa(it) end },
			{ texto = it.fijada and L["Soltar"] or L["Fijar"], icono = "ic-candado", uso = "espera.fijar", alClic = function() EC.Fijar(it.id) end },
			{ texto = L["Quitar"], icono = "ic-cerrar", uso = "espera.quitar", alClic = function() EC.Quitar(it, { dueno = ui.secAhora }) end },
		},
	}
end

local function filaPlan(pl)
	local Pl, VP = M.Planes, M.VistaPlanes
	local n, total = Pl.Avance(pl)
	local m = Pl.Actual(pl, true)
	local sub
	if total == 0 then sub = L["Sin metas todavía: ábrelo y agrégale una."]
	elseif not m then sub = L["Terminado: cumpliste todas sus metas."]
	else sub = format(L["Sigue: %s"], Pl.Titulo(m)) end
	local id = pl.id
	return {
		icono = "ic-lista", titulo = pl.nombre, texto = sub, tuyo = true, pct = pct(n, total), alfaPlan = pl,
		seguir = function() Pl.Seguir(id) end,
		menu = {
			{ texto = L["Editar"], icono = "ic-lista", uso = "espera.editar", alClic = function() VP.Abrir(id) end },
			{ texto = L["Quitar"], icono = "ic-cerrar", uso = "espera.quitar", alClic = function() VP.Borrar(pl) end },
		},
	}
end

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------
local function llenar()
	local Pl, VP = M.Planes, M.VistaPlanes
	ui.ideas:Llenar()
	-- Ahora sigues: tu guía y tu plan.
	local guias, guia = {}, nil
	for _, it in ipairs(EC.Lista()) do
		if it.tipo == "guia" then
			if it.activa then guia = it else guias[#guias + 1] = it end
		end
	end
	local activo = Pl.Activo()
	local grandes = {}
	if guia then grandes[#grandes + 1] = tarjetaGuia(guia) end
	if activo then
		local d = VP.TarjetaPlan(activo, activo)
		d.insignias = { { L["Tuyo"], "neutro" } }
		for campo, clave in pairs({ accion = "plan.accion", secundaria = "plan.ver", tercera = "plan.tercera" }) do
			if type(d[campo]) == "table" then d[campo].alClic = Up.Con(clave, d[campo].alClic) end
		end
		grandes[#grandes + 1] = d
	end
	ui.hoy:Llenar(activo)
	ui.ahora:Llenar(grandes)
	for _, c in ipairs(ui.ahora.pool) do VP.ConTercera(c) end
	K.Mostrar(ui.ahora, #grandes > 0)
	K.Mostrar(ui.vacio, #grandes == 0)
	-- En espera: las otras guías y tus otros planes.
	local filas = {}
	for _, it in ipairs(guias) do filas[#filas + 1] = filaGuia(it) end
	for _, pl in ipairs(Pl.Lista()) do
		-- 1.9.1: ni lo ya cumplido ni la misión que quitaste con «Ya no lo quiero» (salía aquí y había que quitarla otra vez)
		if not (activo and activo.id == pl.id) and not Pl.Terminado(pl)
			and not (pl.mision and M.Rechazos and M.Rechazos.Quitada("mision", pl.mision)) then filas[#filas + 1] = filaPlan(pl) end
	end
	local sueltas = 0
	for _, it in ipairs(guias) do if not it.fijada then sueltas = sueltas + 1 end end
	ui.secEspera:Set(L["En espera"], { cuenta = #filas,
		enlace = sueltas > 1 and { texto = L["Quitar los planes que no sigo"], alClic = Up.Con("espera.quitarOtras", function() EC.QuitarOtras() end) } or nil })
	ui.espera:Llenar(filas)
	K.Mostrar(ui.secEspera, #filas > 0)
	K.Mostrar(ui.espera, #filas > 0)
end

-- Lo que cambia en tus planes se ve con la página abierta (una vez por ráfaga).
local pendiente = false
local function luego()
	if pendiente or not (vista and vista:IsVisible()) then return end
	pendiente = true
	N.Despues(0.3, function()
		pendiente = false
		if vista:IsVisible() then N.RehacerPagina(vista) end
	end)
end

-- 1.9.9 (5): una línea arriba de lo que sigues: cuánto falta y qué toca hoy (HoyPlan.lua).
local function lineaHoy(p)
	local f = CreateFrame("Frame", nil, p)
	f.Texto = K.Texto(f, "cuerpo", "textoSuave")
	function f:Llenar(activo)
		local t = activo and M.HoyPlan and M.HoyPlan.Texto(activo) or nil
		K.Escribir(self.Texto, t or "")
		K.Mostrar(self, t ~= nil)
	end
	function f:Acomodar(ancho)
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		local h = K.Parrafo(self.Texto, ancho, 3)
		self:SetSize(ancho, max(1, h))
		return h
	end
	return f
end

local function construir(view)
	t = K.Tablero(view, { margen = N.MargenPagina(), arriba = K.ESP.m })
	t:SetAccion(nil)
	ui.buscador = t:AgregarBloque(buscador(t.Extra))
	ui.ideas = t:AgregarBloque(ideas(t.Extra), { espacio = ESP.s })
	ui.secAhora = t:AgregarBloque(K.Seccion(t.Extra, L["Ahora sigues"]), { espacio = ESP.xl })
	ui.secAhora:Set(L["Ahora sigues"], { enlace = { texto = L["Elegir otro plan de Alfa"], alClic = Up.Con("otroPlan", function() M.Biblioteca.Abrir() end) } })
	ui.hoy = t:AgregarBloque(lineaHoy(t.Extra), { espacio = ESP.s })
	ui.ahora = t:AgregarBloque(K.Rejilla(t.Extra, { min = 560, gap = ESP.base, variante = "normal" }), { espacio = ESP.m })
	ui.vacio = t:AgregarBloque(K.Vacio(t.Extra, { lobo = "dormido", titulo = L["Todavía no sigues nada"],
		texto = L["Elige un plan de Alfa o escribe arriba lo que quieres conseguir."],
		accion = { texto = L["Elegir un plan de Alfa"], icono = "ic-guia", alClic = Up.Con("vacio.elegir", function() M.Biblioteca.Abrir() end) } }), { espacio = ESP.m })
	ui.secEspera = t:AgregarBloque(K.Seccion(t.Extra, L["En espera"]), { espacio = ESP.xl })
	ui.espera = t:AgregarBloque(listaEspera(t.Extra), { espacio = ESP.m })
	M.Escuchar("PLANES", luego)
	M.Escuchar("PLAN_AVANCE", luego)
	-- (revisión 1.7.9, 15: la tarjeta de tu plan dice a cuántas yardas vas; solo con la página a la vista)
	M.Escuchar("PLAN_DISTANCIA", luego)
	M.PlanesUI = ui -- (para el banco)
	K.EnPagina(view, t, llenar)
	vista = view
	-- (cada vez que la abres; repintarla abierta no cuenta)
	view:HookScript("OnShow", function() Up.Anotar("pagina") end)
	if view:IsVisible() then Up.Anotar("pagina") end
end

EC.alCambiar = function()
	if vista then N.RehacerPagina(vista) end
	-- El número de la sección (10/12) sigue a las pestañas.
	local O = N.Ventana
	if O and O.frame and O.frame.IsShown and O.frame:IsShown() and O.Repintar then pcall(O.Repintar) end
end
if N.Evento then
	-- 1.4.9 (O29): el registro de misiones, una vez por ráfaga y solo si cambió.
	M.AlDiario("paginaPlanes", function() if vista and vista:IsVisible() then N.RehacerPagina(vista) end end)
end

-- Lya lo sabe contar (Pregúntale a Lya).
N.Evento("PLAYER_LOGIN", function()
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Ensenar) == "function") then return end
	for _, p in ipairs({
		{ id = "planes.tope", icono = "ic-lista", pregunta = L["¿Cuántos planes puedo seguir a la vez?"],
			respuesta = L["Hasta 5. El que sigues ahora va arriba en Planes; los demás, en espera. Si abres otro con los 5 ocupados, guardo solo el que tocaste hace más tiempo (su avance se queda), y te dejo deshacerlo."] },
		{ id = "planes.fijar", icono = "ic-lista", pregunta = L["¿Cómo hago que un plan no se quite solo?"],
			respuesta = L["En Planes, en «…» del plan en espera, «Fijar». Los fijados nunca se quitan solos para hacer lugar."] },
		{ id = "planes.abandonar", icono = "ic-misiones", pregunta = L["¿Cómo abandono una misión?"],
			respuesta = L["En Mis misiones, «Más para tus misiones» y «Abandonar una misión…»; o clic derecho en la meta del rastreador. Te pregunto antes de soltarla."] },
	}) do
		p.modulo = ID
		pcall(Lya.Ensenar, p)
	end
end)

N.Modulo({
	id = ID, nombre = L["Planes"], icono = "ic-lista", orden = 11, seccion = "planes",
	subtitulo = L["Dime qué quieres y te llevo."],
	controles = {
		{ kind = "toggle", key = M.ID .. ".planFlecha", label = L["Mis planes: la flecha va sola al siguiente lugar"], needs = function() return M.Cerca ~= nil end,
			help = L["Cuando la meta de ahora de tu plan es un lugar, la flecha lo toma sin que hagas clic."], search = "plans, arrow, goals" },
	},
	construir = construir,
})
