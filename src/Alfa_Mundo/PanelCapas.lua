-- Alfa - Mundo: el panel de capas que abre el botón del mapa (el de Alfa y
-- el del juego) (toxic3000 / La Jauría). GPL-3.0.
--
-- Hecho con el Kit (Emergente.lua): arriba el modo limpio; debajo cada grupo
-- con sus interruptores, los del motor y los de los módulos que registraron
-- capas (también las que llegan con el panel abierto). Abajo, "Más opciones"
-- lleva a la página Mundo. Escape o la X lo cierran.
--
-- 1.7.9 (mejora 70): junto a cada capa que pinta pines, cuántos hay en la zona a la
-- vista (la del mapa del juego, la del centro del mapa de Alfa o, si no, la tuya); las
-- de 0 en tenue y un grupo donde todo da 0 se pliega (un clic lo abre). No se apaga
-- nada: solo se leen los tamaños con N.Pines.Cuenta. Una capa cuya lista aún no existe
-- (se arma al abrir el mapa, o está apagada) no lleva número.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local Capas = M.Capas

local type, ipairs, tostring, max, min, format = type, ipairs, tostring, math.max, math.min, string.format
local ESP = K.ESP

local Panel = {}
M.Panel = Panel

local ANCHO, FILA, TITULO_G, ALTO_MAX, PIE = 336, 32, 28, 560, 44

local F
local filas, titulos = {}, {}
local abiertos = {} -- nombre de grupo -> true: el jugador abrió un grupo vacío (esta sesión)

-- Las capas del motor y las del mapa de Alfa -> sus capas de N.Pines (las de otros
-- módulos usan su `pines` o su id). Las que solo son del minimapa no se cuentan.
local CUENTA_DE = {
	["guia.mapa"] = { "nav.target", "nav.spots", "nav.goals" },
	["guia.siguientes"] = "nav.upcoming",
	["misiones.disponibles"] = "quests.available",
	["misiones.entregas"] = "quests.turnin",
	["misiones.objetivos"] = "quests.objectives",
	["raros.tesoros"] = "rares.treasure",
	["raros.peligros"] = "mundo.peligros",
	["raros.zona"] = "mundo.raros",
	["viaje.mazmorras"] = "maps.dungeons",
	["entradas.salidas"] = "mundo.salidas",
	["entradas.portales"] = "mundo.portales",
	["viaje.barcos"] = "maps.docks",
	["viaje.vuelo"] = "maps.taxi",
	["viaje.vuelosFaltan"] = "mundo.vuelosFaltan",
	["viaje.posadas"] = "maps.inns",
	["viaje.servicios"] = "maps.services",
	["viaje.entrenadores"] = "mundo.entrenadores",
	["viaje.provisiones"] = "mundo.provisiones",
	["zonas.porDescubrir"] = "mundo.porDescubrir",
}
Panel.CUENTA_DE = CUENTA_DE

-- Cuántos pines de la capa `e` caen en el mapa `mapa` -> n | nil (no se sabe).
local function cuantos(e, mapa)
	local Pn = N.Pines
	if not (mapa and e and not e.minimapa and Pn and Pn.Cuenta) then return nil end
	local def = CUENTA_DE[e.id]
	if not def and e.tipo == "modulo" then def = e.pines or e.id end
	if type(def) == "string" then return Pn.Cuenta(def, mapa) end
	if type(def) ~= "table" then return nil end
	local total
	for _, nombre in ipairs(def) do
		local n = Pn.Cuenta(nombre, mapa)
		if n then total = (total or 0) + n end
	end
	return total
end
Panel.Cuantos = cuantos

-- La zona a la vista: la del mapa del juego (si se abrió desde ahí), la del centro del
-- mapa de Alfa (de cerca) o, si no, la tuya.
local function mapaALaVista()
	if not F then return nil end
	if F.desdeJuego then
		local W = WorldMapFrame
		if W and W.IsShown and W:IsShown() and type(W.GetMapID) == "function" then
			local ok, id = pcall(W.GetMapID, W)
			if ok and type(id) == "number" then return id end
		end
		if F.alfaMapa then return F.alfaMapa end
	end
	if F.desdeAlfa then
		local V = M.Ventana
		local id = V and V.ZonaEnVista and V.ZonaEnVista()
		if id then return id end
	end
	local Cl = N.Cliente
	return Cl and Cl.ZonaUnidad and Cl.ZonaUnidad("player") or nil
end
Panel.MapaALaVista = mapaALaVista

