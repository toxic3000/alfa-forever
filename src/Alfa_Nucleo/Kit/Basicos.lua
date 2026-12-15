-- Alfa - Kit: piezas básicas (toxic3000 / La Jauría). GPL-3.0.
--
--   K.Boton(padre, texto, alClic, opts)       primario, secundario, fantasma, peligro
--   K.BotonIcono(padre, icono, alClic, opts)  cuadrado, con su ayuda
--   K.Insignia(padre, texto, tono)            etiqueta corta de color
--   K.Interruptor(padre, opts)                encendido / apagado
--   K.Deslizador(padre, opts)                 un valor entre dos límites
--   K.Segmentos(padre, opts)                  píldoras o segmentos (elegir uno)
--   K.Buscador(padre, opts)                   campo de búsqueda
--   K.Desplegable(padre, opts)                elegir de una lista (K.Menu)
--   K.Progreso(padre, opts)                   barra de avance
--   K.Huellas(padre, opts)                    el avance con huellas del lobo
--   K.IconoObjeto(padre, tam)                 un objeto con el borde de su calidad
--   K.MostrarInfo / K.OcultarInfo / K.ConInfo el cuadro de información
--   K.Seguro / K.AbrirJuego / K.TeclaJuego    abrir ventanas del juego sin bloqueos
-- Todas se pintan con tokens (Kit/Tokens.lua) y se repintan solas.

local _, N = ...
local K = N.Kit
local L = K.L

local floor, ceil, max, min, type, ipairs, pairs = math.floor, math.ceil, math.max, math.min, type, ipairs, pairs

---------------------------------------------------------------------------
-- Ajustes ligados: un control con `clave` ("id.clave") lee A.Get y guarda
-- con A.Set; si el ajuste cambia en otra parte, se vuelve a leer.
---------------------------------------------------------------------------
local ligados = setmetatable({}, { __mode = "k" })

local function ligar(ctrl, clave)
	if type(clave) ~= "string" then return end
	ctrl.alfaClave = clave
	ligados[ctrl] = clave
end

local function leerAjuste(clave) return N.Ajuste and N.Ajuste(clave) end
local function guardarAjuste(clave, v) if N.PonerAjuste then N.PonerAjuste(clave, v) end end

if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(path)
		if type(path) ~= "string" then return end
		for c, clave in pairs(ligados) do
			if path == "" or clave == path or clave:sub(1, #path + 1) == path .. "." then
				if c.Leer then K.Llamar(c.Leer, c) end
			end
		end
	end)
end

---------------------------------------------------------------------------
-- El cuadro de información (propio: no el del juego)
---------------------------------------------------------------------------
local info

local function armarInfo()
	local f = CreateFrame("Frame", "AlfaKitInfo", UIParent)
	f:SetFrameStrata("TOOLTIP")
	f:SetClampedToScreen(true)
	f.caja = K.Caja(f, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.control, rol = "panel" })
	f.Titulo = K.Texto(f, "encabezado", "texto")
	f.Titulo:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
	f.Cuerpo = K.Texto(f, "nota", "textoSuave")
	f:Hide()
	return f
end

-- Muestra el cuadro junto a `dueno`. texto: una cadena o una lista de líneas.
function K.MostrarInfo(dueno, titulo, texto, opts)
	if not dueno then return end
	info = info or armarInfo()
	opts = opts or {}
	if type(texto) == "table" then texto = table.concat(texto, "\n") end
	-- 1.4.0 (58): el atajo de teclado del botón (dueno.alfaTecla), si tiene.
	local tecla = K.TeclaJuego and rawget(dueno, "alfaTecla") and K.TeclaJuego(rawget(dueno, "alfaTecla"))
	if tecla then
		local linea = K.Tenir("acento", (K.L["Atajo: %s"]):format(tecla))
		texto = (texto and texto ~= "") and (texto .. "\n" .. linea) or linea
	end
	local ancho = opts.ancho or K.ANCHO.info
	local y = 10
	info.Titulo:SetShown(titulo ~= nil and titulo ~= "")
	if info.Titulo:IsShown() then
		K.Escribir(info.Titulo, titulo)
		info.Titulo:SetWidth(ancho - 24)
		info.Titulo:SetWordWrap(true)
		y = y + K.AltoTexto(info.Titulo) + 4
	end
	info.Cuerpo:SetShown(texto ~= nil and texto ~= "")
	if info.Cuerpo:IsShown() then
		K.Escribir(info.Cuerpo, texto)
		info.Cuerpo:ClearAllPoints()
		info.Cuerpo:SetPoint("TOPLEFT", info, "TOPLEFT", 12, -y)
		y = y + K.Parrafo(info.Cuerpo, ancho - 24)
	end
	info:SetSize(ancho, y + 10)
	info:SetScale(dueno.GetEffectiveScale and (dueno:GetEffectiveScale() / max(0.01, K.num(UIParent:GetEffectiveScale(), 1))) or 1)
	info:ClearAllPoints()
	local top = K.num(dueno:GetTop(), 0)
	local alto = K.num(UIParent:GetHeight(), 768)
	-- 1.4.0 (80): junto a un marco (opts.lado, o el alfaInfoLado de quien lo
	-- pide o de sus padres: el rastreador), al lado y nunca encima: a la
	-- izquierda si cabe; si no, a la derecha. A la altura de quien lo pide.
	local lado = opts.lado
	if not lado then
		local p = dueno
		for _ = 1, 8 do
			if type(p) ~= "table" then break end
			local l = rawget(p, "alfaInfoLado")
			if l then lado = l break end
			p = p.GetParent and p:GetParent() or nil
		end
	end
	if type(lado) == "table" and lado.GetLeft and lado:GetLeft() then
		local izq = K.num(lado:GetLeft(), 0)
		local arriba = min(top, K.num(lado:GetTop(), top))
		local pt = (arriba - y - 10 < 0) and "BOTTOM" or "TOP"
		if izq - ancho - 8 >= 0 then
			info:SetPoint(pt .. "RIGHT", lado, pt == "TOP" and "TOPLEFT" or "BOTTOMLEFT", -8, pt == "TOP" and (arriba - K.num(lado:GetTop(), arriba)) or 0)
		else
			info:SetPoint(pt .. "LEFT", lado, pt == "TOP" and "TOPRIGHT" or "BOTTOMRIGHT", 8, pt == "TOP" and (arriba - K.num(lado:GetTop(), arriba)) or 0)
		end
	elseif top + y + 30 < alto then
		info:SetPoint("BOTTOM", dueno, "TOP", 0, 6)
	else
		info:SetPoint("TOP", dueno, "BOTTOM", 0, -6)
	end
	info.dueno = dueno
	info:Show()
end

function K.OcultarInfo(dueno)
	if info and (not dueno or info.dueno == dueno) then
		info:Hide()
		info.dueno = nil
	end
end

-- 1.4.0 (80): la demora del globo de un marco o de sus padres (alfaInfoDemora, en s). -> s | nil
function K.DemoraInfo(marco)
	local p = marco
	for _ = 1, 8 do
		if type(p) ~= "table" then return nil end
		local d = rawget(p, "alfaInfoDemora")
		if type(d) == "number" and d > 0 then return d end
		p = p.GetParent and p:GetParent() or nil
	end
	return nil
end

-- Información al pasar el ratón. titulo/texto: cadenas, o una función que
-- devuelve titulo, texto (se lee al mostrarse).
function K.ConInfo(marco, titulo, texto)
	-- 1.3.6: la misma tabla, con lo nuevo (no una nueva en cada Set). Quien la
	-- lee lo hace al mostrarse, nadie se la guarda.
	local i = rawget(marco, "alfaInfo")
	if type(i) == "table" then i[1], i[2] = titulo, texto else marco.alfaInfo = { titulo, texto } end
	if marco.alfaConInfo then return marco end
	marco.alfaConInfo = true
	marco:HookScript("OnEnter", function(self)
		-- 1.3.0: «¿Qué es esto?» (Kit/Ayuda.lua) manda cuando está activa.
		if K.SobreAyuda then K.SobreAyuda(self) end
		if K.AyudaActiva and K.AyudaActiva() and K.MostrarAyuda and K.MostrarAyuda(self) then return end
		local function mostrar()
			local i = self.alfaInfo
			local t, x = i[1], i[2]
			if type(t) == "function" then t, x = t(self) end
			-- 1.4.0 (112): un botón apagado dice por qué.
			local porque = K.PorQueDe(self)
			if porque and not (type(x) == "string" and x:find(porque, 1, true)) then
				local linea = K.Tenir("aviso", porque)
				x = (type(x) == "string" and x ~= "") and (x .. "\n" .. linea) or linea
			end
			if (t and t ~= "") or (x and x ~= "") then K.MostrarInfo(self, t, x) end
		end
		-- 1.4.0 (80): dentro de un marco con alfaInfoDemora (el rastreador), el
		-- globo sale solo si el ratón se queda ese rato (pasar por encima no lo abre).
		local demora = K.DemoraInfo and K.DemoraInfo(self)
		if demora and N.Una then
			self.alfaInfoEncima = true
			N.Una("kit.infoDemora", demora, function() if self.alfaInfoEncima then mostrar() end end)
		else
			mostrar()
		end
	end)
	marco:HookScript("OnLeave", function(self)
		self.alfaInfoEncima = nil
		if K.FueraAyuda then K.FueraAyuda(self) end
		K.OcultarInfo(self)
	end)
	return marco
end

-- 1.4.0 (112): el porqué de un control apagado. Un botón apagado no recibe
-- el ratón: con porqué, sí (SetMotionScriptsWhileDisabled), solo para su
-- globo; el clic sigue sin hacer nada. Sin globo propio, el globo lleva su
-- nombre y debajo el porqué.
--   K.PorQueApagado(control, porque | nil) ; K.PorQueDe(control) -> texto | nil
function K.PorQueApagado(c, porque)
	if type(c) ~= "table" then return end
	porque = (type(porque) == "string" and porque ~= "") and porque or nil
	if not porque and not rawget(c, "alfaPorque") then return end
	c.alfaPorque = porque
	if c.SetMotionScriptsWhileDisabled then pcall(c.SetMotionScriptsWhileDisabled, c, porque ~= nil) end
	if porque and not rawget(c, "alfaConInfo") then
		K.ConInfo(c, function(x) return x.Texto and x.Texto:GetText() or nil, nil end)
	end
end
function K.PorQueDe(c)
	local porque = type(c) == "table" and rawget(c, "alfaPorque")
	if not porque then return nil end
	if c.IsEnabled and c:IsEnabled() then return nil end
	return porque
end

---------------------------------------------------------------------------
-- Líneas
---------------------------------------------------------------------------
function K.Linea(padre, color, vertical)
	local t = K.Plano(padre, color or "linea", "ARTWORK", 1)
	if vertical then t:SetWidth(K.Pixel(padre)) else t:SetHeight(K.Pixel(padre)) end
	return t
end

---------------------------------------------------------------------------
-- Botón
---------------------------------------------------------------------------
local TAM = {
	normal = { alto = K.ALTO.boton, pad = 16, rol = "boton", icono = 16, corte = K.CORTE.control },
	grande = { alto = K.ALTO.botonGrande, pad = 20, rol = "botonGrande", icono = 18, corte = K.CORTE.control },
	chico = { alto = K.ALTO.botonChico, pad = 10, rol = "pequeno", icono = 14, corte = K.CORTE.chico },
}

-- tipo -> estilo de caja, color del texto, alfa del velo al pasar el ratón
local ESTILO = {
	primario = { { fondo = "acento", borde = false }, "sobreAcento", 0.14 },
	secundario = { { fondo = "elevado", borde = "lineaFuerte" }, "texto", 0.06 },
	fantasma = { { fondo = false, borde = false }, "textoSuave", 0.06 },
	peligro = { { fondo = "peligroRelleno", alfaFondo = 0.16, borde = "peligroRelleno", alfaBorde = 0.55 }, "peligro", 0.06 },
	acento = { { fondo = "acento", alfaFondo = 0.12, borde = "acento", alfaBorde = 0.5 }, "acento", 0.06 },
}

