-- Alfa - Kit: ventanas, diálogos y avisos (toxic3000 / La Jauría). GPL-3.0.
--
--   K.Ventana(opts)        ventana flotante que se mueve, recuerda su lugar y se cierra con Esc
--   K.Desplazable(padre)   un área que se desplaza con la rueda (y su barra fina)
--   K.Dialogo(opts)        diálogo modal sobre un velo (uno a la vez)
--   K.Aviso(opts)          aviso flotante arriba, junto a la flecha (hasta 3, se van solos;
--                          1.3.7: el cuarto espera su turno, y lo que no es
--                          urgente espera a que el juego termine: Momentos.lua)
-- Nada de esto es un marco protegido: se puede abrir y cerrar en combate.

local _, N = ...
local K = N.Kit
local A = N.A
local L = K.L

local floor, max, min, type, ipairs = math.floor, math.max, math.min, type, ipairs
local ESP = K.ESP

local function datos() return N.Datos("kit") end

local function cerrarConEsc(nombre)
	if not nombre then return end
	if type(N.CerrarConEsc) == "function" then
		N.CerrarConEsc(nombre)
	elseif type(UISpecialFrames) == "table" then
		table.insert(UISpecialFrames, nombre)
	end
end

-- 1.4.0 (61): Esc cierra todas las ventanas de Alfa. Las del Kit (K.Ventana
-- con nombre), las del motor (W.Shell) y las que ya se anotaban solas
-- (Bolsas, Oro, el Mapa, Cerca) ya lo hacían; aquí van las propias que
-- faltaban, por su nombre (un nombre que aún no existe no estorba). No van
-- las que no deben: la flecha, el rastreador, Lya, los avisos y anuncios,
-- los marcos de Combate y Curación, la barra de Pesca, la ventana de guía
-- y Dos pantallas (se quitan con su propio botón).
K.CERRAR_CON_ESC = {
	"AlfaKitMenu",           -- los menús desplegables del Kit
	"AlfaMazmorrasResumen",  -- el resumen al salir de una mazmorra
	"AlfaBolsasPrevia",      -- la vista previa de «Ordenar» (al esconderse, se cancela)
	"AlfaEscritorioReparar", -- 1.4.1: «Reparar mi pantalla» (tiene «Ahora no»)
	"AlfaCombateDetalle",    -- 1.4.1: la tarjeta de detalle del medidor (tiene X)
}
function K.AnotarCerrarConEsc()
	for _, n in ipairs(K.CERRAR_CON_ESC) do cerrarConEsc(n) end
end
if N.AlConectar then N.AlConectar(function() K.AnotarCerrarConEsc() end) end

---------------------------------------------------------------------------
-- Área desplazable
--   d = K.Desplazable(padre) ; d.Contenido (el hijo) ; d:SetAltoContenido(h)
--   d:Acomodar(ancho, alto) ; d:IrArriba()
---------------------------------------------------------------------------
function K.Desplazable(padre)
	local d = CreateFrame("ScrollFrame", nil, padre)
	d.Contenido = CreateFrame("Frame", nil, d)
	d.Contenido:SetSize(1, 1)
	d:SetScrollChild(d.Contenido)
	d:EnableMouseWheel(true)
	d.alfaAltoContenido = 0
	local barra = CreateFrame("Slider", nil, d)
	d.Barra = barra
	barra:SetOrientation("VERTICAL")
	barra:SetWidth(6)
	barra:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, 0)
	barra:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 0)
	barra:SetMinMaxValues(0, 1)
	barra.Pista = K.Plano(barra, "hundido", "BACKGROUND", 0)
	barra.Pista:SetAllPoints(barra)
	barra:SetThumbTexture(K.Ruta("knob"))
	local pulgar = barra.GetThumbTexture and barra:GetThumbTexture()
	if pulgar then
		pulgar:SetSize(6, 32)
		K.Pintar(pulgar, function(t) t:SetVertexColor(K.Color("lineaFuerte")) end)
	end
	barra:Hide()
	local function rango() return max(0, d.alfaAltoContenido - K.num(d:GetHeight(), 0)) end
	-- 1.5.0: con algo protegido adentro (las casillas en vivo de las bolsas), el juego
	-- protege también este marco: en pelea no se desplaza (sería un bloqueo).
	local function quieto()
		local ic = rawget(_G, "InCombatLockdown")
		if not (ic and ic()) or not d.IsProtected then return false end
		return d:IsProtected() and true or false
	end
	barra:SetScript("OnValueChanged", function(_, v)
		if d.alfaQuieto or quieto() then return end
		d:SetVerticalScroll(v)
	end)
	d:SetScript("OnMouseWheel", function(self, delta)
		if quieto() then return end
		local v = max(0, min(rango(), K.num(self:GetVerticalScroll(), 0) - delta * 48))
		self:SetVerticalScroll(v)
		self.alfaQuieto = true
		barra:SetValue(v)
		self.alfaQuieto = nil
	end)
	function d:SetAltoContenido(h)
		self.alfaAltoContenido = h or 0
		self.Contenido:SetHeight(max(1, self.alfaAltoContenido))
		local r = rango()
		barra:SetShown(r > 0)
		barra:SetMinMaxValues(0, max(1, r))
		if K.num(self:GetVerticalScroll(), 0) > r then self:SetVerticalScroll(r) end
	end
	function d:Acomodar(ancho, alto)
		if ancho then self:SetWidth(ancho) self.Contenido:SetWidth(ancho - 12) end
		if alto then self:SetHeight(alto) end
		self:SetAltoContenido(self.alfaAltoContenido)
		return K.num(self:GetHeight(), 0)
	end
	function d:AnchoUtil() return K.num(self:GetWidth(), 0) - 12 end
	function d:IrArriba()
		self:SetVerticalScroll(0)
		self.alfaQuieto = true
		barra:SetValue(0)
		self.alfaQuieto = nil
	end
	-- 1.3.9: hasta abajo (lo que acaba de aparecer al final, a la vista).
	function d:IrAbajo()
		local r = rango()
		self:SetVerticalScroll(r)
		self.alfaQuieto = true
		barra:SetValue(r)
		self.alfaQuieto = nil
	end
	return d
end

---------------------------------------------------------------------------
-- Ventana flotante
--   opts = { nombre = "AlfaRuta" (global, para Esc y su lugar), titulo, subtitulo,
--            icono = "ic-ruta", ancho = 760, alto = 560, cerrar = true,
--            desplazar = false (un área desplazable como cuerpo),
--            alAbrir = fn(v), alCerrar = fn(v) }
--   Al abrirse o cerrarse una con nombre: A.Fire("ALFA_VENTANA", nombre, abierta) (1.3.2)
--   v.Cuerpo (marco del contenido; con desplazar, v.Cuerpo es el Contenido)
--   v:Abrir() v:Cerrar() v:Alternar() v:SetTitulo(t, sub, icono) v:SetTamano(w, h)
--   v:AnchoCuerpo() v:AltoCuerpo() v:SetAltoContenido(h) v:SetPie(botones)
--   v.margen: el margen a los lados del cuerpo (24)
---------------------------------------------------------------------------
local CABECERA, PIE, MARGEN = K.ALTO.cabecera, K.ALTO.pie, ESP.l

local function guardarLugar(v)
	if not v.alfaNombre then return end
	local p, _, rp, x, y = v:GetPoint(1)
	if not p then return end
	local d = datos()
	d.ventanas = type(d.ventanas) == "table" and d.ventanas or {}
	d.ventanas[v.alfaNombre] = { p, rp, floor(K.num(x, 0) + 0.5), floor(K.num(y, 0) + 0.5) }
end

-- 1.4.3 (81): cada ventana con nombre recuerda su tamaño (Ctrl + rueda del
-- ratón sobre su cabecera, de 70 % a 150 %; Ctrl + clic derecho la regresa a
-- 100 %). Se guarda en AlfaNucleoDB.kit.escalas[nombre] y no mueve la
-- ventana: su centro se queda donde estaba.
local ESCALA_MIN, ESCALA_MAX, ESCALA_PASO = 0.7, 1.5, 0.05
K.ESCALA_VENTANA = { ESCALA_MIN, ESCALA_MAX, ESCALA_PASO }
function K.EscalaVentana(nombre)
	local e = type(nombre) == "string" and type(datos().escalas) == "table" and tonumber(datos().escalas[nombre]) or nil
	if not e then return 1 end
	return max(ESCALA_MIN, min(ESCALA_MAX, e))
end
-- 1.5.0: la escala de una ventana con nombre es la de todas (nucleo.escalaVentanas,
-- K.EscalaVentanas en Estilos.lua) por la suya (Ctrl + rueda). Antes, al abrirla,
-- la suya pisaba la de todas: la ventana nacía a una escala y se abría a otra.
function K.EscalaTotal(v)
	local g = K.EscalaVentanas and K.EscalaVentanas() or 1
	return g * (type(v) == "table" and v.alfaNombre and K.EscalaVentana(v.alfaNombre) or 1)
end
function K.PonerEscalaVentana(v, e)
	if type(v) ~= "table" or not v.SetScale then return false end
	e = max(ESCALA_MIN, min(ESCALA_MAX, floor((tonumber(e) or 1) / ESCALA_PASO + 0.5) * ESCALA_PASO))
	local cx, cy = v:GetCenter()
	local s0 = v:GetEffectiveScale()
	v:SetScale(e * (K.EscalaVentanas and K.EscalaVentanas() or 1))
	if cx and cy and s0 then
		local s1 = v:GetEffectiveScale()
		if s1 and s1 > 0 then
			v:ClearAllPoints()
			v:SetPoint("CENTER", UIParent, "BOTTOMLEFT", floor(cx * s0 / s1 + 0.5), floor(cy * s0 / s1 + 0.5))
		end
	end
	if v.alfaNombre then
		local d = datos()
		d.escalas = type(d.escalas) == "table" and d.escalas or {}
		d.escalas[v.alfaNombre] = (math.abs(e - 1) > 0.001) and e or nil
		if v.GetPoint then
			local p, _, rp, x, y = v:GetPoint(1)
			if p then
				d.ventanas = type(d.ventanas) == "table" and d.ventanas or {}
				d.ventanas[v.alfaNombre] = { p, rp, floor(K.num(x, 0) + 0.5), floor(K.num(y, 0) + 0.5) }
			end
		end
	end
	if v.Reacomodar then v:Reacomodar() end
	return e
end
-- Todas a 100 % (/alfa escala).
function K.EscalasDeFabrica()
	datos().escalas = nil
	for _, v in ipairs(K.VENTANAS or {}) do if v.SetScale then v:SetScale(K.EscalaTotal(v)) end end
end

local function ponerEnSuLugar(v)
	if v.alfaNombre and v.SetScale then v:SetScale(K.EscalaTotal(v)) end
	v:ClearAllPoints()
	local d = v.alfaNombre and datos().ventanas
	local l = type(d) == "table" and d[v.alfaNombre]
	if type(l) == "table" and type(l[1]) == "string" and type(l[2]) == "string" and type(l[3]) == "number" and type(l[4]) == "number" then
		v:SetPoint(l[1], UIParent, l[2], l[3], l[4])
	else
		v:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	end
end

-- Todas las ventanas del Kit, para cerrar de una vez las que tapan la
-- pantalla al empezar a seguir algo (N.EmpezarRuta). No tapan: las de
-- opts.fija (la configuración obligatoria, un reporte a medio escribir) ni
-- las de la capa MEDIUM (piezas que acompañan al jugar, como el medidor).
K.VENTANAS = K.VENTANAS or {}
-- 1.7.0: con desde (GetTime), las que el jugador abrió después se quedan.
function K.CerrarLasQueTapan(desde)
	for _, v in ipairs(K.VENTANAS) do
		if v.alfaTapa and v:IsShown() and not (desde and v.alfaAbierta and v.alfaAbierta > desde) then v:Cerrar() end
	end
end