local function pintarFila(r, e, n)
	r.amCapa = e
	local libre, porque = Capas.Disponible(e)
	r.amLibre, r.amPorque, r.amCuenta = libre, porque, n
	K.Escribir(r.Texto, e.nombre)
	K.Escribir(r.Cuenta, n and tostring(n) or "")
	r.Cuenta:SetShown(n ~= nil)
	if type(e.icono) == "string" or type(e.icono) == "number" then
		r.Icono:SetTexture(e.icono)
		local T = N.Kit
		if e.color and T and T.Color then
			local cr, cg, cb = T.Color(e.color)
			r.Icono:SetVertexColor(cr or 1, cg or 1, cb or 1, 1)
		else
			r.Icono:SetVertexColor(K.Color("textoSuave"))
		end
		r.Icono:SetAlpha(n == 0 and 0.45 or 1)
		r.Icono:Show()
	else
		r.Icono:Hide()
	end
	K.ColorTexto(r.Texto, (libre and n ~= 0) and "texto" or "textoTenue")
	r.Interruptor:SetValor(Capas.Valor(e))
	r.Interruptor:SetAlpha(libre and 1 or 0.4)
	r.Interruptor:EnableMouse(libre and true or false)
	-- 1.5.7 (oficios, P5): una capa que depende de otra apagada («Servicios en el
	-- minimapa» sin «Servicios») va apagada, no clicable y muda; su globo dice el porqué
	-- y cómo prenderla (un botón apagado sigue enseñando su globo).
	if r.SetEnabled then r:SetEnabled(libre and true or false) end
end

