-- Alfa - Pesca: la ventana de pesca (toxic3000 / La Jauría). GPL-3.0.
--
-- Una ventana del Kit con cinco pestañas (segmentos arriba):
--   Diario         todo lo que se pesca en Forever y lo que llevas de cada cosa
--   Estadísticas   la sesión, desde siempre y las sesiones anteriores
--   Guía           de 1 a 300, cerca de ti, equipo y cebos, misiones, concurso
--   Cocina         recetas de pescado, la cola y la fogata
--   Logros         los logros de pesca de Alfa
-- Cada pestaña se arma la primera vez que se abre (Diario.lua, Estadisticas.lua,
-- Guia.lua, VistaCocina.lua) y se rehace cuando cambia algo y está a la vista.
-- Aquí también viven las piezas que comparten: la página desplazable, la celda
-- de un objeto, "Guíame" y el Codex.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local floor, max, min, format, type, pairs, ipairs, tonumber, tostring = math.floor, math.max, math.min, string.format, type, pairs, ipairs, tonumber, tostring
local ESP = K.ESP

local V = {}
M.V = V
V.PESTANAS, V.orden = {}, {}

function V.Registrar(id, def)
	V.PESTANAS[id] = def
	V.orden[#V.orden + 1] = id
	table.sort(V.orden, function(a, b) return (V.PESTANAS[a].orden or 99) < (V.PESTANAS[b].orden or 99) end)
end

---------------------------------------------------------------------------
-- Piezas que comparten las pestañas
---------------------------------------------------------------------------

-- Una página que se desplaza: p.pila (K.Pila) ; p:Acomodar(ancho, alto)
function V.Pagina(padre)
	local p = CreateFrame("Frame", nil, padre)
	p.desp = K.Desplazable(p)
	p.desp:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
	p.pila = K.Pila(p.desp.Contenido, { espacio = ESP.l })
	p.pila:SetPoint("TOPLEFT", p.desp.Contenido, "TOPLEFT", 0, 0)
	function p:Acomodar(ancho, alto)
		self:SetSize(ancho, alto)
		self.desp:Acomodar(ancho, alto)
		if self.antes then K.Llamar(self.antes, self) end
		local h = self.pila:Acomodar(self.desp:AnchoUtil())
		self.desp:SetAltoContenido(h + ESP.base)
		return alto
	end
	return p
end

-- Un párrafo como bloque de una pila: b:Set(texto, color) ; b:Acomodar(ancho)
function V.Parrafo(padre, rol, color)
	local b = CreateFrame("Frame", nil, padre)
	b.Texto = K.Texto(b, rol or "texto", color or "textoSuave")
	b.Texto:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	function b:Set(t, c)
		K.Escribir(self.Texto, t or "")
		if c then K.ColorTexto(self.Texto, c) end
		K.Mostrar(self, (t or "") ~= "")
	end
	function b:Acomodar(ancho)
		local h = K.Parrafo(self.Texto, ancho)
		self:SetSize(ancho, max(1, h))
		return h
	end
	return b
end

-- La celda de un objeto (ícono con su calidad, nombre y cuántos) para una rejilla.
function V.CeldaObjeto(padre)
	local c = CreateFrame("Frame", nil, padre)
	c.caja = K.Caja(c, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	c.Icono = K.IconoObjeto(c, 30)
	c.Icono:SetPoint("LEFT", c, "LEFT", ESP.m, 0)
	c.Cantidad = K.Texto(c, "numero", "textoSuave")
	c.Cantidad:SetJustifyH("RIGHT")
	c.Cantidad:SetPoint("RIGHT", c, "RIGHT", -ESP.base, 0)
	c.Nombre = K.Texto(c, "cuerpo", "objeto")
	c.Nombre:SetPoint("LEFT", c.Icono, "RIGHT", ESP.m, 0)
	c.Nombre:SetPoint("RIGHT", c.Cantidad, "LEFT", -ESP.s, 0)
	function c:Set(o)
		self.Icono:SetObjeto({ id = type(o.id) == "number" and o.id or nil, icono = o.icono, calidad = o.calidad })
		K.Escribir(self.Nombre, o.nombre or "?")
		V.ColorCalidad(self.Nombre, o.calidad)
		self.Cantidad:SetText(format("\195\151%d", o.cantidad or 0))
	end
	function c:Acomodar(ancho, altoMin)
		local h = max(K.ALTO.compacta, altoMin or 0)
		self:SetSize(ancho, h)
		return h
	end
	return c
end

function V.ColorCalidad(fs, q)
	local r, g, b = K.ColorDeCalidad(q)
	if r and q and q >= 2 and K.Legible then
		fs:SetTextColor(K.Legible(r, g, b))
	else
		K.ColorTexto(fs, "texto")
	end
end

-- Una rejilla de objetos que reusa sus celdas.
function V.RejillaObjetos(padre, min)
	local r = K.Rejilla(padre, { min = min or 240, gap = ESP.s })
	r.celdas = {}
	function r:Poner(lista)
		local elems = {}
		for i, o in ipairs(lista) do
			local c = self.celdas[i] or V.CeldaObjeto(self)
			self.celdas[i] = c
			c:Set(o)
			c:Show()
			elems[i] = c
		end
		for i = #lista + 1, #self.celdas do self.celdas[i]:Hide() end
		self:SetElementos(elems)
		K.Mostrar(self, #lista > 0)
	end
	return r
end

-- 1.5.0: los datos de Alfa (AlfaDatos), en lugar del Codex del motor (se
-- cargan al pedirlo, nunca al entrar ni en combate). V.Codex/V.CodexListo
-- quedan con su nombre de siempre para lo demás de Pesca.
function V.Codex()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or not AD.Cargar then return nil end
	if AD.Listo and AD.Listo() then return AD end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, si = pcall(AD.Cargar)
	if ok and si then return AD end
	return nil
end

function V.CodexListo()
	local AD = rawget(_G, "AlfaDatos")
	return type(AD) == "table" and AD.Listo and AD.Listo() and AD or nil
end

-- La flecha al lugar más cercano de un PNJ (ref > 0) o un objeto del mundo (ref < 0).
local function alMasCercano(AD, ref, etiqueta)
	local ok, lugares = pcall(AD.Lugares, ref)
	if not ok or type(lugares) ~= "table" or #lugares == 0 then return false end
	local c, x, y
	local Cl = N.Cliente
	if Cl and Cl.PosicionJugador then c, x, y = Cl.PosicionJugador() end
	local mejor, dm
	for _, l in ipairs(lugares) do
		local d = (c and l.c == c and l.wx and x) and ((l.wx - x) ^ 2 + (l.wy - y) ^ 2) or nil
		if not mejor or (d and (not dm or d < dm)) then mejor, dm = l, d end
	end
	local Vi = N.Viaje
	if not (mejor and Vi and Vi.Destino) then return false end
	local okD, si = pcall(Vi.Destino, mejor.map, mejor.x, mejor.y, etiqueta)
	return okD and si ~= false
end
V.AlMasCercano = alMasCercano

-- "Guíame": la flecha a un objeto, PNJ, banco o misión (tu clic). 1.5.0: sin
-- la guía del motor: lo que se recolecta va a su mejor zona
-- (AlfaRecoleccion.Llevar), una misión con «Llévame» de Rutas
-- (AlfaRuta.LlevameMision) y lo demás al lugar más cercano (los datos de Alfa).
local MOTIVO = {
	disabled = L["El buscador de Alfa está apagado (Ajustes > Descubrimiento): enciéndelo y te armo la guía."],
	tabs = L["Ya tienes seis guías abiertas: cierra una y vuelve a intentar."],
	nosource = L["No se conoce de dónde sale."],
	noguide = L["No hay un camino que Alfa pueda guiar para esto."],
	nolocation = L["No se sabe en qué lugar está."],
}
local function guiarPropio(kind, id)
	if kind == "item" then
		local AR = rawget(_G, "AlfaRecoleccion")
		if type(AR) == "table" and type(AR.Llevar) == "function" then
			local ok, si = pcall(AR.Llevar, id)
			if ok and si then return true end
		end
	elseif kind == "quest" then
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.LlevameMision) == "function" then
			local ok, si = pcall(R.LlevameMision, id)
			if ok and si then return true end
		end
	end
	local AD = V.Codex()
	if not (AD and AD.Lugares) then return nil, "missing" end
	if kind == "npc" then return alMasCercano(AD, id, AD.Nombre and AD.Nombre("pnj", id) or nil), "nolocation" end
	if kind == "object" then return alMasCercano(AD, -id, L["Banco de peces"]), "nolocation" end
	if kind == "quest" then
		local ok, m = pcall(AD.Mision, id)
		local ini = ok and type(m) == "table" and m.inicio and m.inicio[1]
		if not ini then return false, "nosource" end
		return alMasCercano(AD, ini, AD.Nombre and AD.Nombre("mision", id) or nil), "nolocation"
	end
	local f = AD.MejorFuente and AD.MejorFuente(id, nil, { pesca = true })
	if not f then return false, "nosource" end
	local nombre = V.NombreObjeto(id)
	-- 1.5.9: al lugar que eligió (de tu nivel, si hay); y si no es de tu nivel, lo avisa Rutas antes de salir.
	local lg, Vj = f.lugar, N.Viaje
	if type(lg) == "table" and lg.map and lg.x and Vj and Vj.Destino then
		if not Vj.Destino(lg.map, lg.x, lg.y, nombre) then return false, "nolocation" end
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.AvisarRiesgo) == "function" then
			N.Intentar("pesca.riesgo", R.AvisarRiesgo, { { mapa = lg.map, x = lg.x, y = lg.y, npc = f.tipo == "pnj" and f.id or nil } },
				{ clave = "objeto:" .. id, otra = R.SinOtra })
		end
		return true
	end
	if f.tipo == "objeto" then return alMasCercano(AD, -f.id, nombre), "nolocation" end
	return alMasCercano(AD, f.id, nombre), "nolocation"
end

function V.Guiar(kind, id)
	if InCombatLockdown and InCombatLockdown() then
		-- 1.4.8 (U26): queda en espera y te guía al terminar la pelea.
		N.FueraDeCombate("pesca.guiar", function() V.Guiar(kind, id) end)
		K.Aviso({ titulo = L["Guíame"], texto = L["Te llevo en cuanto termine la pelea."], icono = "ic-aviso", tono = "info" })
		return false
	end
	local ok, si, motivo = pcall(guiarPropio, kind, id)
	if ok and si then return true end
	if not ok then motivo = nil end
	if motivo == "missing" then
		K.Aviso({ titulo = L["Guíame"], texto = L["Ahora no puedo armar la guía. Prueba en un momento; si sigue, cuéntanos con /alfa reportar."], icono = "ic-aviso", tono = "aviso" })
		return false
	end
	K.Aviso({ titulo = L["Guíame"], texto = MOTIVO[motivo] or L["No pude armar la guía. Prueba otra vez en un momento; si sigue, cuéntanos con /alfa reportar."], icono = "ic-aviso", tono = "aviso" })
	return false
end

-- "Llévame" a lo más cercano de Buscar cerca (Alfa_Rutas), si está.
function V.Llevar(tipo, linea)
	local C = rawget(_G, "AlfaCerca")
	if type(C) == "table" and type(C.Ir) == "function" then
		local ok, si = pcall(C.Ir, tipo, linea)
		return ok and si
	end
	return false
end

function V.HayCerca()
	local C = rawget(_G, "AlfaCerca")
	return type(C) == "table" and type(C.Ir) == "function"
end

function V.NombreMapa(id)
	local C = C_Map
	if C and C.GetMapInfo then
		local ok, info = pcall(C.GetMapInfo, id)
		if ok and type(info) == "table" and type(info.name) == "string" then return info.name end
	end
	return nil
end

-- El nombre de un objeto: el del cliente, el del diario o el del Codex.
function V.NombreObjeto(id)
	local n = M.Eq.Nombre(id)
	if n then return n end
	local e = M.Diario()[id]
	if type(e) == "table" and type(e.nombre) == "string" then return e.nombre end
	local C = V.CodexListo()
	if C and C.Nombre then
		local ok, nombre = pcall(C.Nombre, "objeto", id)
		if ok and type(nombre) == "string" and nombre ~= "" then return nombre end
	end
	if N.Cliente.PedirObjeto and type(id) == "number" then pcall(N.Cliente.PedirObjeto, id) end
	return format(L["Objeto %s"], tostring(id))
end

function V.Fecha(t)
	t = tonumber(t)
	if not t then return "—" end
	local d = date("*t", t)
	local dia = M.DIAS[d.wday] or ""
	return format(L["%s %d/%d · %02d:%02d"], dia, d.day, d.month, d.hour, d.min)
end

function V.Hace(t)
	t = tonumber(t)
	if not t then return "—" end
	local s = max(0, time() - t)
	if s < 90 then return L["hace un momento"] end
	if s < 3600 then return format(L["hace %d min"], floor(s / 60)) end
	if s < 86400 then return format(L["hace %d h"], floor(s / 3600)) end
	return format(L["hace %d días"], floor(s / 86400))
end

-- 1.3.9: «el 12 de noviembre (hace 3 días)» para un récord.
function V.CuandoRecord(t)
	local f = M.Pez and M.Pez.Fecha(t)
	if not f then return V.Hace(t) end
	return format(L["el %s (%s)"], f, V.Hace(t))
end

function V.Porcentaje(f) return f and format(L["%d %%"], floor(f * 100 + 0.5)) or "—" end

-- 1.7.2 (38): el botón de una página de pesca vacía: pescar o, si aún no sabes, dónde se aprende.
-- Con el modo pesca abierto no hace falta ninguno (-> nil).
function V.EmpezarAPescar()
	if M.Modo() then return nil end
	if M.SabePesca and M.SabePesca() == false then
		return { texto = L["Abrir la guía"], icono = "ic-guia", alClic = function() V.Abrir("guia") end }
	end
	return { texto = L["Abrir el modo pesca"], icono = "ic-pesca", alClic = function() M.AbrirModo() end }
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v
local actual

local function subtitulo()
	local texto = M.TextoHabilidad()
	local vida = M.Vida()
	return format(L["%s · %d capturas desde siempre"], texto, vida.capturas)
end

-- 1.3.9: de fábrica se ven cuatro pestañas; las demás van en «Más» (un menú).
-- Con pesca.pestanasTodas se ven todas, como antes.
V.PRINCIPALES = { diario = true, pescador = true, guia = true, cocina = true }
V.MAS = "__mas"
local function todas() return M.Opt("pestanasTodas") and true or false end
function V.Secundarias()
	local out = {}
	if todas() then return out end
	for _, id in ipairs(V.orden) do if not V.PRINCIPALES[id] then out[#out + 1] = id end end
	return out
end

local function opcionesPestanas(conIconos)
	local opciones = {}
	local sec = V.Secundarias()
	for _, id in ipairs(V.orden) do
		local p = V.PESTANAS[id]
		if #sec == 0 or V.PRINCIPALES[id] then
			opciones[#opciones + 1] = { valor = id, texto = p.nombre, icono = conIconos and p.icono or nil }
		end
	end
	if #sec > 0 then
		local enMas = actual and not V.PRINCIPALES[actual] and V.PESTANAS[actual]
		opciones[#opciones + 1] = { valor = V.MAS, texto = enMas and enMas.nombre or L["Más [pestañas]"], icono = "chevron-down",
			ayuda = L["Estadísticas, sesiones, logros y la tabla de La Jauría."] }
	end
	return opciones
end
V.OpcionesPestanas = opcionesPestanas

function V.MenuMas()
	if not (v and v.Seg) then return end
	local b
	for _, x in ipairs(v.Seg.botones) do if x.alfaValorOpcion == V.MAS then b = x end end
	local ops = {}
	for _, id in ipairs(V.Secundarias()) do ops[#ops + 1] = { valor = id, texto = V.PESTANAS[id].nombre, icono = V.PESTANAS[id].icono } end
	K.Menu(b or v.Seg, ops, actual, function(id) V.Mostrar(id) end)
end

local function crear()
	v = K.Ventana({ nombre = "AlfaPescaVentana", titulo = L["Pesca"], subtitulo = subtitulo(), icono = "ic-pesca", ancho = 960, alto = 640 })
	v.Seg = K.Segmentos(v.Cuerpo, { estilo = "segmentos", opciones = opcionesPestanas(true), valor = V.orden[1], alCambiar = function(id)
		if id == V.MAS then
			v.Seg:SetValor(not V.PRINCIPALES[actual or ""] and V.MAS or actual)
			V.MenuMas()
			return
		end
		V.Mostrar(id)
	end })
	v.Area = CreateFrame("Frame", nil, v.Cuerpo)
	v.vistas = {}
	v.alAcomodar = function() V.Acomodar() end
	M.VISIBLES[#M.VISIBLES + 1] = v
	return v
end

function V.Acomodar()
	if not v then return end
	local ancho, alto = v:AnchoCuerpo(), v:AltoCuerpo()
	-- 1.3.8: ocho pestañas; si en tu idioma no caben con sus íconos, van sin ellos.
	local _, usado = v.Seg:Acomodar(ancho)
	if (usado or 0) > ancho and not v.sinIconos then
		v.sinIconos = true
		v.Seg:SetOpciones(opcionesPestanas(false))
		v.Seg:SetValor(V.ValorSeg())
		v.Seg:Acomodar(ancho)
	end
	v.Seg:ClearAllPoints()
	v.Seg:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -ESP.base)
	local y = ESP.base + K.ALTO.control + ESP.base
	v.Area:ClearAllPoints()
	v.Area:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -y)
	local altoArea = max(120, alto - y - ESP.base)
	v.Area:SetSize(ancho, altoArea)
	local vista = actual and v.vistas[actual]
	if vista then
		vista:ClearAllPoints()
		vista:SetPoint("TOPLEFT", v.Area, "TOPLEFT", 0, 0)
		if vista.Refrescar then K.Llamar(vista.Refrescar, vista) end
		vista:Acomodar(ancho, altoArea)
	end
end

function V.Mostrar(id)
	if not V.PESTANAS[id] then id = V.orden[1] end
	actual = id
	N.DatosPersonaje(ID).pestana = id
	-- 1.3.9: «Más» dice cuál de las suyas está abierta.
	v.Seg:SetOpciones(opcionesPestanas(not v.sinIconos))
	v.Seg:SetValor(V.ValorSeg())
	for k, vista in pairs(v.vistas) do vista:SetShown(k == id) end
	if not v.vistas[id] then
		local p = V.PESTANAS[id]
		local ok, vista = pcall(p.construir, v.Area)
		if not ok then
			if geterrorhandler then geterrorhandler()(vista) end
			return
		end
		v.vistas[id] = vista
	end
	v.vistas[id]:Show()
	v:SetTitulo(L["Pesca"], subtitulo(), "ic-pesca")
	V.Acomodar()
end

function V.Abrir(id)
	if N.Permitido and not N.Permitido() then return end
	-- 1.5.6 (L3): el catálogo, las recetas y los bancos, de los datos de Alfa (una vez por sesión).
	local Da = M.DatosAlfa
	if Da and not Da.Listo() then
		if InCombatLockdown and InCombatLockdown() then Da.ArmarLuego() else N.LlamarProtegido(Da.Armar) end
	end
	v = v or crear()
	v:Abrir()
	V.Mostrar(id or actual or N.DatosPersonaje(ID).pestana or V.orden[1])
end

N.Escuchar("ALFA_PESCA_DATOS", function() if V.Visible() and V.Acomodar then V.Acomodar() end end)

function V.Alternar(id)
	if v and v:IsShown() and (not id or id == actual) then v:Cerrar() return end
	V.Abrir(id)
end

function V.ValorSeg()
	if actual and not V.PRINCIPALES[actual] and #V.Secundarias() > 0 then return V.MAS end
	return actual
end

function V.Visible() return v ~= nil and v:IsShown() end
function V.Actual() return actual end

-- Algo cambió: la pestaña a la vista se rehace (una vez por tanda de cambios).
M.Escuchar(function(m)
	if not V.Visible() then return end
	local p = actual and V.PESTANAS[actual]
	if p and p.cambia then
		for clave in pairs(m) do
			if p.cambia[clave] or clave == "todo" then
				v:SetTitulo(L["Pesca"], subtitulo(), "ic-pesca")
				V.Acomodar()
				return
			end
		end
	end
end)

-- 1.3.9: al cambiar «Todas las pestañas a la vista», la barra se rehace.
N.Escuchar("SETTING_CHANGED", function(path)
	if path ~= ID .. ".pestanasTodas" or not v then return end
	v.sinIconos = nil
	v.Seg:SetOpciones(opcionesPestanas(true))
	v.Seg:SetValor(V.ValorSeg())
	if v:IsShown() then V.Acomodar() end
end)