function K.Ventana(opts)
	opts = opts or {}
	local v = CreateFrame("Frame", opts.nombre, K.Raiz())
	v.alfaNombre = opts.nombre
	v.alfaTapa = not opts.fija and (opts.capa or "HIGH") ~= "MEDIUM"
	K.VENTANAS[#K.VENTANAS + 1] = v
	v:SetSize(opts.ancho or 760, opts.alto or 560)
	v:SetFrameStrata(opts.capa or "HIGH")
	v:SetToplevel(true)
	v:SetClampedToScreen(true)
	v:SetMovable(true)
	v:EnableMouse(true)
	v.margen = MARGEN
	v.caja = K.Caja(v, { fondo = "fondo", borde = "linea", corte = K.CORTE.ventana })
	v.Marca = K.Marca(v, K.CORTE.ventana, "acento", 44)

	-- Cabecera: la baldosa con el ícono, el título y el subtítulo; se arrastra.
	local c = CreateFrame("Frame", nil, v)
	v.Cabecera = c
	c:SetPoint("TOPLEFT", v, "TOPLEFT", 0, 0)
	c:SetPoint("TOPRIGHT", v, "TOPRIGHT", 0, 0)
	c:SetHeight(CABECERA)
	c:EnableMouse(true)
	c:RegisterForDrag("LeftButton")
	c:SetScript("OnDragStart", function() if not N.ArrastreBloqueado() then v:StartMoving() end end)
	c:SetScript("OnDragStop", function() v:StopMovingOrSizing() guardarLugar(v) end)
	-- 1.4.3 (81): Ctrl + rueda cambia su tamaño; Ctrl + clic derecho, a 100 %.
	-- (la cabecera ya toma el ratón: es parte de la ventana que se ve)
	if opts.nombre and opts.escala ~= false then
		c:SetScript("OnMouseWheel", function(_, delta)
			if not (IsControlKeyDown and IsControlKeyDown()) then return end
			K.PonerEscalaVentana(v, K.EscalaVentana(v.alfaNombre) + (delta > 0 and ESCALA_PASO or -ESCALA_PASO))
		end)
		c:SetScript("OnMouseUp", function(_, boton)
			if boton == "RightButton" and IsControlKeyDown and IsControlKeyDown() then K.PonerEscalaVentana(v, 1) end
		end)
	end
	c.Icono = K.Icono(c, opts.icono or "ic-lobo", 20, "acento")
	c.Icono:SetPoint("LEFT", c, "LEFT", MARGEN, 0)
	c.Titulo = K.Texto(c, "subtitulo", "texto")
	c.Subtitulo = K.Texto(c, "pequeno", "textoTenue")
	c.Linea = K.Linea(c, "linea")
	c.Linea:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	c.Linea:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
	if opts.cerrar ~= false then
		c.Cerrar = K.BotonIcono(c, "ic-cerrar", function() v:Cerrar() end, { tam = 28, icono = 14, ayuda = L["Cerrar"] })
		-- En Clásico WoW, un poco más adentro: el marco del cuadro de diálogo es más ancho.
		c.alfaCerrar = { c.Cerrar }
		K.Pintar(c.alfaCerrar, function(x)
			x[1]:ClearAllPoints()
			x[1]:SetPoint("RIGHT", c, "RIGHT", K.Clasico() and -ESP.base - 2 or -ESP.m, K.Clasico() and -2 or 0)
		end)
	end

	local cuerpo = CreateFrame("Frame", nil, v)
	v.Marco = cuerpo
	cuerpo:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, 0)
	cuerpo:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT", 0, 0)
	if opts.desplazar then
		v.Desplazable = K.Desplazable(cuerpo)
		v.Desplazable:SetPoint("TOPLEFT", cuerpo, "TOPLEFT", 0, -1)
		v.Cuerpo = v.Desplazable.Contenido
	else
		v.Cuerpo = cuerpo
	end

	function v:SetTitulo(t, sub, icono)
		K.Escribir(c.Titulo, t or "")
		K.Escribir(c.Subtitulo, sub or "")
		if icono then K.SetIcono(c.Icono, icono, "acento") end
		local conSub = (sub or "") ~= ""
		c.Titulo:ClearAllPoints()
		c.Titulo:SetPoint("LEFT", c.Icono, "RIGHT", ESP.m, conSub and 8 or 0)
		c.Subtitulo:ClearAllPoints()
		c.Subtitulo:SetPoint("TOPLEFT", c.Titulo, "BOTTOMLEFT", 0, -2)
		c.Subtitulo:SetShown(conSub)
	end
	function v:AnchoCuerpo() return K.num(self:GetWidth(), 0) - 2 * MARGEN end
	function v:AltoCuerpo()
		return K.num(self:GetHeight(), 0) - CABECERA - ((self.Pie and self.Pie:IsShown()) and PIE or 0)
	end
	function v:SetTamano(w, h)
		self:SetSize(w or K.num(self:GetWidth(), 760), h or K.num(self:GetHeight(), 560))
		self:Reacomodar()
	end
	-- El cuerpo cambió de alto (con desplazar): ajusta la barra.
	function v:SetAltoContenido(h)
		if self.Desplazable then self.Desplazable:SetAltoContenido(h) end
	end
	function v:Reacomodar()
		local abajo = (self.Pie and self.Pie:IsShown()) and PIE or 0
		cuerpo:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, abajo)
		if self.Desplazable then
			self.Desplazable:Acomodar(K.num(self:GetWidth(), 0) - 8, self:AltoCuerpo() - 2)
			self.Cuerpo:SetWidth(K.num(self:GetWidth(), 0) - 20)
		end
		if self.alAcomodar then K.Llamar(self.alAcomodar, self) end
	end
	-- El pie: botones a la derecha (el primero, el principal, queda al final).
	function v:SetPie(botones, izquierda)
		if not self.Pie then
			local p = CreateFrame("Frame", nil, self)
			p:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, 0)
			p:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
			p:SetHeight(PIE)
			p.Fondo = K.Forma(p, 0, "BACKGROUND", -4)
			K.Pintar(p.Fondo, function(f) f:Color("pie") end)
			p.Fondo:Corte(0, K.CORTE.ventana)
			p.Linea = K.Linea(p, "linea")
			p.Linea:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
			p.Linea:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
			self.Pie = p
		end
		local p = self.Pie
		p.botones = botones or {}
		p.izquierda = izquierda or {}
		local x = MARGEN
		for i = #p.botones, 1, -1 do
			local b = p.botones[i]
			K.Adoptar(b, p)
			b:ClearAllPoints()
			b:SetPoint("RIGHT", p, "RIGHT", -x, 0)
			x = x + K.num(b:GetWidth(), 80) + ESP.s
		end
		local xi = MARGEN
		for _, b in ipairs(p.izquierda) do
			K.Adoptar(b, p)
			b:ClearAllPoints()
			b:SetPoint("LEFT", p, "LEFT", xi, 0)
			xi = xi + K.num(b:GetWidth(), 80) + ESP.s
		end
		p:SetShown(#p.botones + #p.izquierda > 0)
		self:Reacomodar()
	end
	function v:Abrir()
		if not self:IsShown() then ponerEnSuLugar(self) end
		self.alfaAbierta = GetTime and GetTime() or 0
		self:Show()
		self:Raise()
	end
	function v:Cerrar() self:Hide() end
	function v:Alternar() if self:IsShown() then self:Cerrar() else self:Abrir() end end
	-- 1.3.2: ALFA_VENTANA (nombre, abierta): quien depende de una ventana
	-- (los nodos de Recolección en el mapa de Alfa) trabaja solo con ella abierta.
	v:SetScript("OnShow", function(self)
		if opts.alAbrir then K.Llamar(opts.alAbrir, self) end
		if opts.nombre and N.Emitir then N.Emitir("ALFA_VENTANA", opts.nombre, true) end
	end)
	v:SetScript("OnHide", function(self)
		K.CerrarMenu()
		K.OcultarInfo()
		if opts.alCerrar then K.Llamar(opts.alCerrar, self) end
		if opts.nombre and N.Emitir then N.Emitir("ALFA_VENTANA", opts.nombre, false) end
	end)
	v:SetTitulo(opts.titulo, opts.subtitulo, opts.icono)
	v:Hide()
	cerrarConEsc(opts.nombre)
	v:Reacomodar()
	if opts.teclado ~= false then K.Teclado(v) end
	return v
end

---------------------------------------------------------------------------
-- 1.5.0 (U25): el teclado en las ventanas de Alfa. Con el ratón sobre una
-- ventana (y fuera de combate), Tab y Mayús+Tab van de un botón al siguiente
-- en el orden en que se leen (de arriba abajo, de izquierda a derecha), con un
-- aro del acento alrededor; Espacio o Intro lo pulsan. Las demás teclas, y
-- todas con el ratón fuera de la ventana o en combate, siguen siendo del juego
-- (Tab vuelve a ser «el enemigo más cercano»). Un campo de texto con el foco
-- toma sus teclas como siempre. Esc la cierra como antes (K.CerrarConEsc).
--   K.Teclado(marco)        lo prende en un marco (K.Ventana lo hace solo;
--                           opts.teclado = false lo deja fuera)
--   K.Enfocables(marco) -> { boton, ... }   en orden de lectura
--   K.Enfocar(marco, boton|nil), K.Enfocado(marco) -> boton | nil
--   K.TeclaVentana(marco, tecla) -> true si la tomó Alfa (lo que hace OnKeyDown)
-- Un botón que no debe recibir el foco: boton.alfaSinTeclado = true.
---------------------------------------------------------------------------
local aroFoco
local function aro()
	if aroFoco then return aroFoco end
	aroFoco = CreateFrame("Frame", nil, K.Raiz())
	aroFoco:SetFrameStrata("TOOLTIP")
	aroFoco:EnableMouse(false)
	if K.SinRaton then K.SinRaton(aroFoco, "aro del teclado") end
	aroFoco.caja = K.Caja(aroFoco, { fondo = false, borde = "acento", corte = K.CORTE.control })
	aroFoco:Hide()
	return aroFoco
end

local function enfocable(b)
	return b.IsObjectType and b:IsObjectType("Button") and b:IsVisible() and b:IsEnabled()
		and (not b.IsMouseEnabled or b:IsMouseEnabled()) and not rawget(b, "alfaSinTeclado")
end

function K.Enfocables(raiz)
	local out = {}
	local rl, rb, rw, rh = raiz:GetRect()
	local function dentro(l, bb, w, h)
		if not (rl and l) then return true end
		local cx, cy = l + w / 2, bb + h / 2
		return cx >= rl and cx <= rl + rw and cy >= rb and cy <= rb + rh
	end
	local function bajar(f, hondo)
		if hondo > 24 or not f.GetChildren then return end
		for _, h in ipairs({ f:GetChildren() }) do
			if h ~= aroFoco and h.IsVisible and h:IsVisible() then
				if enfocable(h) then
					local l, bb, w, hh = h:GetRect()
					if l and w and w > 0 and hh and hh > 0 and dentro(l, bb, w, hh) then
						out[#out + 1] = { b = h, x = l, y = bb + hh }
					end
				end
				bajar(h, hondo + 1)
			end
		end
	end
	bajar(raiz, 0)
	-- De arriba abajo (con 4 px de holgura: los de una misma fila van juntos) y de izquierda a derecha.
	table.sort(out, function(a, b)
		if math.abs(a.y - b.y) > 4 then return a.y > b.y end
		return a.x < b.x
	end)
	for i, e in ipairs(out) do out[i] = e.b end
	return out
end

function K.Enfocado(v) return v and rawget(v, "alfaFoco") or nil end

function K.Enfocar(v, b)
	if not v then return end
	v.alfaFoco = b
	local r = aro()
	if not b then
		if r.alfaDe == v then r:Hide() r.alfaDe = nil end
		return
	end
	r.alfaDe = v
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
	r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
	r:SetFrameLevel((b:GetFrameLevel() or 1) + 8)
	r:Show()
end

local function propagar(v, si)
	if v.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
		pcall(v.SetPropagateKeyboardInput, v, si)
	end
end

function K.TeclaVentana(v, tecla)
	if InCombatLockdown and InCombatLockdown() then return false end
	if not (v:IsVisible() and v.IsMouseOver and v:IsMouseOver()) then
		if rawget(v, "alfaFoco") then K.Enfocar(v, nil) end
		return false
	end
	local foco = rawget(v, "alfaFoco")
	if foco and not enfocable(foco) then foco = nil K.Enfocar(v, nil) end
	if tecla == "TAB" then
		local lista = K.Enfocables(v)
		if #lista == 0 then return false end
		local atras = IsShiftKeyDown and IsShiftKeyDown()
		local i
		for j, b in ipairs(lista) do if b == foco then i = j end end
		if not i then i = atras and #lista or 1
		elseif atras then i = i > 1 and i - 1 or #lista
		else i = i < #lista and i + 1 or 1 end
		K.Enfocar(v, lista[i])
		return true
	end
	if (tecla == "SPACE" or tecla == "ENTER") and foco then
		if foco.Click then foco:Click("LeftButton") end
		-- (el clic pudo cerrar la ventana o esconder el botón)
		if not enfocable(foco) then K.Enfocar(v, nil) end
		return true
	end
	return false
end

-- 1.7.1 (Toxic: «el mapa en combate está bugueado»): un marco con el teclado se queda TODAS las teclas hasta que se
-- le dice que las deje pasar, y en pelea el juego no deja decirlo. Una ventana armada en plena pelea (el mapa, la
-- primera vez) te dejaba sin caminar ni pelear, y ni su tecla la cerraba: ahora toma el teclado al terminar.
-- Y si la pelea llega con una tecla a medias, las teclas vuelven al juego antes del candado.
local conTeclado = setmetatable({}, { __mode = "k" }) -- marco -> true | "espera"
local oidoTeclado
local function tomarTeclado(v)
	conTeclado[v] = true
	v:EnableKeyboard(true)
	propagar(v, true)
end
local function oirPeleas()
	if oidoTeclado then return end
	oidoTeclado = CreateFrame("Frame")
	oidoTeclado:RegisterEvent("PLAYER_REGEN_DISABLED")
	oidoTeclado:RegisterEvent("PLAYER_REGEN_ENABLED")
	N.Script(oidoTeclado, "OnEvent", function(_, evento)
		for v, como in pairs(conTeclado) do
			if evento == "PLAYER_REGEN_DISABLED" then
				if como == true then propagar(v, true) end
			elseif como == "espera" then
				tomarTeclado(v)
			end
		end
	end)
end

function K.Teclado(v)
	if not v or rawget(v, "alfaTeclado") or not v.EnableKeyboard then return end
	v.alfaTeclado = true
	oirPeleas()
	if InCombatLockdown and InCombatLockdown() then
		conTeclado[v] = "espera"
		v:EnableKeyboard(false)
	else
		tomarTeclado(v)
	end
	v:HookScript("OnKeyDown", function(self, tecla)
		local mia = K.TeclaVentana(self, tecla)
		if not mia then propagar(self, true) return end
		propagar(self, false)
		-- Solo esa tecla: la siguiente vuelve a ser del juego (por si llega la pelea).
		K.Despues(0, function() propagar(self, true) end)
	end)
	v:HookScript("OnHide", function(self) K.Enfocar(self, nil) end)
end

---------------------------------------------------------------------------
-- Diálogo modal (uno a la vez)
--   K.Dialogo({ titulo, texto, icono = "ic-alerta", lobo = "atento", peligro = false,
--               aceptar = "Aceptar", alAceptar = fn, cancelar = "Cancelar", alCancelar = fn })
---------------------------------------------------------------------------
local dialogo

local function armarDialogo()
	local velo = CreateFrame("Frame", "AlfaKitVelo", UIParent)
	velo:SetAllPoints(UIParent)
	velo:SetFrameStrata("DIALOG")
	velo:EnableMouse(true)
	velo.Fondo = K.Plano(velo, "velo", "BACKGROUND", 0)
	velo.Fondo:SetAllPoints(velo)
	K.Pintar(velo.Fondo, function(t) t:SetVertexColor(K.ConAlfa("velo", 0.6)) end)
	velo:Hide()
	local d = CreateFrame("Frame", "AlfaKitDialogo", velo)
	d:SetFrameStrata("DIALOG")
	d:SetFrameLevel(velo:GetFrameLevel() + 5)
	d:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	d:EnableMouse(true)
	d.caja = K.Caja(d, { fondo = "fondo", borde = "lineaFuerte", corte = K.CORTE.ventana })
	d.Marca = K.Marca(d, K.CORTE.ventana, "acento", 44)
	d.Icono = d:CreateTexture(nil, "ARTWORK")
	d.Icono:SetSize(40, 40)
	d.Icono:SetPoint("TOPLEFT", d, "TOPLEFT", ESP.l, -ESP.l)
	d.Titulo = K.Texto(d, "titulo", "texto")
	d.Texto = K.Texto(d, "texto", "textoSuave")
	-- Cada botón suelta las respuestas antes de cerrar: el velo, al ocultarse por
	-- otro camino (Esc, otro diálogo encima), llama a alCancelar.
	d.Aceptar = K.Boton(d, "", function()
		local fn = d.alAceptar
		d.alAceptar, d.alCancelar = nil, nil
		d.velo:Hide()
		if fn then K.Llamar(fn) end
	end, { tipo = "primario" })
	d.Cancelar = K.Boton(d, "", function()
		local fn = d.alCancelar
		d.alAceptar, d.alCancelar = nil, nil
		d.velo:Hide()
		if fn then K.Llamar(fn) end
	end, { tipo = "fantasma" })
	d.velo = velo
	-- 1.4.0 (118): Enter acepta (salvo en uno de peligro: ahí solo el clic).
	-- Las demás teclas siguen al juego (caminar, Esc...). Nunca en combate:
	-- el velo no sale en una pelea y, si llegara una tecla, pasa de largo.
	-- (1.7.0: la primera pregunta también puede armarse en plena pelea, esperando a que acabe: ahí el juego bloquea
	-- tocar el teclado; al salir el velo, ya sin pelea, se pone.)
	if d.EnableKeyboard and d.SetPropagateKeyboardInput then
		d:EnableKeyboard(true)
		propagar(d, true)
		d:SetScript("OnKeyDown", function(self, tecla)
			if InCombatLockdown and InCombatLockdown() then return end
			local enter = tecla == "ENTER" or tecla == "NUMPADENTER"
			if enter and not self.alfaPeligro and self.Aceptar:IsShown() and self.Aceptar:IsEnabled() then
				self:SetPropagateKeyboardInput(false)
				self.alfaEnter = true
				self.Aceptar:Click()
				return
			end
			self:SetPropagateKeyboardInput(true)
		end)
		velo:HookScript("OnShow", function()
			if not (InCombatLockdown and InCombatLockdown()) then d:SetPropagateKeyboardInput(true) end
		end)
	end
	velo:SetScript("OnHide", function()
		if velo.alfaSinCancelar then return end
		local fn = d.alCancelar
		d.alAceptar, d.alCancelar = nil, nil
		if fn then K.Llamar(fn) end
	end)
	cerrarConEsc("AlfaKitVelo")
	-- En combate el velo no atrapa el ratón: al empezar uno, el diálogo se
	-- esconde sin darse por cancelado (la pregunta sigue pendiente) y vuelve al
	-- terminar, si nadie lo cerró o lo cambió por otro mientras tanto.
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	N.Script(ev, "OnEvent", function(_, evento)
		if evento == "PLAYER_REGEN_DISABLED" then
			if velo:IsShown() then
				d.porCombate = true
				velo.alfaSinCancelar = true
				velo:Hide()
				velo.alfaSinCancelar = nil
			end
		elseif d.porCombate then
			d.porCombate = nil
			velo:Show()
		end
	end)
	return d
end

-- 1.3.7 (20): ningún velo sale solo. Un diálogo que nadie pidió con un clic
-- (o.solo = true, o uno que llega mientras el juego sube de nivel, carga o pasa
-- una cinemática) sale como aviso con sus dos botones: no tapa la pantalla.
-- K.VelosSinClic: los velos que salieron sin un clic (el banco lo revisa).
K.VelosSinClic = {}
local function dialogoComoAviso(o)
	local resuelto = false
	local function fin(fn) if resuelto then return end resuelto = true if fn then K.Llamar(fn) end end
	local acs = { { texto = o.aceptar or L["Aceptar"], alClic = function() fin(o.alAceptar) end } }
	if o.cancelar ~= false then acs[2] = { texto = o.cancelar or L["Cancelar"], alClic = function() fin(o.alCancelar) end } end
	K.Aviso({ titulo = o.titulo, texto = o.texto, icono = o.icono or (o.peligro and "ic-alerta" or "ic-info"), lobo = o.lobo,
		tono = o.peligro and "peligro" or "acento", acciones = acs, duracion = 20, lya = false, prioridad = 2,
		alCerrar = function() fin(o.alCancelar) end })
	return nil
end
local function sinClic(o)
	if o.pedido or (N.PidioJugador and N.PidioJugador()) then return false end
	if o.solo then return true end
	if not (N.MomentosActivos and N.MomentosActivos() and N.Ocupado) then return false end
	local oc, motivo = N.Ocupado("aviso", 1)
	return oc and (motivo == "nivel" or motivo == "cinematica" or motivo == "carga") or false
end

function K.Dialogo(o)
	o = o or {}
	if sinClic(o) then return dialogoComoAviso(o) end
	if not (o.pedido or (N.PidioJugador and N.PidioJugador())) then
		local l = K.VelosSinClic
		l[#l + 1] = { titulo = o.titulo, t = GetTime and GetTime() or 0, nivel = N.SubiendoNivel and N.SubiendoNivel() or false }
		while #l > 20 do table.remove(l, 1) end
	end
	dialogo = dialogo or armarDialogo()
	local d = dialogo
	local ancho = o.ancho or K.ANCHO.dialogo
	-- Un diálogo nuevo encima del que estaba abierto: el anterior se da por cancelado.
	local previo = d.velo and (d.velo:IsShown() or d.porCombate) and d.alCancelar
	d.alAceptar, d.alCancelar = nil, nil
	d.porCombate = nil
	if previo then K.Llamar(previo) end
	d.alAceptar, d.alCancelar = o.alAceptar, o.alCancelar
	d.alfaPeligro = o.peligro and true or nil
	if o.lobo then
		d.Icono:SetTexture(K.Lobo(o.lobo))
		d.Icono:SetVertexColor(K.Color(o.peligro and "peligro" or "acento"))
	else
		d.Icono:SetTexture(K.Ruta(o.icono or (o.peligro and "ic-alerta" or "ic-info")))
		d.Icono:SetVertexColor(K.Color(o.peligro and "peligro" or "acento"))
	end
	local x = ESP.l + 40 + ESP.base
	local tw = ancho - x - ESP.l
	K.Escribir(d.Titulo, o.titulo or "")
	d.Titulo:ClearAllPoints()
	d.Titulo:SetPoint("TOPLEFT", d, "TOPLEFT", x, -ESP.l)
	d.Titulo:SetWidth(tw)
	d.Titulo:SetWordWrap(true)
	local y = ESP.l + K.AltoTexto(d.Titulo)
	K.Escribir(d.Texto, o.texto or "")
	if (o.texto or "") ~= "" then
		y = y + ESP.s
		d.Texto:ClearAllPoints()
		d.Texto:SetPoint("TOPLEFT", d, "TOPLEFT", x, -y)
		y = y + K.Parrafo(d.Texto, tw)
	end
	y = max(y, ESP.l + 40) + ESP.l
	d.Aceptar:SetTipo(o.peligro and "peligro" or "primario")
	d.Aceptar:SetTexto(o.aceptar or L["Aceptar"])
	d.Cancelar:SetTexto(o.cancelar or L["Cancelar"])
	d.Cancelar:SetShown(o.cancelar ~= false)
	d.Aceptar:ClearAllPoints()
	d.Aceptar:SetPoint("TOPRIGHT", d, "TOPRIGHT", -ESP.l, -y)
	d.Cancelar:ClearAllPoints()
	d.Cancelar:SetPoint("RIGHT", d.Aceptar, "LEFT", -ESP.s, 0)
	y = y + K.ALTO.boton + ESP.l
	d:SetSize(ancho, y)
	-- Pedido en plena pelea: sale al terminar (el velo no atrapa a nadie en combate).
	if InCombatLockdown and InCombatLockdown() then d.porCombate = true else d.velo:Show() end
	return d
end

-- Hay un diálogo a la vista o esperando el fin del combate.
function K.DialogoAbierto()
	return dialogo ~= nil and (dialogo.velo:IsShown() or dialogo.porCombate) and true or false
end

function K.CerrarDialogo()
	if not dialogo then return end
	if dialogo.porCombate then
		-- Esperaba al fin del combate: se da por cancelado, como al cerrarlo.
		dialogo.porCombate = nil
		local fn = dialogo.alCancelar
		dialogo.alAceptar, dialogo.alCancelar = nil, nil
		if fn then K.Llamar(fn) end
	end
	dialogo.velo:Hide()
end

---------------------------------------------------------------------------
-- Avisos flotantes (toasts): arriba, a la izquierda de la flecha (1.4.0: su
-- lugar se acomoda con «Acomodar»), el más nuevo arriba, hasta 3.
-- Se van solos (no mientras el ratón está encima) o con su X.
--   K.Aviso({ titulo, texto, icono, lobo, tono = "acento", duracion = 6,
--             accion = { texto, alClic }, alCerrar = fn(aviso),
--             detalle = true (1.2.9: no sale con Alfa sencillo),
--             1.3.7: prioridad = 1..4 | "urgente" | "importante" | "util" | "detalle"
--             (de fábrica: importante = true -> 2, si no 3), acciones = { { texto,
--             alClic | fn }, ... } (hasta dos botones), pedido = true (lo pidió el
--             jugador: sale ya), sonido = tipo | false, donde = true (dice dónde
--             verlo), alMostrar = fn(aviso) (cuando de verdad sale), caduca = s,
--             1.3.9: textura = ruta (un ícono a color, sin teñir), firma = clave
--             del Centro de avisos (Kit/Firmas.lua) })
--   -> aviso | nil (guardado o esperando su turno) | true (lo dijo Lya) | false
--   duracion: de fábrica según lo largo del texto (5 a 15 s); no se va en combate.
--   aviso:Cerrar()   lo cierra desde fuera. El marco se reutiliza: Cerrar()
--   cierra el mensaje que muestra ahora (aviso.turno dice cuál es; con
--   aviso:Cerrar(turno) solo cierra si sigue mostrando ese).
-- alCerrar se llama una vez, se cierre como se cierre (X, tiempo, su acción,
-- Cerrar() o un aviso nuevo que toma su lugar).
---------------------------------------------------------------------------
local avisos, MAX_AVISOS = {}, 3
local ancla

-- 1.4.0 (81): un solo lugar para los avisos, arriba y a la izquierda de la
-- flecha (la flecha va al centro, a -140; el rastreador, a la derecha): la
-- pila nunca tapa a ninguno de los dos. El ancla tiene nombre
-- (AlfaAvisosAncla) y se acomoda con «Acomodar» (K.Movible, clave
-- "avisos"): aquí solo se pone su lugar de fábrica, una vez; nunca se mueve
-- después (las tarjetas se anclan a ella).
-- 1.5.0 (UX, Toxic: «el cuadro se medio pierde con la interfaz original»):
-- a -120 la pila caía sobre los efectos de tu blanco (y el blanco de tu
-- blanco) y sobre el texto de misión del juego («Jabalí muerto: 3/8», el
-- UIErrorsFrame: arriba al centro, de -122 a -182, 512 de ancho). Ahora
-- empieza debajo de los dos (K.AVISOS_JUEGO_ARRIBA). Quien ya la movió la
-- conserva donde la dejó.
local ANCLA_X, ANCLA_Y = -118, -188
K.AVISOS_LUGAR = { "TOPRIGHT", "TOP", ANCLA_X, ANCLA_Y }
-- Lo del juego que la pila no tapa en su lugar de fábrica (unidades de
-- UIParent, desde arriba; x desde el centro o desde la izquierda), de
-- referencia/ (UIErrorsFrame.xml, TargetFrame.xml): para el banco.
K.AVISOS_JUEGO_ARRIBA = {
	{ nombre = "texto de misión (UIErrorsFrame)", centro = true, x = -256, ancho = 512, y = -122, alto = 60 },
	{ nombre = "tu blanco con sus efectos", x = 250, ancho = 290, y = -4, alto = 160 },
}
-- Los cuadros del juego que se enganchan (OnShow/OnHide: la pila se acomoda).
local enganchados = setmetatable({}, { __mode = "k" })
local function engancharTapan()
	for _, n in ipairs(K.AVISOS_TAPAN or {}) do
		local f = rawget(_G, n)
		if type(f) == "table" and not enganchados[f] and f.HookScript and not (f.IsForbidden and f:IsForbidden()) then
			enganchados[f] = true
			pcall(f.HookScript, f, "OnShow", function() if K.RecolocarAvisos then K.RecolocarAvisos() end end)
			pcall(f.HookScript, f, "OnHide", function() if K.RecolocarAvisos then K.RecolocarAvisos() end end)
		end
	end
end
function K.AnclaAvisos()
	if ancla then return ancla end
	ancla = CreateFrame("Frame", "AlfaAvisosAncla", K.Raiz())
	ancla:SetSize(K.ANCHO.aviso, 72)
	ancla:SetPoint("TOPRIGHT", UIParent, "TOP", ANCLA_X, ANCLA_Y)
	-- 1.5.0 (UX): en una pantalla angosta (4:3) la pila no se sale por la izquierda.
	if ancla.SetClampedToScreen then ancla:SetClampedToScreen(true) end
	ancla:EnableMouse(false)
	-- 1.4.1: solo sostiene a los avisos; nunca toma el ratón (Kit/Raton.lua).
	if K.SinRaton then K.SinRaton(ancla, "AlfaAvisosAncla") end
	if K.Movible then pcall(K.Movible, ancla, "avisos", { nombre = L["Los avisos de Alfa"], muestra = L["Así se verá un aviso"] }) end
	-- 1.4.1: cuando sale o se va un cuadro del juego de arriba, la pila se
	-- acomoda (OnShow/OnHide no tocan el ratón del marco). 1.5.0: también los
	-- que el juego crea después (se intenta otra vez con cada aviso).
	engancharTapan()
	return ancla
end

-- 1.3.8: con un anuncio grande a la vista (Kit/Anuncio.lua), los avisos van
-- debajo de él: nunca se empalman. 1.4.0: el ancla no se mueve; las tarjetas
-- empiezan más abajo (solo si el anuncio de verdad cae sobre la pila).
-- 1.4.1 (Toxic: «este mensaje se empalma con el de muerte»): lo mismo con
-- los cuadros del juego de arriba (Liberar espíritu, invitaciones, «¿Seguro?»:
-- StaticPopup1..4): la pila empieza debajo del más bajo que le caiga encima.
-- 1.5.0 (UX): y los avisos grandes del juego de arriba al centro (subir de
-- nivel, un logro o un evento: EventToastManagerFrame, TOP -190, 418 de
-- ancho; LevelUpDisplay en los clientes que lo traen).
local TAPAN = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "EventToastManagerFrame", "LevelUpDisplay" }
K.AVISOS_TAPAN = TAPAN
local function bajo(f, pl, pr, pt)
	if not (type(f) == "table" and f.IsShown and f:IsShown() and not f.alfaSaliendo) then return 0 end
	if f.IsForbidden and f:IsForbidden() then return 0 end
	local ok, al, ar, ab = pcall(function() return K.num(f:GetLeft(), 0), K.num(f:GetRight(), 0), K.num(f:GetBottom(), 0) end)
	if not ok or ar <= pl or al >= pr or ab >= pt then return 0 end
	return pt - ab + ESP.s
end
local function bajoAnuncio()
	if not ancla then return 0 end
	local pl, pr, pt = K.num(ancla:GetLeft(), 0), K.num(ancla:GetRight(), 0), K.num(ancla:GetTop(), 0)
	local y = bajo(rawget(_G, "AlfaAnuncio"), pl, pr, pt)
	for _, n in ipairs(TAPAN) do y = max(y, bajo(rawget(_G, n), pl, pr, pt)) end
	return y
end
-- 1.7.8 (pelea): ¿es un marco que el juego protege ahora? (en pelea no se le puede esconder,
-- mover ni cambiar el ratón: lo que haga falta, con su opacidad y al terminar).
local function protegidoEnPelea(f)
	if not (InCombatLockdown and InCombatLockdown()) then return false end
	if type(f) ~= "table" or type(f.IsProtected) ~= "function" then return false end
	local ok, si = pcall(f.IsProtected, f)
	return ok and si == true
end
K.ProtegidoEnPelea = protegidoEnPelea
local function ratonDe(f, on)
	if f and f.EnableMouse and not protegidoEnPelea(f) then f:EnableMouse(on) end
end
-- ¿En pelea? (N.EnPelea, Momentos.lua: el candado, tu combate, un duelo o tu grupo en una instancia)
local peleaRegen = false -- (de PLAYER_REGEN_DISABLED a ENABLED: llega antes del candado)
local function enPelea()
	if peleaRegen then return true end
	if type(N.EnPelea) == "function" then return (N.EnPelea(true)) and true or false end
	return InCombatLockdown and InCombatLockdown() and true or false
end
K.EnPelea = enPelea
local actualizarEsc -- (abajo: Esc cierra los avisos en pelea)
local function recolocar()
	if not ancla then return end
	local y = bajoAnuncio()
	ancla.alfaBajoAnuncio = y > 0 or nil
	for _, a in ipairs(avisos) do
		if a.alfaVivo and a:IsShown() and not protegidoEnPelea(a) then
			a:ClearAllPoints()
			a:SetPoint("TOP", ancla, "TOP", 0, -y)
			-- 1.5.0 (UX): un poco más de aire entre tarjetas (cada una lleva su sombra).
			y = y + K.num(a:GetHeight(), 64) + ESP.m
		end
	end
end

-- 1.4.0 (81): ¿el cliente anima de verdad? (el banco no: ahí todo es al instante)
local function animaDeVerdad(ag)
	if type(ag) ~= "table" or type(ag.Play) ~= "function" then return false end
	-- (como Entrada.lua y Momentos.lua: el banco prueba todo al instante, salvo BANCO_ANIMAR)
	return not (rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_ANIMAR") ~= true)
end

-- 1.7.9 (39): cómo se fue el aviso, para N.Uso (solo en tu PC): toco, x, esc, solo u otro.
local function usoFin(a, como)
	local clave = a.alfaUsoClave
	if not clave then return end
	a.alfaUsoClave, a.alfaUsoComo = nil, nil
	if N.Uso and N.Uso.AvisoFin then N.Intentar("uso.aviso", N.Uso.AvisoFin, clave, como) end
end

local function quitar(a)
	local vivo = a.alfaVivo
	a.alfaVivo = nil
	if vivo then
		local como = a.alfaUsoComo or (a.alfaConX and "x") or (a.alfaConEsc and "esc") or "otro"
		-- 1.8.3 (21): cómo terminó, para que el tipo aprenda (N.AvisoAprendeFin)
		local c = a.alfaAprende
		a.alfaAprende = nil
		if c and N.AvisoAprendeFin then N.Intentar("aprende.aviso", N.AvisoAprendeFin, c, como, a.alfaTitulo) end
		usoFin(a, como)
	end
	-- 1.4.0 (81): se va suave (un desvanecido corto); sin animación, al instante.
	if vivo and a:IsShown() and animaDeVerdad(a.salida) and not (InCombatLockdown and InCombatLockdown()) then
		a:EnableMouse(false)
		a.alfaSaliendo = true
		a.entrada:Stop()
		a.salida:Stop()
		a.salida:Play()
		-- (por si la animación no termina: el marco se escondió con su padre, etc.)
		N.Despues(0.5, function() if a.alfaSaliendo and not a.alfaVivo then a.alfaSaliendo = nil a:Hide() end end)
	elseif protegidoEnPelea(a) then
		-- 1.7.8 (pelea): algo protegido adentro (un botón seguro): el juego no deja esconderlo en
		-- pelea. Se vuelve invisible, nada suyo toma el clic, y se esconde al terminar la pelea.
		a.alfaSaliendo = nil
		a.alfaEsconderLuego = true
		a:SetAlpha(0)
		for _, campo in ipairs({ "BotonCerrar", "Boton", "Boton2" }) do ratonDe(a[campo], false) end
	else
		a.alfaSaliendo = nil
		a.alfaEsconderLuego = nil
		a:Hide()
	end
	recolocar()
	local fn = a.alfaAlCerrar
	a.alfaAlCerrar = nil
	if vivo and fn then K.Llamar(fn, a) end
	if actualizarEsc then actualizarEsc() end
end

-- 1.3.7: en plena pelea los avisos no atrapan clics (se quedan hasta que
-- acaba): el cuerpo y los botones que no son del juego no toman el ratón.
-- Un botón seguro (abre algo del juego) sí, porque se toca a propósito.
-- 1.7.8 (pelea, Toxic: el aviso de bolsas «no se podía cerrar» en plena pelea): la X SÍ toma el
-- clic en pelea (antes también se apagaba y el aviso se quedaba hasta el final: vencer esperaba
-- la pelea). Es un botón chico que dibuja su ícono: no estorba al mundo. Esc también lo cierra.
local function ratonAviso(a, on)
	ratonDe(a, on)
	for _, campo in ipairs({ "Boton", "Boton2" }) do
		local b = a[campo]
		-- 1.7.8 (revisión pelea): un botón seguro tampoco (antes sí): en pelea el seguro del Kit no
		-- se pone (Basicos.lua, atributosDe) y su clic solo cerraba el aviso; era un clic atrapado.
		if b and b.EnableMouse then ratonDe(b, on) end
	end
	-- (la X: siempre que el aviso se vea; nunca la de uno que ya se cerró)
	ratonDe(a.BotonCerrar, a.alfaVivo == true or on)
	a.alfaSinRaton = not on or nil
end
-- 1.7.8 (pelea): lo que ya estaba al empezar la pelea se atenúa (no tapa lo de en medio); lo que
-- salió en pelea porque lo pediste o era urgente de verdad, entero. Al terminar, todo entero.
K.AVISO_EN_PELEA = 0.35
local function atenuar(a, si)
	if not (a.alfaVivo and not a.alfaEsconderLuego) then return end
	if si and not a.alfaEnteroEnPelea then
		a.alfaAtenuado = true
		a:SetAlpha(K.AVISO_EN_PELEA)
	elseif not si and a.alfaAtenuado then
		a.alfaAtenuado = nil
		a:SetAlpha(1)
	end
end
local function ratonAvisos(on)
	for _, a in ipairs(avisos) do
		if a.alfaVivo or a.alfaSinRaton then ratonAviso(a, on) end
		atenuar(a, not on)
		-- (el que se volvió invisible en pelea porque el juego no dejaba esconderlo: ahora sí)
		if on and a.alfaEsconderLuego and not a.alfaVivo then
			a.alfaEsconderLuego = nil
			a:Hide()
			a:SetAlpha(1)
		end
	end
	if actualizarEsc then actualizarEsc() end
end
K.RatonAvisos = ratonAvisos -- (para el banco)
function K.RecolocarAvisos() if ancla then recolocar() end end
function K.Avisos() return avisos end -- (para el banco: los marcos de la pila, el más nuevo primero)
function K.AvisosBajoAnuncio() return ancla ~= nil and ancla.alfaBajoAnuncio == true end

---------------------------------------------------------------------------
-- 1.7.8 (pelea): Esc cierra lo de Alfa que se ve en plena pelea, de uno en uno (el aviso más
-- nuevo primero; luego lo que otros registren, como el globo de Lya). Fuera de pelea Esc sigue
-- siendo del juego (los avisos no están en su lista: K.CERRAR_CON_ESC).
--   K.CerrableEnPelea(clave, { visible = fn() -> bool, cerrar = fn() })
-- Cómo: un marco vacío con nombre (AlfaAvisosEsc, sin tamaño ni ratón) va en UISpecialFrames y
-- solo se muestra en pelea mientras hay algo que cerrar. Esc lo esconde (lo hace el juego, en
-- pelea también) y su OnHide cierra lo de arriba; si queda más, vuelve a mostrarse.
---------------------------------------------------------------------------
local cerrables, ordenCerrables = {}, {}
function K.CerrableEnPelea(clave, op)
	if type(clave) ~= "string" or type(op) ~= "table" then return end
	if not cerrables[clave] then ordenCerrables[#ordenCerrables + 1] = clave end
	cerrables[clave] = op
	if actualizarEsc then actualizarEsc() end
end
local function avisoArriba()
	for _, a in ipairs(avisos) do
		if a.alfaVivo and not a.alfaEsconderLuego and a:IsVisible() then return a end
	end
	return nil
end
local function cerrableArriba()
	for i = #ordenCerrables, 1, -1 do
		local op = cerrables[ordenCerrables[i]]
		local ok, si = N.Intentar("kit.escPelea", op.visible)
		if ok and si then return op end
	end
	return nil
end
local esc, escPropio = nil, false
local function hayQueCerrar() return avisoArriba() ~= nil or cerrableArriba() ~= nil end
actualizarEsc = function()
	local si = enPelea() and hayQueCerrar()
	if not esc then
		if not si then return end
		esc = CreateFrame("Frame", "AlfaAvisosEsc", UIParent)
		esc:SetSize(1, 1)
		esc:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
		esc:EnableMouse(false)
		esc:Hide()
		esc:SetScript("OnHide", function(self)
			if escPropio then return end
			-- 1.7.8 (revisión pelea): se escondió con su padre (Alt+Z, una cinemática), no con Esc:
			-- sigue «mostrado» y no se cierra nada.
			if self:IsShown() then return end
			-- Lo escondió el juego (Esc): se cierra lo de arriba.
			local a = avisoArriba()
			if a then
				a.alfaConEsc = true
				quitar(a)
			else
				local op = cerrableArriba()
				if op then N.Intentar("kit.escPelea", op.cerrar) end
			end
			N.Despues(0, function() if actualizarEsc then actualizarEsc() end end)
		end)
		cerrarConEsc("AlfaAvisosEsc")
	end
	if si ~= esc:IsShown() then
		escPropio = true
		esc:SetShown(si)
		escPropio = false
	end
end
K.ActualizarEscPelea = function() if actualizarEsc then actualizarEsc() end end
K.EscPelea = function() return esc end -- (para el banco)

do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("DUEL_REQUESTED")
	ev:RegisterEvent("DUEL_FINISHED")
	-- 1.7.8 (revisión pelea): tu grupo empieza o deja de pelear en una instancia (sin PLAYER_REGEN_*
	-- tuyo): lo que se ve se atenúa o vuelve, y Esc deja de ser de Alfa al terminar. Solo cuenta el
	-- cambio (UNIT_FLAGS llega seguido en grupo).
	ev:RegisterEvent("UNIT_FLAGS")
	local antes = false
	N.Script(ev, "OnEvent", function(_, evento, unidad)
		if evento == "UNIT_FLAGS" then
			if not (unidad == "player" or (type(unidad) == "string" and unidad:sub(1, 5) == "party")) then return end
			local ya = enPelea()
			if ya == antes then return end
			antes = ya
			ratonAvisos(not ya)
			return
		end
		N.Despues(0.3, function() antes = enPelea() end)
		if evento == "PLAYER_REGEN_DISABLED" then peleaRegen = true elseif evento == "PLAYER_REGEN_ENABLED" then peleaRegen = false end
		if evento == "PLAYER_REGEN_DISABLED" or evento == "DUEL_REQUESTED" then
			ratonAvisos(false)
			-- (el duelo lo anota Momentos.lua con el mismo evento: Esc se revisa enseguida)
			N.Despues(0.1, function() if actualizarEsc then actualizarEsc() end end)
		elseif evento == "DUEL_FINISHED" then
			N.Despues(0.2, function() if not enPelea() then ratonAvisos(not (InCombatLockdown and InCombatLockdown())) end end)
		else
			-- (aún en duelo o con el grupo peleando: el ratón vuelve, la opacidad espera)
			ratonAvisos(true)
			if enPelea() then for _, a in ipairs(avisos) do atenuar(a, true) end end
			N.Despues(1, function() if not enPelea() then for _, a in ipairs(avisos) do atenuar(a, false) end end end)
		end
	end)
end

-- 1.4.0 (81): la tarjeta nueva, hermana del rastreador. Arriba, la banda de
-- su módulo (el color y el ícono de su firma, su nombre en mayúsculas y la
-- X), igual que la banda del título del rastreador; abajo, el ícono en una
-- baldosa del mismo color, el título, el texto y los botones a la derecha
-- (el principal al final). Entra deslizándose y se va desvanecida.
-- 1.5.0 (UX, Toxic: «el cuadro se medio pierde con la interfaz original»):
-- sobre una mazmorra oscura, las barras del juego o su chat, el panel oscuro
-- y su línea gris se confundían con lo de atrás. Ahora la tarjeta se
-- separa de cualquier fondo (al menos 3:1, como pide WCAG a la orilla de
-- un control; tools/banco/prueba_150_ux_avisos.lua lo mide):
--   * una sombra suave alrededor (la de las ventanas, Media/UI/shadow): la
--     despega de lo claro (pasto, cielo) y oscurece lo que tiene junto;
--   * su contorno, del color de su módulo, con la luz justa para verse
--     sobre lo oscuro (K.ContornoAviso);
--   * el panel opaco, la banda y la baldosa más llenas de su color, la
--     franja del lado más ancha y el título un escalón más grande.
local BANDA_AVISO = 22
local BALDOSA_AVISO = 30
K.AVISO_BANDA, K.AVISO_BALDOSA = BANDA_AVISO, BALDOSA_AVISO
-- La sombra: cuánto sale de la orilla y qué tan oscura es junto a ella.
-- 1.7.8 (Toxic: «esos cuadros tienen un borde negro u oscuro medio feo...
-- mejor quitarlo»): de 14 px y 0.72 a una orilla de 4 px casi invisible;
-- lo que separa la tarjeta del fondo ahora es su contorno, un poco más claro.
local SOMBRA_AVISO = { fuera = 4, alfa = 0.25 }
K.AVISO_SOMBRA = SOMBRA_AVISO
-- El contorno: lo menos de su color sobre el panel y la luz (luminancia
-- WCAG) que debe tener. Con 0.32 (1.7.8; antes 0.18 con la sombra grande),
-- junto a la sombra tenue se lee a más de 3:1 sobre cualquier fondo en que
-- el panel no se separe solo (tools/banco/prueba_150_ux_avisos.lua).
local CONTORNO_AVISO = { alfa = 0.6, luz = 0.32 }
K.AVISO_CONTORNO = CONTORNO_AVISO
-- Lo lleno de la banda (en Clásico WoW, menos) y de la baldosa del ícono (relleno, borde).
local BANDA_LLENO, BANDA_LLENO_CLASICO = 0.2, 0.12
local BALDOSA_LLENO = { 0.2, 0.55 }

-- El contorno de un aviso del color `color` (token o { r, g, b }): su color
-- mezclado con el panel lo justo para tener la luz de CONTORNO_AVISO; si ni
-- lleno llega (un acento muy oscuro), se aclara hacia el texto. -> r, g, b, 1
function K.ContornoAviso(color)
	local r, g, b = K.Color(color or "acento")
	local pr, pg, pb = K.Color("panel")
	local luz = CONTORNO_AVISO.luz
	local k = CONTORNO_AVISO.alfa
	while true do
		local x, y, z = pr + (r - pr) * k, pg + (g - pg) * k, pb + (b - pb) * k
		if K.Luminancia(x, y, z) >= luz then return x, y, z, 1 end
		if k >= 1 then break end
		k = min(1, k + 0.05)
	end
	local tr, tg, tb = K.Color("texto")
	for i = 1, 20 do
		local t = i * 0.05
		local x, y, z = r + (tr - r) * t, g + (tg - g) * t, b + (tb - b) * t
		if K.Luminancia(x, y, z) >= luz then return x, y, z, 1 end
	end
	return tr, tg, tb, 1
end

-- La sombra: ocho piezas de Media/UI/shadow fuera de la tarjeta, de su
-- orilla hacia afuera (debajo de todo lo suyo: BACKGROUND -8). Son texturas
-- de la tarjeta: no toman el ratón ni cambian lo que se puede clicar.
local function sombraAviso(a)
	local tex = K.Medio and K.Medio("shadow") or "Interface\\AddOns\\Alfa\\Media\\UI\\shadow"
	local F = SOMBRA_AVISO.fuera
	local partes = {}
	local function pieza(u0, u1, v0, v1)
		local t = a:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(u0, u1, v0, v1)
		partes[#partes + 1] = t
		return t
	end
	-- Las esquinas: un cuarto de la textura (nada en la punta, lleno junto a la tarjeta).
	local si, sd, ii, id = pieza(0, 0.5, 0, 0.5), pieza(0.5, 1, 0, 0.5), pieza(0, 0.5, 0.5, 1), pieza(0.5, 1, 0.5, 1)
	for _, t in ipairs({ si, sd, ii, id }) do t:SetSize(F, F) end
	si:SetPoint("BOTTOMRIGHT", a, "TOPLEFT", 0, 0)
	sd:SetPoint("BOTTOMLEFT", a, "TOPRIGHT", 0, 0)
	ii:SetPoint("TOPRIGHT", a, "BOTTOMLEFT", 0, 0)
	id:SetPoint("TOPLEFT", a, "BOTTOMRIGHT", 0, 0)
	-- Los lados: la tira del medio de la textura, estirada a lo largo.
	local arriba, abajo = pieza(0.49, 0.51, 0, 0.5), pieza(0.49, 0.51, 0.5, 1)
	local izq, der = pieza(0, 0.5, 0.49, 0.51), pieza(0.5, 1, 0.49, 0.51)
	arriba:SetPoint("BOTTOMLEFT", a, "TOPLEFT", 0, 0)
	arriba:SetPoint("BOTTOMRIGHT", a, "TOPRIGHT", 0, 0)
	arriba:SetHeight(F)
	abajo:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, 0)
	abajo:SetPoint("TOPRIGHT", a, "BOTTOMRIGHT", 0, 0)
	abajo:SetHeight(F)
	izq:SetPoint("TOPRIGHT", a, "TOPLEFT", 0, 0)
	izq:SetPoint("BOTTOMRIGHT", a, "BOTTOMLEFT", 0, 0)
	izq:SetWidth(F)
	der:SetPoint("TOPLEFT", a, "TOPRIGHT", 0, 0)
	der:SetPoint("BOTTOMLEFT", a, "BOTTOMRIGHT", 0, 0)
	der:SetWidth(F)
	for _, t in ipairs(partes) do t:SetVertexColor(0, 0, 0, SOMBRA_AVISO.alfa) end
	return partes
end

-- El contorno, la banda y el nombre del módulo en su color (y de nuevo con
-- cada cambio de aspecto: K.Pintar). a.alfaColorFirma lo pone K.Aviso.
local function pintarFirmaAviso(x)
	local a = x[1]
	local color = a and a.alfaColorFirma
	if not color then return end
	a.caja:Estilo({ borde = { K.ContornoAviso(color) } })
	local lleno = K.Clasico and K.Clasico() and BANDA_LLENO_CLASICO or BANDA_LLENO
	a.BandaFondo:Color(color, lleno)
	-- El nombre del módulo, legible sobre su banda (4.5:1; 7:1 con alto contraste).
	local r, g, b = K.Color(color)
	local pr, pg, pb = K.Color("panel")
	local banda = { pr + (r - pr) * lleno, pg + (g - pg) * lleno, pb + (b - pb) * lleno }
	local minimo = K.AltoContraste and K.AltoContraste() and 7 or 4.5
	local c = K.Legible and K.Legible({ r, g, b, 1 }, { banda }, minimo) or { r, g, b, 1 }
	a.FirmaNombre:SetTextColor(c[1], c[2], c[3], 1)
	a.Firma:SetVertexColor(c[1], c[2], c[3], 1)
end

local function armarAviso()
	K.AnclaAvisos()
	local a = CreateFrame("Button", nil, ancla)
	-- 1.4.0 (81): por encima de las ventanas de Alfa (HIGH): antes, con una
	-- ventana abierta, la tarjeta salía entreverada con ella (niveles mezclados).
	a:SetFrameStrata("DIALOG")
	a:SetToplevel(true)
	a:SetWidth(K.ANCHO.aviso)
	-- 1.5.0 (UX): opaca, con su sombra y su contorno (pintarFirmaAviso).
	a.Sombra = sombraAviso(a)
	a.caja = K.Caja(a, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.panel })
	a.caja:Estilo({ alfaFondo = 1 })
	-- La banda de arriba (como Alfa_Rutas/Banda.lua, aquí del color de la firma).
	local bf = CreateFrame("Frame", nil, a)
	bf:SetPoint("TOPLEFT", a, "TOPLEFT", 1, -1)
	bf:SetPoint("TOPRIGHT", a, "TOPRIGHT", -1, -1)
	bf:SetHeight(BANDA_AVISO - 1)
	bf:EnableMouse(false)
	a.Banda = bf
	a.BandaFondo = K.Forma(bf, K.CORTE.panel, "BACKGROUND", -4, a)
	a.BandaFondo:Corte(max(0, K.CORTE.panel - 1), 0)
	a.Arriba = K.Plano(a, "acento", "ARTWORK", 3)
	a.Arriba:SetHeight(2)
	a.Arriba:SetPoint("TOPLEFT", bf, "TOPLEFT", max(0, K.CORTE.panel - 1), 0)
	a.Arriba:SetPoint("TOPRIGHT", bf, "TOPRIGHT", 0, 0)
	K.SoloCasa(a.Arriba)
	a.BandaLinea = K.Linea(a, "linea")
	a.BandaLinea:SetPoint("BOTTOMLEFT", bf, "BOTTOMLEFT", 0, 0)
	a.BandaLinea:SetPoint("BOTTOMRIGHT", bf, "BOTTOMRIGHT", 0, 0)
	if K.TiraBando then
		a.Tira = K.TiraBando(a, 3, "ARTWORK")
		a.Tira:SetPoint("TOPLEFT", bf, "BOTTOMLEFT", 0, 1)
		a.Tira:SetPoint("TOPRIGHT", bf, "BOTTOMRIGHT", 0, 1)
	end
	-- 1.3.8 / 1.4.0: la firma del módulo (Kit/Firmas.lua): su ícono y su nombre en la banda.
	a.Firma = a:CreateTexture(nil, "ARTWORK", nil, 3)
	a.Firma:SetSize(12, 12)
	a.Firma:SetPoint("LEFT", bf, "LEFT", ESP.m, 0)
	a.FirmaNombre = K.Texto(a, "mayus", "acento")
	a.FirmaNombre:SetPoint("LEFT", a.Firma, "RIGHT", 6, 0)
	a.FirmaNombre:SetPoint("RIGHT", bf, "RIGHT", -30, 0)
	a.FirmaNombre:SetJustifyH("LEFT")
	a.FirmaNombre:SetWordWrap(false)
	-- (el disco de la firma de la 1.3.8 ya no va: queda escondido por si alguien lo lee)
	a.FirmaFondo = a:CreateTexture(nil, "ARTWORK", nil, 2)
	a.FirmaFondo:SetSize(1, 1)
	a.FirmaFondo:Hide()
	-- La franja del lado, bajo la banda (del color de la firma; 1.5.0: de 3).
	a.Franja = K.Plano(a, "acento", "ARTWORK", 1)
	a.Franja:SetWidth(3)
	a.Franja:SetPoint("TOPLEFT", bf, "BOTTOMLEFT", 0, 0)
	a.Franja:SetPoint("BOTTOMLEFT", a, "BOTTOMLEFT", 1, K.CORTE.panel + 1)
	-- El ícono, en su baldosa.
	a.Baldosa = CreateFrame("Frame", nil, a)
	a.Baldosa:SetSize(BALDOSA_AVISO, BALDOSA_AVISO)
	a.Baldosa:SetPoint("TOPLEFT", bf, "BOTTOMLEFT", ESP.m - 1, -ESP.s - 1)
	a.Baldosa.caja = K.Caja(a.Baldosa, { fondo = "acento", alfaFondo = BALDOSA_LLENO[1], borde = "acento", alfaBorde = BALDOSA_LLENO[2], corte = K.CORTE.control })
	a.Icono = a.Baldosa:CreateTexture(nil, "ARTWORK")
	a.Icono:SetSize(18, 18)
	a.Icono:SetPoint("CENTER", a.Baldosa, "CENTER", 0, 0)
	-- 1.5.0 (UX): el título un escalón más grande que antes (subtitulo, el de
	-- una tarjeta; baja a encabezado si no cabe en dos renglones: K.Aviso).
	a.Titulo = K.Texto(a, "subtitulo", "texto")
	a.Texto = K.Texto(a, "nota", "textoSuave")
	-- El contorno, la banda y el nombre del módulo (y con cada cambio de aspecto).
	a.alfaPintor = { a }
	K.Pintar(a.alfaPintor, pintarFirmaAviso)
	-- El botón no se llama "Cerrar": a:Cerrar(turno) (abajo) es la función para quitar el aviso.
	a.BotonCerrar = K.BotonIcono(a, "ic-cerrar", function()
		-- 1.5.0 (U29): tres cierres con la X del mismo módulo -> «¿Callo estos?» (una vez).
		if K.CerroConX then K.Llamar(K.CerroConX, a) end
		-- 1.7.8: quien escucha su alCerrar sabe que fue con la X (a.alfaConX).
		a.alfaConX = true
		quitar(a)
	end, { tam = 18, icono = 9, ayuda = L["Cerrar"] })
	a.BotonCerrar:SetPoint("RIGHT", bf, "RIGHT", -4, 0)
	-- Entra: aparece y se desliza 16 px desde la derecha. Sale: se desvanece.
	local ag = a:CreateAnimationGroup()
	local alfa = ag:CreateAnimation("Alpha")
	alfa:SetFromAlpha(0)
	alfa:SetToAlpha(1)
	alfa:SetDuration(0.22)
	alfa:SetSmoothing("OUT")
	alfa:SetOrder(2)
	local oculto = ag:CreateAnimation("Alpha") -- (en el salto a la derecha, aún no se ve)
	oculto:SetFromAlpha(0)
	oculto:SetToAlpha(0)
	oculto:SetDuration(0)
	oculto:SetOrder(1)
	local ida = ag:CreateAnimation("Translation")
	ida:SetOffset(16, 0)
	ida:SetDuration(0)
	ida:SetOrder(1)
	local vuelta = ag:CreateAnimation("Translation")
	vuelta:SetOffset(-16, 0)
	vuelta:SetDuration(0.22)
	vuelta:SetSmoothing("OUT")
	vuelta:SetOrder(2)
	a.entrada = ag
	a.entradaIda, a.entradaVuelta = ida, vuelta
	local sal = a:CreateAnimationGroup()
	local fuera = sal:CreateAnimation("Alpha")
	fuera:SetFromAlpha(1)
	fuera:SetToAlpha(0)
	fuera:SetDuration(0.16)
	fuera:SetSmoothing("IN")
	sal:SetScript("OnFinished", function()
		if a.alfaSaliendo and not a.alfaVivo then a:Hide() end
		a.alfaSaliendo = nil
	end)
	a.salida = sal
	function a:Cerrar(turno)
		if turno and turno ~= self.turno then return end
		if self.alfaVivo then quitar(self) end
	end
	-- Clic en el cuerpo: su acción, salvo la que abre algo del juego (con
	-- seguro): esa solo la hace su botón, con el clic del juego (K.Seguro).
	-- 1.4.9 (U28): clic derecho: «Callar los avisos de «Módulo»» (con Deshacer).
	a:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	a:SetScript("OnClick", function(self, boton)
		if boton == "RightButton" then K.MenuAviso(self) return end
		local ac = self.alfaAccion
		if ac and ac.alClic and not ac.seguro then self.alfaUsoComo = "toco" K.Llamar(ac.alClic, self) quitar(self) end
	end)
	-- 1.4.1 (Toxic: «quería moverlo y no me deja»): arrastrar la tarjeta mueve
	-- la pila entera (su ancla) y la deja ahí (como «Acomodar la pantalla»);
	-- un clic sin arrastrar sigue siendo su acción. Nunca en combate.
	a:RegisterForDrag("LeftButton")
	a:SetScript("OnDragStart", function(self)
		if (InCombatLockdown and InCombatLockdown()) or not ancla then return end
		self.alfaArrastrando = true
		ancla:SetMovable(true)
		ancla:StartMoving()
	end)
	a:SetScript("OnDragStop", function(self)
		if not self.alfaArrastrando then return end
		self.alfaArrastrando = nil
		ancla:StopMovingOrSizing()
		if ancla.SetUserPlaced then pcall(ancla.SetUserPlaced, ancla, false) end
		local l, b, w, h = ancla:GetRect()
		if K.MovibleSoltar and l then
			local k = K.num(ancla:GetEffectiveScale(), 1) / max(0.01, K.num(UIParent:GetEffectiveScale(), 1))
			K.MovibleSoltar("avisos", l * k, b * k, w * k, h * k)
		end
		recolocar()
	end)
	return a
end

-- 1.4.9 (U28): callar los avisos de un módulo (su firma) desde el aviso
-- mismo, con «Deshacer». Queda en Ajustes > Estilo y sonido (el Centro de
-- avisos: nucleo.avisos.<firma>), igual que si lo apagaras ahí. Lo urgente, lo
-- importante «siempre» y lo que pides tú siguen saliendo (N.AvisoApagado).
-- Los avisos de errores no se callan desde aquí (se apagan en el Centro).
local NO_SE_CALLAN = { errores = true }
function K.NombreFirma(firma)
	local f = K.FIRMAS and firma and K.FIRMAS[firma]
	return f and L[f.nombre or "Alfa"] or L["Alfa"]
end
function K.CallarFirma(firma)
	if type(firma) ~= "string" or firma == "" or NO_SE_CALLAN[firma] or not N.PonerAjuste then return false end
	local nombre = K.NombreFirma(firma)
	local function callar() N.PonerAjuste("nucleo.avisos." .. firma, false) end
	if N.ConDeshacer then
		N.ConDeshacer({ titulo = L["Avisos callados"], icono = "ic-aviso",
			texto = string.format(L["Los avisos de «%s» quedan en la campanita. Los vuelves a prender en Ajustes > Estilo y sonido."], nombre) }, callar)
	else
		callar()
	end
	return true
end
-- 1.5.0 (U29): quien cierra con la X tres avisos del mismo módulo (en esta
-- sesión) recibe una sola vez la pregunta «¿Callo estos?», con «Sí, cállalos»
-- (K.CallarFirma, con su «Deshacer») o «No, déjalos». Se pregunta una vez por
-- módulo y nunca más (AlfaNucleoDB.kit.preguntoCallar[firma]); ni por los que
-- no se callan, ni si ya están callados, ni por la pregunta misma.
K.CIERRES_PARA_PREGUNTAR = 3
local cierresX = {}
function K.CierresConX(firma) return cierresX[firma] or 0 end
function K.CerroConX(a)
	-- 1.7.8 (pelea): cerrar en plena pelea no cuenta (y nunca sale una pregunta en medio).
	if enPelea() then return false end
	local firma = a and a.alfaFirma
	if type(firma) ~= "string" or firma == "" or NO_SE_CALLAN[firma] or (a.alfaO and a.alfaO.alfaPreguntaCallar) then return false end
	if N.Ajuste and N.Ajuste("nucleo.avisos." .. firma) == false then return false end
	local datos = N.Datos and N.Datos("kit")
	local ya = datos and type(datos.preguntoCallar) == "table" and datos.preguntoCallar[firma]
	if ya then return false end
	cierresX[firma] = (cierresX[firma] or 0) + 1
	if cierresX[firma] < K.CIERRES_PARA_PREGUNTAR then return false end
	if datos then
		datos.preguntoCallar = type(datos.preguntoCallar) == "table" and datos.preguntoCallar or {}
		datos.preguntoCallar[firma] = true
	end
	local nombre = K.NombreFirma(firma)
	K.Aviso({
		titulo = L["¿Callo estos?"],
		texto = string.format(L["Cerraste tres avisos de «%s». ¿Los callo? Seguirán guardados en la campanita."], nombre),
		icono = "ic-aviso", firma = "alfa", alfaPreguntaCallar = true, duracion = 15, pedido = true, lya = false,
		acciones = {
			{ texto = L["Sí, cállalos"], alClic = function() K.CallarFirma(firma) end },
			{ texto = L["No, déjalos"], alClic = function() end },
		},
	})
	return true
end

function K.MenuAviso(a)
	if not a or (InCombatLockdown and InCombatLockdown()) or not K.Menu then return false end
	local firma = a.alfaFirma or "alfa"
	local nombre = K.NombreFirma(firma)
	local opciones = {
		{ "callar", string.format(L["Callar los avisos de «%s»"], nombre), "ic-aviso",
			apagada = NO_SE_CALLAN[firma] or nil, motivo = NO_SE_CALLAN[firma] and L["Los avisos de errores se apagan en Ajustes > Estilo y sonido."] or nil },
		{ "cerrar", L["Cerrar"], "ic-cerrar" },
	}
	K.Menu(a, opciones, nil, function(v)
		if v == "callar" then
			if K.CallarFirma(firma) then quitar(a) end
		elseif v == "cerrar" then
			quitar(a)
		end
	end)
	return true
end

-- 1.2.6: ¿lo dijo Lya? Para quien arma su aviso aparte (usa la ventanita):
-- si Lya lo dice, no hace falta el aviso. Nunca con un botón seguro.
local function porLya(o)
	if type(o) ~= "table" or (o.accion and o.accion.seguro) or type(K.AvisoPorLya) ~= "function" then return false end
	local ok, dijo = pcall(K.AvisoPorLya, o)
	return ok and dijo == true
end

-- 1.3.3 / 1.3.7: un aviso que se fue sin que lo tocaras (se acabó su tiempo
-- o lo quitó otro) queda en «Te perdiste esto» (N.Perdido, Momentos.lua),
-- salvo lo que pediste tú o lo que leíste con el ratón encima. Uno con una
-- acción (no segura) también avisa A.Fire("ALFA_AVISO_PERDIDO", o).
local function accionDe(o)
	local ac = type(o) == "table" and o.accion
	if type(ac) == "table" then return ac end
	local l = type(o) == "table" and o.acciones
	if type(l) == "table" and type(l[1]) == "table" then
		local b = l[1]
		return { texto = b.texto, alClic = b.alClic or b.fn, seguro = b.seguro }
	end
	return nil
end

local function perdido(a)
	local o = a and a.alfaO
	if a then a.alfaO = nil end
	if type(o) ~= "table" then return end
	local leido = a.alfaLeido
	a.alfaLeido = nil
	if leido then return end
	local ac = accionDe(o)
	if not o.alfaPedido and N.Perdido then
		pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono or (o.lobo and "ic-lobo") or nil,
			accion = ac, origen = o.origen or "aviso" }, o))
	end
	if type(ac) ~= "table" or ac.seguro or type(ac.alClic) ~= "function" then return end
	if N.Emitir then pcall(N.Emitir, "ALFA_AVISO_PERDIDO", o) end