local function fila(i)
	local r = filas[i]
	if r then return r end
	r = CreateFrame("Button", nil, F.Desp.Contenido)
	r:SetHeight(FILA)
	r:RegisterForClicks("LeftButtonUp")
	r.velo = K.Velo(r, K.CORTE.chico, 0.05)
	r.velo:Hide()
	r.Icono = r:CreateTexture(nil, "ARTWORK")
	r.Icono:SetSize(16, 16)
	r.Icono:SetPoint("LEFT", r, "LEFT", ESP.s, 0)
	r.Texto = K.Texto(r, "etiqueta", "texto")
	r.Texto:SetPoint("LEFT", r, "LEFT", 32, 0)
	r.Interruptor = K.Interruptor(r, { alCambiar = function(v) if r.amCapa then Capas.Poner(r.amCapa, v) end end })
	r.Interruptor:SetPoint("RIGHT", r, "RIGHT", -ESP.s, 0)
	r.Cuenta = K.Texto(r, "pequeno", "textoTenue")
	r.Cuenta:SetPoint("RIGHT", r.Interruptor, "LEFT", -ESP.s, 0)
	r.Cuenta:SetJustifyH("RIGHT")
	r.Texto:SetPoint("RIGHT", r.Cuenta, "LEFT", -ESP.s, 0)
	r:SetScript("OnClick", function(self)
		if self.amCapa and self.amLibre then Capas.Poner(self.amCapa, not Capas.Valor(self.amCapa)) end
	end)
	r:SetScript("OnEnter", function(self) self.velo:Show() end)
	r:SetScript("OnLeave", function(self) self.velo:Hide() end)
	K.ConInfo(r, function(self)
		local e = self.amCapa
		if not e then return nil end
		local lineas = {}
		if e.ayuda then lineas[#lineas + 1] = e.ayuda end
		if not self.amLibre and self.amPorque then lineas[#lineas + 1] = K.Tenir("aviso", self.amPorque) end
		if e.esencial then lineas[#lineas + 1] = K.Tenir("textoTenue", L["Se queda en el modo limpio."]) end
		if self.amCuenta == 0 then
			local Cl = N.Cliente
			local zona = Cl and Cl.NombreMapa and Cl.NombreMapa(mapaALaVista())
			lineas[#lineas + 1] = K.Tenir("textoTenue", zona and format(L["Nada de esto en %s, que sepa Alfa."], zona)
				or L["Nada de esto en esta zona, que sepa Alfa."])
		end
		return e.nombre, lineas
	end)
	r.Texto:SetWordWrap(false)
	filas[i] = r
	return r
end

-- El título de un grupo; si el grupo está vacío, un botón encima lo abre o lo pliega
-- (con algo dentro no hay botón: nada que clicar).
local function titulo(i)
	local h = titulos[i]
	if h then return h end
	h = CreateFrame("Frame", nil, F.Desp.Contenido)
	h:SetHeight(16)
	h.Texto = K.Texto(h, "mayus", "textoTenue")
	h.Texto:SetPoint("LEFT", h, "LEFT", 0, 0)
	h.Texto:SetWordWrap(false)
	h.Plegar = CreateFrame("Button", nil, h)
	h.Plegar:SetAllPoints(h)
	h.Plegar:RegisterForClicks("LeftButtonUp")
	h.Pista = K.Texto(h.Plegar, "pequeno", "textoTenue")
	h.Pista:SetPoint("RIGHT", h, "RIGHT", 0, 0)
	h.Pista:SetJustifyH("RIGHT")
	h.Texto:SetPoint("RIGHT", h.Pista, "LEFT", -ESP.s, 0)
	h.Plegar:SetScript("OnClick", function()
		if not h.amVacio then return end
		abiertos[h.amGrupo] = not abiertos[h.amGrupo] or nil
		Panel.Refrescar()
	end)
	h.Plegar:Hide()
	titulos[i] = h
	return h
end

local function pintarLimpio()
	local lim = F.Limpio
	local on = Capas.Limpio()
	lim.Interruptor:SetValor(on)
	local n = Capas.CuantasOcultas()
	K.Escribir(lim.Desc, on and (n > 0 and N.Plural(n, L["%d capa oculta. Apágalo para volver a verla."], L["%d capas ocultas. Apágalo para volver a verlas."])

		or L["Solo tú, tu grupo, tus marcadores y el siguiente paso de la guía."])
		or L["Un clic y queda solo lo esencial: tú, tu grupo, tus marcadores y el siguiente paso de la guía."])
	K.Parrafo(lim.Desc, ANCHO - ESP.base * 2 - 42 - 36 - ESP.m - ESP.s, 2)
	K.ColorTexto(lim.Titulo, on and "acento" or "texto")
	lim.caja:Estilo({ fondo = "panel", borde = on and "acento" or "linea", alfaBorde = on and 0.6 or 1 })
end

function Panel.Refrescar()
	if not (F and F:IsShown()) then return end
	pintarLimpio()
	local ancho = ANCHO - ESP.base * 2
	local mapa = mapaALaVista()
	local y, nf, nt = 0, 0, 0
	for _, g in ipairs(Capas.Grupos()) do
		nt = nt + 1
		local h = titulo(nt)
		-- Las cuentas del grupo: vacío = todas las que se cuentan sabidas y en 0 (las del
		-- minimapa no se cuentan: van con su capa del mapa).
		local cuentas, vacio, contadas = {}, true, 0
		for k, e in ipairs(g.capas) do
			local n = cuantos(e, mapa)
			cuentas[k] = n or false
			if n == 0 then contadas = contadas + 1
			elseif not (n == nil and e.minimapa) then vacio = false end
		end
		vacio = vacio and contadas > 0
		local plegado = vacio and not abiertos[g.nombre]
		h.amGrupo, h.amVacio = g.nombre, vacio
		K.Escribir(h.Texto, g.nombre:upper())
		K.Escribir(h.Pista, vacio and (plegado and L["Nada aquí · ver"] or L["Plegar"]) or "")
		h.Pista:SetShown(vacio)
		h.Plegar:SetShown(vacio)
		h:ClearAllPoints()
		h:SetPoint("BOTTOMLEFT", F.Desp.Contenido, "TOPLEFT", ESP.s, -(y + TITULO_G - 4))
		h:SetWidth(ancho - 12 - ESP.s * 2)
		h:Show()
		y = y + TITULO_G
		if not plegado then
			for k, e in ipairs(g.capas) do
				nf = nf + 1
				local r = fila(nf)
				pintarFila(r, e, cuentas[k] or nil)
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", F.Desp.Contenido, "TOPLEFT", 0, -y)
				r:SetWidth(ancho - 12)
				r:Show()
				y = y + FILA
			end
		end
	end
	for i = nf + 1, #filas do filas[i]:Hide() end
	for i = nt + 1, #titulos do titulos[i]:Hide() end
	local fijo = F.arriba + ESP.m + 60 + ESP.s + PIE
	local alto = min(ALTO_MAX, fijo + y + ESP.s)
	F:SetHeight(alto)
	F.Desp:Acomodar(ancho, alto - fijo)
	F.Desp:SetAltoContenido(y + ESP.s)
end

local function construir()
	F = M.Emergente({ nombre = "AlfaMundoCapas", titulo = L["Capas de Alfa"], icono = "ic-capas", ancho = ANCHO })

	-- El modo limpio, arriba y destacado.
	local lim = CreateFrame("Button", nil, F)
	lim:SetPoint("TOPLEFT", F, "TOPLEFT", ESP.base, -(F.arriba + ESP.m))
	lim:SetPoint("TOPRIGHT", F, "TOPRIGHT", -ESP.base, -(F.arriba + ESP.m))
	lim:SetHeight(60)
	lim:RegisterForClicks("LeftButtonUp")
	lim.caja = K.Caja(lim, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	lim.Icono = K.Icono(lim, "ic-descubrir", 18, "acento")
	lim.Icono:SetPoint("LEFT", lim, "LEFT", ESP.m, 0)
	lim.Interruptor = K.Interruptor(lim, { alCambiar = function(v) Capas.PonerLimpio(v) end })
	lim.Interruptor:SetPoint("RIGHT", lim, "RIGHT", -ESP.m, 0)
	lim.Titulo = K.Texto(lim, "cuerpo", "texto")
	lim.Titulo:SetPoint("TOPLEFT", lim, "TOPLEFT", 42, -ESP.m)
	lim.Titulo:SetPoint("RIGHT", lim.Interruptor, "LEFT", -ESP.s, 0)
	K.Escribir(lim.Titulo, L["Modo limpio"])
	lim.Desc = K.Texto(lim, "pequeno", "textoTenue")
	lim.Desc:SetWordWrap(true)
	lim.Desc:SetPoint("TOPLEFT", lim.Titulo, "BOTTOMLEFT", 0, -3)
	lim.Desc:SetPoint("RIGHT", lim.Interruptor, "LEFT", -ESP.s, 0)
	lim:SetScript("OnClick", Capas.AlternarLimpio)
	F.Limpio = lim

	F.Desp = K.Desplazable(F)
	F.Desp:SetPoint("TOPLEFT", lim, "BOTTOMLEFT", 0, -ESP.s)

	-- Abajo: la página de Mundo para todo lo demás, y el mapa de Alfa.
	local pie = CreateFrame("Frame", nil, F)
	pie:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
	pie:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
	pie:SetHeight(PIE)
	pie.Linea = K.Linea(pie, "linea")
	pie.Linea:SetPoint("TOPLEFT", pie, "TOPLEFT", 0, 0)
	pie.Linea:SetPoint("TOPRIGHT", pie, "TOPRIGHT", 0, 0)
	F.Mas = K.Boton(pie, L["Más opciones"], function()
		F:Hide()
		N.Abrir("mundo")
	end, { tipo = "fantasma", tam = "chico", icono = "ic-ajustes" })
	F.Mas:SetPoint("LEFT", pie, "LEFT", ESP.m, 0)
	F.Mapa = K.Boton(pie, L["Mapa de Alfa"], function()
		F:Hide()
		if AlfaMundo and AlfaMundo.Abrir then AlfaMundo.Abrir(F.alfaMapa) end
	end, { tipo = "acento", tam = "chico", icono = "ic-mundo" })
	F.Mapa:SetPoint("RIGHT", pie, "RIGHT", -ESP.m, 0)

	F:HookScript("OnShow", Panel.Refrescar)
	Capas.AlCambiar(Panel.Refrescar)
	-- Una capa de pines que cambia con el panel abierto: su cuenta, al día (una vez por ráfaga).
	local Pn = N.Pines
	if Pn and Pn.AlCambiar then
		Pn.AlCambiar(function()
			if not (F and F:IsShown()) or F.cuentaPendiente then return end
			F.cuentaPendiente = true
			N.Despues(0.5, function() F.cuentaPendiente = nil Panel.Refrescar() end)
		end)
	end
end

-- Abre el panel junto a `ancla`, o lo cierra si ya está ahí.
-- opts: { punto, relativo, x, y, sinMapa = true (oculta "Abrir el mapa de Alfa"), mapa = uiMapID }
function Panel.Alternar(ancla, opts)
	if not F then construir() end
	opts = opts or {}
	F.Mapa:SetShown(not opts.sinMapa)
	F.alfaMapa = opts.mapa
	F.desdeJuego = opts.mapa ~= nil
	F.desdeAlfa = opts.sinMapa and true or false
	F:Alternar(ancla, opts)
	Panel.Refrescar()
end

function Panel.Ocultar() if F then F:Hide() end end
function Panel.Visible() return F and F:IsShown() or false end
function Panel._Filas() return filas, titulos end -- (para el banco)
