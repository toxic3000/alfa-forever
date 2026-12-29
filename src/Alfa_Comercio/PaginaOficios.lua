-- Alfa - Comercio: la página «Mis oficios» (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- La primera de «Oficios y oro», como la aprobó Toxic («menos es más»; antes tus oficios estaban en la cuarta
-- pantalla de Comercio):
--   1. 1.7.0 (E6): tres tarjetas, cada una con su cifra y su botón (Puerta.lua): ¿Qué vendo?, ¿Qué compro?
--      y ¿Dónde hago oro? (con Llévame y «Una vuelta de oro»). Antes: la barra «Hacer oro cerca de ti»;
--   2. «¿Qué oficio elijo?» si te falta alguno (Elegir.lua);
--   3. tus oficios, un renglón cada uno: tu habilidad, lo que sigue y «Subir» (su guía). 1.9.8: los que llegaron a su
--      tope van arriba (Minería primero: abre el mitril), con lo que falta y «Llévame» directo (Alfa_Rutas/Destrabar.lua);
--   4. «Otros oficios»: los que no has aprendido, plegados (un clic en su título).
-- «Fabricar y ganar» (VentanaOficios.lua) está en el enlace de «Tus oficios».

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ESP = K.ESP

local type, ipairs, pcall, rawget, format = type, ipairs, pcall, rawget, string.format

local Po = {}
M.PaginaOficios = Po

local vista, ui
local verOtros = false

local function rehacer()
	if vista and vista:IsVisible() then N.RehacerPagina(vista) end
end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	N.Error(a)
	return nil
end

local function ruta()
	local R = rawget(_G, "AlfaRuta")
	return type(R) == "table" and R or {}
end

---------------------------------------------------------------------------
-- Los datos de cada renglón
---------------------------------------------------------------------------

-- Lo que dice un oficio tuyo: el peligro primero, luego el rango que ya puedes aprender y lo de su guía.
local function textoDe(o, tope)
	local AR, linea = ruta(), o.linea
	local riesgo = llamar(AR.RiesgoOficio, linea)
	if type(riesgo) == "table" and type(riesgo.texto) == "string" then return K.Tenir("aviso", riesgo.texto) end
	if o.rank >= 300 then return L["¡Al máximo!"] end
	local esp = llamar(AR.Especialidad, linea)
	if type(esp) == "table" and esp.puede and not esp.elegida and type(AR.NombresEspecialidad) == "function" then
		return format(L["Es hora de elegir: %s"], AR.NombresEspecialidad(esp))
	end
	local r = M.Oficios.Rango(linea, o.rank, o.max)
	if o.rank >= o.max then
		if tope and tope.texto then return tope.texto end
		return (r and r.puede) and L["Llegaste al tope: ya puedes aprender el siguiente rango."] or L["Llegaste al tope: falta aprender el siguiente rango."]
	end
	if r and r.puede then return r.titulo end
	local viva = M.GuiaRutas(linea) and llamar(AR.RecetaOficioViva, linea) or nil
	if type(viva) == "table" and viva.titulo then return format(L["Ahora: %s"], viva.titulo) end
	return L["Su guía te dice qué hacer, qué te falta y dónde."]
end

local ICONO = { [356] = "ic-pesca", [129] = "ic-curacion", [182] = "ic-recoleccion", [186] = "ic-recoleccion", [393] = "ic-recoleccion" }

local INGLES = { [171] = "alchemy pociones", [164] = "blacksmithing", [333] = "enchanting encantar", [202] = "engineering", [165] = "leatherworking cuero", [197] = "tailoring tela",
	[182] = "herbalism hierbas", [186] = "mining minar", [393] = "skinning desollar", [185] = "cooking cocinar", [129] = "first aid vendas", [356] = "fishing pescar" }

-- Los de crear y juntar (Oficios.lua) y Pesca, que tiene su guía en Rutas.
local PESCA = { nombre = "Pesca", secundario = true }
local function lista()
	local t = M.Oficios.Lista()
	local rank, mx = M.Oficios.Habilidad(356)
	t[#t + 1] = { linea = 356, guia = PESCA, rank = rank, max = mx, conocido = rank ~= nil }
	return t
end

-- -> los que tienes, los demás: lo que pinta cada renglón (K.Barra)
local MINERIA = 186
-- Los que llegaron a su tope, primero: Minería, los que ya puedes destrabar y los que aún piden nivel.
local function lugar(d)
	if not d.tope then return 4 end
	return d.linea == MINERIA and 1 or d.tope.puede and 2 or 3
end

function Po.Oficios()
	local mios, otros = {}, {}
	local AR = ruta()
	for _, o in ipairs(lista()) do
		local linea = o.linea
		local d = { icono = ICONO[linea] or "ic-oficios", linea = linea, alto = K.ALTO.compacta }
		if o.conocido then
			d.titulo = format(L["%s  %d de %d"], L[o.guia.nombre], o.rank, o.max)
			local tope = llamar(AR.Destrabar, linea, o.rank, o.max)
			d.tope = tope
			d.texto = textoDe(o, tope)
			d.accion = { texto = L["Subir [oficio]"], tipo = "secundario", alClic = function() M.AbrirOficio(linea) end }
			if tope and tope.ir then
				d.accion = { texto = L["Llévame"], icono = "ic-flecha", alClic = function() tope.ir() end }
				d.alClic, d.ayuda = function() M.AbrirOficio(linea) end, L["Toca el renglón para ver su guía."]
			end
			mios[#mios + 1] = d
			d.orden = #mios
		else
			d.tono = "neutro"
			d.titulo = L[o.guia.nombre]
			d.texto = o.guia.secundario and L["Secundario: no cuenta en tus dos"] or L["Aún no lo aprendes"]
			d.accion = { texto = L["Ver su guía"], tipo = "secundario", alClic = function() M.AbrirOficio(linea) end }
			otros[#otros + 1] = d
		end
	end
	table.sort(mios, function(a, b)
		local la, lb = lugar(a), lugar(b)
		if la ~= lb then return la < lb end
		return a.orden < b.orden
	end)
	return mios, otros
end

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------

local function barras(padre)
	local r = K.Rejilla(padre, { min = 600, gap = 6 })
	r.barras = {}
	function r:Poner(lista)
		local visibles = {}
		for i, d in ipairs(lista) do
			local b = self.barras[i]
			if not b then
				b = K.Barra(self)
				self.barras[i] = b
			end
			b:Set(d)
			b.alfaLinea = d.linea
			b:Show()
			visibles[i] = b
		end
		for i = #lista + 1, #self.barras do self.barras[i]:Hide() end
		self:SetElementos(visibles)
		K.Mostrar(self, #lista > 0)
	end
	return r
end

local function llenar()
	local num = M.Puerta and M.Puerta.TarjetaNumero and llamar(M.Puerta.TarjetaNumero) or nil -- 1.8.3 (41)
	if num then ui.numero:Set(num) end
	K.Mostrar(ui.numero, num ~= nil)
	N.Respiro()
	local tarjetas = M.Puerta and M.Puerta.Tarjetas() or {}
	ui.puerta:Llenar(tarjetas)
	K.Mostrar(ui.puerta, #tarjetas > 0)
	N.Respiro()
	local el = M.Elegir and M.Elegir.Tarjeta() or nil
	if el then
		el.descartar = { clave = M.Elegir.OCULTO, alDescartar = rehacer }
		ui.elegir:Set(el)
	end
	K.Mostrar(ui.elegir, el ~= nil)
	N.Respiro()
	local mios, otros = Po.Oficios()
	N.Respiro()
	ui.secMios:Set(L["Tus oficios"], { enlace = { texto = L["Fabricar y ganar"], alClic = function() M.VentanaOficios.Abrir() end } })
	ui.mios:Poner(mios)
	K.Mostrar(ui.vacio, #mios == 0)
	N.Respiro()
	-- (sin oficios, los demás salen abiertos: «Elige uno de abajo»)
	ui.secOtros:Set(L["Otros oficios"], { cuenta = #otros, enlace = #mios > 0 and { texto = verOtros and L["Ocultar"] or L["Ver"], alClic = function()
		verOtros = not verOtros
		rehacer()
	end } or nil })
	K.Mostrar(ui.secOtros, #otros > 0)
	ui.otros:Poner((verOtros or #mios == 0) and otros or {})
end

local function construir(view)
	vista = view
	local t = K.Tablero(view, { margen = N.MargenPagina(), arriba = ESP.m })
	local x = t.Extra
	ui = {}
	Po.ui = ui
	ui.numero = t:AgregarBloque(K.Tarjeta(x, { variante = "accion" }), { espacio = ESP.s }) -- 1.8.3 (41)
	ui.puerta = t:AgregarBloque(K.Rejilla(x, { min = 210, gap = ESP.s, variante = "accion" })) -- 1.7.0 (E6)
	N.Respiro() -- (1.9.1: la primera vez, en varios cuadros: el del clic paraba 25 ms en una PC lenta)
	ui.elegir = t:AgregarBloque(K.Tarjeta(x, { variante = "accion" }), { espacio = ESP.l })
	ui.secMios = t:AgregarBloque(K.Seccion(x, L["Tus oficios"]), { espacio = ESP.m })
	ui.mios = t:AgregarBloque(barras(x), { espacio = ESP.s })
	N.Respiro()
	ui.vacio = t:AgregarBloque(K.Vacio(x, { lobo = "atento", titulo = L["Todavía no tienes oficios"],
		texto = L["Elige uno de abajo y te llevo a aprenderlo."], sinSalida = true }), { espacio = ESP.s }) -- (la salida son los de abajo)
	N.Respiro()
	ui.secOtros = t:AgregarBloque(K.Seccion(x, L["Otros oficios"]), { espacio = ESP.l })
	ui.otros = t:AgregarBloque(barras(x), { espacio = ESP.s })
	N.Respiro()
	K.EnPagina(view, t, llenar)
end

-- Lo que cambia se ve en la página abierta.
local pendiente = false
local function luego()
	if pendiente or not (vista and vista:IsVisible()) then return end
	pendiente = true
	N.Despues(0.4, function()
		pendiente = false
		rehacer()
	end)
end
N.Evento("SKILL_LINES_CHANGED", luego)
N.Evento("PLAYER_LEVEL_UP", luego)
N.Escuchar("ALFA_HACER", luego)
N.Escuchar("ALFA_OFICIO_TOPE", luego) -- 1.9.8: ya se sabe a quién ir por el rango
N.Escuchar("ALFA_COMERCIO", luego) -- 1.7.0 (E6): precios, ofertas y bolsas de la portada
N.Evento("BAG_UPDATE_DELAYED", luego)
N.Escuchar("ALFA_GUIA_PASO", luego)

N.Modulo({
	id = "oficios", nombre = L["Mis oficios"], icono = "ic-oficios", orden = 44, seccion = "oficios",
	subtitulo = L["Sube tus oficios y haz oro, a tu nivel y cerca de ti."],
	construir = construir,
})

-- Primero en el buscador de Alfa: «cocina» sube Cocina y «oro» te lleva a hacer oro (antes, 110 interruptores).
N.AlConectar(function()
	local V = N.Ventana
	if not (V and V.Accion) then return end
	V.Accion({ clave = "oficios.oro", texto = L["Hacer oro cerca de ti"], icono = "ic-oro", boton = L["Ir"],
		palabras = "oro dinero plata ganar hacer farmear farm gold money", hacer = function()
			local H = ruta().Hacer
			local o = type(H) == "table" and llamar(H.Oro) or nil
			if type(o) == "table" and type(o.ir) == "function" then return K.Llamar(o.ir) end
			N.Abrir("oficios")
		end })
	V.Accion({ clave = "oficios.vuelta", texto = L["Una vuelta de oro"], icono = "ic-oro", boton = L["Ir"], -- 1.7.0 (E11)
		palabras = "vuelta rato oro dinero 30 60 minutos ruta farmear farm gold run money", hacer = function()
			local H = ruta().Hacer
			if type(H) == "table" and H.Rato then H.Rato(30) else N.Abrir("oficios") end
		end })
	for _, o in ipairs(lista()) do
		V.Accion({ clave = "oficios." .. o.linea, texto = function() return format(L["Subir %s"], L[o.guia.nombre]) end, icono = ICONO[o.linea] or "ic-oficios", boton = L["Ir"],
			palabras = "subir aprender oficio profesion profession level up " .. (INGLES[o.linea] or ""), hacer = function() M.AbrirOficio(o.linea) end })
	end
end)