end

-- 1.3.7: cuatro prioridades (N.PRIORIDAD): 1 urgente, 2 importante, 3 útil, 4 detalle.
local function prioridadDe(o)
	if o.prioridad ~= nil and N.Prioridad then return N.Prioridad(o.prioridad) end
	if o.importante == "siempre" then return 1 end
	if o.importante then return 2 end
	if o.detalle then return 4 end
	return 3
end

local function esSeguro(o)
	if type(o.accion) == "table" and o.accion.seguro then return true end
	if type(o.boton) == "table" and o.boton.seguro then return true end
	if type(o.acciones) == "table" then
		for _, b in ipairs(o.acciones) do if type(b) == "table" and b.seguro then return true end end
	end
	return false
end

-- 1.5.9: quien le pregunta a Lya directo también respeta «Tranquilo»
-- (N.TopeCalla, Momentos.lua): callado, queda en la campanita y aquí cuenta
-- como dicho (quien lo pidió no saca su propio aviso).
function K.PorLya(o)
	if type(o) ~= "table" then return false end
	if o.alfaTope or esSeguro(o) or not N.TopeCalla then return porLya(o) end
	if o.alfaFirma == nil and K.FirmaDe then
		local _, clave = K.FirmaDe(o)
		o.alfaFirma = clave or false
	end
	local prio = prioridadDe(o)
	if N.TopeCalla(o, prio) then return true end
	local dijo = porLya(o)
	if dijo then N.TopeAnotar(o, prio) end
	return dijo