-- Clásico WoW: el botón rojo del juego (UIPanelButtonTemplate: la izquierda
-- y la derecha de 12 y el centro de UI-Panel-Button-*, con su brillo al pasar
-- el ratón) y el texto en oro (GameFontNormal), blanco bajo el ratón.
local ROJO = {
	arriba = "Interface\\Buttons\\UI-Panel-Button-Up", abajo = "Interface\\Buttons\\UI-Panel-Button-Down",
	apagado = "Interface\\Buttons\\UI-Panel-Button-Disabled", brillo = "Interface\\Buttons\\UI-Panel-Button-Highlight",
}
local function botonRojo(b, on)
	if not on then
		if b.rojo then for i = 1, 3 do b.rojo[i]:Hide() end b.rojo.brillo:Hide() end
		return
	end
	if not b.rojo then
		local r = {}
		for i, c in ipairs({ { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }) do
			local t = b:CreateTexture(nil, "BACKGROUND", nil, -6)
			t:SetTexCoord(c[1], c[2], 0, 0.6875)
			r[i] = t
		end
		r[1]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0); r[1]:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0); r[1]:SetWidth(12)
		r[3]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0); r[3]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0); r[3]:SetWidth(12)
		r[2]:SetPoint("TOPLEFT", r[1], "TOPRIGHT", 0, 0); r[2]:SetPoint("BOTTOMRIGHT", r[3], "BOTTOMLEFT", 0, 0)
		r.brillo = b:CreateTexture(nil, "HIGHLIGHT")
		r.brillo:SetTexture(ROJO.brillo)
		r.brillo:SetTexCoord(0, 0.625, 0, 0.6875)
		r.brillo:SetBlendMode("ADD")
		r.brillo:SetAllPoints(b)
		b.rojo = r
	end
	local activo = b:IsEnabled()
	local archivo = not activo and ROJO.apagado or (b.alfaAbajo and ROJO.abajo or ROJO.arriba)
	for i = 1, 3 do
		b.rojo[i]:SetTexture(archivo)
		b.rojo[i]:Show()
	end
	b.rojo.brillo:SetShown(activo and true or false)
end

-- 1.3.6: la caja de cada tipo de botón (y la del secundario bajo el ratón)
-- se arma una vez aquí, no en cada pintado. Caja:Estilo solo las lee.
local CAJA_BOTON, CAJA_SOBRE = {}, {}
for tipo, e in pairs(ESTILO) do
	local caja = {}
	for k, v in pairs(e[1]) do caja[k] = v end
	if caja.fondo == nil then caja.fondo = false end
	if caja.borde == nil then caja.borde = false end
	CAJA_BOTON[tipo] = caja
	local sobre = {}
	for k, v in pairs(caja) do sobre[k] = v end
	if tipo == "secundario" then sobre.borde = "textoTenue" end
	CAJA_SOBRE[tipo] = sobre
end
local CAJA_VACIA = { fondo = false, borde = false }

local function pintarBoton(b)
	if K.Clasico() then
		local fantasma = b.alfaTipo == "fantasma"
		b.caja:Estilo(CAJA_VACIA)
		botonRojo(b, not fantasma)
		local color = b.alfaTipo == "peligro" and "peligro" or ((b.alfaSobre or b.alfaMarcado) and "texto" or "titulo")
		if not b:IsEnabled() then color = "textoTenue" end
		K.ColorTexto(b.Texto, color)
		if b.Icono then K.SetIcono(b.Icono, b.alfaIcono, color) end
		b.velo:Hide()
		return
	end
	botonRojo(b, false)
	local e = ESTILO[b.alfaTipo] or ESTILO.secundario
	-- 1.3.6: tablas fijas. Un tipo desconocido se pinta como secundario, pero
	-- sin el borde del ratón encima (como antes: esa regla era solo del secundario).
	local tipo = ESTILO[b.alfaTipo] and b.alfaTipo
	b.caja:Estilo(tipo and (b.alfaSobre and b:IsEnabled() and CAJA_SOBRE[tipo] or CAJA_BOTON[tipo]) or CAJA_BOTON.secundario)
	local color = e[2]
	if b.alfaTipo == "fantasma" and b.alfaSobre then color = "texto" end
	K.ColorTexto(b.Texto, color)
	if b.Icono then K.SetIcono(b.Icono, b.alfaIcono, color) end
	b.velo:RGBA(1, 1, 1, e[3])
	b.velo:SetShown(b.alfaSobre and b:IsEnabled() and true or false)
end

local function medirBoton(b)
	local t = TAM[b.alfaTam] or TAM.normal
	local w = K.AnchoTexto(b.Texto)
	local icono = b.alfaIcono and (t.icono + (w > 0 and 6 or 0)) or 0
	return max(b.alfaIcono and w == 0 and t.alto or 56, t.pad * 2 + icono + w)
end

local function acomodarBoton(b)
	local t = TAM[b.alfaTam] or TAM.normal
	b:SetHeight(t.alto)
	if not b.alfaAncho then b:SetWidth(medirBoton(b)) end
	local w = K.AnchoTexto(b.Texto)
	local icono = b.alfaIcono and (t.icono + (w > 0 and 6 or 0)) or 0
	local x = -(icono + w) / 2
	local dy = b.alfaAbajo and -1 or 0
	if b.Icono then
		b.Icono:SetShown(b.alfaIcono ~= nil)
		b.Icono:SetSize(t.icono, t.icono)
		b.Icono:ClearAllPoints()
		b.Icono:SetPoint("LEFT", b, "CENTER", floor(x + 0.5), dy)
	end
	b.Texto:ClearAllPoints()
	b.Texto:SetPoint("LEFT", b, "CENTER", floor(x + icono + 0.5), dy)
end

function K.Boton(padre, texto, alClic, opts)
	N.Respiro(true) -- (1.7.2: entre pieza y pieza, una página larga sigue en el otro cuadro)
	opts = opts or {}
	local b = CreateFrame("Button", nil, padre)
	b:RegisterForClicks("LeftButtonUp")
	b.alfaTipo, b.alfaTam, b.alfaIcono, b.alfaAncho = opts.tipo or "secundario", opts.tam or "normal", opts.icono, opts.ancho
	local t = TAM[b.alfaTam] or TAM.normal
	b.caja = K.Caja(b, { corte = t.corte })
	b.velo = K.Velo(b, t.corte)
	b.Texto = K.Texto(b, t.rol, "texto")
	if opts.icono or opts.conIcono then b.Icono = K.Icono(b, opts.icono or "ic-mas", t.icono) end
	K.Escribir(b.Texto, texto or "")
	b.alClic = alClic
	b.alfaBoton, b.alfaUso = true, opts.uso -- (1.7.0, E5: N.Uso cuenta sus clics en las páginas vigiladas)
	b:SetScript("OnClick", function(self, boton)
		if N.Uso then N.Intentar("uso.clic", N.Uso.Clic, self) end
		if self.alClic then K.Llamar(self.alClic, self, boton) end
	end)
	b:SetScript("OnEnter", function(self) self.alfaSobre = true pintarBoton(self) end)
	b:SetScript("OnLeave", function(self) self.alfaSobre = nil pintarBoton(self) end)
	b:SetScript("OnMouseDown", function(self)
		if not self:IsEnabled() then return end
		self.alfaAbajo = true
		acomodarBoton(self)
		if self.rojo then botonRojo(self, K.Clasico() and self.alfaTipo ~= "fantasma") end
	end)
	b:SetScript("OnMouseUp", function(self)
		self.alfaAbajo = nil
		acomodarBoton(self)
		if self.rojo then botonRojo(self, K.Clasico() and self.alfaTipo ~= "fantasma") end
	end)
	if opts.ancho then b:SetWidth(opts.ancho) end
	if opts.ayuda then K.ConInfo(b, opts.ayudaTitulo, opts.ayuda) end
	-- 1.4.0 (58): opts.tecla = la acción de Bindings.xml: su tecla sale en el globo.
	if opts.tecla then
		b.alfaTecla = opts.tecla
		if not opts.ayuda then K.ConInfo(b, function(x) return x.Texto:GetText(), nil end) end
	end

	function b:SetTexto(s)
		K.Escribir(self.Texto, s or "")
		acomodarBoton(self)
	end
	function b:SetTipo(tipo) self.alfaTipo = tipo pintarBoton(self) end
	function b:SetIcono(nombre)
		self.alfaIcono = nombre
		if nombre and not self.Icono then self.Icono = K.Icono(self, nombre, t.icono) end
		pintarBoton(self)
		acomodarBoton(self)
	end
	-- 1.4.0 (112): apagado con su porqué: el globo lo dice al pasar el ratón
	-- («Ya viste todo», «Necesitas una hermandad»...). Sin porqué, como antes.
	function b:SetActivo(on, porque)
		if on == false then self:Disable() else self:Enable() end
		self:SetAlpha(on == false and 0.45 or 1)
		K.PorQueApagado(self, on == false and porque or nil)
		pintarBoton(self)
	end
	function b:AnchoNatural() return medirBoton(self) end
	function b:SetAncho(w) self.alfaAncho = w if w then self:SetWidth(w) end acomodarBoton(self) end

	-- (1.3.8 revisión) Al repintar (cambio de estilo), el de dos renglones
	-- (K.BotonQueQuepa, Bloques.lua) no vuelve a uno solo.
	K.Pintar(b, function(x)
		pintarBoton(x)
		acomodarBoton(x)
		if x.alfaDosLineas and K.BotonDosLineas then K.BotonDosLineas(x) end
	end)
	return b
end

---------------------------------------------------------------------------
-- Atajo: la tecla (o el botón del mando) de una acción del juego. Clic y
-- pulsa una tecla (Esc cancela); clic derecho la quita. Una tecla que ya usa
-- otra acción pide un segundo clic. 1.5.0: la captura y el guardado son de
-- Alfa (K.Teclas, abajo), con las teclas del propio juego: SetBinding y
-- SaveBindings, nunca en combate.
--   K.Atajo(padre, { accion = "CLICK AlfaPescaBoton:LeftButton", ancho = 160 })
---------------------------------------------------------------------------
local atajos = setmetatable({}, { __mode = "k" })

local function textoDeTecla(k)
	if type(k) ~= "string" or k == "" then return nil end
	if GetBindingText then
		local ok, t = pcall(GetBindingText, k)
		if ok and type(t) == "string" and t ~= "" then return t end
	end
	return k
end

-- 1.5.0: las teclas de una acción, de Alfa (antes, el servicio del motor).
--   Te.Texto(accion) -> «Ctrl + N» | nil       la tecla que tiene, en palabras
--   Te.Teclas(accion) -> { "CTRL-N", ... }     todas las suyas
--   Te.QuienUsa(accion, tecla) -> nil | { kind = "binding" | "gamepad" | "addon", name, action }
--   Te.Conflicto(tecla, quien) -> texto        quién la tiene y qué pasa con otro clic
--   Te.Poner(accion, tecla) -> bool            la pone (quita las suyas del mismo tipo) y guarda
--   Te.Quitar(accion) -> bool                  quita las suyas (del teclado o del mando) y guarda
--   Te.Capturar(alTomar) -> bool               espera una tecla: alTomar(tecla | nil = cancelada)
--   Te.Parar(), Te.Capturando()
local Te = {}
K.Teclas = Te

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- Los modificadores, en el orden en que el juego los escribe («ALT-CTRL-SHIFT-N»).
local MODIFICADORES = {
	{ "ALT-", "IsAltKeyDown", "ALT_KEY_TEXT", "Alt" },
	{ "CTRL-", "IsControlKeyDown", "CTRL_KEY_TEXT", "Ctrl" },
	{ "SHIFT-", "IsShiftKeyDown", "SHIFT_KEY_TEXT", "Mayús" },
}
-- Lo que se pulsa solo y no es una tecla para guardar: los modificadores
-- sueltos y los dos botones del ratón.
local SUELTAS = {
	LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true,
	RMETA = true, SHIFT = true, CTRL = true, ALT = true, META = true, UNKNOWN = true, BUTTON1 = true, BUTTON2 = true,
}

