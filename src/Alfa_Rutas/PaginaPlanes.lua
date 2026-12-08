-- Alfa - Rutas: la sección Planes de la ventana de Alfa (1.3.7, toxic3000 /
-- La Jauría). GPL-3.0.
--
-- Va después de Misiones (motor/Alfa/UI/Options.lua, SECCIONES). De arriba abajo (1.5.9):
--   1. «¿Qué quieres conseguir?»: lo escribes y se arma el plan (VistaConseguir.lua);
--   2. tus planes, el que sigues primero, y las plantillas (VistaPlanes.lua, M.BloquePlanes);
--   3. las guías que sigues (EnCurso.lua): cada una con su avance (paso N de M, barra y %), cuándo la
--      tocaste y «La sigues ahora»; Seguir, Fijar y Quitar (con Deshacer), «Quitar todas menos la actual»;
--   4. tus misiones, con «Abandonar una misión…» (con confirmación).

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local EC = M.EnCurso

local format, ipairs, max = string.format, ipairs, math.max

local ID = "planes"
local vista, t, ui = nil, nil, {}

local function parrafo(p, color, rol)
	local f = CreateFrame("Frame", nil, p)
	f.Texto = K.Texto(f, rol or "nota", color or "textoSuave")
	f.Texto:SetPoint("TOPLEFT")
	function f:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho) self:SetHeight(h) return h end
	return f
end

-- Una fila de botones (de izquierda a derecha, los que están a la vista).
local function filaBotones(p, botones)
	local f = CreateFrame("Frame", nil, p)
	f.botones = botones
	for _, b in ipairs(botones) do K.Adoptar(b, f) end
	function f:Acomodar(ancho)
		local x, y, alto = 0, 0, 0
		for _, b in ipairs(self.botones) do
			if b:IsShown() then
				local w = b:AnchoNatural()
				if x > 0 and x + w > ancho then x, y = 0, y + alto + K.ESP.s end
				b:SetAncho(nil)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
				x = x + w + K.ESP.s
				alto = max(alto, K.num(b:GetHeight(), 32))
			end
		end
		local h = alto > 0 and (y + alto) or 1
		self:SetHeight(h)
		return h
	end
	return f
end

-- 1. Lo que quieres conseguir: el buscador y «Armar mi plan», en un renglón.
local function buscador(p)
	local f = CreateFrame("Frame", nil, p)
	local function armar()
		local texto = f.Campo:Texto()
		f.Campo.Campo:ClearFocus()
		if M.VistaConseguir.Abrir(texto) then f.Campo:SetTexto("", true) end
	end
	f.Campo = K.Buscador(f, { ayuda = L["Ej.: 40 barras de cobre, 100 de oro, Cocina a 225, nivel 40"], alEnter = armar })
	f.Boton = K.Boton(f, L["Armar mi plan"], armar, { tipo = "primario", icono = "ic-seguir" })
	function f:Acomodar(ancho)
		local w = self.Boton:AnchoNatural()
		local alto = max(K.num(self.Boton:GetHeight(), 32), K.num(self.Campo:GetHeight(), 32))
		-- (en una ventana muy angosta, el botón debajo)
		local junto = ancho - w - K.ESP.s >= 240
		self.Boton:SetAncho(nil)
		self.Boton:ClearAllPoints()
		self.Campo:ClearAllPoints()
		self.Campo:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self.Campo:SetWidth(junto and (ancho - w - K.ESP.s) or ancho)
		if junto then self.Boton:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, 0)
		else self.Boton:SetPoint("TOPLEFT", self.Campo, "BOTTOMLEFT", 0, -K.ESP.s) end
		local h = junto and alto or (2 * alto + K.ESP.s)
		self:SetSize(ancho, h)
		return h
	end
	return f
end

local function resumen(guias)
	local maxi = EC.Maximo()
	if #guias == 0 then return L["No sigues ninguna guía ahora."] end
	local tx = format(L["Puedes seguir hasta %d guías a la vez. La que sigues ahora es la que marca la flecha."], maxi)
	if #guias >= maxi then
		tx = tx .. " " .. L["Si abres otra, Alfa quita sola la que tocaste hace más tiempo (nunca la que sigues ni las fijadas)."]
	elseif #guias > 1 then
		tx = tx .. " " .. L["Arrastra una tarjeta sobre otra para cambiar su orden."]
	end
	return tx