end

-- Cada aviso dura según lo largo de su texto: de 5 a 15 s.
local function duracionDe(o)
	if tonumber(o.duracion) then return tonumber(o.duracion) end
	local n = #(o.titulo or "") + #(o.texto or "")
	return max(5, min(15, floor(4 + n / 20 + 0.5)))
end

function K.AvisosLlenos()
	for _, x in ipairs(avisos) do if not x.alfaVivo then return false end end
	return #avisos >= MAX_AVISOS
end
function K.AvisosVivos()
	local n = 0
	for _, x in ipairs(avisos) do if x.alfaVivo then n = n + 1 end end
	return n
end

-- 58: un aviso importante dice qué hacer o dónde verlo. El banco lo revisa:
-- los que no traen ni botón ni o.donde quedan aquí.
K.AvisosSinQueHacer = {}

local enTurno = setmetatable({}, { __mode = "k" }) -- o -> true mientras sale de la cola

-- 1.7.8 (pelea): lo único que sale en plena pelea (además de lo que pediste con un clic): lo que
-- solo sirve ahí mismo y dice qué hacer en la pelea. Quien lo arma pone o.enPelea = true; aquí,
-- por su id, lo que ya existía (para no tocar su módulo).
--   «Te atacan con la caña en la mano» (Pesca/Pelear.lua): tu tecla para ponerte las armas.
-- Lo urgente que no es de la pelea (tus ajustes vacíos, el barco) espera a que termine.
K.EN_PELEA = { ["pesca.atacan"] = true }
local function vaEnPelea(o)
	return o.enPelea == true or (o.id ~= nil and K.EN_PELEA[o.id] == true)