-- «SHIFT-PAD1» -> «PAD1», y la lista de sus modificadores.
local function partes(tecla)
	local mods, resto, seguir = {}, tecla, true
	while seguir do
		seguir = false
		for _, m in ipairs(MODIFICADORES) do
			if resto:sub(1, #m[1]) == m[1] and #resto > #m[1] then
				mods[#mods + 1] = m
				resto, seguir = resto:sub(#m[1] + 1), true
			end
		end
	end
	return resto, mods
end
local function esDelMando(tecla) return type(tecla) == "string" and (partes(tecla)):sub(1, 3) == "PAD" end

function Te.Nombre(tecla)
	if type(tecla) ~= "string" or tecla == "" then return nil end
	local base, mods = partes(tecla)
	local out = {}
	for i, m in ipairs(mods) do
		local g = rawget(_G, m[3])
		out[i] = type(g) == "string" and g ~= "" and g or m[4]
	end
	out[#out + 1] = textoDeTecla(base) or base
	return table.concat(out, " + ")
end

-- El contexto de teclas del juego de una acción (si el cliente los tiene).
local function contexto(accion)
	local KB = rawget(_G, "C_KeyBindings")
	if not (KB and KB.GetBindingContextForAction) then return nil end
	local ok, c = pcall(KB.GetBindingContextForAction, accion)
	return ok and type(c) == "number" and c or nil
end
local function accionEn(tecla, conAddons, ctx)
	if type(GetBindingAction) ~= "function" then return "" end
	local ok, a
	if ctx then ok, a = pcall(GetBindingAction, tecla, conAddons, ctx) else ok, a = pcall(GetBindingAction, tecla, conAddons) end
	return ok and type(a) == "string" and a or ""
end
local function poner(tecla, accion, ctx)
	if type(SetBinding) ~= "function" then return false end
	local ok, r
	if ctx then ok, r = pcall(SetBinding, tecla, accion, ctx) else ok, r = pcall(SetBinding, tecla, accion) end
	return ok and r ~= false
end
local function guardar()
	if type(SaveBindings) ~= "function" then return end
	local ok, juego = pcall(GetCurrentBindingSet)
	pcall(SaveBindings, ok and juego or 1)
end

function Te.Teclas(accion)
	local out = {}
	if type(GetBindingKey) ~= "function" or type(accion) ~= "string" then return out end
	local ctx = contexto(accion)
	local ok, lista = pcall(function()
		if ctx then return { GetBindingKey(accion, nil, ctx) } end
		return { GetBindingKey(accion) }
	end)
	if not ok then return out end
	for _, t in ipairs(lista) do
		if type(t) == "string" and t ~= "" then out[#out + 1] = t end
	end
	return out
end

-- Las del tipo que usas ahora (mando o teclado); si no hay, las del otro.
local function lasQueSeVen(accion)
	local mando = N.MandoActivo and N.MandoActivo() and true or false
	local mias, otras = {}, {}
	for _, t in ipairs(Te.Teclas(accion)) do
		if esDelMando(t) == mando then mias[#mias + 1] = t else otras[#otras + 1] = t end
	end
	return #mias > 0 and mias or otras
end

function Te.Texto(accion) return Te.Nombre(lasQueSeVen(accion)[1]) end

local function nombreDeAccion(accion)
	local n = rawget(_G, "BINDING_NAME_" .. tostring(accion))
	if type(n) == "string" and n ~= "" then return n end
	return accion
end

function Te.QuienUsa(accion, tecla)
	local guardada = accionEn(tecla, false)
	local viva = accionEn(tecla, true)
	-- Un addon que puso la suya encima (la que vale al jugar).
	if viva ~= "" and viva ~= guardada and viva ~= accion then
		return { kind = "addon", name = L["otro addon"], action = viva }
	end
	-- La interfaz de mando del juego, mientras está prendida.
	local E, KB = rawget(_G, "Enum"), rawget(_G, "C_KeyBindings")
	local ctx = E and E.BindingContext and E.BindingContext.GamepadModeInGameCore
	if type(ctx) == "number" and KB and KB.IsBindingContextActive then
		local ok, activo = pcall(KB.IsBindingContextActive, ctx)
		local suya = ok and activo == true and accionEn(tecla, false, ctx) or ""
		if suya ~= "" and suya ~= guardada and suya ~= accion then
			return { kind = "gamepad", name = nombreDeAccion(suya), action = suya }
		end
	end
	if guardada ~= "" and guardada ~= accion then
		return { kind = "binding", name = nombreDeAccion(guardada), action = guardada }
	end
	return nil
end

function Te.Conflicto(tecla, quien)
	local otraVez = L["Haz clic otra vez para ponerla de todos modos."]
	if type(quien) ~= "table" then return otraVez end
	if quien.kind == "gamepad" then return string.format(L["La usa el mando del juego: %s."], Te.Nombre(tecla) or tecla) .. " " .. otraVez end
	if quien.kind == "addon" then return string.format(L["La usa %s: %s."], quien.name, Te.Nombre(tecla) or tecla) .. " " .. otraVez end
	return string.format(L["La usa «%s»."], quien.name) .. " " .. otraVez
end

function Te.Poner(accion, tecla)
	if enCombate() or type(tecla) ~= "string" then return false end
	local ctx = contexto(accion)
	local mando, quitadas = esDelMando(tecla), {}
	for _, vieja in ipairs(Te.Teclas(accion)) do
		if vieja ~= tecla and esDelMando(vieja) == mando then
			poner(vieja, nil, ctx)
			quitadas[#quitadas + 1] = vieja
		end
	end
	if not poner(tecla, accion, ctx) then
		for _, vieja in ipairs(quitadas) do poner(vieja, accion, ctx) end
		return false
	end
	guardar()
	return true
end

function Te.Quitar(accion)
	if enCombate() then return false end
	local ctx = contexto(accion)
	for _, t in ipairs(lasQueSeVen(accion)) do poner(t, nil, ctx) end
	guardar()
	return true
end

-- La espera de una tecla: un marco a pantalla completa que lee el teclado
-- (y los botones del mando), nunca el ratón; se va solo a los 20 s, con Esc
-- o al entrar en combate.
local ESPERA_MAX = 20
local espera -- { alTomar, desde }
local captura
local function modificadores()
	local s = ""
	for _, m in ipairs(MODIFICADORES) do
		local f = rawget(_G, m[2])
		if type(f) == "function" then
			local ok, abajo = pcall(f)
			if ok and abajo == true then s = s .. m[1] end
		end
	end
	return s
end
function Te.Capturando() return captura ~= nil and captura:IsShown() and espera ~= nil end
function Te.Parar(tecla)
	local e = espera
	espera = nil
	if captura then
		if captura.EnableKeyboard then pcall(captura.EnableKeyboard, captura, false) end
		if captura.EnableGamePadButton then pcall(captura.EnableGamePadButton, captura, false) end
		captura:Hide()
	end
	if e and e.alTomar then e.alTomar(tecla) end
end
local function tomar(base)
	if not espera or type(base) ~= "string" or SUELTAS[base] then return end
	local mods = modificadores()
	if base == "ESCAPE" and mods == "" then Te.Parar(nil) return end
	Te.Parar(mods .. base)
end
function Te.Capturar(alTomar)
	if enCombate() then return false end
	if not captura then
		captura = CreateFrame("Frame", "AlfaTeclaEspera", UIParent)
		captura:SetAllPoints(UIParent)
		captura:SetFrameStrata("FULLSCREEN_DIALOG")
		captura:SetScript("OnKeyDown", function(_, tecla) tomar(tecla) end)
		pcall(captura.SetScript, captura, "OnGamePadButtonDown", function(_, boton) tomar(boton) end)
		captura:SetScript("OnUpdate", function()
			if espera and ((GetTime and GetTime() or 0) - espera.desde >= ESPERA_MAX or enCombate()) then Te.Parar(nil) end
		end)
		captura:EnableMouse(false)
		if K.SinRaton then K.SinRaton(captura, "AlfaTeclaEspera") end
		captura:Hide()
	end
	if espera then Te.Parar(nil) end
	espera = { alTomar = alTomar, desde = GetTime and GetTime() or 0 }
	captura:Show()
	if captura.EnableKeyboard then pcall(captura.EnableKeyboard, captura, true) end
	if captura.EnableGamePadButton then pcall(captura.EnableGamePadButton, captura, true) end
	if captura.SetPropagateKeyboardInput then pcall(captura.SetPropagateKeyboardInput, captura, false) end
	return true
end
if N.Evento then N.Evento("PLAYER_REGEN_DISABLED", function() if espera then Te.Parar(nil) end end) end

-- 1.4.9 (U14): quién usa ya una tecla, en palabras cortas (para el botón).
-- quien = lo que da Te.QuienUsa: { kind = "binding" | "gamepad" | "addon", name, action }
local function cortoLetras(s, n)
	if type(s) ~= "string" then return nil end
	local out, i, letras = {}, 1, 0
	while i <= #s do
		local b = s:byte(i)
		local largo = b < 0x80 and 1 or b < 0xE0 and 2 or b < 0xF0 and 3 or 4
		if letras >= n then return table.concat(out) .. "\226\128\166" end
		out[#out + 1] = s:sub(i, i + largo - 1)
		letras, i = letras + 1, i + largo
	end
	return s
end
function K.TextoTeclaOcupada(quien)
	if type(quien) ~= "table" then return L["Ya se usa: clic otra vez"] end
	if quien.kind == "gamepad" then return L["Ya la usa el mando: clic otra vez"] end
	local nombre = type(quien.name) == "string" and quien.name ~= "" and quien.name or quien.action
	if type(nombre) ~= "string" or nombre == "" then return L["Ya se usa: clic otra vez"] end
	return string.format(L["Ya la usa «%s»: clic otra vez"], cortoLetras(nombre, 22))
end

function K.Atajo(padre, opts)
	opts = opts or {}
	local b = K.Boton(padre, "", nil, { tipo = "secundario", ancho = opts.ancho or 160 })
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.alfaAccion = opts.accion
	function b:Leer()
		local texto, color
		if self.alfaEsperando then
			texto, color = L["Pulsa una tecla…"], "acento"
		elseif self.alfaArmada then
			-- 1.4.9 (U14): dice quién la usa («Ya la usa «Saltar»: clic otra vez»).
			texto, color = K.TextoTeclaOcupada(self.alfaQuien), "peligro"
		elseif self.alfaDice then
			texto, color = self.alfaDice, "aviso"
		else
			local k = Te.Texto(self.alfaAccion)
			texto, color = k or L["Sin tecla"], k and "texto" or "textoTenue"
		end
		self:SetTexto(texto)
		K.ColorTexto(self.Texto, color)
		self:SetAncho(max(opts.ancho or 160, self:AnchoNatural()))
	end
	b.alClic = function(self, boton)
		if enCombate() then return end
		if boton == "RightButton" then
			if Te.Capturando() then Te.Parar(nil) return end
			self.alfaArmada, self.alfaDice = nil, nil
			Te.Quitar(self.alfaAccion)
			self:Leer()
			return
		end
		if self.alfaArmada then
			local k = self.alfaArmada
			self.alfaArmada = nil
			if not Te.Poner(self.alfaAccion, k) then self.alfaDice = L["El juego no aceptó esa tecla."] end
			self:Leer()
			return
		end
		self.alfaEsperando, self.alfaDice = true, nil
		self:Leer()
		Te.Capturar(function(k)
			self.alfaEsperando, self.alfaDice = nil, nil
			if k then
				local quien = Te.QuienUsa(self.alfaAccion, k)
				if quien then
					self.alfaArmada = k
					self.alfaQuien = quien
					K.Despues(5, function() if self.alfaArmada == k then self.alfaArmada = nil self:Leer() end end)
				elseif not Te.Poner(self.alfaAccion, k) then
					self.alfaDice = L["El juego no aceptó esa tecla."]
				end
			end
			self:Leer()
		end)
	end
	K.ConInfo(b, function(self)
		if self.alfaArmada and self.alfaQuien then
			return L["Esa tecla ya tiene dueño"], Te.Conflicto(self.alfaArmada, self.alfaQuien)
		end
		return opts.titulo, L["Haz clic y pulsa la tecla que quieras (Esc cancela). Clic derecho la quita."]
	end)
	-- Abre la espera de tecla como si se hubiera hecho clic (para un botón "Elegir mi tecla").
	function b:Capturar() self.alClic(self, "LeftButton") end
	atajos[b] = true
	b:Leer()
	return b
end

if N.Evento then
	N.Evento("UPDATE_BINDINGS", function()
		for b in pairs(atajos) do if not b.alfaEsperando then K.Llamar(b.Leer, b) end end
	end)
end

---------------------------------------------------------------------------
-- Botón de ícono
---------------------------------------------------------------------------
local function pintarBotonIcono(b)
	local sec = b.alfaTipo == "secundario"
	b.caja:Estilo({ fondo = sec and "elevado" or false, borde = sec and (b.alfaSobre and "textoTenue" or "lineaFuerte") or false })
	local color = b.alfaColor or ((b.alfaSobre or b.alfaActivo) and "texto" or "textoSuave")
	if b.alfaActivo and not b.alfaColor then color = "acento" end
	K.SetIcono(b.Icono, b.alfaIcono, color)
	b.velo:SetShown(b.alfaSobre and b:IsEnabled() and true or false)
end

function K.BotonIcono(padre, icono, alClic, opts)
	N.Respiro(true) -- (1.7.2: entre pieza y pieza, una página larga sigue en el otro cuadro)
	opts = opts or {}
	local tam = opts.tam or 28
	local b = CreateFrame("Button", nil, padre)
	b:SetSize(tam, tam)
	b:RegisterForClicks("LeftButtonUp")
	b.alfaIcono, b.alfaTipo, b.alfaColor = icono, opts.tipo or "fantasma", opts.color
	b.caja = K.Caja(b, { corte = K.CORTE.chico })
	b.velo = K.Velo(b, K.CORTE.chico, 0.07)
	b.Icono = K.Icono(b, icono, opts.icono or floor(tam * 0.57 + 0.5))
	b.Icono:SetPoint("CENTER")
	b.alClic = alClic
	b.alfaBoton, b.alfaUso = true, opts.uso -- (1.7.0, E5)
	b:SetScript("OnClick", function(self, boton)
		if N.Uso then N.Intentar("uso.clic", N.Uso.Clic, self) end
		if self.alClic then K.Llamar(self.alClic, self, boton) end
	end)
	b:SetScript("OnEnter", function(self) self.alfaSobre = true pintarBotonIcono(self) end)
	b:SetScript("OnLeave", function(self) self.alfaSobre = nil pintarBotonIcono(self) end)
	if opts.ayuda then K.ConInfo(b, opts.ayuda, opts.ayudaTexto) end
	if opts.tecla then b.alfaTecla = opts.tecla end -- 1.4.0 (58)
	function b:SetIcono(nombre) self.alfaIcono = nombre pintarBotonIcono(self) end
	function b:SetMarcado(on) self.alfaActivo = on and true or nil pintarBotonIcono(self) end
	-- 1.4.9 (U23): por chico que se vea, la zona de clic mide al menos
	-- K.ZONA_CLIC (24 px) por lado: se agranda hacia afuera sin mover el dibujo.
	-- Se rehace si alguien cambia su tamaño (SetSize / SetWidth / SetHeight).
	b:SetScript("OnSizeChanged", K.ZonaClic)
	K.ZonaClic(b)
	K.Pintar(b, pintarBotonIcono)
	return b
end

K.ZONA_CLIC = 24
-- La zona de clic de un botón chico: al menos K.ZONA_CLIC por lado. -> extra x, y
function K.ZonaClic(b, w, h)
	if not (b and b.SetHitRectInsets) then return 0, 0 end
	w, h = K.num(w or b:GetWidth(), 0), K.num(h or b:GetHeight(), 0)
	local ex = max(0, floor((K.ZONA_CLIC - w) / 2 + 0.5))
	local ey = max(0, floor((K.ZONA_CLIC - h) / 2 + 0.5))
	b:SetHitRectInsets(-ex, -ex, -ey, -ey)
	b.alfaZonaClic = (ex > 0 or ey > 0) and { ex, ey } or nil
	return ex, ey
end

---------------------------------------------------------------------------
-- Insignia
---------------------------------------------------------------------------
-- Su ancho sale de su texto. El texto queda sin tope (1.2.9): con otra letra
-- (otro estilo, o la letra que el juego aún no termina de cargar al medir)
-- no se corta en «Hec…»; al repintar se vuelve a medir con la letra nueva.
local function medirInsignia(c)
	local w = K.Ajustar(c.Texto) + (c.alfaIcono and 31 or 16)
	c.Texto:SetWidth(0)
	c:SetWidth(w)
	return w
end

local function pintarInsignia(c)
	local relleno, texto = K.Tono(c.alfaTono)
	c.caja:Estilo({ fondo = relleno, alfaFondo = c.alfaLleno and 1 or 0.16, borde = relleno, alfaBorde = c.alfaLleno and 1 or 0.45 })
	local color = c.alfaLleno and "sobreAcento" or texto
	K.ColorTexto(c.Texto, color)
	if c.Icono then K.SetIcono(c.Icono, c.alfaIcono, color) end
	if (c.Texto:GetText() or "") ~= "" then
		K.Fuente(c.Texto)
		medirInsignia(c)
	end
end

function K.Insignia(padre, texto, tono, opts)
	opts = opts or {}
	local c = CreateFrame("Frame", nil, padre)
	c:SetHeight(K.ALTO.insignia)
	c.caja = K.Caja(c, { corte = K.CORTE.chico })
	c.Texto = K.Texto(c, "insignia", "texto")
	c.Texto:SetPoint("LEFT", c, "LEFT", 8, 0)
	c.alfaLleno = opts.lleno
	function c:Set(s, t, icono)
		self.alfaTono, self.alfaIcono = t or self.alfaTono or "neutro", icono
		if icono and not self.Icono then
			self.Icono = K.Icono(self, icono, 12)
			self.Icono:SetPoint("LEFT", self, "LEFT", 7, 0)
		end
		if self.Icono then self.Icono:SetShown(icono ~= nil) end
		K.Escribir(self.Texto, s or "")
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("LEFT", self, "LEFT", icono and 23 or 8, 0)
		local w = medirInsignia(self)
		pintarInsignia(self)
		self:SetShown(s ~= nil and s ~= "")
		return w
	end
	K.Pintar(c, pintarInsignia)
	c:Set(texto, tono, opts.icono)
	return c
end

---------------------------------------------------------------------------
-- Interruptor
---------------------------------------------------------------------------
local function pintarInterruptor(s)
	local on = s.alfaValor
	s.pSobre, s.pGen = s.alfaSobre and true or false, K.genPintado -- 1.3.6: lo que se pintó (SetValor)
	s.caja:Estilo({ fondo = on and "acento" or "hundido", borde = on and false or (s.alfaSobre and "textoTenue" or "lineaFuerte") })
	s.Perilla:SetVertexColor(K.Color(on and "sobreAcento" or "textoSuave"))
	s.Perilla:ClearAllPoints()
	if on then s.Perilla:SetPoint("RIGHT", s, "RIGHT", -3, 0) else s.Perilla:SetPoint("LEFT", s, "LEFT", 3, 0) end
end

-- Un control lee su valor de su `get` propio, si no de su `clave`; guarda con
-- su `set` propio, si no en su `clave`. Sin ninguno, solo su valor y alCambiar.
local function leerControl(c)
	if c.alfaGet then
		local ok, v = pcall(c.alfaGet)
		if ok then return true, v end
		N.Error(v)
		return false
	end
	if c.alfaClave then return true, leerAjuste(c.alfaClave) end
	return false
end

local function guardarControl(c, v)
	if c.alfaSet then K.Llamar(c.alfaSet, v, c)
	elseif c.alfaClave then guardarAjuste(c.alfaClave, v) end
end

-- Apagar o encender un control que no es un botón (se atenúa y no responde).
local function activoDe(c, on)
	c.alfaApagado = on == false or nil
	c:SetAlpha(on == false and 0.45 or 1)
end

-- opts = { valor, clave ("id.clave"), get = fn() -> valor, set = fn(valor), alCambiar = fn(valor), ayuda }
-- 1.4.9 (U19): clic derecho en un interruptor con clave = vuelve a su valor
-- de fábrica, con «Deshacer» (N.ConDeshacer, Seguro.lua). -> true si cambió
function K.InterruptorDeFabrica(s)
	local clave = s and s.alfaClave
	if type(clave) ~= "string" or not (N.AjusteDeFabrica and N.PonerAjuste) then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	local fab = N.AjusteDeFabrica(clave)
	if type(fab) ~= "boolean" then return false end
	if (s.alfaValor and true or false) == fab then
		if K.Aviso then K.Aviso({ titulo = L["Ya está como venía"], texto = L["Este interruptor ya tiene su valor de fábrica."], icono = "ic-info", pedido = true, duracion = 4 }) end
		return false
	end
	local function poner()
		guardarAjuste(clave, fab)
		s:SetValor(fab)
		if s.alCambiar then K.Llamar(s.alCambiar, fab, s) end
	end
	if N.ConDeshacer then
		N.ConDeshacer({ titulo = L["Como venía de fábrica"], icono = "ic-ajustes",
			texto = fab and L["Lo dejé prendido, como venía."] or L["Lo dejé apagado, como venía."] }, poner)
	else
		poner()
	end
	return true
end

function K.Interruptor(padre, opts)
	N.Respiro(true) -- (1.7.2: entre pieza y pieza, una página larga sigue en el otro cuadro)
	opts = opts or {}
	local s = CreateFrame("Button", nil, padre)
	s:SetSize(36, K.ALTO.interruptor)
	s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	s.caja = K.Caja(s, { corte = K.CORTE.chico })
	s.Perilla = s:CreateTexture(nil, "ARTWORK")
	s.Perilla:SetTexture(K.Ruta("knob"))
	s.Perilla:SetSize(14, 14)
	s.alCambiar = opts.alCambiar
	s.alfaGet, s.alfaSet = opts.get, opts.set
	-- 1.3.6: el mismo valor, con el mismo ratón encima y sin repintado de por
	-- medio, ya está pintado (FilaAjuste:Refrescar lo vuelve a leer seguido).
	function s:SetValor(v)
		v = v and true or false
		if v == self.alfaValor and self.pSobre == (self.alfaSobre and true or false) and self.pGen == K.genPintado then return end
		self.alfaValor = v
		pintarInterruptor(self)
	end
	function s:Valor() return self.alfaValor end
	function s:Leer()
		local ok, v = leerControl(self)
		if ok then self:SetValor(v) end
	end
	function s:SetActivo(on)
		if on == false then self:Disable() else self:Enable() end
		self:SetAlpha(on == false and 0.45 or 1)
	end
	s:SetScript("OnClick", function(self, boton)
		-- 1.4.9 (U19): el derecho, a como venía (solo con clave y fuera de combate)
		if boton == "RightButton" then K.InterruptorDeFabrica(self) return end
		local v = not self.alfaValor
		self:SetValor(v)
		guardarControl(self, v)
		if self.alCambiar then K.Llamar(self.alCambiar, v, self) end
	end)
	s:SetScript("OnEnter", function(self) self.alfaSobre = true pintarInterruptor(self) end)
	s:SetScript("OnLeave", function(self) self.alfaSobre = nil pintarInterruptor(self) end)
	ligar(s, opts.clave)
	if opts.ayuda then K.ConInfo(s, nil, opts.ayuda) end
	s.alfaValor = opts.valor and true or false
	local ok, v = leerControl(s)
	if ok then s.alfaValor = v and true or false end
	K.Pintar(s, pintarInterruptor)
	return s
end

---------------------------------------------------------------------------
-- Deslizador
---------------------------------------------------------------------------
local function redondear(v, paso, a)
	if not paso or paso <= 0 then return v end
	return a + floor((v - a) / paso + 0.5) * paso
end

local function rellenoDeslizador(d)
	local a, b = d.alfaMin, d.alfaMax
	local w = K.num(d.Barra:GetWidth(), 0)
	local frac = b > a and (d.alfaValor - a) / (b - a) or 0
	frac = max(0, min(1, frac))
	d.Relleno:SetWidth(max(0.01, w * frac))
	d.Cifra:SetText(d.alfaFormato and d.alfaFormato(d.alfaValor) or tostring(d.alfaValor))
end

-- opts = { min, max, paso, valor, formato = fn(v) -> texto, clave, get, set, alCambiar = fn(v), ancho }
function K.Deslizador(padre, opts)
	N.Respiro(true) -- (1.7.2: entre pieza y pieza, una página larga sigue en el otro cuadro)
	opts = opts or {}
	local d = CreateFrame("Frame", nil, padre)
	d:SetSize(opts.ancho or 200, K.ALTO.control)
	d.alfaMin, d.alfaMax, d.alfaPaso = opts.min or 0, opts.max or 1, opts.paso or 0.05
	d.alfaFormato, d.alCambiar = opts.formato, opts.alCambiar
	d.alfaGet, d.alfaSet = opts.get, opts.set
	d.Cifra = K.Texto(d, "numero", "texto")
	d.Cifra:SetJustifyH("RIGHT")
	d.Cifra:SetPoint("RIGHT", d, "RIGHT", 0, 0)
	-- 1.5.0 (paridad con la 1.4.6, con letras de verdad): la cifra tan ancha como su valor
	-- más largo («Solo si falta», «5 % de nivel», «4 espacios» no cabían en 52).
	local anchoCifra = 52
	if d.alfaFormato and d.alfaMax > d.alfaMin then
		local pasos = min(20, floor((d.alfaMax - d.alfaMin) / (d.alfaPaso > 0 and d.alfaPaso or (d.alfaMax - d.alfaMin)) + 0.5))
		for i = 0, max(1, pasos) do
			local v = redondear(d.alfaMin + (d.alfaMax - d.alfaMin) * i / max(1, pasos), d.alfaPaso, d.alfaMin)
			local ok, t = pcall(d.alfaFormato, v)
			if ok and t then
				d.Cifra:SetText(t)
				local w = d.Cifra.GetUnboundedStringWidth and K.AlDia(d.Cifra):GetUnboundedStringWidth() or K.AlDia(d.Cifra):GetStringWidth()
				if w and w + 2 > anchoCifra then anchoCifra = ceil(w + 2) end
			end
		end
		d.Cifra:SetText("")
	end
	d.Cifra:SetWidth(anchoCifra)
	local s = CreateFrame("Slider", nil, d)
	d.Barra = s
	s:SetOrientation("HORIZONTAL")
	s:SetHeight(16)
	s:SetPoint("LEFT", d, "LEFT", 0, 0)
	s:SetPoint("RIGHT", d.Cifra, "LEFT", -12, 0)
	s:SetMinMaxValues(d.alfaMin, d.alfaMax)
	s:SetValueStep(d.alfaPaso)
	s:SetObeyStepOnDrag(true)
	s:SetHitRectInsets(-4, -4, -8, -8)
	s:SetThumbTexture(K.Ruta("knob"))
	local pulgar = s.GetThumbTexture and s:GetThumbTexture()
	if pulgar then
		pulgar:SetSize(14, 14)
		K.Pintar(pulgar, function(t) t:SetVertexColor(K.Color("acento")) end)
	end
	d.Pista = K.Plano(s, "elevado", "BACKGROUND", 0)
	d.Pista:SetHeight(4)
	d.Pista:SetPoint("LEFT", s, "LEFT", 0, 0)
	d.Pista:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	d.Relleno = K.Plano(s, "acento", "BACKGROUND", 1)
	d.Relleno:SetHeight(4)
	d.Relleno:SetPoint("LEFT", s, "LEFT", 0, 0)
	s:SetScript("OnValueChanged", function(_, v)
		if d.alfaQuieto then return end
		v = redondear(v, d.alfaPaso, d.alfaMin)
		if v == d.alfaValor then return end
		d.alfaValor = v
		rellenoDeslizador(d)
		guardarControl(d, v)
		if d.alCambiar then K.Llamar(d.alCambiar, v, d) end
	end)
	s:SetScript("OnSizeChanged", function() rellenoDeslizador(d) end)
	function d:SetValor(v)
		v = tonumber(v) or self.alfaMin
		self.alfaValor = max(self.alfaMin, min(self.alfaMax, v))
		self.alfaQuieto = true
		self.Barra:SetValue(self.alfaValor)
		self.alfaQuieto = nil
		rellenoDeslizador(self)
	end
	function d:Valor() return self.alfaValor end
	function d:Leer()
		local ok, v = leerControl(self)
		if ok then self:SetValor(v) end
	end
	function d:SetActivo(on)
		if on == false then self.Barra:Disable() else self.Barra:Enable() end
		self:SetAlpha(on == false and 0.45 or 1)
	end
	function d:Acomodar(ancho)
		self:SetWidth(ancho)
		rellenoDeslizador(self)
		return K.ALTO.control
	end
	ligar(d, opts.clave)
	local ok, v = leerControl(d)
	d:SetValor(ok and v or opts.valor)
	K.Pintar(d, rellenoDeslizador)
	return d
end

---------------------------------------------------------------------------
-- Segmentos y píldoras: elegir uno de pocos.
--   opts = { opciones = { { valor, texto, icono, cuenta } }, valor, alCambiar = fn(valor),
--            estilo = "pildoras" | "segmentos" }
--   seg:SetOpciones(lista), seg:SetValor(v), seg:Valor(), seg:Acomodar(ancho) -> alto, anchoUsado
---------------------------------------------------------------------------
local function pintarSegmento(b)
	local seg = b.alfaGrupo
	local on = seg.alfaValor ~= nil and b.alfaValorOpcion == seg.alfaValor
	if seg.alfaEstilo == "segmentos" then
		b.caja:Estilo({ fondo = on and "elevado" or false, borde = false })
		b.Barra:SetShown(on)
	else
		b.caja:Estilo({ fondo = on and "acento" or false, alfaFondo = 0.14, borde = on and "acento" or "linea", alfaBorde = on and 0.7 or 1 })
	end
	local color = on and "texto" or (b.alfaSobre and "texto" or "textoSuave")
	K.ColorTexto(b.Texto, color)
	if b.Icono then K.SetIcono(b.Icono, b.alfaIconoOpcion, on and "acento" or color) end
	b.velo:SetShown(b.alfaSobre and not on and true or false)
end

local function botonSegmento(seg, i)
	local b = seg.botones[i]
	if b then return b end
	b = CreateFrame("Button", nil, seg)
	b:RegisterForClicks("LeftButtonUp")
	b.alfaGrupo = seg
	local corte = seg.alfaEstilo == "segmentos" and 0 or K.CORTE.chico
	b.caja = K.Caja(b, { corte = corte })
	b.velo = K.Velo(b, corte, 0.05)
	b.Texto = K.Texto(b, "insignia", "textoSuave")
	b.Cuenta = K.Texto(b, "pequeno", "textoTenue")
	b.Barra = K.Plano(b, "acento", "ARTWORK", 2)
	b.Barra:SetHeight(2)
	b.Barra:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 6, 0)
	b.Barra:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -6, 0)
	b.Barra:Hide()
	b:SetScript("OnClick", function(self)
		local g = self.alfaGrupo
		if g.alfaValor == self.alfaValorOpcion then return end
		g:SetValor(self.alfaValorOpcion)
		if g.alCambiar then K.Llamar(g.alCambiar, self.alfaValorOpcion, g) end
	end)
	b:SetScript("OnEnter", function(self) self.alfaSobre = true pintarSegmento(self) end)
	b:SetScript("OnLeave", function(self) self.alfaSobre = nil pintarSegmento(self) end)
	K.Pintar(b, pintarSegmento)
	seg.botones[i] = b
	return b
end

function K.Segmentos(padre, opts)
	N.Respiro(true) -- (1.7.2: entre pieza y pieza, una página larga sigue en el otro cuadro)
	opts = opts or {}
	local seg = CreateFrame("Frame", nil, padre)
	seg.botones = {}
	seg.alfaEstilo = opts.estilo or "pildoras"
	seg.alCambiar = opts.alCambiar
	if seg.alfaEstilo == "segmentos" then
		seg.caja = K.Caja(seg, { fondo = "hundido", borde = "linea", corte = K.CORTE.control })
	end
	function seg:SetOpciones(lista)
		self.opciones = lista or {}
		for i, o in ipairs(self.opciones) do
			local b = botonSegmento(self, i)
			b.alfaValorOpcion, b.alfaIconoOpcion = o.valor, o.icono
			if o.icono and not b.Icono then b.Icono = K.Icono(b, o.icono, 14) end
			if b.Icono then b.Icono:SetShown(o.icono ~= nil) end
			K.Escribir(b.Texto, o.texto or tostring(o.valor))
			b.Cuenta:SetText(o.cuenta ~= nil and tostring(o.cuenta) or "")
			-- Sin ayuda, la casilla no conserva la de la opción que tenía antes.
			-- 1.3.6: se vacía la misma tabla (no una nueva).
			if o.ayuda then K.ConInfo(b, o.texto, o.ayuda) elseif b.alfaInfo then b.alfaInfo[1], b.alfaInfo[2] = nil, nil end
		end
		for i = #self.opciones + 1, #self.botones do self.botones[i]:Hide() end
	end
	function seg:SetValor(v)
		self.alfaValor = v
		for _, b in ipairs(self.botones) do pintarSegmento(b) end
	end
	function seg:Valor() return self.alfaValor end
	function seg:SetActivo(on)
		activoDe(self, on)
		for _, b in ipairs(self.botones) do if on == false then b:Disable() else b:Enable() end end
	end
	function seg:Acomodar(ancho)
		local alto = self.alfaEstilo == "segmentos" and K.ALTO.control or K.ALTO.pildora
		local dentro = self.alfaEstilo == "segmentos" and 3 or 0
		local gap = self.alfaEstilo == "segmentos" and 2 or 6
		local x, y, fila = dentro, dentro, 0
		for i, o in ipairs(self.opciones) do
			local b = self.botones[i]
			local iw = o.icono and 18 or 0
			-- 1.3.7: antes del primer dibujo el juego puede medir 0 (la pastilla
			-- salía «Mun…»): nunca menos que un cálculo por letras.
			-- 1.4.5 (20): el piso mide por letras de verdad (K.AnchoEstimado): el
			-- ruso y el alemán son más anchos que «medio cuadro por letra» y la
			-- pestaña salía «Оруж…». Un cuadro después se vuelve a medir (abajo).
			local function medir(fs, txt)
				local w = K.Ajustar(fs)
				local minimo = K.AnchoEstimado(txt, K.Tamano("insignia"))
				if w < minimo then w = minimo fs:SetWidth(w + 1) end
				return w
			end
			local tw = medir(b.Texto, o.texto or tostring(o.valor))
			local cw = (o.cuenta ~= nil) and (medir(b.Cuenta, tostring(o.cuenta)) + 6) or 0
			local w = 12 + iw + tw + cw + 12
			local h = alto - dentro * 2
			if self.alfaEstilo ~= "segmentos" and x > 0 and ancho and x + w > ancho then
				x, fila = 0, fila + 1
				y = fila * (alto + 6)
			end
			b:SetSize(w, h)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
			if b.Icono then b.Icono:ClearAllPoints() b.Icono:SetPoint("LEFT", b, "LEFT", 12, 0) end
			b.Texto:ClearAllPoints()
			b.Texto:SetPoint("LEFT", b, "LEFT", 12 + iw, 0)
			b.Cuenta:ClearAllPoints()
			b.Cuenta:SetPoint("LEFT", b.Texto, "RIGHT", 6, 0)
			b.Cuenta:SetShown(o.cuenta ~= nil)
			b:Show()
			pintarSegmento(b)
			x = x + w + gap
		end
		local usado = max(0, x - gap + dentro)
		local total = (fila + 1) * alto + fila * 6
		self:SetSize(max(1, usado), total)
		-- 1.4.5 (20): el juego mide bien un texto ya dibujado; si al siguiente
		-- cuadro alguno quedó más ancho que su lugar, se acomoda otra vez (y quien
		-- lo puso puede rehacer lo de al lado con seg.alRemedir).
		self.alfaUltAncho = ancho
		if not self.alfaRemidiendo and not self.alfaRemedirPendiente then
			self.alfaRemedirPendiente = true
			K.Despues(0, function()
				self.alfaRemedirPendiente = nil
				if not self:IsShown() then return end
				local falta = false
				for i = 1, #(self.opciones or {}) do
					local b = self.botones[i]
					if b and b:IsShown() and K.AnchoTexto(b.Texto) > K.num(b.Texto:GetWidth(), 0) + 0.5 then falta = true break end
				end
				if not falta then return end
				self.alfaRemidiendo = true
				self:Acomodar(self.alfaUltAncho)
				self.alfaRemidiendo = nil
				if self.alRemedir then K.Llamar(self.alRemedir, self) end
			end)
		end
		return total, usado
	end
	seg:SetOpciones(opts.opciones)
	seg:SetValor(opts.valor)
	return seg
end

---------------------------------------------------------------------------
-- Buscador
--   opts = { ayuda = "Buscar...", alCambiar = fn(texto), alEnter = fn(texto), retraso = 0.2, uso = "nombre" }
--   (1.7.9, 39: uso = cómo se llama en N.Uso; sin él, su página o el marco con nombre donde vive)
---------------------------------------------------------------------------
local function pintarBuscador(b)
	b.caja:Estilo({ fondo = "hundido", borde = b.alfaFoco and "acento" or (b.alfaSobre and "textoTenue" or "lineaFuerte"), alfaBorde = b.alfaFoco and 0.8 or 1 })
	K.SetIcono(b.Lupa, "ic-buscar", b.alfaFoco and "acento" or "textoTenue")
	b.Campo:SetTextColor(K.Color("texto"))
	K.FuenteSegura(b.Campo, K.Cara("medium"), K.Tamano("cuerpo"), "")
end

function K.Buscador(padre, opts)
	opts = opts or {}
	local b = CreateFrame("Frame", nil, padre)
	b:SetHeight(K.ALTO.control)
	b.caja = K.Caja(b, { corte = K.CORTE.control })
	b.Lupa = K.Icono(b, "ic-buscar", 14, "textoTenue")
	b.Lupa:SetPoint("LEFT", b, "LEFT", 11, 0)
	local e = CreateFrame("EditBox", nil, b)
	b.Campo = e
	e:SetAutoFocus(false)
	e:SetPoint("LEFT", b, "LEFT", 32, 0)
	e:SetPoint("RIGHT", b, "RIGHT", -30, 0)
	e:SetHeight(K.ALTO.control - 4)
	K.FuenteSegura(e, K.Cara("medium"), K.Tamano("cuerpo"), "")
	e:SetMaxLetters(80)
	b.Ayuda = K.Texto(b, "nota", "textoTenue")
	b.Ayuda:SetPoint("LEFT", e, "LEFT", 1, 0)
	b.Ayuda:SetPoint("RIGHT", b, "RIGHT", -8, 0) -- (hasta el borde: con el campo vacío no hay «×»)
	K.Escribir(b.Ayuda, opts.ayuda or L["Buscar"])
	b.Limpiar = K.BotonIcono(b, "ic-cerrar", function()
		b:SetTexto("")
		e:SetFocus()
	end, { tam = 22, icono = 10, ayuda = L["Borrar la búsqueda"] })
	b.Limpiar:SetPoint("RIGHT", b, "RIGHT", -5, 0)
	b.Limpiar:Hide()
	b.alCambiar, b.alEnter = opts.alCambiar, opts.alEnter
	local retraso = opts.retraso or 0.2
	local function avisar()
		if b.alfaTimer then b.alfaTimer:Cancel() b.alfaTimer = nil end
		if not b.alCambiar then return end
		if retraso <= 0 then K.Llamar(b.alCambiar, b:Texto(), b) return end
		b.alfaTimer = K.Despues(retraso, function()
			b.alfaTimer = nil
			K.Llamar(b.alCambiar, b:Texto(), b)
		end)
	end
	e:SetScript("OnTextChanged", function(self, usuario)
		local t = self:GetText() or ""
		b.Ayuda:SetShown(t == "")
		b.Limpiar:SetShown(t ~= "")
		if b.alfaQuieto then return end
		avisar()
	end)
	e:SetScript("OnEnterPressed", function(self)
		if b.alfaTimer then b.alfaTimer:Cancel() b.alfaTimer = nil if b.alCambiar then K.Llamar(b.alCambiar, b:Texto(), b) end end
		if b.alEnter then K.Llamar(b.alEnter, b:Texto(), b) end
		self:ClearFocus()
	end)
	-- 1.4.0 (119): Esc con algo escrito lo borra (sigues escribiendo); otro Esc sale del campo.
	e:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" and opts.escBorra ~= false then
			b:SetTexto("")
			return
		end
		self:ClearFocus()
	end)
	e:SetScript("OnEditFocusGained", function() b.alfaFoco = true pintarBuscador(b) end)
	e:SetScript("OnEditFocusLost", function() b.alfaFoco = nil pintarBuscador(b) end)
	b:EnableMouse(true)
	b:SetScript("OnMouseDown", function() if not b.alfaApagado then e:SetFocus() end end)
	b:SetScript("OnEnter", function() b.alfaSobre = true pintarBuscador(b) end)
	b:SetScript("OnLeave", function() b.alfaSobre = nil pintarBuscador(b) end)
	function b:Texto() return strtrim and strtrim(self.Campo:GetText() or "") or (self.Campo:GetText() or "") end
	function b:SetTexto(t, quieto)
		self.alfaQuieto = quieto and true or nil
		self.Campo:SetText(t or "")
		self.alfaQuieto = nil
		self.Ayuda:SetShown((t or "") == "")
		self.Limpiar:SetShown((t or "") ~= "")
		if not quieto then avisar() end
	end
	function b:SetAyuda(t) K.Escribir(self.Ayuda, t) end
	function b:Foco() self.Campo:SetFocus() end
	function b:SetActivo(on)
		activoDe(self, on)
		self.Campo:EnableMouse(on ~= false)
		if on == false then self.Campo:ClearFocus() end
	end
	-- 1.7.9 (39): cuántas búsquedas terminas en cada buscador (N.Uso, solo en tu PC; nunca lo que escribes).
	-- (después de los SetScript del campo: un SetScript posterior se llevaría el gancho)
	if N.Uso and N.Uso.VigilarBuscador then
		N.Uso.VigilarBuscador(e, function() return opts.uso or (N.Uso.Lugar and N.Uso.Lugar(b)) or "otro" end)
	end
	K.Pintar(b, pintarBuscador)
	return b
end

---------------------------------------------------------------------------
-- Menú (el de los desplegables): una lista que se cierra al hacer clic fuera.
--   K.Menu(dueno, opciones, valor, alElegir, ancho)
--   opciones = { { valor, texto, icono }, { separador = true },
--                { valor, texto, apagada = true, motivo = "por qué no se puede" } }
-- Un separador es una línea; una opción apagada se ve atenuada, no se elige y,
-- con motivo, lo dice en el cuadro de información al pasar el ratón.
---------------------------------------------------------------------------
local menu, atrapa

-- 1.4.5 (18): el teclado del menú (flechas y Enter) vive SOLO mientras está
-- abierto y fuera de combate; al cerrarse (o al empezar una pelea) se suelta.
local function soltarTeclado()
	if menu and menu.EnableKeyboard then menu:EnableKeyboard(false) end
	if menu and menu.lista then menu.lista.alfaCursor = nil end
end

local function cerrarMenu()
	soltarTeclado()
	if menu then menu:Hide() end
	if atrapa then atrapa:Hide() end
end
K.CerrarMenu = cerrarMenu
-- Al entrar en combate el menú se cierra: su capa de pantalla completa se
-- comería el primer clic de la pelea (1.2.0).
do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	-- 1.4.1: un menú abierto YA en combate (el clic derecho del rastreador, Lya)
	-- va sin capa: se cierra con un clic fuera de él, que sigue de largo al mundo.
	ev:RegisterEvent("GLOBAL_MOUSE_DOWN")
	ev:SetScript("OnEvent", function(_, evento)
		if evento == "GLOBAL_MOUSE_DOWN" then
			if menu and menu:IsShown() and menu.alfaSinCapa and not menu:IsMouseOver()
				and not (menu.dueno and menu.dueno.IsMouseOver and menu.dueno:IsMouseOver()) then
				cerrarMenu()
			end
			return
		end
		cerrarMenu()
	end)
end

local function armarMenu()
	atrapa = CreateFrame("Button", nil, UIParent)
	atrapa:SetAllPoints(UIParent)
	atrapa:SetFrameStrata("FULLSCREEN_DIALOG")
	atrapa:RegisterForClicks("AnyUp")
	atrapa:SetScript("OnClick", cerrarMenu)
	atrapa:Hide()
	menu = CreateFrame("Frame", "AlfaKitMenu", UIParent)
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetFrameLevel(atrapa:GetFrameLevel() + 10)
	menu:SetClampedToScreen(true)
	menu.caja = K.Caja(menu, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.control, rol = "panel" })
	menu.lista = K.Lista(menu, {
		alto = K.ALTO.filaCompacta,
		crear = function(f)
			f.Icono = K.Icono(f, "ic-mas", 14)
			f.Icono:SetPoint("LEFT", f, "LEFT", 10, 0)
			f.Texto = K.Texto(f, "etiqueta", "texto")
			f.Marca = K.Icono(f, "ic-exito", 14, "acento")
			f.Marca:SetPoint("RIGHT", f, "RIGHT", -10, 0)
			f.Separador = K.Linea(f, "linea")
			f.Separador:SetPoint("LEFT", f, "LEFT", 8, 0)
			f.Separador:SetPoint("RIGHT", f, "RIGHT", -8, 0)
		end,
		pintar = function(f, o)
			local sep = o.separador and true or false
			-- Un separador o una opción apagada no se ilumina bajo el ratón (K.Lista).
			f.alfaInerte = (sep or o.apagada) and true or nil
			f.Separador:SetShown(sep)
			f.Texto:SetShown(not sep)
			f.Icono:SetShown(not sep and o.icono ~= nil)
			if o.icono and not sep then K.SetIcono(f.Icono, o.icono, o.apagada and "textoTenue" or "textoSuave") end
			f.Texto:ClearAllPoints()
			f.Texto:SetPoint("LEFT", f, "LEFT", o.icono and 32 or 12, 0)
			-- Sin marca posible (menú sin valor, como el de Lya) el texto usa todo el ancho.
			if menu.valor ~= nil then f.Texto:SetPoint("RIGHT", f.Marca, "LEFT", -8, 0)
			else f.Texto:SetPoint("RIGHT", f, "RIGHT", -12, 0) end
			K.Escribir(f.Texto, sep and "" or (o.texto or tostring(o.valor)))
			K.ColorTexto(f.Texto, o.apagada and "textoTenue" or "texto")
			f.Texto:SetAlpha(o.apagada and 0.7 or 1)
			f.Marca:SetShown(not sep and menu.valor ~= nil and o.valor == menu.valor)
		end,
		alEntrar = function(f, o)
			if o and o.apagada and o.motivo and o.motivo ~= "" then K.MostrarInfo(f, o.texto, o.motivo) end
		end,
		alClic = function(o)
			if not o or o.separador or o.apagada then return end
			local fn = menu.alElegir
			cerrarMenu()
			if fn then K.Llamar(fn, o.valor, o) end
		end,
		elegir = false,
	})
	menu.lista:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4)
	-- Para medir los textos y que el menú sea tan ancho como el más largo.
	menu.Medir = K.Texto(menu, "etiqueta", "texto")
	menu.Medir:SetAlpha(0)
	menu:SetScript("OnHide", function() soltarTeclado() if atrapa then atrapa:Hide() end end)
	-- 1.4.5 (18): ↑/↓ mueven el cursor, Enter elige, Esc cierra; cualquier otra
	-- tecla sigue al juego (caminar, la barra de acción...). En combate no se toca
	-- nada (SetPropagateKeyboardInput no se puede llamar entonces): se suelta.
	menu:SetScript("OnKeyDown", function(self, tecla)
		if InCombatLockdown and InCombatLockdown() then soltarTeclado() return end
		local l = self.lista
		if tecla == "UP" or tecla == "DOWN" then
			self:SetPropagateKeyboardInput(false)
			K.MenuCursor(tecla == "UP" and -1 or 1)
			return
		end
		if tecla == "ENTER" or tecla == "NUMPADENTER" then
			local o = l.alfaCursor and l.datos[l.alfaCursor]
			if o and not o.separador and not o.apagada then
				self:SetPropagateKeyboardInput(false)
				local fn = self.alElegir
				cerrarMenu()
				if fn then K.Llamar(fn, o.valor, o) end
				return
			end
		end
		if tecla == "ESCAPE" then
			self:SetPropagateKeyboardInput(false)
			cerrarMenu()
			return
		end
		self:SetPropagateKeyboardInput(true)
	end)
	menu:Hide()
end

-- Mueve el cursor del teclado del menú abierto (d = -1 arriba, 1 abajo),
-- saltando separadores y opciones apagadas. -> el índice del cursor.
function K.MenuCursor(d)
	if not (menu and menu:IsShown()) then return nil end
	local l = menu.lista
	local datos = l.datos or {}
	local n = #datos
	if n == 0 then return nil end
	local i = l.alfaCursor or (d > 0 and 0 or n + 1)
	for _ = 1, n do
		i = i + d
		if i < 1 then i = n elseif i > n then i = 1 end
		local o = datos[i]
		if o and not o.separador and not o.apagada then break end
	end
	l.alfaCursor = i
	l:IrA(i)
	l:Refrescar()
	return i
end

function K.Menu(dueno, opciones, valor, alElegir, ancho)
	if not menu then armarMenu() end
	if menu:IsShown() and menu.dueno == dueno then cerrarMenu() return end
	menu.dueno, menu.valor, menu.alElegir = dueno, valor, alElegir
	local n = #opciones
	local filas = min(n, 10)
	local w = max(ancho or 0, K.num(dueno:GetWidth(), 160))
	-- 1.2.7: lo bastante ancho para el texto más largo (otros idiomas son más largos).
	local largo = 0
	for _, o in ipairs(opciones) do
		if not o.separador then
			K.Escribir(menu.Medir, o.texto or tostring(o.valor))
			largo = max(largo, K.num(K.AnchoTexto(menu.Medir), 0) + (o.icono and 32 or 12))
		end
	end
	local barra = n > 10 and 10 or 0
	w = min(420, max(w, math.ceil(largo + (valor ~= nil and 32 or 12) + 8 + barra)))
	local h = filas * K.ALTO.filaCompacta
	menu:SetSize(w, h + 8)
	menu.lista:Acomodar(w - 8, h)
	menu.lista:SetDatos(opciones)
	for i, o in ipairs(opciones) do if o.valor ~= nil and o.valor == valor then menu.lista:IrA(i) end end
	-- 1.2.7: abajo del dueño si cabe; si no (Lya vive abajo de la pantalla), arriba.
	menu:ClearAllPoints()
	local abajo = dueno.GetBottom and dueno:GetBottom()
	local escala = (dueno.GetEffectiveScale and dueno:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	if type(abajo) == "number" and abajo * escala - (h + 8) - 8 < 0 then
		menu:SetPoint("BOTTOMLEFT", dueno, "TOPLEFT", 0, 4)
	else
		menu:SetPoint("TOPLEFT", dueno, "BOTTOMLEFT", 0, -4)
	end
	menu.alfaSinCapa = InCombatLockdown and InCombatLockdown() and true or nil
	if not menu.alfaSinCapa then atrapa:Show() end
	menu:Show()
	-- 1.4.5 (18): teclado solo fuera de combate; empieza en lo elegido (o en nada).
	menu.lista.alfaCursor = nil
	if not menu.alfaSinCapa and menu.EnableKeyboard and menu.SetPropagateKeyboardInput then
		for i, o in ipairs(opciones) do if o.valor ~= nil and o.valor == valor and not o.separador then menu.lista.alfaCursor = i end end
		menu:EnableKeyboard(true)
		menu:SetPropagateKeyboardInput(true)
		menu.lista:Refrescar()
	else
		soltarTeclado()
	end
end

---------------------------------------------------------------------------
-- 1.4.5 (19): «¡Copiado!» al copiar de un cuadro de copiar.
--   K.AlCopiar(editBox [, ancla])  con el foco y algo escrito, Ctrl+C (Cmd+C)
--                                  saca «¡Copiado!» un momento sobre el cuadro
--   K.Copiado(ancla)               lo saca a mano (p. ej. tras un botón «Copiar»)
--   K.CopiasVistas() -> cuántas veces se vio (para /alfa confirmar)
-- El juego no dice si el texto llegó al portapapeles: se cuenta la tecla
-- (Ctrl+C con texto seleccionado por Alfa), que es lo que el jugador hizo.
---------------------------------------------------------------------------
local copiado, copiasVistas = nil, 0

function K.Copiado(ancla)
	if type(ancla) ~= "table" then return nil end
	if not copiado then
		copiado = CreateFrame("Frame", nil, UIParent)
		copiado:SetFrameStrata("TOOLTIP")
		copiado.caja = K.Caja(copiado, { fondo = "elevado", borde = "acento", corte = K.CORTE.chico })
		copiado.Icono = K.Icono(copiado, "ic-exito", 12, "acento")
		copiado.Icono:SetPoint("LEFT", copiado, "LEFT", 8, 0)
		copiado.Texto = K.Texto(copiado, "insignia", "texto")
		copiado.Texto:SetPoint("LEFT", copiado.Icono, "RIGHT", 5, 0)
		copiado:Hide()
	end
	K.Escribir(copiado.Texto, L["¡Copiado!"])
	local w = max(K.Ajustar(copiado.Texto), K.AnchoEstimado(L["¡Copiado!"], K.Tamano("insignia")))
	copiado:SetSize(8 + 12 + 5 + w + 10, K.ALTO.insignia + 2)
	copiado:ClearAllPoints()
	copiado:SetPoint("BOTTOMRIGHT", ancla, "TOPRIGHT", 0, 4)
	copiado:SetAlpha(1)
	copiado:Show()
	copiasVistas = copiasVistas + 1
	if copiado.alfaTimer then copiado.alfaTimer:Cancel() end
	copiado.alfaTimer = K.Despues(1.6, function() copiado.alfaTimer = nil copiado:Hide() end)
	return copiado
end

function K.CopiasVistas() return copiasVistas end

local function conCtrl()
	return (IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown()) or false
end

function K.AlCopiar(e, ancla)
	if type(e) ~= "table" or not e.HookScript or rawget(e, "alfaAlCopiar") then return false end
	e.alfaAlCopiar = true
	e:HookScript("OnKeyDown", function(self, tecla)
		if tecla ~= "C" or not conCtrl() then return end
		if self.HasFocus and not self:HasFocus() then return end
		local t = self:GetText()
		if t == nil or (issecretvalue and issecretvalue(t)) or t == "" then return end
		K.Copiado(ancla or self)
	end)
	return true
end

---------------------------------------------------------------------------
-- Desplegable
--   opts = { opciones = { { valor, texto, icono } }, valor, alCambiar = fn(valor), clave, ancho }
---------------------------------------------------------------------------
local function pintarDesplegable(d)
	d.caja:Estilo({ fondo = "elevado", borde = d.alfaSobre and "textoTenue" or "lineaFuerte" })
	K.SetIcono(d.Flecha, "chevron-down", d.alfaSobre and "texto" or "textoSuave")
end

function K.Desplegable(padre, opts)
	opts = opts or {}
	local d = CreateFrame("Button", nil, padre)
	d:SetSize(opts.ancho or 180, K.ALTO.control)
	d:RegisterForClicks("LeftButtonUp")
	d.caja = K.Caja(d, { corte = K.CORTE.control })
	d.Texto = K.Texto(d, "etiqueta", "texto")
	d.Texto:SetPoint("LEFT", d, "LEFT", 12, 0)
	d.Flecha = K.Icono(d, "chevron-down", 12)
	d.Flecha:SetPoint("RIGHT", d, "RIGHT", -10, 0)
	d.Texto:SetPoint("RIGHT", d.Flecha, "LEFT", -8, 0)
	d.alCambiar = opts.alCambiar
	function d:SetOpciones(lista) self.opciones = lista or {} self:SetValor(self.alfaValor) end
	function d:SetValor(v)
		self.alfaValor = v
		local texto = ""
		for _, o in ipairs(self.opciones or {}) do if o.valor == v then texto = o.texto or tostring(v) end end
		K.Escribir(self.Texto, texto)
		-- 1.4.3 (UX-A4): si lo elegido no cabe («…», alemán o ruso), al pasar el ratón
		-- se lee completo. Solo cuando lo puso el Kit: una ayuda de quien llama manda.
		local cabe = K.num(self:GetWidth(), 180) - 12 - 30
		local info = rawget(self, "alfaInfo")
		if texto ~= "" and K.AnchoTexto(self.Texto) > cabe + 0.5 then
			if not info or self.alfaInfoCorte then self.alfaInfoCorte = true K.ConInfo(self, texto) end
		elseif info and self.alfaInfoCorte then
			info[1], info[2] = nil, nil
		end
	end
	function d:Valor() return self.alfaValor end
	function d:Leer()
		local ok, v = leerControl(self)
		if ok then self:SetValor(v) end
	end
	function d:SetActivo(on)
		if on == false then self:Disable() else self:Enable() end
		self:SetAlpha(on == false and 0.45 or 1)
	end
	d:SetScript("OnClick", function(self)
		K.Menu(self, self.opciones or {}, self.alfaValor, function(v)
			self:SetValor(v)
			guardarControl(self, v)
			if self.alCambiar then K.Llamar(self.alCambiar, v, self) end
		end)
	end)
	d:SetScript("OnEnter", function(self) self.alfaSobre = true pintarDesplegable(self) end)
	d:SetScript("OnLeave", function(self) self.alfaSobre = nil pintarDesplegable(self) end)
	d.alfaGet, d.alfaSet = opts.get, opts.set
	ligar(d, opts.clave)
	d.opciones = opts.opciones or {}
	local ok, v = leerControl(d)
	d:SetValor(ok and v or opts.valor)
	K.Pintar(d, pintarDesplegable)
	return d
end

---------------------------------------------------------------------------
-- Barra de avance
--   opts = { alto = 6, tono = "acento", fondo = "hundido" }
--   barra:Set(fraccion) | barra:Set(actual, total), barra:Acomodar(ancho) -> alto
---------------------------------------------------------------------------
local function rellenoBarra(b)
	local w = K.num(b:GetWidth(), 0)
	b.Relleno:SetWidth(max(0.01, w * b.alfaFrac))
	b.Relleno:SetShown(b.alfaFrac > 0)
end

function K.Progreso(padre, opts)
	opts = opts or {}
	local b = CreateFrame("Frame", nil, padre)
	b:SetHeight(opts.alto or 6)
	b.Pista = K.Plano(b, opts.fondo or "hundido", "BACKGROUND", 0)
	b.Pista:SetAllPoints(b)
	b.Relleno = K.Plano(b, select(1, K.Tono(opts.tono or "acento")), "ARTWORK", 0)
	b.Relleno:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Relleno:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	b.alfaFrac = 0
	function b:Set(a, total)
		local f = tonumber(a) or 0
		if total then f = (tonumber(total) or 0) > 0 and f / total or 0 end
		self.alfaFrac = max(0, min(1, f))
		rellenoBarra(self)
	end
	function b:SetTono(t) K.ColorPlano(self.Relleno, (K.Tono(t))) end
	function b:Acomodar(ancho)
		self:SetWidth(ancho)
		rellenoBarra(self)
		return K.num(self:GetHeight(), 6)
	end
	b:SetScript("OnSizeChanged", rellenoBarra)
	return b
end

---------------------------------------------------------------------------
-- Huellas: el avance como un rastro de huellas del lobo. Las hechas en el
-- acento, la de ahora late suave (una animación del cliente, sin OnUpdate) y
-- las que faltan en línea. Con más pasos que huellas, cada huella es una
-- parte del camino.
--   opts = { tam = 16, max = 10, gap = 4, tono = "acento" }
--   h:Set(actual, total) ; h:Acomodar() -> ancho, alto
---------------------------------------------------------------------------
local function huella(h, i)
	local t = h.huellas[i]
	if t then return t end
	t = h:CreateTexture(nil, "ARTWORK")
	t:SetTexture(K.Ruta("ic-huella"))
	local ag = t:CreateAnimationGroup()
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.35)
	a:SetDuration(0.9)
	a:SetSmoothing("IN_OUT")
	ag:SetLooping("BOUNCE")
	t.late = ag
	h.huellas[i] = t
	return t
end

local function pintarHuellas(h)
	local n, hechas = tonumber(h.alfaN) or 0, tonumber(h.alfaHechas) or 0
	for i = 1, n do
		local t = huella(h, i)
		local color = i <= hechas and (h.alfaTono or "acento") or (i == hechas + 1 and h.alfaSigue and (h.alfaTono or "acento") or "lineaFuerte")
		t:SetVertexColor(K.Color(color))
		if i == hechas + 1 and h.alfaSigue and h:IsVisible() then
			if not K.Latir(t.late) then t:SetAlpha(1) end
		else
			t.late:Stop()
			t:SetAlpha(1)
		end
	end
end

function K.Huellas(padre, opts)
	opts = opts or {}
	local h = CreateFrame("Frame", nil, padre)
	h.huellas = {}
	h.alfaTam, h.alfaMax, h.alfaGap, h.alfaTono = opts.tam or 16, opts.max or 10, opts.gap or 4, opts.tono
	function h:Set(actual, total)
		actual, total = tonumber(actual) or 0, tonumber(total) or 0
		local n = total
		local hechas = actual
		if total > self.alfaMax or total <= 0 then
			n = self.alfaMax
			hechas = total > 0 and floor(actual / total * n + 0.0001) or 0
		end
		self.alfaN, self.alfaHechas = n, max(0, min(n, hechas))
		self.alfaSigue = actual < total
		for i = n + 1, #self.huellas do self.huellas[i]:Hide() self.huellas[i].late:Stop() end
		self:Acomodar()
		pintarHuellas(self)
	end
	-- Un rastro que camina: izquierda y derecha alternadas, un poco giradas.
	function h:Acomodar()
		local tam, gap = self.alfaTam, self.alfaGap
		local n = tonumber(self.alfaN) or 0
		for i = 1, n do
			local t = huella(self, i)
			t:SetSize(tam, tam)
			t:ClearAllPoints()
			local arriba = (i % 2 == 0) and floor(tam * 0.18) or -floor(tam * 0.18)
			t:SetPoint("LEFT", self, "LEFT", (i - 1) * (tam + gap), arriba)
			if t.SetRotation then t:SetRotation(i % 2 == 0 and -0.35 or -0.15) end
			t:Show()
		end
		local w = n > 0 and n * tam + (n - 1) * gap or 1
		local alto = floor(tam * 1.4)
		self:SetSize(w, alto)
		return w, alto
	end
	h:SetScript("OnShow", pintarHuellas)
	h:SetScript("OnHide", function(self) for _, t in ipairs(self.huellas) do t.late:Stop() end end)
	K.Pintar(h, pintarHuellas)
	h:Set(opts.actual or 0, opts.total or 5)
	return h
end

---------------------------------------------------------------------------
-- Ícono de objeto: el ícono del juego con el borde de su calidad, su
-- cantidad, el cuadro del juego al pasar el ratón y Mayús-clic para enlazarlo.
--   ic:SetObjeto(itemID | { id, icono, calidad, cantidad })
---------------------------------------------------------------------------
local esperando = setmetatable({}, { __mode = "k" }) -- ícono -> id que falta en la caché
local INTERROGACION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function datosDeObjeto(id)
	local icono, calidad
	if C_Item and C_Item.GetItemIconByID then
		local ok, v = pcall(C_Item.GetItemIconByID, id)
		if ok then icono = v end
	end
	if not icono and GetItemIcon then
		local ok, v = pcall(GetItemIcon, id)
		if ok then icono = v end
	end
	if C_Item and C_Item.GetItemQualityByID then
		local ok, v = pcall(C_Item.GetItemQualityByID, id)
		if ok then calidad = v end
	end
	return icono, calidad
end

local function colorDeCalidad(q)
	if type(q) ~= "number" then return nil end
	if C_Item and C_Item.GetItemQualityColor then
		local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
		if ok and type(r) == "number" then return r, g, b end
	end
	local t = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[q]
	if type(t) == "table" and type(t.r) == "number" then return t.r, t.g, t.b end
	return nil
end
K.ColorDeCalidad = colorDeCalidad

local function pintarObjeto(ic)
	local d = ic.alfaDato
	local r, g, b = colorDeCalidad(d and d.calidad)
	if r and (d.calidad or 0) >= 2 then
		ic.borde:Color({ r, g, b, 1 })
	else
		ic.borde:Color("lineaFuerte")
	end
end

function K.IconoObjeto(padre, tam)
	tam = tam or 36
	local ic = CreateFrame("Button", nil, padre)
	ic:SetSize(tam, tam)
	ic:RegisterForClicks("LeftButtonUp")
	ic.Fondo = K.Plano(ic, "hundido", "BACKGROUND", 0)
	ic.Fondo:SetAllPoints(ic)
	ic.Icono = ic:CreateTexture(nil, "ARTWORK")
	ic.Icono:SetPoint("TOPLEFT", ic, "TOPLEFT", 2, -2)
	ic.Icono:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", -2, 2)
	ic.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ic.borde = K.Borde(ic, 0, "OVERLAY")
	ic.Cantidad = ic:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	K.FuenteSegura(ic.Cantidad, K.Cara("semibold"), max(9, floor(tam * 0.3)), "OUTLINE")
	ic.Cantidad:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", -2, 2)
	ic.Cantidad:SetJustifyH("RIGHT")
	function ic:SetObjeto(dato)
		if type(dato) == "number" then dato = { id = dato } end
		self.alfaDato = dato
		if not dato then self.Icono:SetTexture(nil) self.Cantidad:SetText("") pintarObjeto(self) return end
		if dato.id and (not dato.icono or not dato.calidad) then
			local icono, calidad = datosDeObjeto(dato.id)
			dato.icono = dato.icono or icono
			dato.calidad = dato.calidad or calidad
			if not icono then
				esperando[self] = dato.id
				local C = N.Cliente
				if C and C.PedirObjeto then pcall(C.PedirObjeto, dato.id) end
			end
		end
		self.Icono:SetTexture(dato.icono or INTERROGACION)
		local n = tonumber(dato.cantidad)
		self.Cantidad:SetText(n and n > 1 and tostring(n) or "")
		pintarObjeto(self)
	end
	ic:SetScript("OnEnter", function(self)
		local d = self.alfaDato
		if not (d and d.id and GameTooltip) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink("item:" .. d.id)
		GameTooltip:Show()
	end)
	ic:SetScript("OnLeave", function(self)
		if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
	end)
	ic:SetScript("OnClick", function(self)
		local d = self.alfaDato
		if not (d and d.id and IsModifiedClick and IsModifiedClick()) then return end
		local C = N.Cliente
		local link = C and C.EnlaceObjeto and C.EnlaceObjeto(d.id)
		if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
	end)
	K.Pintar(ic, pintarObjeto)
	return ic
end

-- Un objeto que llega a la caché del cliente: los íconos que lo esperaban se rehacen.
local eventos = CreateFrame("Frame")
eventos:RegisterEvent("GET_ITEM_INFO_RECEIVED")
eventos:SetScript("OnEvent", function(_, _, id, exito)
	id = tonumber(id)
	for ic, falta in pairs(esperando) do
		if falta == id then
			esperando[ic] = nil
			local d = ic.alfaDato
			-- exito == false: el cliente no tiene ese objeto. Se queda con el "?" y no
			-- se vuelve a pedir (si no, pide y responde sin fin).
			if exito ~= false and d and d.id == id then
				d.icono, d.calidad = nil, nil
				ic:SetObjeto(d)
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Botón seguro: un botón del Kit que abre algo de Blizzard (la ventana de
-- talentos, el libro de hechizos, el clic para lanzar, las bolsas) no lo
-- llama desde Alfa. Si un addon abre esas ventanas, el juego las marca como
-- "tocadas por el addon" y después bloquea lanzar desde ellas ("Alfa se ha
-- bloqueado de una acción disponible solo para la interfaz de Blizzard").
-- Al pasar el ratón, un botón seguro de Blizzard (SecureActionButtonTemplate)
-- cubre al del Kit y el clic lo hace el juego: queda como si lo hubieras
-- hecho tú en su menú. Solo fuera de combate; en combate (o con teclado o
-- mando) el botón del Kit hace su clic normal (alClic).
--   K.Seguro(boton, atrib)  atrib: { type, clickbutton, macrotext } o
--                           fn(boton) -> atributos | nil (nil: su clic normal)
--   boton.alfaTrasClic = fn(boton, raton)  lo que sigue después del clic seguro
--   K.AbrirJuego(cual) -> atributos | nil  "talentos" | "hechizos" | "clicLanzar" | "bolsas" | "legado" | "comunidades"
--   K.TeclaJuego(accion) -> "N" | nil      la tecla del juego de esa acción
-- El seguro va en la capa del botón, un nivel arriba (lo que tapa al botón
-- también lo tapa a él), y se va si el botón se oculta, se apaga, cambia de
-- datos sin acción del juego o empieza un combate; al terminar el combate
-- vuelve si el ratón sigue encima.
---------------------------------------------------------------------------
local seguro
-- 1.4.0 (diario): también "item" y "spell": sin ellos, un seguro { type =
-- "item", item = ... } (la piedra de hogar del rastreador) o { type = "spell" }
-- llegaba sin qué usar y el clic no hacía nada.
-- 1.4.4: "unit", "marker" y "action" para { type = "raidtarget", ... }
-- (la calavera de AntesDelJefe.lua con action = "set": /tm la quitaba).
local ATRIB_SEGURO = { "type", "clickbutton", "macrotext", "item", "spell", "unit", "marker", "action" }
local bajo = setmetatable({}, { __mode = "v" }) -- bajo.b: el botón con seguro bajo el ratón

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
-- Con la interfaz de mando, Alfa no toca las ventanas del juego (Alfa.GamepadUI).
local function conMando() return N.MandoActivo() end

local function infoDe(d)
	local i = d and d.alfaInfo
	if not i then return end
	local t, x = i[1], i[2]
	if type(t) == "function" then t, x = t(d) end
	if (t and t ~= "") or (x and x ~= "") then K.MostrarInfo(d, t, x) end
end

-- porCombate == true: el ratón sigue encima y el seguro vuelve al salir de
-- combate (como OnLeave del seguro llega con el marco, no es true).
local function soltarSeguro(porCombate)
	if not seguro or enCombate() then return end
	local d = seguro.dueno
	seguro.dueno = nil
	seguro:Hide()
	seguro:ClearAllPoints()
	if d then
		if porCombate ~= true and bajo.b == d then bajo.b = nil end
		local f = d:GetScript("OnLeave")
		if f then pcall(f, d) end
		K.OcultarInfo(d)
	end
end

local function armarSeguro()
	if seguro then return seguro end
	if enCombate() then return nil end
	local ok, b = pcall(CreateFrame, "Button", "AlfaKitSeguro", UIParent, "SecureActionButtonTemplate")
	if not ok or type(b) ~= "table" then return nil end
	seguro = b
	-- Solo el clic izquierdo, como los botones del Kit, y al soltar: sin
	-- useOnKeyDown = false el juego hace la acción al apretar si la opción
	-- "lanzar al pulsar la tecla" (ActionButtonUseKeyDown) está prendida, y
	-- un clic que solo llega al soltar no haría nada.
	b:RegisterForClicks("LeftButtonUp")
	b:SetAttribute("useOnKeyDown", false)
	b:Hide()
	b:SetScript("OnEnter", function(self)
		local d = self.dueno
		if not d then return end
		local f = d:GetScript("OnEnter")
		if f then pcall(f, d) end
		infoDe(d)
	end)
	b:SetScript("OnLeave", soltarSeguro)
	-- 1.5.0: el dueño se anota antes del clic: si la acción del juego cierra su
	-- ventana (el menú Esc), el seguro se suelta en medio y después ya no lo sabría.
	b:SetScript("PreClick", function(self) self.alfaClicDe = self.dueno end)
	b:SetScript("PostClick", function(self, raton)
		local d = self.dueno or self.alfaClicDe
		self.alfaClicDe = nil
		if d and d.alfaTrasClic then K.Llamar(d.alfaTrasClic, d, raton) end
	end)
	-- Mientras cubre (solo con el ratón encima): si su botón se oculta (también
	-- con su ventana o su aviso) o se apaga, se va.
	b:SetScript("OnUpdate", function(self)
		local d = self.dueno
		if not d or not d:IsVisible() or (d.IsEnabled and not d:IsEnabled()) then soltarSeguro() end
	end)
	return b
end

-- Los atributos del seguro para ese botón ahora, o nil (su clic normal).
local function atributosDe(b)
	if enCombate() or conMando() or not b.alfaSeguro then return nil end
	if not b:IsVisible() or (b.IsEnabled and not b:IsEnabled()) then return nil end
	local a = b.alfaSeguro
	if type(a) == "function" then
		local ok, r = pcall(a, b)
		if not ok then N.Error(r) end
		a = ok and r or nil
	end
	return type(a) == "table" and a or nil
end

-- Pone el seguro sobre el botón (o lo quita si ya no le toca).
local function cubrir(b)
	local a = atributosDe(b)
	if not a then
		if seguro and seguro.dueno == b then soltarSeguro() end
		return false
	end
	local s = armarSeguro()
	if not s then return false end
	if s.dueno and s.dueno ~= b then soltarSeguro() end
	-- 1.5.0: { derecho = true }: también el clic derecho hace la acción del juego
	-- (el botón Alfa del menú Esc: los dos clics cierran el menú con el botón del juego).
	if a.derecho then s:RegisterForClicks("LeftButtonUp", "RightButtonUp") else s:RegisterForClicks("LeftButtonUp") end
	for _, k in ipairs(ATRIB_SEGURO) do s:SetAttribute(k, a[k]) end
	s.dueno = b
	s:SetFrameStrata(b:GetFrameStrata() or "MEDIUM")
	s:SetFrameLevel(min(10000, K.num(b:GetFrameLevel(), 0) + 2))
	s:ClearAllPoints()
	s:SetAllPoints(b)
	s:Show()
	return true
end

-- Antes de que empiece el combate (todavía se puede) el seguro se va; al
-- terminar, vuelve si el ratón sigue sobre su botón.
local combateSeguro = CreateFrame("Frame")
combateSeguro:RegisterEvent("PLAYER_REGEN_DISABLED")
combateSeguro:RegisterEvent("PLAYER_REGEN_ENABLED")
combateSeguro:SetScript("OnEvent", function(_, evento)
	if evento == "PLAYER_REGEN_DISABLED" then
		if seguro and seguro.dueno then soltarSeguro(true) end
		return
	end
	local d = bajo.b
	if d and d.alfaConSeguro and d:IsVisible() and d.IsMouseOver and d:IsMouseOver() then cubrir(d) end
end)

function K.Seguro(b, atrib)
	if not b then return b end
	b.alfaSeguro = atrib
	if b.alfaConSeguro then
		-- Un botón que se reutiliza con otros datos (una tarjeta, el globo de
		-- Lya): si el seguro lo cubre, se rehace con lo nuevo o se va.
		if seguro and seguro.dueno == b and not enCombate() then cubrir(b) end
		return b
	end
	b.alfaConSeguro = true
	b:HookScript("OnEnter", function(self)
		bajo.b = self
		cubrir(self)
	end)
	b:HookScript("OnLeave", function(self)
		-- Al ponerse el seguro encima, el botón también recibe OnLeave: ese no cuenta.
		if bajo.b == self and not (seguro and seguro.dueno == self) then bajo.b = nil end
	end)
	-- Si el botón se va (se cierra su página o su ventana), el seguro se va con él.
	b:HookScript("OnHide", function(self)
		if bajo.b == self then bajo.b = nil end
		if seguro and seguro.dueno == self then soltarSeguro() end
	end)
	return b
end

-- Los botones del juego que abren cada ventana (Forever trae los dos de
-- Clásico; la interfaz moderna, uno para ambas). Uno apagado (por ejemplo,
-- los talentos antes del nivel en que se abren) no haría nada: sigue el otro.
local MICRO = {
	talentos = { "TalentMicroButton", "PlayerSpellsMicroButton" },
	hechizos = { "SpellbookMicroButton", "PlayerSpellsMicroButton" },
	oficios = { "ProfessionMicroButton", "SpellbookMicroButton", "PlayerSpellsMicroButton" }, -- 1.7.2 (38)
	bolsas = { "MainMenuBarBackpackButton" },
	legado = { "LegacyMicroButton" },
	comunidades = { "GuildMicroButton", "CommunitiesMicroButton" }, -- Hermandad y comunidades (1.2.3)
}

function K.AbrirJuego(cual)
	if cual == "clicLanzar" then
		local cmd = rawget(_G, "SLASH_CLICKCASTING1")
		if type(cmd) == "string" and cmd ~= "" and type(rawget(_G, "ToggleClickBindingFrame")) == "function" then
			return { type = "macro", macrotext = cmd }
		end
		return nil
	end
	for _, nombre in ipairs(MICRO[cual] or {}) do
		local b = rawget(_G, nombre)
		if type(b) == "table" and b.Click and not (b.IsEnabled and not b:IsEnabled()) then
			return { type = "click", clickbutton = b }
		end
	end
	return nil
end

-- Para las piezas que arman botones desde datos: { texto, alClic, seguro, trasClic }.
function K.SeguroDe(b, d)
	if not b then return end
	b.alfaTrasClic = d and d.trasClic or nil
	if (d and d.seguro) or b.alfaConSeguro then K.Seguro(b, d and d.seguro or nil) end
end

local ACCION_DE = { talentos = "TOGGLETALENTS", hechizos = "TOGGLESPELLBOOK", bolsas = "OPENALLBAGS" }

function K.TeclaJuego(accion)
	accion = ACCION_DE[accion] or accion
	if not (GetBindingKey and accion) then return nil end
	local ok, k = pcall(GetBindingKey, accion)
	if not ok or type(k) ~= "string" or k == "" then return nil end
	return textoDeTecla(k) or k
end