end

local function tarjeta(it)
	local ins = {}
	if it.activa then ins[#ins + 1] = { L["La sigues ahora"], "exito" } end
	if it.fijada then ins[#ins + 1] = { L["Fijada"], "acento" } end
	local d = {
		icono = "ic-guia",
		tono = it.activa and "acento" or "neutro",
		elegida = it.activa or nil,
		titulo = it.nombre,
		texto = EC.Linea(it, true),
		insignias = #ins > 0 and ins or nil,
		progreso = (it.total and it.total > 0) and { actual = it.hechos or 0, total = it.total, huellas = it.total <= 12 } or nil,
		secundaria = { texto = L["Quitar"], alClic = function() EC.Quitar(it) end },
		alfaIt = it,
	}
	-- Cuándo la tocaste, en su propio renglón (se lee mejor que todo junto).
	local tocada = EC.Linea({ tocada = it.tocada })
	d.texto = (d.texto ~= "" and (d.texto .. "\n") or "") .. tocada
	if not it.activa then
		d.accion = { texto = L["Seguir"], icono = "ic-seguir", alClic = function() EC.Seguir(it) end }
	end
	return d
end

-- 1.3.9 (77): arrastrar una tarjeta de guía sobre otra cambia su orden (el
-- de las pestañas de la ventana de guía, Engine.MoveTab); «Ver en el mapa»
-- abre el mapa de Alfa con su camino (si no es la que sigues, primero la sigue).
local arrastrada
local function tarjetaDe(c)
	local d = c and c.alfaDatos
	local it = d and d.alfaIt
	return it and it.tipo == "guia" and it or nil
end
function M.MoverPlan(desde, hasta)
	local Gu = M.Guia
	if not (Gu and Gu.MoverPestana) or type(desde) ~= "number" or type(hasta) ~= "number" or desde == hasta then return false end
	local ok = pcall(Gu.MoverPestana, desde, hasta)
	if vista then N.RehacerPagina(vista) end
	return ok
end
local function soltar(c)
	c:SetAlpha(1)
	local de = arrastrada
	arrastrada = nil
	if not de then return end
	for _, otra in ipairs(ui.rejilla and ui.rejilla.pool or {}) do
		local it = tarjetaDe(otra)
		if otra ~= c and it and otra:IsVisible() and otra.IsMouseOver and otra:IsMouseOver() then
			M.MoverPlan(de.indice, it.indice)
			return
		end
	end
end
function M.VerPlanEnMapa(it)
	if type(it) ~= "table" then return end
	if not it.activa then EC.Seguir(it) end
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.VerEnMapa) == "function" then pcall(R.VerEnMapa) end
end

-- El botón «Fijar» de cada tarjeta de guía, al lado de «Quitar».
local function conFijar(c)
	if c.alfaConFijar then return end
	c.alfaConFijar = true
	c:RegisterForDrag("LeftButton")
	c:SetScript("OnDragStart", function(self)
		local it = tarjetaDe(self)
		if not it or (InCombatLockdown and InCombatLockdown()) then return end
		arrastrada = it
		self:SetAlpha(0.6)
	end)
	c:SetScript("OnDragStop", function(self) soltar(self) end)
	-- (un ícono: con Seguir, Quitar y Fijar ya no cabe otro botón con texto)
	c.Mapa = K.BotonIcono(c, "ic-mapa", function(self)
		local d = self:GetParent().alfaDatos
		M.VerPlanEnMapa(d and d.alfaIt)
	end, { tam = 24, ayuda = L["Ver en el mapa"],
		ayudaTexto = L["Abre el mapa de Alfa con su camino entero. Si no es la que sigues, primero la sigue."] })
	c.Fijar = K.Boton(c, L["Fijar"], function(self)
		local d = self:GetParent().alfaDatos
		local it = d and d.alfaIt
		if it and it.id then EC.Fijar(it.id) end
	end, { tipo = "fantasma", tam = "chico",
		ayuda = L["Una guía fijada nunca se quita sola para hacer lugar a otra."] })
	local base = c.Acomodar
	function c:Acomodar(ancho, altoMin)
		local h = base(self, ancho, altoMin)
		local d = self.alfaDatos
		local it = d and d.alfaIt
		local es = it and it.tipo == "guia" and self.Secundaria and self.Secundaria:IsShown()
		K.Mostrar(self.Fijar, es and true or false)
		if es then
			self.Fijar:SetTexto(it.fijada and L["Soltar"] or L["Fijar"])
			self.Fijar:ClearAllPoints()
			self.Fijar:SetPoint("LEFT", self.Secundaria, "RIGHT", K.ESP.s, 0)
		end
		local conMapa = it and self.Secundaria and self.Secundaria:IsShown()
		K.Mostrar(self.Mapa, conMapa and true or false)
		if conMapa then
			self.Mapa:ClearAllPoints()
			self.Mapa:SetPoint("LEFT", es and self.Fijar or self.Secundaria, "RIGHT", K.ESP.s, 0)
		end
		return h
	end
end

local function misiones()
	local Cp = N.Cliente
	local lista = Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}
	local out = {}
	for _, q in ipairs(lista) do
		out[#out + 1] = { valor = q, texto = M.TituloMision(q), icono = "ic-misiones" }
	end
	return out
end

local function llenar()
	ui.planes:Llenar()
	-- (tu plan ya va arriba)
	local lista = {}
	for _, it in ipairs(EC.Lista()) do if it.tipo == "guia" then lista[#lista + 1] = it end end
	ui.secGuias:Set(L["Las guías que sigues"], { cuenta = #lista > 0 and #lista or nil,
		enlace = { texto = L["Elegir otra guía"], alClic = function() N.Emitir("SHOW_PICKER") end } })
	K.Escribir(ui.resumen.Texto, resumen(lista))
	local datos = {}
	for i, it in ipairs(lista) do datos[i] = tarjeta(it) end
	ui.rejilla:Llenar(datos)
	for _, c in ipairs(ui.rejilla.pool) do conFijar(c) end
	K.Mostrar(ui.rejilla, #lista > 0)
	local otras = 0
	for _, it in ipairs(lista) do if not it.activa and not it.fijada then otras = otras + 1 end end
	K.Mostrar(ui.otras, otras > 0)
	K.Mostrar(ui.deshacer, EC.PuedeDeshacer())
	K.Mostrar(ui.botones, otras > 0 or EC.PuedeDeshacer())
	-- Tus misiones.
	local qs = misiones()
	ui.secMisiones:Set(L["Tus misiones"], { cuenta = #qs })
	K.Escribir(ui.misionesTexto.Texto, #qs > 0 and L["¿Una que ya no quieres? Abandónala aquí: te pregunto antes, y se puede volver a pedir."]
		or L["No tienes misiones en tu registro."])
	K.Mostrar(ui.abandonar, #qs > 0)
	local Gu = M.Guia
	K.Mostrar(ui.restablecer, (Gu and Gu.Actual and Gu.Actual()) and true or false)
	if ui.ajuste then ui.ajuste:Refrescar() end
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

local function construir(view)
	t = K.Tablero(view, { margen = N.MargenPagina(), arriba = K.ESP.m })
	t:SetAccion(nil)
	t:AgregarBloque(K.Seccion(t.Extra, L["¿Qué quieres conseguir?"]))
	ui.buscador = t:AgregarBloque(buscador(t.Extra), { espacio = K.ESP.m })
	ui.ejemplos = t:AgregarBloque(M.VistaConseguir.FilaEjemplos(t.Extra, M.VistaConseguir.AbrirEjemplo), { espacio = K.ESP.s })
	ui.planes = t:AgregarBloque(M.BloquePlanes(t.Extra, luego), { espacio = K.ESP.xl })
	ui.secGuias = t:AgregarBloque(K.Seccion(t.Extra, L["Las guías que sigues"]), { espacio = K.ESP.xl })
	ui.resumen = t:AgregarBloque(parrafo(t.Extra), { espacio = K.ESP.s })
	ui.rejilla = t:AgregarBloque(K.Rejilla(t.Extra, { min = 380, gap = K.ESP.base, variante = "normal" }), { espacio = K.ESP.m })
	ui.otras = K.Boton(view, L["Quitar todas menos la actual"], function() EC.QuitarOtras() end, { tipo = "peligro" })
	ui.deshacer = K.Boton(view, L["Deshacer"], function() EC.Deshacer() end, { tipo = "secundario" })
	ui.botones = t:AgregarBloque(filaBotones(t.Extra, { ui.otras, ui.deshacer }))
	ui.secMisiones = t:AgregarBloque(K.Seccion(t.Extra, L["Tus misiones"]), { espacio = K.ESP.xl })
	ui.misionesTexto = t:AgregarBloque(parrafo(t.Extra), { espacio = K.ESP.s })
	ui.abandonar = K.Boton(view, L["Abandonar una misión…"], nil, { tipo = "secundario", icono = "ic-cerrar" })
	ui.abandonar.alClic = function(b)
		local op = misiones()
		if #op == 0 then return end
		K.Menu(b or ui.abandonar, op, nil, function(q) EC.AbandonarMision(q) end, 280)
	end
	-- 1.3.9: restablecer la guía que sigues (te ubica sola; con Deshacer).
	ui.restablecer = K.Boton(view, L["Restablecer la guía que sigues…"], function() if M.Restablecer then M.Restablecer.Restablecer() end end,
		{ tipo = "secundario", icono = "ic-ruta" })
	t:AgregarBloque(filaBotones(t.Extra, { ui.abandonar, ui.restablecer }), { espacio = K.ESP.s })
	-- (estaba con los ajustes de Mis misiones)
	if M.Cerca then
		local g = K.GrupoAjustes(t.Extra)
		g:Fila({ titulo = L["Mis planes: la flecha va sola al siguiente lugar"],
			texto = L["Cuando la meta de ahora de tu plan es un lugar, la flecha lo toma sin que hagas clic."],
			control = function(f) return K.Interruptor(f, { clave = M.ID .. ".planFlecha" }) end })
		ui.ajuste = t:AgregarBloque(g, { espacio = K.ESP.xl })
	end
	M.PlanesUI = ui -- (para el banco)
	K.EnPagina(view, t, llenar)
	vista = view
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
		{ id = "planes.tope", icono = "ic-lista", pregunta = L["¿Cuántas guías puedo seguir a la vez?"],
			respuesta = L["Hasta 12. Las ves todas en Planes: la que sigues ahora es la que marca la flecha. Si abres otra con las 12 ocupadas, quito sola la que tocaste hace más tiempo, y te dejo deshacerlo."] },
		{ id = "planes.fijar", icono = "ic-lista", pregunta = L["¿Cómo hago que una guía no se quite sola?"],
			respuesta = L["En Planes, «Fijar» en su tarjeta. Las fijadas nunca se quitan solas para hacer lugar."] },
		{ id = "planes.abandonar", icono = "ic-misiones", pregunta = L["¿Cómo abandono una misión?"],
			respuesta = L["En Planes, abajo, «Abandonar una misión…»; o clic derecho en la meta del rastreador. Te pregunto antes de soltarla."] },
	}) do
		p.modulo = ID
		pcall(Lya.Ensenar, p)
	end
end)

N.Modulo({
	id = ID, nombre = L["Planes"], icono = "ic-lista", orden = 11, seccion = "planes",
	subtitulo = L["Dime qué quieres y te armo el plan, paso a paso."],
	controles = {
		{ kind = "toggle", key = M.ID .. ".planFlecha", label = L["Mis planes: la flecha va sola al siguiente lugar"], needs = function() return M.Cerca ~= nil end,
			help = L["Cuando la meta de ahora de tu plan es un lugar, la flecha lo toma sin que hagas clic."], search = "plans, arrow, goals" },
	},
	construir = construir,
})