end
K.AvisoVaEnPelea = vaEnPelea
-- Lo que esperó a que acabara la pelea (para el banco: «AVISO TRAS LA PELEA»).
K.TRAS_PELEA = { salieron = 0, yaNoServian = 0 }

local function ponerBoton(a, campo, ac, x, y)
	local b = a[campo] or K.Boton(a, "", nil, { tipo = campo == "Boton" and "acento" or "secundario", tam = "chico" })
	a[campo] = b
	b:SetTexto(ac.texto or "")
	local fn = ac.alClic or ac.fn
	b.alClic = function() a.alfaUsoComo = "toco" if fn then K.Llamar(fn, a) end quitar(a) end
	K.SeguroDe(b, ac)
	if ac.seguro then
		-- El clic lo hizo el juego (K.Seguro): después, lo de Alfa y se cierra.
		b.alfaTrasClic = function() a.alfaUsoComo = "toco" if ac.trasClic then K.Llamar(ac.trasClic, a) end quitar(a) end
	else
		b.alfaTrasClic = nil
	end
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", a, "TOPLEFT", x, -y)
	b:Show()
	return K.num(b:GetWidth(), 80)
end

---------------------------------------------------------------------------
-- 1.3.8: únicos y juntos (pedidos de Toxic)
--   * Lo que ya salió por otro lado en los últimos VISTO s (N.YaSeVio,
--     Momentos.lua) no sale otra vez; o.suceso = clave: el primero que avisa
--     de ese suceso lo dice y los demás se callan (N.Suceso).
--   * Agrupar (mejora 8): los parecidos que llegan juntos (en JUNTOS s) van
--     en uno solo: los de un mismo o.grupo (con o.agrupar = fn(n, lista) ->
--     titulo, texto, p. ej. «3 misiones listas para entregar») o, sin grupo,
--     los de un mismo título sin botones: sus textos uno bajo otro (hasta 3 y
--     «y N más»). o.agrupar = false lo evita.
---------------------------------------------------------------------------
local VISTO, JUNTOS = 45, 5
K.AVISO_VISTO, K.AVISO_JUNTOS = VISTO, JUNTOS
local grupos = {}

local function esTexto(v) return type(v) == "string" and not (N.Secreto and N.Secreto(v)) end
-- 1.7.8 (20): la ventana del freno de lo que se lo salta, y lo que calló (para el banco).
K.SIN_FRENO_VENTANA = 60
K.SIN_FRENO_CALLADOS = {}
-- 1.7.8 (16): cuántos avisos útiles salen por minuto como mucho (Toxic, en una mazmorra: «no
-- para de mandar esa notificación»). topeMinuto() -> true si este ya no cabe; anotarMinuto() lo
-- cuenta cuando de verdad sale (lo que se calla después, «Tranquilo», no gasta lugar).
N.AVISOS_POR_MINUTO = 4
local salidosMinuto = {}
local function topeActivo()
	-- (el banco prueba los avisos al instante: solo con BANCO_MOMENTOS, como la cola de Momentos)
	return not (N.MomentosActivos and not N.MomentosActivos())
end
local function topeMinuto()
	if not topeActivo() then return false end
	local t = GetTime and GetTime() or 0
	while salidosMinuto[1] and t - salidosMinuto[1] >= 60 do table.remove(salidosMinuto, 1) end
	return #salidosMinuto >= N.AVISOS_POR_MINUTO
end
local function anotarMinuto()
	if topeActivo() then salidosMinuto[#salidosMinuto + 1] = GetTime and GetTime() or 0 end
end
function K.OlvidarTopeMinuto() salidosMinuto = {} end -- (para el banco)

local function textoDe(o)
	local t = esTexto(o.titulo) and o.titulo or ""
	local x = esTexto(o.texto) and o.texto or ""
	if t == "" then return x end
	if x == "" then return t end
	return t .. " " .. x
end

local function claveGrupo(o)
	if o.grupo ~= nil then return "g:" .. tostring(o.grupo) end
	if o.agrupar == false or o.accion or o.acciones or o.boton then return nil end
	if not esTexto(o.titulo) or o.titulo == "" then return nil end
	return "t:" .. o.titulo
end

local function agrupar(o)
	local c = claveGrupo(o)
	if not c then return o end
	local g = grupos[c]
	local t = GetTime()
	if not g or t - g.t > JUNTOS then return o end
	local lista = {}
	for _, x in ipairs(g.lista) do lista[#lista + 1] = x end
	lista[#lista + 1] = o
	local titulo, texto
	if type(o.agrupar) == "function" then
		local ok, t1, t2 = pcall(o.agrupar, #lista, lista)
		if ok and esTexto(t1) then titulo, texto = t1, t2 end
	end
	if not titulo then
		titulo = o.titulo
		local partes, ya = {}, {}
		for _, x in ipairs(lista) do
			local tx = x.texto
			if esTexto(tx) and tx ~= "" and not ya[tx] then ya[tx] = true partes[#partes + 1] = tx end
		end
		if #partes > 3 then
			local resto = #partes - 3
			partes = { partes[1], partes[2], partes[3], string.format(L["y %d más"], resto) }
		end
		texto = table.concat(partes, "\n")
	end
	local nuevo = {}
	for k, v in pairs(o) do nuevo[k] = v end
	nuevo.titulo, nuevo.texto = titulo, texto
	nuevo.alfaGrupo = { c = c, lista = lista }
	nuevo.duracion = nil
	-- El de antes deja su lugar (sin contar como perdido: sigue en el nuevo).
	local a = g.a
	if a and a.alfaVivo and a.turno == g.turno then
		a.alfaO = nil
		quitar(a)
	end
	return nuevo
end
K.AgruparAviso = agrupar -- (para el banco)

local function recordarGrupo(o, a)
	local c = o.alfaGrupo and o.alfaGrupo.c or claveGrupo(o)
	if not c then return end
	for k, g in pairs(grupos) do if GetTime() - g.t > 60 then grupos[k] = nil end end
	grupos[c] = { t = GetTime(), lista = o.alfaGrupo and o.alfaGrupo.lista or { o }, a = a, turno = a and a.turno }
end

-- 1.4.3 (24): «¿Qué es esto?» la primera vez de cada módulo (por cuenta, en
-- AlfaNucleoDB: kit.avisosConocidos). La firma del aviso dice su página; sin
-- la ayuda de Lya (Alfa_Lya apagado) o en plena pelea, no sale y no cuenta.
-- o.queEs = false lo evita (un aviso que ya trae su explicación).
local PAGINA_DE_FIRMA = { ruta = "rutas", hoy = "inicio", talentos = "builds", alfa = "bienvenida", errores = "bienvenida" }
K.PAGINA_DE_FIRMA = PAGINA_DE_FIRMA
function K.QueEsAviso(o)
	if type(o) ~= "table" or o.queEs == false or o.alfaGrupo then return nil end
	local firma = o.alfaFirma
	if type(firma) ~= "string" or firma == "" then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	-- (el banco lo prueba solo con BANCO_QUEES: las escenas viejas cuentan los botones de sus avisos)
	if rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_QUEES") ~= true then return nil end
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Guia) == "function") then return nil end
	local d = datos()
	d.avisosConocidos = type(d.avisosConocidos) == "table" and d.avisosConocidos or {}
	if d.avisosConocidos[firma] then return nil end
	d.avisosConocidos[firma] = true
	local pagina = PAGINA_DE_FIRMA[firma] or firma
	return { texto = L["¿Qué es esto?"], alClic = function()
		local G = rawget(_G, "AlfaLya")
		if type(G) == "table" and type(G.Guia) == "function" then pcall(G.Guia, nil, pagina) end
	end }
end

function K.Aviso(o)
	o = o or {}
	-- 1.2.9: con Alfa sencillo (Modo.lua) no salen los avisos de detalle
	-- (o.detalle = true: lo que es bueno saber, pero no hace falta). -> false
	if o.detalle and N.Sencillo and N.Sencillo() then return false end
	-- 1.3.8: de qué módulo viene (se mira aquí, con la pila de quien lo pidió).
	if o.alfaFirma == nil and K.FirmaDe then
		local f, clave = K.FirmaDe(o)
		o.alfaFirma = clave or false
	end
	-- 1.3.8: un mensaje por suceso: lo que otro ya dijo (o.suceso) no se repite.
	if o.suceso ~= nil and not o.alfaSuceso and o.pedido ~= true then
		if N.Suceso and not N.Suceso(o.suceso, o.ventana) then return false end
		o.alfaSuceso = true
	end
	local seguro = esSeguro(o)
	-- 1.3.9 (67): el Centro de avisos (Ajustes > Estilo y sonido): cada tipo
	-- (la firma de su módulo) con su interruptor. Apagado, no sale (queda en
	-- la campanita); lo que pides tú, lo urgente y un botón seguro, sí.
	if o.pedido ~= true and not seguro and N.AvisoApagado and N.AvisoApagado(o) then
		if N.AvisoReciente then pcall(N.AvisoReciente, o, "apagado") end
		return false
	end
	-- 1.3.3: la entrada en silencio (Entrada.lua): al entrar al juego no sale
	-- nada; queda guardado para Hoy y Lya. Salvo lo que no puede esperar
	-- (o.alEntrar, o.importante = "siempre") y un botón seguro (abre algo del juego).
	if N.Entrando and N.Entrando() and not (o.alEntrar == true or o.importante == "siempre" or seguro) then
		if N.GuardarAlEntrar then
			local ac = accionDe(o)
			N.GuardarAlEntrar({ id = o.id or o.clave, titulo = o.titulo, texto = o.texto, icono = o.icono,
				accion = ac and not ac.seguro and ac or nil, origen = o.origen or "aviso" })
		end
		return nil
	end
	-- 1.3.7: lo que pediste tú sale ya; lo demás espera su momento (Momentos.lua).
	local pedido = o.pedido == true or (N.PidioJugador and N.PidioJugador()) or false
	o.alfaPedido = pedido or nil
	local prio = prioridadDe(o)
	-- 1.7.8 (20): lo que se salta el freno de repeticiones (un botón seguro, lo urgente, lo
	-- «siempre») y no dice hasta cuándo sirve (suceso, sirve) ni pide repetirse (repetir = true)
	-- sale una vez por minuto: el mismo aviso, aunque sea urgente, no se dice dos veces seguidas.
	-- (enTurno: lo que vuelve de la cola ya pasó por aquí; nada se marca en `o`, que puede volver a usarse)
	if not pedido and not enTurno[o] and o.suceso == nil and o.sirve == nil and o.repetir ~= true
		and (seguro or prio == 1 or o.importante == "siempre") then
		local clave = "sinFreno:" .. tostring(o.id or o.clave or "") .. "|" .. textoDe(o)
		if N.Suceso and not N.Suceso(clave, K.SIN_FRENO_VENTANA) then
			K.SIN_FRENO_CALLADOS[#K.SIN_FRENO_CALLADOS + 1] = clave -- (para el banco: «AVISO SIN FRENO»)
			while #K.SIN_FRENO_CALLADOS > 20 do table.remove(K.SIN_FRENO_CALLADOS, 1) end
			if N.AvisoReciente then pcall(N.AvisoReciente, o, "callado") end
			return false
		end
	end
	-- No molestar (/alfa calma, /dnd): lo que no es urgente se guarda.
	if not pedido and prio >= 2 and not seguro and N.EnCalma and N.EnCalma() then
		if N.Perdido then pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono, accion = accionDe(o), origen = "calma" }, o)) end
		return nil
	end
	if not pedido and N.Ocupado and N.AlLibre then
		local ocupado, motivo
		if enTurno[o] then
			ocupado, motivo = K.AvisosLlenos(), "lleno"
		else
			ocupado, motivo = N.Ocupado("aviso", prio)
			-- 1.7.8 (pelea): lo de la pelea misma sale en pelea; lo demás espera a que acabe.
			if ocupado and motivo == "combate" and vaEnPelea(o) then ocupado = false end
		end
		-- Lo urgente no espera a que se haga lugar: el más viejo lo cede.
		if ocupado and not (motivo == "lleno" and prio == 1) then
			local clave = "aviso:" .. tostring(o.id or o.clave or ((o.titulo or "") .. "|" .. (o.texto or "")))
			local porPelea, desde = motivo == "combate", GetTime and GetTime() or 0
			N.AlLibre(clave, function()
				-- 1.7.8 (pelea): lo que esperó a que acabara la pelea sale solo si todavía sirve (sus
				-- bolsas ya no están llenas: nada). Lo que solo servía en su momento (sirve = false), no.
				if porPelea and N.SigueSirviendo and not N.SigueSirviendo(o, desde) then
					K.TRAS_PELEA.yaNoServian = K.TRAS_PELEA.yaNoServian + 1
					return
				end
				if porPelea then K.TRAS_PELEA.salieron = K.TRAS_PELEA.salieron + 1 end
				enTurno[o] = true
				local ok, err = pcall(K.Aviso, o)
				enTurno[o] = nil
				if not ok then N.Error(err) end
			end, prio, { tipo = "aviso", aviso = o, caduca = tonumber(o.caduca) or 900, alCaducar = function()
				if not pedido and N.Perdido then pcall(N.Perdido, N.ConVida({ titulo = o.titulo, texto = o.texto, icono = o.icono, accion = accionDe(o) }, o)) end
			end })
			return nil
		end
	end
	-- 1.2.5: con Lya a la vista, ella lo dice en su globo (K.AvisoPorLya, de
	-- Alfa_Lya) y no salen avisos por todos lados. Siempre el aviso: o.lya =
	-- false (quien usa la ventanita que se devuelve) o un botón seguro (abre
	-- una ventana del juego; el globo de Lya no puede).
	-- 1.3.8: lo mismo que ya salió (en otro aviso, un anuncio, Lya o el chat)
	-- no sale otra vez; y los parecidos que llegan juntos van en uno solo.
	-- (1.3.8 revisión) Nunca lo urgente (prioridad 1) ni lo importante
	-- «siempre»: un «Te atacan» que se repite tiene que salir otra vez.
	if not pedido and not seguro and prio > 1 and o.importante ~= "siempre"
		and N.YaSeVio and N.YaSeVio(textoDe(o), o.ventana or VISTO) then return false end
	if not pedido then o = agrupar(o) end
	-- 1.3.9 (68): lo que se repite mucho en la sesión se calla solo. La
	-- cuarta vez sale con «Ya te lo dije 3 veces» y «Seguir avisando»; las
	-- siguientes, solo en la campanita (Momentos.lua, N.Repeticion).
	-- (Uno que se juntó con otro que ya está a la vista no cuenta otra vez.)
	local juntado = o.alfaGrupo and #o.alfaGrupo.lista > 1
	if not pedido and not seguro and not juntado and prio > 1 and o.importante ~= "siempre" and N.Repeticion then
		local r, clave = N.Repeticion(o)
		if r == "callado" then
			if N.AvisoReciente then pcall(N.AvisoReciente, o, "callado") end
			return false
		elseif r == "ultima" then
			o = N.AvisoCallado(o, clave)
		end
	end
	-- 1.8.3 (21): un tipo que se fue solo o con la X tres veces seguidas ya no sale (N.AvisoAprende).
	local claveAprende
	if not pedido and not seguro and not juntado and prio > 1 and o.importante ~= "siempre" and N.AvisoAprende then
		local r, c = N.AvisoAprende(o)
		if r == "callado" then
			if N.AvisoReciente then pcall(N.AvisoReciente, o, "callado") end
			return false
		end
		claveAprende = c
	end
	-- 1.5.9: en «Tranquilo», lo que no urge sale uno cada rato; lo demás queda en
	-- la campanita (N.TopeCalla, Momentos.lua). -> true, como si lo dijera Lya.
	-- 1.7.8 (16): tope de avisos útiles (prioridad 3 o más) que no pediste: N.AVISOS_POR_MINUTO
	-- en 60 s como mucho. Los demás van a la campanita, sin perderse.
	local cuentaMinuto = not pedido and not seguro and not juntado and prio >= 3 and o.importante ~= "siempre"
	if cuentaMinuto and topeMinuto() then
		if N.AvisoReciente then pcall(N.AvisoReciente, o, "tope") end
		return false
	end
	if not pedido and not seguro and not juntado and N.TopeCalla then
		if N.TopeCalla(o, prio) then
			if o.lya == false then return nil end
			return true
		end
		N.TopeAnotar(o, prio)
	end
	if cuentaMinuto then anotarMinuto() end
	-- 1.9.1 (37): su clic en el globo de Lya cuenta como tocarlo (Cerebro.lua lo llama)
	if claveAprende and N.AvisoAprendeFin then o.alfaTocoLya = function() N.AvisoAprendeFin(claveAprende, "toco") end end
	if o.lya ~= false and not seguro and porLya(o) then
		if claveAprende and N.AvisoLoDijoLya then N.Intentar("aprende.aviso", N.AvisoLoDijoLya, claveAprende, o.titulo, o) end
		-- 1.3.7: lo que dijo Lya también queda en «Avisos» (la campanita), como visto.
		if N.AvisoReciente then pcall(N.AvisoReciente, o, "lya") end
		if N.Uso and N.Uso.AvisoSalio then N.Intentar("uso.aviso", N.Uso.AvisoSalio, o, "lya") end -- 1.7.9 (39)
		if N.Visto then N.Visto(textoDe(o), "aviso") end
		recordarGrupo(o, nil)
		return true
	end
	local a
	for _, x in ipairs(avisos) do if not x.alfaVivo then a = x break end end
	if not a then
		if #avisos >= MAX_AVISOS then
			a = avisos[#avisos] -- (lo que pediste tú o lo urgente) el más viejo cede su lugar
			table.remove(avisos, #avisos)
			perdido(a)
			local fn = a.alfaAlCerrar
			a.alfaAlCerrar, a.alfaVivo = nil, nil
			if fn then K.Llamar(fn, a) end
		else
			a = armarAviso()
		end
	else
		for i, x in ipairs(avisos) do if x == a then table.remove(avisos, i) break end end
	end
	table.insert(avisos, 1, a)
	local relleno = K.Tono(o.tono or "acento")
	-- 1.3.8: la franja lleva el color del módulo de donde viene (su firma);
	-- 1.4.0 (81): también la banda de arriba, con su ícono y su nombre. Sin
	-- firma conocida, la de Alfa. El ícono del aviso sigue diciendo el tono.
	local firma = K.FIRMAS and o.alfaFirma and K.FIRMAS[o.alfaFirma] or nil
	local fb = firma or (K.FIRMAS and K.FIRMAS.alfa) or { nombre = "Alfa", color = "acento", icono = "ic-lobo" }
	local colorFirma = (o.tono == "peligro" or (o.tono and o.tono ~= "acento" and not firma)) and relleno or fb.color
	K.ColorPlano(a.Franja, colorFirma)
	K.ColorPlano(a.Arriba, colorFirma)
	a.Firma:SetTexture(K.Ruta(fb.icono or "ic-lobo"))
	a.Firma:Show()
	K.Escribir(a.FirmaNombre, K.Mayus and K.Mayus(L[fb.nombre or "Alfa"]) or L[fb.nombre or "Alfa"])
	a.FirmaFondo:Hide()
	-- 1.5.0 (UX): el contorno, la banda y el nombre (legible sobre su banda)
	-- del color de su módulo: pintarFirmaAviso, también al cambiar de aspecto.
	a.alfaColorFirma = colorFirma
	pintarFirmaAviso(a.alfaPintor)
	-- El ícono y su baldosa: del color de su firma; con un tono propio (bien,
	-- cuidado, peligro), de ese tono.
	local tonoIcono = (o.tono == nil or o.tono == "acento") and colorFirma or relleno
	if o.lobo then a.Icono:SetTexture(K.Lobo(o.lobo)) else a.Icono:SetTexture(K.Ruta(o.icono or fb.icono or "ic-aviso")) end
	a.Icono:SetVertexColor(K.Color(tonoIcono))
	a.Icono:SetSize(o.lobo and 24 or 18, o.lobo and 24 or 18)
	a.Baldosa.caja:Estilo({ fondo = tonoIcono, borde = tonoIcono, alfaFondo = BALDOSA_LLENO[1], alfaBorde = BALDOSA_LLENO[2] })
	-- 1.4.0: con la temática por bando, su tira (madera o piedra) bajo la banda.
	if a.Tira then a.Tira:Pintar() end
	-- 1.3.9: una textura a color propia (el Lobo Malo de los errores): sin teñir.
	if type(o.textura) == "string" then
		a.Icono:SetTexture(o.textura)
		a.Icono:SetVertexColor(1, 1, 1, 1)
		a.Icono:SetSize(26, 26)
	end
	a.alfaFirma = o.alfaFirma or nil
	local x = ESP.m + BALDOSA_AVISO + ESP.m
	local tw = K.ANCHO.aviso - x - ESP.m - 2
	local y0 = BANDA_AVISO + ESP.s + 1
	-- 1.5.0 (UX): el título en subtitulo (el de una tarjeta) si cabe en dos
	-- renglones; uno más largo (alemán, ruso) baja a encabezado, como antes.
	if a.Titulo.alfaRol ~= "subtitulo" then K.Fuente(a.Titulo, "subtitulo") end
	K.Escribir(a.Titulo, o.titulo or "")
	if (o.titulo or "") ~= "" then
		a.Titulo:SetWidth(0)
		if K.AnchoTexto(a.Titulo) > tw * 2 * 0.9 then K.Fuente(a.Titulo, "encabezado") end
	end
	a.Titulo:ClearAllPoints()
	a.Titulo:SetPoint("TOPLEFT", a, "TOPLEFT", x, -y0)
	-- 1.3.9 (98): el título en hasta 2 renglones y el texto en hasta 6: en
	-- alemán, francés o ruso un aviso de 3 renglones en español se cortaba
	-- (tools/banco/prueba_139_calidad.lua los mide en los 10 idiomas).
	-- 1.9.0 (textos, 7): con la letra grande o enorme el mismo texto ocupa más renglones; los topes suben con el escalón
	-- (título 2 → 3 → 4, texto 6 → 8 → 11) en vez de cortar la frase con «…» (prueba_190_avisos_largos.lua).
	local nivel = K.NivelLetra and K.NivelLetra() or 0
	local ht = (o.titulo or "") ~= "" and K.Parrafo(a.Titulo, tw, 2 + nivel) or 0
	local y = y0 + ht
	K.Escribir(a.Texto, o.texto or "")
	if (o.texto or "") ~= "" then
		y = y + (ht > 0 and 3 or 0)
		a.Texto:ClearAllPoints()
		a.Texto:SetPoint("TOPLEFT", a, "TOPLEFT", x, -y)
		y = y + K.Parrafo(a.Texto, tw, math.ceil(6 * (1 + 0.35 * nivel)))
	end
	-- Con un título corto y sin texto, el título se centra con la baldosa.
	if ht > 0 and (o.texto or "") == "" and ht < BALDOSA_AVISO then
		local dy = floor((BALDOSA_AVISO - ht) / 2)
		a.Titulo:ClearAllPoints()
		a.Titulo:SetPoint("TOPLEFT", a, "TOPLEFT", x, -(y0 + dy))
		y = y0 + BALDOSA_AVISO
	end
	y = max(y, y0 + BALDOSA_AVISO)
	-- Sus botones: o.accion, o.acciones (1.3.7: hasta dos, { texto, alClic | fn }).
	-- 1.4.0 (81): a la derecha, el principal al final; si no caben juntos,
	-- uno bajo otro (el principal arriba).
	local botones = {}
	if type(o.accion) == "table" then botones[1] = o.accion end
	if type(o.acciones) == "table" then
		for _, b in ipairs(o.acciones) do
			if #botones >= 2 then break end
			if type(b) == "table" and type(b.texto) == "string" then botones[#botones + 1] = b end
		end
	end
	-- 1.4.3 (24): la primera vez que sale un aviso de un módulo, «¿Qué es
	-- esto?» abre la ayuda de Lya en su página (si cabe un botón más).
	if #botones < 2 and not pedido and not seguro and K.QueEsAviso then
		local qe = K.QueEsAviso(o)
		if qe then botones[#botones + 1] = qe end
	end
	a.alfaAccion = botones[1] and { texto = botones[1].texto, alClic = botones[1].alClic or botones[1].fn, seguro = botones[1].seguro } or nil
	if botones[1] then
		local by = y + ESP.m - 2
		local derecha = K.ANCHO.aviso - ESP.m
		local w1 = ponerBoton(a, "Boton", botones[1], x, by)
		if botones[2] then
			local w2 = ponerBoton(a, "Boton2", botones[2], x, by)
			if w1 + ESP.s + w2 <= K.ANCHO.aviso - x - ESP.m then
				a.Boton:ClearAllPoints()
				a.Boton:SetPoint("TOPLEFT", a, "TOPLEFT", derecha - w1, -by)
				a.Boton2:ClearAllPoints()
				a.Boton2:SetPoint("TOPLEFT", a, "TOPLEFT", derecha - w1 - ESP.s - w2, -by)
			else
				a.Boton:ClearAllPoints()
				a.Boton:SetPoint("TOPLEFT", a, "TOPLEFT", x, -by)
				a.Boton2:ClearAllPoints()
				a.Boton2:SetPoint("TOPLEFT", a, "TOPLEFT", x, -(by + ESP.xs + K.ALTO.botonChico))
				y = y + ESP.xs + K.ALTO.botonChico
			end
		else
			if a.Boton2 then a.Boton2:Hide() end
			if w1 <= K.ANCHO.aviso - x - ESP.m then
				a.Boton:ClearAllPoints()
				a.Boton:SetPoint("TOPLEFT", a, "TOPLEFT", derecha - w1, -by)
			end
		end
		y = y + ESP.m - 2 + K.ALTO.botonChico
	else
		if a.Boton then a.Boton:Hide() end
		if a.Boton2 then a.Boton2:Hide() end
	end
	a:SetHeight(y + ESP.m)
	-- (uno que se iba desvaneciendo y vuelve a usarse: entero)
	if a.salida then a.salida:Stop() end
	a.alfaSaliendo = nil
	a:SetAlpha(1)
	-- 1.7.8 (pelea): lo que sale en pelea (lo pediste o es de la pelea) va entero; lo demás se
	-- atenúa si la pelea empieza con él a la vista.
	a.alfaEsconderLuego, a.alfaAtenuado, a.alfaConEsc = nil, nil, nil
	a.alfaEnteroEnPelea = enPelea() or nil
	a.alfaVivo = true
	a.alfaLeido = nil
	a.alfaConX = nil
	a.alfaAlCerrar = o.alCerrar
	a.alfaO = o -- 1.3.3: para «Te perdiste esto» (N.Perdido y ALFA_AVISO_PERDIDO)
	a.alfaAprende, a.alfaTitulo = claveAprende, o.titulo -- 1.8.3 (21)
	a.alfaPrioridad = prio
	a.alfaTurno = (a.alfaTurno or 0) + 1
	a.turno = a.alfaTurno
	local turno = a.alfaTurno
	ratonAviso(a, not (InCombatLockdown and InCombatLockdown()))
	a:Show()
	a.entrada:Stop()
	-- 1.5.1: con «Menos movimiento» solo el fundido, sin deslizarse.
	local desliza = K.MenosMovimiento() and 0 or 16
	a.entradaIda:SetOffset(desliza, 0)
	a.entradaVuelta:SetOffset(-desliza, 0)
	a.entrada:Play()
	engancharTapan() -- 1.5.0: los cuadros del juego que aparecieron después
	recolocar()
	actualizarEsc()
	-- 58: lo importante dice qué hacer (un botón) o dónde verlo (o.donde).
	if prio <= 2 and not botones[1] and not o.donde and not pedido then
		local l = K.AvisosSinQueHacer
		l[#l + 1] = o.titulo or o.texto or "?"
		while #l > 20 do table.remove(l, 1) end
	end
	-- 69: un sonido suave según su tipo (lo importante, o el que lo pide).
	-- 1.3.8 (mejora 7): sin un sonido propio, el corto de su módulo (lo útil
	-- también; los detalles, callados).
	-- (1.3.8 revisión) Lo urgente (prioridad 1 y 2) suena como siempre: la
	-- firma del módulo solo en lo normal (3; lo de detalle sigue sin sonido).
	if o.sonido == nil and firma and o.tono ~= "peligro" and prio == 3 and K.SonarFirma then
		K.SonarFirma(o.alfaFirma, prio)
	elseif o.sonido ~= false and (o.sonido or prio <= 2) and N.Sonar then
		local tipo = type(o.sonido) == "string" and o.sonido or (o.tono == "peligro" and "peligro") or (prio <= 2 and "importante") or "aviso"
		N.Sonar(tipo, prio)
	end
	if N.Visto then N.Visto(textoDe(o), "aviso") end
	-- 1.7.9 (39): salió (el que ocupaba esta tarjeta sin irse por quitar, como «otro»)
	usoFin(a, "otro")
	if N.Uso and N.Uso.AvisoSalio then
		local ok, clave = N.Intentar("uso.aviso", N.Uso.AvisoSalio, o)
		a.alfaUsoClave = ok and clave or nil
	end
	recordarGrupo(o, a)
	o.alfaPrioridad = prio -- 1.4.3: para quien escucha ALFA_AVISO (la voz, Voz.lua)
	if N.Emitir then pcall(N.Emitir, "ALFA_AVISO", o) end
	local function vencer()
		if not a.alfaVivo or a.alfaTurno ~= turno then return end
		-- Con el ratón encima (lo estás leyendo), espera.
		-- 1.7.8 (pelea): en plena pelea ya no espera (antes se quedaba toda la pelea, y sin poder
		-- cerrarlo): se va a su tiempo y, si no lo tocaste, queda en «Lo que me perdí».
		local pelea = enPelea()
		local encima = not pelea and a.IsMouseOver and a:IsMouseOver()
		if encima then a.alfaLeido = true end
		if encima then
			N.Despues(2, vencer)
			return
		end
		a.alfaUsoComo = "solo" -- 1.7.9 (39)
		if a.alfaLeido then a.alfaAprende = nil end -- 1.8.3 (21): lo leíste con el ratón: no es ignorado
		perdido(a) -- se acabó su tiempo sin que lo tocaras
		quitar(a)
	end
	N.Despues(duracionDe(o), vencer)
	if o.alMostrar then K.Llamar(o.alMostrar, a) end
	return a
end
