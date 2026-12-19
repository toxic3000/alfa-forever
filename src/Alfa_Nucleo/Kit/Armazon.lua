-- Alfa - Kit: el armazón de la ventana de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: el armazón de las ventanas grandes de Alfa, escrito para el Kit (antes
-- lo daban los Widgets del motor). Mismo aspecto y mismos campos que leen las
-- páginas (f.Body, f.BodyWidth, f.psViewH, f.Scroll, f.Content, f.Search,
-- f.Title, f.Subtitle, f.Close, f.TabRow, f.Footer...), pintado solo con el
-- Kit (K.Piel, K.Piezas, K.Color, K.Letra...).
--   local Ar = AlfaNucleo.Kit.Armazon
--
-- Dos maneras de armar una ventana (Ar.Ventana(nombre, op)):
--   op.top = true   la ventana principal: la cabecera (lobo, ALFA, tu personaje,
--                   el buscador, la X), las secciones (op.lateral: en una barra a
--                   la izquierda; si no, una fila de botones), las pastillas o el
--                   título de la página, sus pestañas, el cuerpo y el pie con la
--                   versión y el Discord.
--   sin top         la ventana con barra lateral clásica (y op.rail: un riel de
--                   secciones a su izquierda): la marca y el buscador en la barra,
--                   la lista de la barra (Ar.Nav), la cabecera con el título, las
--                   pestañas, el cuerpo y el pie.
-- Medidas: Ar.MEDIDAS (las de la ventana clásica, según el estilo), Ar.ARRIBA
-- (la principal) y Ar.LADO (su barra lateral).

local _, N = ...
local K = N.Kit
local Ar = {}
K.Armazon = Ar

local L = K.L
local type, ipairs, pairs, floor, ceil, max, min, abs = type, ipairs, pairs, math.floor, math.ceil, math.max, math.min, math.abs
local format, upper = string.format, string.upper

local P, Pi -- las piezas y la piel (otros archivos del Kit; cargan antes)
local function piezas() P = P or K.Piezas return P end
local function piel() Pi = Pi or K.Piel return Pi end

local BLANCO = "white"
local PUNTOS = "  \194\183  "
local ELIPSIS = "\226\128\166"

---------------------------------------------------------------------------
-- Medidas
---------------------------------------------------------------------------
-- La ventana clásica, en el estilo de la casa. Los estilos del juego cambian
-- algunas (Pi.Metrica): la ventana toma las suyas al armarse.
local CASA = {
	width = 960, height = 680, sidebar = 240, header = 112, tabs = 40, footer = 56, pad = 32,
	side = 24,  -- el borde izquierdo de lo que va en la barra
	top = 152,  -- cabecera + pestañas: donde empiezan la lista y el cuerpo
	rail = 88,  -- el riel de secciones (op.rail)
	brand = 69, -- donde termina la marca de una ventana con riel
	foot = 23,  -- la línea de la versión
}
local POR_ESTILO = { width = "shellW", height = "shellH", sidebar = "shellSidebar", header = "shellHeader",
	tabs = "shellTabs", footer = "shellFooter", pad = "shellPad" }
local function medida(k)
	local clave = POR_ESTILO[k]
	if clave then return piel().Metrica(clave, CASA[k]) end
	if k == "top" then return medida("header") + medida("tabs") end
	return CASA[k]
end
Ar.MEDIDAS = setmetatable({}, { __index = function(_, k) return medida(k) end })
local SH = Ar.MEDIDAS

-- La ventana principal y su barra lateral (op.lateral).
local ARRIBA = { width = 940, height = 700, header = 76, nav = 54, pills = 46, tabs = 36, footer = 52, emblem = 40 }
local LADO = { width = 200, row = 40, gap = 2, pad = 12, pageHead = 74, icon = 40 }
Ar.ARRIBA, Ar.LADO = ARRIBA, LADO

local FILA_NAV, SEPARADOR_NAV = 36, 17
local FILA_RIEL = 56
local ALTO_PASTILLA, ENTRE_PASTILLAS, ENTRE_FILAS_PASTILLAS = 28, 6, 6
local LINEAS_SUBTITULO, ALTO_SUBTITULO = 2, 32
local ESCALA_PISTA, ESCALA_MIN, ESCALA_MAX, ESCALA_PASO = 64, 0.7, 1.4, 0.05

---------------------------------------------------------------------------
-- Ayudantes
---------------------------------------------------------------------------
local function texto(padre, rol, color, capa) return K.TextoAspecto(padre, rol, color, capa) end
local function textura(padre, capa, medio, color, sub) return K.TexturaAspecto(padre, capa, medio, color, sub) end

-- Lo que mide un texto sin límites de ancho (con `t` puesto antes si se da).
local function medir(fs, t)
	if t then fs:SetText(t) end
	local w = fs.GetUnboundedStringWidth and K.AlDia(fs):GetUnboundedStringWidth() or K.AlDia(fs):GetStringWidth()
	return type(w) == "number" and w or 0
end

-- Lo que piden las letras de un texto de una línea a `tam` puntos: el piso de
-- una pestaña cuando el juego todavía no la dibujó y mide de menos.
local function porLetras(t, tam)
	if type(t) ~= "string" or (issecretvalue and issecretvalue(t)) then return 0 end
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local suma, i, n = 0, 1, #t
	while i <= n do
		local c, sig = t:byte(i), t:byte(i + 1)
		if c < 128 then
			if c == 32 then suma = suma + 0.3
			elseif c >= 65 and c <= 90 then suma = suma + 0.72
			elseif c >= 97 and c <= 122 then suma = suma + 0.56
			elseif c >= 48 and c <= 57 then suma = suma + 0.62
			else suma = suma + 0.4 end
			i = i + 1
		elseif c >= 0xE0 then
			suma = suma + 1.0
			i = i + (c >= 0xF0 and 4 or 3)
		else
			if c == 0xD0 and sig and sig <= 0xAF then suma = suma + 0.78
			elseif c == 0xD0 or c == 0xD1 then suma = suma + 0.68
			else suma = suma + 0.64 end
			i = i + 2
		end
	end
	return suma * (tam or 12)
end

local function anchoDePestana(fs, t)
	local _, tam = fs:GetFont()
	return max(medir(fs), porLetras(t, type(tam) == "number" and tam or 12))
end

-- El globo de un botón del armazón: su título (b.psTip) y sus líneas.
local function mostrarGlobo(b)
	if b.psTip then piezas().Globo(b, b.psTipAnchor or "ANCHOR_TOP", b.psTip, b.psTipLines) end
end
local function quitarGlobo(b) piezas().OcultarGlobo(b) end

-- Un pintor que además se puede volver a correr a mano (b.alfaPintor(b)).
local function conPintor(obj, fn)
	obj.alfaPintor = fn
	return K.Pintar(obj, fn)
end

-- Arrastrar `zona` mueve la ventana `f`.
local function arrastra(f, zona)
	zona:EnableMouse(true)
	zona:RegisterForDrag("LeftButton")
	zona:SetScript("OnDragStart", function() f:StartMoving() end)
	zona:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
end

-- Cortar un texto que envuelve a `lineas` líneas: las últimas palabras se van
-- y queda «…».
local function acomodarLineas(fs, t, lineas)
	fs:SetText(t)
	if fs:GetNumLines() <= lineas then return end
	local palabras = {}
	for p in t:gmatch("%S+") do palabras[#palabras + 1] = p end
	for k = #palabras - 1, 1, -1 do
		fs:SetText(table.concat(palabras, " ", 1, k):gsub("[,;:%.%s]+$", "") .. ELIPSIS)
		if fs:GetNumLines() <= lineas then return end
	end
end

local function version()
	local v = AlfaBase and AlfaBase.version
	if not v and C_AddOns and C_AddOns.GetAddOnMetadata then v = C_AddOns.GetAddOnMetadata("Alfa", "Version") end
	return tostring(v or "dev")
end
local function lineaVersion() return L["Versión"] .. " " .. version() end

---------------------------------------------------------------------------
-- Lo que no es de una ventana en particular
---------------------------------------------------------------------------
-- Lo que ocupa Alfa en memoria (KB), o nil si el juego no lo dice.
function Ar.Memoria()
	if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return nil end
	if not pcall(UpdateAddOnMemoryUsage) then return nil end
	local ok, kb = pcall(GetAddOnMemoryUsage, "Alfa")
	if ok and type(kb) == "number" then return kb end
	return nil
end

-- La etapa de la versión («Beta») junto a la versión, o nada. Alfa publica
-- versiones estables: Ar.etapa queda vacía. -> el ancho de la insignia (0 sin ella).
Ar.etapa = nil
function Ar.PonerEtapa(c)
	if not Ar.etapa then
		c:Hide()
		return 0
	end
	return piezas().PonerChip(c, upper(L[Ar.etapa]), "warning")
end

-- Que la ventana quepa siempre en la pantalla: la escala elegida es un techo.
function Ar.AjustarEscala(f, quiere)
	quiere = tonumber(quiere) or 1
	local pw, ph = UIParent and UIParent:GetWidth(), UIParent and UIParent:GetHeight()
	local w, h = tonumber(f:GetWidth()), tonumber(f:GetHeight())
	pw, ph = tonumber(pw), tonumber(ph)
	if not (pw and ph and w and h) or w <= 0 or h <= 0 or pw <= 16 or ph <= 16 then return quiere end
	local cabe = min((pw - 16) / w, (ph - 16) / h)
	if cabe < quiere then quiere = max(0.5, cabe) end
	return quiere
end

-- «a · b · c» en `fs` sin cortarse: si no cabe, se van las partes en el orden
-- de `quitar` (sus índices) hasta que quepa. Nunca deja «…».
function Ar.AjustarPartes(fs, partes, quitar)
	local vivas = {}
	for i = 1, #partes do vivas[i] = true end
	local function unir()
		local out = {}
		for i = 1, #partes do if vivas[i] then out[#out + 1] = partes[i] end end
		return table.concat(out, PUNTOS)
	end
	fs:SetText(unir())
	local ancho = fs.GetWidth and fs:GetWidth() or 0
	local mide = fs.GetUnboundedStringWidth or fs.GetStringWidth
	if not (mide and ancho and ancho > 1) then return end
	for _, i in ipairs(quitar or {}) do
		if mide(fs) <= ancho + 0.5 then return end
		if vivas[i] then
			vivas[i] = false
			fs:SetText(unir())
		end
	end
end

---------------------------------------------------------------------------
-- La lista de la barra lateral (ventana clásica)
---------------------------------------------------------------------------
local function filaNav(f, i)
	local b = f.navButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.NavScroll.Child)
	b:SetHeight(FILA_NAV)
	piezas().Resalte(b)
	-- La fila elegida: en la casa el acento al 10 %, en los otros el lavado de elegido.
	b.Selected = b:CreateTexture(nil, "BACKGROUND")
	b.Selected:SetTexture(K.Medio(BLANCO))
	b.Selected:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Selected:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	K.Pintar(b.Selected, function(t)
		t:SetWidth((f.psSidebar or SH.sidebar) - 1)
		if piel().Clave() == "alfa" then
			local r, g, bb = K.Acento()
			t:SetVertexColor(r, g, bb, 0.1)
		elseif t.SetGradient and CreateColor then
			local r, g, bb, a = piel().Lavado("selected")
			t:SetGradient("HORIZONTAL", CreateColor(r, g, bb, a), CreateColor(r, g, bb, a))
		else
			t:SetVertexColor(piel().Lavado("selected"))
		end
	end)
	b.Bar = b:CreateTexture(nil, "ARTWORK")
	b.Bar:SetTexture(K.Medio(BLANCO))
	b.Bar:SetWidth(2)
	b.Bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	K.Colorear(b.Bar, "accent")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(16, 16)
	b.Icon:SetPoint("LEFT", b, "LEFT", SH.side, 0)
	-- Hasta dos líneas (caben en los 36 de la fila); más, se corta.
	b.Label = texto(b, "body", "textDim")
	b.Label:SetWordWrap(true)
	b.Label:SetMaxLines(2)
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 12, 0)
	b.Count = texto(b, "number", "textMuted")
	b.Count:SetJustifyH("RIGHT")
	b.Count:SetPoint("RIGHT", b, "RIGHT", -SH.side, 0)
	-- Un punto de aviso: algo de esa página pide tu atención.
	b.Dot = b:CreateTexture(nil, "ARTWORK")
	b.Dot:SetTexture(K.Medio("circle"))
	b.Dot:SetSize(6, 6)
	b.Dot:SetPoint("RIGHT", b, "RIGHT", -SH.side, 0)
	K.Colorear(b.Dot, "warning")
	b.Dot:Hide()
	b:SetScript("OnClick", function(self) if f.psOnNav and not self.psHeading then f.psOnNav(self.psKey) end end)
	f.navButtons[i] = b
	return b
end

local function pintarFilaNav(b, item, on)
	b.psKey = item.key
	local vacia = item.count == 0
	b.Icon:SetTexture(K.Medio(item.icon or "compact"))
	b.Label:SetText(item.label)
	b.Count:SetText(item.count or "")
	b.Count:SetShown(item.count ~= nil and not vacia)
	b.Dot:SetShown(item.dot and true or false)
	if item.dot then b.Count:Hide() end
	b.Selected:SetShown(on)
	b.Bar:SetShown(on)
	-- Los estilos del juego marcan la fila con su propio arte.
	if piel().JuegoFila(b, on, "navLit", 10) then
		b.Selected:Hide()
		b.Bar:Hide()
	end
	K.Colorear(b.Label, on and "text" or (vacia and "textMuted" or "navRest"))
	K.Colorear(b.Icon, on and "accent" or (vacia and "textMuted" or "textDim"))
	b:SetAlpha((vacia and not on) and 0.55 or 1)
	b.psEmpty = vacia
	b.psHeading = item.heading and true or false
	b.Icon:SetShown(not item.heading)
	b.Label:ClearAllPoints()
	if item.heading then
		b.Label:SetPoint("LEFT", b, "LEFT", SH.side, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -SH.side, 0)
		K.Colorear(b.Label, "textMuted")
		b:SetAlpha(1)
		b:Disable()
	else
		-- El nombre termina antes de la cuenta (o el punto).
		local reserva = 0
		if b.Dot:IsShown() then reserva = 6 + 8
		elseif b.Count:IsShown() then reserva = ceil(medir(b.Count)) + 8 end
		b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 12, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -(SH.side + reserva), 0)
		b:Enable()
	end
end

-- Lo que puede ocupar la lista: de su primera fila a la línea del pie.
function Ar.AltoNav(f)
	if not rawget(f, "psNavTop") then return 0 end
	return f:GetHeight() - 2 - f.psNavTop - SH.footer
end

-- items: { { key, label, icon, count, dot } | { heading = true, label } | { separator = true } };
-- `activo` va marcado. La lista se desplaza si no cabe y la elegida se ve.
function Ar.Nav(f, items, activo, alElegir)
	f.psOnNav = alElegir
	local sf = rawget(f, "NavScroll")
	if not sf then return end -- la ventana principal no tiene lista: Ar.Secciones
	local y, yActivo = 0, nil
	local rayas = rawget(f, "navRules") or {}
	f.navRules = rayas
	local nb, nr = 0, 0
	for _, item in ipairs(items) do
		if item.separator then
			nr = nr + 1
			local t = rayas[nr]
			if not t then
				t = piezas().Divisor(sf.Child)
				rayas[nr] = t
			end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", SH.side, -(y + 8))
			t:SetPoint("TOPRIGHT", sf.Child, "TOPRIGHT", -SH.side, -(y + 8))
			t:Show()
			y = y + SEPARADOR_NAV
		else
			nb = nb + 1
			local b = filaNav(f, nb)
			local on = item.key == activo
			pintarFilaNav(b, item, on)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", 0, -y)
			b:SetPoint("TOPRIGHT", sf.Child, "TOPRIGHT", 0, -y)
			b:Show()
			if on then yActivo = y end
			y = y + FILA_NAV
		end
	end
	for i = nb + 1, #f.navButtons do f.navButtons[i]:Hide() end
	for i = nr + 1, #rayas do rayas[i]:Hide() end
	local vista = Ar.AltoNav(f)
	sf.Child:SetWidth((f.psSidebar or SH.sidebar) - 1)
	piezas().AltoDesplazable(sf, y, vista)
	-- Una elección nueva se trae a la vista; repintar la misma deja el lugar.
	if yActivo and activo ~= sf.psActive then
		local va = sf:GetVerticalScroll()
		if yActivo < va then
			piezas().DesplazarA(sf, yActivo)
		elseif yActivo + FILA_NAV > va + vista then
			piezas().DesplazarA(sf, yActivo + FILA_NAV - vista)
		end
	end
	sf.psActive = activo
end

---------------------------------------------------------------------------
-- El cuerpo: de debajo de las pestañas (o lo de arriba) al pie
---------------------------------------------------------------------------
local function acomodarCuerpo(f)
	local conPestanas, conPie = f.TabRow:IsShown(), f.Footer:IsShown()
	f.Content:ClearAllPoints()
	if f.psTop then
		f.Content:SetPoint("TOPLEFT", conPestanas and f.TabRow or f.PillRow, "BOTTOMLEFT", 0, 0)
		f.Content:SetPoint("BOTTOMRIGHT", f.Footer, conPie and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
		local resto = (conPestanas and ARRIBA.tabs or 0) + (conPie and ARRIBA.footer or 0)
		if rawget(f, "psLateral") then
			-- La cabecera de la página y la fila de pastillas miden lo que traen.
			local cabeza = f.PageHead:GetHeight() or LADO.pageHead
			local fila = f.PillRow:GetHeight() or 0
			f.psViewH = f:GetHeight() - 2 - ARRIBA.header - cabeza - fila - resto
		else
			f.psViewH = f:GetHeight() - 2 - ARRIBA.header - ARRIBA.nav - ARRIBA.pills - resto
		end
		return
	end
	f.Content:SetPoint("TOPLEFT", conPestanas and f.TabRow or f.Header, "BOTTOMLEFT", 0, 0)
	f.Content:SetPoint("BOTTOMRIGHT", f.Footer, conPie and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
	f.psViewH = f:GetHeight() - SH.header - (conPestanas and SH.tabs or 0) - (conPie and SH.footer or 0)
end

-- El cuerpo con `alto` de contenido (lo que se desplaza).
function Ar.Cuerpo(f, alto)
	f.Body:SetWidth(f.BodyWidth + SH.pad * 2)
	piezas().AltoDesplazable(f.Scroll, alto, f.psViewH)
end

-- El grabado del lobo detrás del cuerpo (para los estados vacíos).
function Ar.MarcaAgua(f, si)
	f.Watermark:SetShown(si and true or false)
end

---------------------------------------------------------------------------
-- Pestañas de la página
---------------------------------------------------------------------------
local function pestana(f, i)
	local t = f.tabButtons[i]
	if t then return t end
	t = CreateFrame("Button", nil, f.TabRow)
	t:SetHeight(SH.tabs)
	t.Label = texto(t, "label", "textDim")
	t.Label:SetPoint("CENTER", t, "CENTER", 0, 0)
	piel().Pintar(t, "tab")
	t:SetScript("OnClick", function(self) if f.psOnTab then f.psOnTab(self.psKey) end end)
	f.tabButtons[i] = t
	return t
end

-- tabs: { { key, label } } o nil (sin fila; el cuerpo sube). Una sola pestaña
-- no es elección: tampoco lleva fila (salvo f.psKeepOneTab).
function Ar.Pestanas(f, tabs, activa, alElegir)
	f.psOnTab = alElegir
	local n = tabs and #tabs or 0
	if n == 1 and not f.psKeepOneTab then n = 0 end
	local x = SH.pad - 12
	for i = 1, n do
		local t = pestana(f, i)
		local dato = tabs[i]
		t.psKey = dato.key
		t.Label:SetText(dato.label)
		local on = dato.key == activa
		piel().PestanaElegida(t, on)
		-- En los estilos del juego, su pestaña con su letra chica y 40 más ancha;
		-- la de la casa, 24 más ancha y el nombre al centro.
		local delJuego = piel().JuegoPestana(t, on, t.Label)
		if not delJuego then
			t.Label:ClearAllPoints()
			t.Label:SetPoint("CENTER", t, "CENTER", 0, 0)
		end
		K.Letra(t.Label, delJuego and "small" or "label")
		t:SetWidth(floor(anchoDePestana(t.Label, dato.label) + (delJuego and 40 or 24) + 0.5))
		K.Colorear(t.Label, on and "text" or (delJuego and "tabRest" or "textDim"))
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", f.TabRow, "BOTTOMLEFT", x, 0)
		t:Show()
		x = x + t:GetWidth() + 4
	end
	for i = n + 1, #f.tabButtons do f.tabButtons[i]:Hide() end
	f.TabRow:SetShown(n > 0 or f.psKeepTabRow and true or false)
	acomodarCuerpo(f)
	-- Un cuadro después, ya dibujadas, se miden otra vez: si alguna quedó
	-- angosta para su texto (ruso, alemán), se rehace la fila.
	f.psTabsArgs = { tabs, activa, alElegir }
	if n > 0 and not f.psTabsRemidiendo and not f.psTabsPendiente and N.Despues then
		f.psTabsPendiente = true
		N.Despues(0, function()
			f.psTabsPendiente = nil
			local args = f.psTabsArgs
			if not (args and f:IsShown()) then return end
			local corta = false
			for k = 1, #f.tabButtons do
				local t = f.tabButtons[k]
				if t:IsShown() and medir(t.Label) + 12 > (t:GetWidth() or 0) then corta = true break end
			end
			if not corta then return end
			f.psTabsRemidiendo = true
			Ar.Pestanas(f, args[1], args[2], args[3])
			f.psTabsRemidiendo = nil
		end)
	end
end

---------------------------------------------------------------------------
-- El pie: botones a la izquierda y a la derecha
---------------------------------------------------------------------------
local function botonDePie(f, lado, i, fantasma)
	local lista = f.footerButtons[lado]
	local b = lista[i]
	if b and (b.psGhost and true or false) == fantasma then return b end
	if b then b:Hide() end
	b = piezas().Boton(f.Footer, "", nil, { ghost = fantasma })
	b.psTight = fantasma or nil
	b.psSetText = piezas().TextoBoton
	lista[i] = b
	return b
end

-- Un botón fantasma del pie con su ícono solo (su nombre, en el globo) o con
-- su nombre otra vez.
local SOLO_ICONO = 28
local function soloIcono(b, si)
	local icono = rawget(b, "Icon")
	if si and icono and not b.alfaSoloIcono then
		b.alfaSoloIcono = true
		b.Label:Hide()
		icono:ClearAllPoints()
		icono:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:SetWidth(SOLO_ICONO)
		if b.psTip == nil then b.psTip, b.alfaGloboPie = b.alfaEtiqueta, true end
	elseif not si and b.alfaSoloIcono then
		b.alfaSoloIcono = nil
		b.Label:Show()
		if b.alfaGloboPie then b.psTip, b.alfaGloboPie = nil, nil end
	end
end

-- Lo que ocupan los botones de un lado (y su margen hasta el borde).
local function anchoLado(f, lado)
	local lista, total, n = f.footerButtons[lado], 0, 0
	for _, b in ipairs(lista) do
		if b:IsShown() then
			total, n = total + (b:GetWidth() or 0), n + 1
		end
	end
	if n == 0 then return 0, 0 end
	local borde = SH.pad
	if lado == "left" and lista[1] and lista[1].psGhost then borde = borde - 8 end
	return borde + total + 8 * (n - 1), n
end

-- Los botones del pie miden su texto con la letra de ahora (con «Letra más
-- grande» o el texto al 140 % crecen) y, si los de la izquierda ya no caben
-- junto a los de la derecha (y la versión con el Discord), los fantasmas que
-- tienen ícono quedan con el ícono solo. Nunca un texto cortado ni encimado.
local function acomodarPie(f)
	if f.alfaAcomodandoPie then return end
	f.alfaAcomodandoPie = true
	for _, lado in ipairs({ "left", "right" }) do
		for _, b in ipairs(f.footerButtons[lado]) do
			if b:IsShown() then
				soloIcono(b, false)
				if b.alfaEtiqueta and not b.psArmed then piezas().TextoBoton(b, b.alfaEtiqueta) end
			end
		end
	end
	local ancho = f.Footer:GetWidth()
	if ancho and ancho > 1 then
		local izq = anchoLado(f, "left")
		local der, nDer = anchoLado(f, "right")
		local estado = 0
		if f.psTop then
			-- Lo que ocupa la versión: su texto, su etapa y el Discord, con sus huecos.
			estado = medir(f.Status, lineaVersion()) + 6 + (f.Discord:GetWidth() or 0) + (nDer > 0 and 18 or SH.pad)
			if f.Stage:IsShown() then estado = estado + (f.Stage:GetWidth() or 0) + 8 end
		end
		if izq + 16 + der + estado > ancho then
			for _, b in ipairs(f.footerButtons.left) do
				if b:IsShown() and b.psGhost then soloIcono(b, true) end
			end
		end
	end
	f.alfaAcomodandoPie = nil
end

-- izquierda, derecha: { { label, onClick, opts = { confirm, ghost, primary, icon } } }.
-- Sin ningún botón el pie se va y el cuerpo llega hasta abajo.
function Ar.Pie(f, izquierda, derecha)
	f.Footer:SetShown(#(izquierda or {}) + #(derecha or {}) > 0)
	acomodarCuerpo(f)
	for _, lado in ipairs({ "left", "right" }) do
		local datos = (lado == "left" and izquierda or derecha) or {}
		local lista = f.footerButtons[lado]
		local antes
		for i, d in ipairs(datos) do
			local op = d.opts
			local fantasma = op and op.ghost and true or false
			if f.psTop and op and op.primary then fantasma = false end
			local b = botonDePie(f, lado, i, fantasma)
			soloIcono(b, false)
			b.alfaEtiqueta = d.label
			b.psPrimary = op and op.primary
			b.psArmed = nil
			if not b.alfaConPie then
				-- Un botón que sale o se va (el de «Deshacer») cambia lo que cabe.
				b.alfaConPie = true
				b:HookScript("OnShow", function() acomodarPie(f) end)
				b:HookScript("OnHide", function() acomodarPie(f) end)
			end
			if op and op.icon then
				if not rawget(b, "Icon") then
					b.Icon = b:CreateTexture(nil, "ARTWORK")
					b.Icon:SetSize(13, 13)
				end
				b.Icon:SetTexture(K.Medio(op.icon))
				b.Icon:Show()
			elseif rawget(b, "Icon") then
				b.Icon:Hide()
				b.Icon = nil
			end
			piezas().TextoBoton(b, d.label)
			if op and op.confirm then
				piezas().Confirmar(b, d.label, d.onClick)
			else
				b:SetScript("OnClick", d.onClick)
			end
			piel().Repintar(b)
			piezas().RepintarBoton(b)
			b:ClearAllPoints()
			if lado == "left" then
				if antes then b:SetPoint("LEFT", antes, "RIGHT", 8, 0)
				else b:SetPoint("LEFT", f.Footer, "LEFT", SH.pad - (fantasma and 8 or 0), 0) end
			else
				if antes then b:SetPoint("RIGHT", antes, "LEFT", -8, 0)
				else b:SetPoint("RIGHT", f.Footer, "RIGHT", -SH.pad, 0) end
			end
			b:Show()
			antes = b
		end
		for i = #datos + 1, #lista do lista[i]:Hide() end
	end
	acomodarPie(f)
	if not f.alfaPieConLetra then
		-- Otra letra u otro tamaño de texto: el pie mide otra vez.
		f.alfaPieConLetra = true
		K.AlCambiarEstilo(function()
			acomodarPie(f)
			if f.psTop then Ar.EstadoArriba(f) end
		end)
	end
	if f.psTop then Ar.EstadoArriba(f) end
end

---------------------------------------------------------------------------
-- La escala de la ventana en su cabecera (ventana clásica con op.scalePath):
-- su nombre, una pista chica y el valor. El valor sigue al arrastre; la
-- ventana cambia al soltar (la pista está dentro de lo que escala) y la rueda
-- la mueve de a un paso. Clic derecho: la de fábrica.
---------------------------------------------------------------------------
local function redondear(v, paso) return floor(v / paso + 0.5) * paso end
local function porciento(v) return floor(v * 100 + 0.5) .. "%" end

function Ar.EscalaCabecera(f, ruta)
	local cabeza = f.Header
	local t = CreateFrame("Frame", nil, cabeza)
	t:SetHeight(20)
	t.Label = texto(t, "small", "textMuted")
	t.Label:SetText(L["Escala de los menús"])
	t.Value = texto(t, "number", "textDim")
	t.Value:SetJustifyH("RIGHT")
	-- La pista, lo lleno y la perilla.
	local s = CreateFrame("Slider", nil, t)
	s:SetOrientation("HORIZONTAL")
	s:SetSize(ESCALA_PISTA, 16)
	s:EnableMouseWheel(true)
	s:SetObeyStepOnDrag(true)
	t.Track = s:CreateTexture(nil, "BACKGROUND")
	t.Track:SetTexture(K.Medio(BLANCO))
	t.Track:SetPoint("LEFT", s, "LEFT", 0, 0)
	t.Track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	t.Fill = s:CreateTexture(nil, "ARTWORK")
	t.Fill:SetTexture(K.Medio(BLANCO))
	t.Fill:SetPoint("LEFT", t.Track, "LEFT", 0, 0)
	t.Thumb = s:CreateTexture(nil, "OVERLAY")
	t.Thumb:SetTexture(K.Medio("circle"))
	s:SetThumbTexture(t.Thumb)
	t.Slider = s
	s:SetMinMaxValues(ESCALA_MIN, ESCALA_MAX)
	s:SetValueStep(ESCALA_PASO)
	t.Thumb:SetSize(9, 9)
	local function dibujar(v)
		v = v or s:GetValue()
		t.Fill:SetWidth(max(0.01, ESCALA_PISTA * (v - ESCALA_MIN) / (ESCALA_MAX - ESCALA_MIN)))
		t.Value:SetText(porciento(v))
	end
	function t.Refresh()
		local v = N.Ajuste(ruta)
		if type(v) ~= "number" then v = 1 end
		t.psRefreshing = true
		s:SetValue(min(ESCALA_MAX, max(ESCALA_MIN, v)))
		t.psRefreshing = false
		dibujar()
	end
	function t.Place()
		local anchoValor = ceil(max(medir(t.Value, porciento(ESCALA_MAX)), medir(t.Value, porciento(1))))
		dibujar()
		t.Value:SetWidth(anchoValor)
		-- De derecha a izquierda: el porcentaje pegado a la orilla, la pista a 10
		-- de él y el nombre a 10 de la pista; el control mide lo que suman.
		local derecha = t
		for i, pieza in ipairs({ t.Value, s, t.Label }) do
			pieza:ClearAllPoints()
			pieza:SetPoint("RIGHT", derecha, i == 1 and "RIGHT" or "LEFT", i == 1 and 0 or -10, 0)
			derecha = pieza
		end
		t:SetWidth(ceil(medir(t.Label)) + anchoValor + ESCALA_PISTA + 2 * 10)
		t:ClearAllPoints()
		-- Donde la X dejó la cabecera, la escala tampoco cabe.
		local enCabeza = f.Close:GetParent() == cabeza
		t:SetShown(enCabeza or not f.Close:IsShown())
		if f.Close:IsShown() and enCabeza then
			t:SetPoint("RIGHT", f.Close, "LEFT", -14, 0)
		else
			t:SetPoint("TOPRIGHT", cabeza, "TOPRIGHT", -SH.pad, -16)
		end
		if t:IsShown() then
			f.Title:SetPoint("TOPRIGHT", t, "TOPLEFT", -16, -16)
		else
			f.Title:SetPoint("TOPRIGHT", cabeza, "TOPRIGHT", -(12 + 28 + 12), -32)
		end
	end
	K.Pintar(t.Track, function(x) x:SetHeight(3) x:SetVertexColor(piel().Lavado("track")) end)
	K.Pintar(t.Fill, function(x) x:SetHeight(3) x:SetVertexColor(K.Acento()) end)
	K.Pintar(t.Thumb, function(x) x:SetVertexColor(K.Color("text")) end)
	s:SetScript("OnValueChanged", function(_, v, delJugador)
		v = redondear(v, ESCALA_PASO)
		dibujar(v)
		if delJugador and not t.psRefreshing then t.psPending = v end
	end)
	s:SetScript("OnMouseUp", function(_, boton)
		local v = t.psPending
		t.psPending = nil
		if boton == "RightButton" then
			N.PonerAjuste(ruta, nil)
		elseif v ~= nil and N.Ajuste(ruta) ~= v then
			N.PonerAjuste(ruta, v)
		end
	end)
	s:SetScript("OnMouseWheel", function(_, d)
		local v = redondear((N.Ajuste(ruta) or 1) + d * ESCALA_PASO, ESCALA_PASO)
		N.PonerAjuste(ruta, min(ESCALA_MAX, max(ESCALA_MIN, v)))
	end)
	s.psTip = L["Escala de los menús"]
	s.psTipLines = { L["El menú de guías y esta ventana; se aplica al soltar. Clic derecho para restablecer."] }
	s:SetScript("OnEnter", mostrarGlobo)
	s:SetScript("OnLeave", quitarGlobo)
	N.Escuchar("SETTING_CHANGED", function(p)
		if p == ruta or p == "" or p == "ui" or p == nil then t.Refresh() end
	end)
	t.Place()
	t.Refresh()
	return t
end

---------------------------------------------------------------------------
-- La ventana principal: secciones, pastillas, cabecera de la página
---------------------------------------------------------------------------
local principales = setmetatable({}, { __mode = "k" }) -- para la tarjeta de tu personaje

-- Un botón de sección de la fila de arriba: su ícono y su nombre; el elegido
-- sobre el fondo elevado con la barra del acento debajo.
local function botonSeccion(f, i)
	local b = f.sectionButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.Nav)
	b:SetHeight(40)
	local c = piel().CORTE.control
	b.Ground = piel().Forma(b, c, c, "BACKGROUND", -6)
	b.Lit = piel().Forma(b, c, c, "HIGHLIGHT", 0)
	b.Bar = textura(b, "ARTWORK", nil, "accent")
	b.Bar:SetHeight(2)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	b.Bar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -c, 0)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(18, 18)
	b.Icon:SetPoint("LEFT", b, "LEFT", 12, 0)
	b.Label = texto(b, "heading", "textDim")
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 8, 0)
	b.Dot = textura(b, "OVERLAY", "circle", "warning")
	b.Dot:SetSize(6, 6)
	b.Dot:SetPoint("TOPRIGHT", b, "TOPRIGHT", -5, -5)
	b.Dot:Hide()
	conPintor(b, function(self)
		self.Lit:SetColor(piel().Lavado("hover"))
		self.Ground:SetColor(K.Color("panelAlt"))
		self.Ground:SetShown(self.psOn and true or false)
	end)
	b:SetScript("OnClick", function(self) if f.psOnSection then f.psOnSection(self.psKey) end end)
	b:SetScript("OnEnter", mostrarGlobo)
	b:SetScript("OnLeave", quitarGlobo)
	b.psTipAnchor = "ANCHOR_BOTTOM"
	f.sectionButtons[i] = b
	return b
end

-- Un botón de la barra lateral: ícono y nombre en una fila; el elegido sobre
-- un lavado del acento con su barra a la izquierda (en los estilos del juego,
-- su propia selección).
local function botonLado(f, i)
	local b = f.sectionButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.Nav)
	b:SetHeight(LADO.row)
	local c = piel().CORTE.control
	b.Ground = piel().Forma(b, c, c, "BACKGROUND", -6)
	b.Lit = piel().Forma(b, c, c, "HIGHLIGHT", 0)
	b.Bar = textura(b, "ARTWORK", nil, "accent")
	b.Bar:SetWidth(3)
	b.Bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -8)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 8)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(18, 18)
	b.Icon:SetPoint("LEFT", b, "LEFT", 14, 0)
	b.Label = texto(b, "body", "textDim")
	b.Label:SetJustifyH("LEFT")
	b.Label:SetWordWrap(true)
	if b.Label.SetMaxLines then b.Label:SetMaxLines(2) end
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 12, 0)
	-- (1.9.0, 1: el ancho del nombre es fijo —ver seccionesAlLado—; así el banco lo parte en renglones como el juego.)
	b.Dot = textura(b, "OVERLAY", "circle", "warning")
	b.Dot:SetSize(6, 6)
	b.Dot:SetPoint("RIGHT", b, "RIGHT", -12, 0)
	b.Dot:Hide()
	conPintor(b, function(self)
		self.Lit:SetColor(piel().Lavado("hover"))
		local r, g, bb = K.Acento()
		self.Ground:SetColor(r, g, bb, piel().Clave() == "alfa" and 0.13 or 0.10)
		local on = self.psOn and true or false
		local delJuego = piel().JuegoFila(self, on, "navLit", 6)
		self.Ground:SetShown(on and not delJuego and true or false)
		self.Bar:SetShown(on and not delJuego and true or false)
	end)
	b:SetScript("OnClick", function(self) if f.psOnSection then f.psOnSection(self.psKey) end end)
	b:SetScript("OnEnter", mostrarGlobo)
	b:SetScript("OnLeave", quitarGlobo)
	b.psTipAnchor = "ANCHOR_RIGHT"
	f.sectionButtons[i] = b
	return b
end

-- Las secciones en la barra lateral, de arriba abajo; las de `right` (Avisos
-- y Ajustes) hasta abajo, tras una línea, la primera de la lista al fondo.
local function seccionesAlLado(f, items, activa)
	local nav = f.Nav
	local x, ancho = LADO.pad, LADO.width - LADO.pad * 2
	local y, abajo = 6, {}
	-- 1.9.0 (textos, 1): un nombre largo (alemán, ruso, «Oficios y oro») baja a dos renglones y, con la letra
	-- grande o enorme, dos renglones no caben en 40 de alto: la fila crece con la letra, nunca por debajo de LADO.row.
	local fila = LADO.row
	for i, item in ipairs(items) do
		local b = botonLado(f, i)
		local on = item.key == activa
		b.psKey, b.psOn = item.key, on
		b.psTip = item.tip
		b.Icon:SetTexture(K.Medio(item.icon or "compact"))
		b.Label:SetText(item.label or "")
		K.Colorear(b.Icon, on and "accent" or "textDim")
		K.Colorear(b.Label, on and "text" or "navRest")
		K.Letra(b.Label, on and "heading" or "body")
		local _, tam = b.Label:GetFont()
		if tonumber(tam) then fila = math.max(fila, math.ceil(2 * (tam + 3) + 8)) end
		b.Dot:SetShown(item.dot and true or false)
		b:SetWidth(ancho)
		b.Label:SetWidth(ancho - 74) -- ícono (14 + 18) + hueco (12) + el punto de aviso (30)
	end
	for i, item in ipairs(items) do
		local b = f.sectionButtons[i]
		b:SetHeight(fila)
		b:ClearAllPoints()
		if item.right then
			abajo[#abajo + 1] = b
		else
			b:SetPoint("TOPLEFT", nav, "TOPLEFT", x, -y)
			y = y + fila + LADO.gap
		end
		b.alfaPintor(b)
		b:Show()
	end
	local yb = 8
	for _, b in ipairs(abajo) do
		b:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", x, yb)
		yb = yb + fila + LADO.gap
	end
	if f.SideRule then
		f.SideRule:ClearAllPoints()
		f.SideRule:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", x + 4, yb + 4)
		f.SideRule:SetPoint("BOTTOMRIGHT", nav, "BOTTOMLEFT", x + ancho - 4, yb + 4)
		f.SideRule:SetShown(#abajo > 0)
	end
	for i = #items + 1, #f.sectionButtons do f.sectionButtons[i]:Hide() end
end

-- items: { { key, label, icon, tip, dot, right } }: de izquierda a derecha (o
-- de arriba abajo con la barra lateral); `right` al otro extremo. Si los
-- nombres no caben en la fila, los botones quedan con su ícono solo.
function Ar.Secciones(f, items, activa, alElegir)
	if not rawget(f, "Nav") then return end
	f.psOnSection = alElegir
	if rawget(f, "psLateral") then return seccionesAlLado(f, items, activa) end
	local cabe = f:GetWidth() - 32
	local pide = 0
	for i, item in ipairs(items) do
		local b = botonSeccion(f, i)
		b.Label:SetText(item.label or "")
		item.psW = 12 + 18 + 8 + ceil(medir(b.Label)) + 14
		pide = pide + item.psW + 4
	end
	local soloIcono = pide > cabe
	local x, xd = 16, -16
	for i, item in ipairs(items) do
		local b = botonSeccion(f, i)
		local on = item.key == activa
		b.psKey, b.psOn = item.key, on
		b.psTip = item.tip or (soloIcono and item.label) or nil
		b.Icon:SetTexture(K.Medio(item.icon or "compact"))
		b.Label:SetShown(not soloIcono)
		K.Colorear(b.Icon, on and "accent" or "textDim")
		K.Colorear(b.Label, on and "text" or "navRest")
		b.Bar:SetShown(on)
		b.Ground:SetShown(on)
		b.Dot:SetShown(item.dot and true or false)
		local w = soloIcono and 42 or item.psW
		b:SetWidth(w)
		b:ClearAllPoints()
		if item.right then
			b:SetPoint("RIGHT", f.Nav, "RIGHT", xd, 0)
			xd = xd - w - 4
		else
			b:SetPoint("LEFT", f.Nav, "LEFT", x, 0)
			x = x + w + 4
		end
		b:Show()
	end
	for i = #items + 1, #f.sectionButtons do f.sectionButtons[i]:Hide() end
end

-- Una pastilla de página: borde en la línea; la elegida, llena del acento.
local function pintarPastilla(b)
	local on, sobre = b.psOn, b.psLit
	if on then
		local r, g, bb = K.Acento()
		b.Edge:SetColor(r, g, bb, 1)
		b.Inner:SetColor(r, g, bb, 1)
		K.Colorear(b.Label, nil)
		b.Label:SetTextColor(K.Color("onAccent"))
		K.Colorear(b.Icon, nil)
		b.Icon:SetVertexColor(K.Color("onAccent"))
	else
		b.Edge:SetColor(K.Color(sobre and "lineStrong" or "line"))
		b.Inner:SetColor(K.Color(sobre and "panelAlt" or "panel"))
		K.Colorear(b.Label, sobre and "text" or "textDim")
		K.Colorear(b.Icon, sobre and "text" or "textDim")
	end
	piel().PonerSombra(b.Label, not on)
end

local function pastilla(f, i)
	local b = f.pillButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.PillRow)
	b:SetHeight(ALTO_PASTILLA)
	b.Edge = piezas().Pildora(b, 40, ALTO_PASTILLA)
	b.Edge:SetAllPoints(b)
	b.Inner = piezas().Pildora(b, 38, ALTO_PASTILLA - 2)
	b.Inner:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
	b.Inner:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	b.Inner:SetFrameLevel(b.Edge:GetFrameLevel() + 1)
	b.Icon = b.Inner:CreateTexture(nil, "OVERLAY")
	b.Icon:SetSize(13, 13)
	b.Icon:SetPoint("LEFT", b, "LEFT", 12, 0)
	b.Label = texto(b.Inner, "label", "textDim")
	b.Dot = textura(b.Inner, "OVERLAY", "circle", "warning")
	b.Dot:SetSize(6, 6)
	b.Dot:SetPoint("TOPRIGHT", b, "TOPRIGHT", -6, -3)
	b.Dot:Hide()
	b:SetScript("OnClick", function(self) if f.psOnPill then f.psOnPill(self.psKey) end end)
	b:SetScript("OnEnter", function(self) self.psLit = true pintarPastilla(self) mostrarGlobo(self) end)
	b:SetScript("OnLeave", function(self) self.psLit = false pintarPastilla(self) quitarGlobo(self) end)
	K.Pintar(b, pintarPastilla)
	f.pillButtons[i] = b
	return b
end

-- Las pastillas que no caben bajan a otra fila; la fila crece y el cuerpo,
-- anclado debajo, baja con ella. f.psPillLeft deja lugar a la izquierda.
local function repartirPastillas(f)
	local fila = f.PillRow
	local lateral = rawget(f, "psLateral")
	local primero = SH.pad - 6 + (not lateral and rawget(f, "psPillLeft") or 0)
	local tope = (fila:GetWidth() or 0) - SH.pad + 6
	local x, y, filas = primero, 0, 1
	local arriba = lateral and 0 or (ARRIBA.pills - ALTO_PASTILLA) / 2
	for _, b in ipairs(f.pillButtons) do
		if b:IsShown() then
			local w = b:GetWidth()
			if tope > primero and x > primero and x + w > tope then
				x, y, filas = primero, y + ALTO_PASTILLA + ENTRE_FILAS_PASTILLAS, filas + 1
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", fila, "TOPLEFT", x, -(arriba + y))
			x = x + w + ENTRE_PASTILLAS
		end
	end
	f.psPillRows = filas
	local alto = ARRIBA.pills + (filas - 1) * (ALTO_PASTILLA + ENTRE_FILAS_PASTILLAS)
	-- Con la barra lateral, sin pastillas la fila no ocupa lugar.
	if lateral then
		local alguna = false
		for _, b in ipairs(f.pillButtons) do if b:IsShown() then alguna = true break end end
		alto = alguna and (ALTO_PASTILLA + 14 + (filas - 1) * (ALTO_PASTILLA + ENTRE_FILAS_PASTILLAS)) or 0.01
	end
	if abs((fila:GetHeight() or 0) - alto) > 0.5 then fila:SetHeight(alto) end
	return x
end

-- 1.5.1: un título largo (alemán, francés) no se mete bajo el «?» de Lya ni
-- sale de la cabecera: baja un escalón de la escala del aspecto (de «pagina» a
-- «display») y, si ni así cabe, se corta con «…». Deja lugar al «?» (O.LyaHelp
-- lo pone junto al título). -> el rol que quedó, true si cupo entero
Ar.ROLES_TITULO = { "pagina", "display" }
Ar.LUGAR_AYUDA = 22 + 8 + 4
function Ar.EncajarTitulo(f, ancho)
	local t = f.Title
	if not t then return nil end
	local cupo = max(40, floor((tonumber(ancho) or 0) - Ar.LUGAR_AYUDA))
	t:SetWidth(0)
	local rol, cabe = Ar.ROLES_TITULO[1], false
	for _, r in ipairs(Ar.ROLES_TITULO) do
		rol = r
		K.Letra(t, r)
		if medir(t) <= cupo then cabe = true break end
	end
	if not cabe then t:SetWidth(cupo) end
	f.psTituloRol, f.psTituloCabe = rol, cabe
	return rol, cabe
end

-- La cabecera de la página con la barra lateral: el ícono de la sección, el
-- título grande y, debajo, para qué sirve (hasta dos líneas, entero; si no
-- cabe en dos, se queda en el «?» de Lya).
local function acomodarCabezaPagina(f)
	local cabeza, pad = f.PageHead, SH.pad
	local izq = pad + (rawget(f, "psPillLeft") or 0)
	local icono = f.PageIcon
	local conIcono = icono and rawget(f, "psPageIcon") ~= nil
	if icono then
		icono:ClearAllPoints()
		icono:SetPoint("TOPLEFT", cabeza, "TOPLEFT", izq, -16)
		icono:SetShown(conIcono)
		if conIcono then icono.Glyph:SetTexture(K.Medio(f.psPageIcon)) end
	end
	local x = izq + (conIcono and LADO.icon + 14 or 0)
	f.Title:ClearAllPoints()
	f.Subtitle:ClearAllPoints()
	f.Title:SetPoint("TOPLEFT", cabeza, "TOPLEFT", x, -14)
	f.Title:SetShown((f.Title:GetText() or "") ~= "")
	local ancho = (cabeza:GetWidth() or 0) - x - pad
	if ancho < 40 then ancho = (f.BodyWidth or 600) - (x - pad) end
	Ar.EncajarTitulo(f, ancho)
	f.Subtitle:SetPoint("TOPLEFT", f.Title, "BOTTOMLEFT", 0, -4)
	f.Subtitle:SetWidth(ancho)
	f.Subtitle:SetWordWrap(true)
	if f.Subtitle.SetMaxLines then f.Subtitle:SetMaxLines(0) end
	f.Subtitle:SetText(f.psSubtitle or "")
	local hay = (f.psSubtitle or "") ~= ""
	f.Subtitle:SetShown(hay)
	local altoTitulo = ceil(K.AlDia(f.Title):GetStringHeight() or 22)
	if altoTitulo < 20 then altoTitulo = 26 end
	local altoSub = hay and ceil(K.AlDia(f.Subtitle):GetStringHeight() or 15) or 0
	local linea = ceil((select(2, f.Subtitle:GetFont()) or 12) * 1.35)
	if hay and altoSub > linea * 2 + 2 then
		f.Subtitle:Hide()
		f.psSubtitleHidden = true
		altoSub = 0
	else
		f.psSubtitleHidden = nil
	end
	local alto = max(LADO.pageHead - 8, 14 + altoTitulo + (altoSub > 0 and 4 + altoSub or 0) + 14)
	if abs((cabeza:GetHeight() or 0) - alto) > 0.5 then cabeza:SetHeight(alto) end
	if f.Content then acomodarCuerpo(f) end
end

-- La fila de las pastillas: ellas y luego el subtítulo en lo que queda; sin
-- pastillas, el título y su subtítulo. Junto a las pastillas la descripción
-- va completa o no va.
local function acomodarFilaPastillas(f)
	if rawget(f, "psLateral") then return acomodarCabezaPagina(f) end
	local fila, pad = f.PillRow, SH.pad
	local ultima
	for _, b in ipairs(f.pillButtons) do if b:IsShown() then ultima = b end end
	f.Title:ClearAllPoints()
	f.Subtitle:ClearAllPoints()
	if ultima then
		f.Title:Hide()
		f.Subtitle:SetPoint("LEFT", ultima, "RIGHT", 16, 0)
		if (f.psPillRows or 1) > 1 then
			f.Subtitle:SetPoint("RIGHT", fila, "RIGHT", -pad, 0)
			f.Subtitle:Hide()
			return
		end
	else
		f.Title:SetShown((f.Title:GetText() or "") ~= "")
		f.Title:SetPoint("LEFT", fila, "LEFT", pad + (rawget(f, "psPillLeft") or 0), 0)
		f.Subtitle:SetPoint("LEFT", f.Title, "RIGHT", 14, -1)
	end
	f.Subtitle:SetPoint("RIGHT", fila, "RIGHT", -pad, ultima and 0 or -1)
	if ultima and fila:GetRight() and ultima:GetRight() then
		local libre = fila:GetRight() - pad - (ultima:GetRight() + 16)
		local mide = f.Subtitle.GetUnboundedStringWidth and K.AlDia(f.Subtitle):GetUnboundedStringWidth() or 0
		if mide > libre then
			f.Subtitle:Hide()
			return
		end
	end
	f.Subtitle:SetShown((f.psSubtitle or "") ~= "")
end

-- pastillas: { { key, label, icon, tip, dot } } (nil o vacía: sin pastillas,
-- se ve el título); la activa, llena.
function Ar.Pildoras(f, pastillas, activa, alElegir)
	if not rawget(f, "PillRow") then return end
	f.psOnPill = alElegir
	local n = pastillas and #pastillas or 0
	for i = 1, n do
		local d = pastillas[i]
		local b = pastilla(f, i)
		b.psKey, b.psOn, b.psLit = d.key, d.key == activa, false
		b.psTip = d.tip
		b.Icon:SetShown(d.icon ~= nil)
		if d.icon then b.Icon:SetTexture(K.Medio(d.icon)) end
		b.Label:SetText(d.label or "")
		b.Label:ClearAllPoints()
		local izq = d.icon and 31 or 14
		b.Label:SetPoint("LEFT", b, "LEFT", izq, 0)
		b.Dot:SetShown(d.dot and true or false)
		b:SetWidth(izq + ceil(medir(b.Label)) + 14)
		pintarPastilla(b)
		b:Show()
	end
	for i = n + 1, #f.pillButtons do f.pillButtons[i]:Hide() end
	repartirPastillas(f)
	acomodarFilaPastillas(f)
	-- Con otro ancho de ventana se reparten de nuevo (y la descripción puede caber o no).
	if not f.psPillHook then
		f.psPillHook = true
		f.PillRow:HookScript("OnSizeChanged", function()
			repartirPastillas(f)
			acomodarFilaPastillas(f)
		end)
	end
end

-- El ícono de la cabecera de la página (nil: sin ícono).
function Ar.IconoPagina(f, icono)
	if not rawget(f, "PageIcon") then return end
	f.psPageIcon = icono
	acomodarCabezaPagina(f)
end

function Ar.TituloArriba(f, titulo, subtitulo)
	f.Title:SetText(titulo or "")
	f.psSubtitle = subtitulo or ""
	f.Subtitle:SetText(f.psSubtitle)
	acomodarFilaPastillas(f)
end

-- El título y el subtítulo de la página. El título no se mueve entre páginas
-- (con subtítulo o sin él).
function Ar.Titulo(f, titulo, subtitulo)
	if f.psTop then return Ar.TituloArriba(f, titulo, subtitulo) end
	f.Title:SetText(titulo or "")
	f.psSubtitle = subtitulo or ""
	f.Subtitle:SetWidth(f.BodyWidth)
	acomodarLineas(f.Subtitle, f.psSubtitle, LINEAS_SUBTITULO)
	f.Subtitle:SetShown(subtitulo ~= nil and subtitulo ~= "")
end

-- El estado del pie de la principal, entre sus botones: el Discord, la versión
-- y la etapa.
function Ar.EstadoArriba(f)
	local pie = f.Footer
	local ancla
	for _, b in ipairs(f.footerButtons.right) do if b:IsShown() then ancla = b end end
	f.Status:SetText(lineaVersion())
	local etapa = Ar.PonerEtapa(f.Stage)
	f.Stage:ClearAllPoints()
	f.Status:ClearAllPoints()
	f.Discord:ClearAllPoints()
	local derecha = ancla or pie
	local punto = ancla and "LEFT" or "RIGHT"
	local espacio = ancla and -18 or -SH.pad
	if etapa > 0 then
		f.Stage:SetPoint("RIGHT", derecha, punto, espacio, 0)
		f.Status:SetPoint("RIGHT", f.Stage, "LEFT", -8, 0)
	else
		f.Status:SetPoint("RIGHT", derecha, punto, espacio, 0)
	end
	f.Discord:SetPoint("RIGHT", f.Status, "LEFT", -6, 0)
end

-- La versión de la ventana clásica, dentro de la barra y sin tocar el Discord
-- que pueda haber al final: «Versión 1.5.0»; si no cabe, el número; si ni así,
-- cortado a lo que queda.
function Ar.Estado(f)
	if f.psTop then return Ar.EstadoArriba(f) end
	local fs = f.Status
	local ancho = f.psSidebar or SH.sidebar
	local cabe = ancho - SH.side * 2
	local marca = rawget(f, "Discord")
	if marca and marca:IsShown() then
		local _, _, _, x = marca:GetPoint(1)
		cabe = ancho - SH.side + (x or 0) - marca:GetWidth() - 4
	end
	local etapa = Ar.PonerEtapa(f.Stage)
	if etapa > 0 then cabe = cabe - etapa - 8 end
	fs:SetWidth(0)
	local t = lineaVersion()
	if medir(fs, t) > cabe then t = version() end
	if medir(fs, t) > cabe then fs:SetWidth(max(cabe, 1)) end
end

---------------------------------------------------------------------------
-- La tarjeta de tu personaje: «Nombre · Clase · Rama · Nivel N» en el color
-- de tu clase y la barra de experiencia (lo descansado detrás), o «Nivel máximo».
---------------------------------------------------------------------------
-- La rama del equipo de Alfa (Alfa_Builds), salvo la de fábrica.
local function rama()
	local E = N.Equipo
	if not (E and E.Rama) then return nil end
	local ok, _, etiqueta, fuente = pcall(E.Rama)
	if ok and type(etiqueta) == "string" and etiqueta ~= "" and fuente ~= "fabrica" then return etiqueta end
	return nil
end

local function secreto(v) return issecretvalue and issecretvalue(v) end

function Ar.Personaje(f)
	local tarjeta = rawget(f, "Character")
	if not tarjeta then return end
	local c = K.Clase()
	local nombre = UnitName and UnitName("player")
	local nivel = UnitLevel and UnitLevel("player")
	if secreto(nombre) then nombre = nil end
	if secreto(nivel) then nivel = nil end
	local partes, quitar = {}, {}
	if type(nombre) == "string" and nombre ~= "" then partes[#partes + 1] = nombre end
	local iClase, iRama
	if c.nombre ~= "" then partes[#partes + 1] = c.nombre iClase = #partes end
	local r = rama()
	if r then partes[#partes + 1] = r iRama = #partes end
	if type(nivel) == "number" and nivel > 0 then partes[#partes + 1] = format(L["Nivel %d"], nivel) end
	-- Si no cabe: primero la rama, luego la clase (el color ya la dice).
	if iRama then quitar[#quitar + 1] = iRama end
	if iClase then quitar[#quitar + 1] = iClase end
	local tope = GetMaxPlayerLevel and GetMaxPlayerLevel()
	local va, falta = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
	local sinXP = (IsXPUserDisabled and IsXPUserDisabled()) or (type(tope) == "number" and type(nivel) == "number" and nivel >= tope)
	local barra = tarjeta.Bar
	if sinXP or type(va) ~= "number" or type(falta) ~= "number" or falta <= 0 then
		barra.Fill:Hide()
		barra.Rest:Hide()
		tarjeta.XP:SetText(sinXP and L["Nivel máximo"] or "")
		Ar.AjustarPartes(tarjeta.Line, partes, quitar)
		return
	end
	local ancho = max(1, barra:GetWidth())
	local descanso = GetXPExhaustion and GetXPExhaustion() or 0
	if type(descanso) ~= "number" then descanso = 0 end
	local parte = min(1, max(0, va / falta))
	local conDescanso = min(1, (va + descanso) / falta)
	barra.Fill:SetWidth(max(0.01, ancho * parte))
	barra.Fill:SetShown(parte > 0)
	barra.Rest:SetWidth(max(0.01, ancho * conDescanso))
	barra.Rest:SetShown(descanso > 0)
	local corto = format(L["%d %% de experiencia"], floor(parte * 100))
	local largo = corto
	if descanso > 0 then largo = corto .. PUNTOS .. format(L["%d %% descansada"], floor(min(descanso, falta * 1.5) / falta * 100)) end
	-- Primero la experiencia (a la derecha) y en lo que queda, el nombre; el
	-- ancho se calcula aquí (el de la línea anclada llega un cuadro tarde).
	local function poner(xp)
		tarjeta.XP:SetText(xp)
		local libre = (tarjeta.GetWidth and tarjeta:GetWidth() or 0) - 16 - 14 - 12 - medir(tarjeta.XP)
		local vivas = {}
		for k = 1, #partes do vivas[k] = true end
		local function unir()
			local out = {}
			for k = 1, #partes do if vivas[k] then out[#out + 1] = partes[k] end end
			return table.concat(out, PUNTOS)
		end
		tarjeta.Line:SetText(unir())
		if libre <= 1 then return true end
		for _, k in ipairs(quitar) do
			if medir(tarjeta.Line) <= libre + 0.5 then break end
			vivas[k] = false
			tarjeta.Line:SetText(unir())
		end
		return not iClase or vivas[iClase]
	end
	-- Si para caber se fue la clase, la experiencia sin lo descansado.
	if not poner(largo) and largo ~= corto then poner(corto) end
end

local function alDiaPersonajes()
	for f in pairs(principales) do
		if f:IsShown() then Ar.Personaje(f) end
	end
end
if N.Evento then
	for _, ev in ipairs({ "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD",
		"PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
		N.Evento(ev, function() if N.Despues then N.Despues(0, alDiaPersonajes) else alDiaPersonajes() end end)
	end
end
K.AlCambiarEstilo(alDiaPersonajes)

---------------------------------------------------------------------------
-- Comunes a las dos ventanas
---------------------------------------------------------------------------
-- La escala del ajuste `ruta`, que siempre quepa; al cambiar el ajuste, la
-- resolución o la escala del juego, de nuevo.
local function seguirEscala(f, ruta)
	local function aplicar()
		f:SetScale(Ar.AjustarEscala(f, N.Ajuste(ruta) or 1))
		if f:IsShown() then K.ReescribirEn(f) end
	end
	aplicar()
	N.Escuchar("SETTING_CHANGED", function(p)
		if p == ruta or p == "" or p == "ui" then aplicar() end
	end)
	if N.Evento then
		N.Evento("DISPLAY_SIZE_CHANGED", aplicar)
		N.Evento("UI_SCALE_CHANGED", aplicar)
	end
end

-- campos: lo que la piel lee al pintar la ventana (psTop, psSidebar...).
local function marcoVentana(nombre, ancho, alto, campos)
	local f = CreateFrame("Frame", nombre, N.Capa)
	for k, v in pairs(campos) do f[k] = v end
	f:SetSize(ancho, alto)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:Hide()
	piel().Pintar(f, "window")
	return f
end

-- El cuerpo que se desplaza y el grabado detrás (solo en los estados vacíos).
local function armarCuerpo(f, padre, grabado)
	f.Content = CreateFrame("Frame", nil, padre)
	f.Watermark = f.Content:CreateTexture(nil, "BACKGROUND", nil, -4)
	f.Watermark:SetTexture(K.Medio("watermark"))
	f.Watermark:SetSize(grabado, grabado)
	f.Watermark:SetPoint("CENTER", f.Content, "CENTER", 0, 0)
	K.Pintar(f.Watermark, function(t) t:SetVertexColor(piel().Lavado("watermark")) end)
	f.Watermark:Hide()
	f.Scroll = piezas().Desplazable(f.Content)
	f.Scroll:SetPoint("TOPLEFT", f.Content, "TOPLEFT", 0, -4)
	f.Scroll:SetPoint("BOTTOMRIGHT", f.Content, "BOTTOMRIGHT", -4, 4)
	f.Body = f.Scroll.Child
end

local function rayaAbajo(marco)
	local r = piezas().Divisor(marco)
	r:SetPoint("BOTTOMLEFT", marco, "BOTTOMLEFT", 0, 0)
	r:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", 0, 0)
	return r
end
local function rayaArriba(marco)
	local r = piezas().Divisor(marco)
	r:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, 0)
	r:SetPoint("TOPRIGHT", marco, "TOPRIGHT", 0, 0)
	return r
end

-- La X de la cabecera; en los estilos del juego, la del propio marco manda.
local function botonCerrar(f, cabeza)
	local x = piezas().BotonIcono(cabeza, "close", 28, L["Cerrar"], function() f:Hide() end, 14)
	x:SetShown(not piel().Juego())
	return x
end

---------------------------------------------------------------------------
-- La ventana principal (op.top)
---------------------------------------------------------------------------
local function ventanaPrincipal(nombre, op)
	local lado = op.lateral and LADO.width or 0
	local ancho, alto = (op.width or ARRIBA.width) + lado, op.height or ARRIBA.height
	local f = marcoVentana(nombre, ancho, alto, { psTop = true, psLateral = op.lateral and true or nil })
	f.sectionButtons, f.pillButtons, f.tabButtons, f.footerButtons, f.navButtons, f.railButtons = {}, {}, {}, { left = {}, right = {} }, {}, {}
	f.psRail = 0

	local adentro = CreateFrame("Frame", nil, f)
	adentro:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	adentro:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Main = adentro

	-- La barra lateral, de arriba abajo.
	if lado > 0 then
		local s = CreateFrame("Frame", nil, adentro)
		s:SetPoint("TOPLEFT", adentro, "TOPLEFT", 0, 0)
		s:SetPoint("BOTTOMLEFT", adentro, "BOTTOMLEFT", 0, 0)
		s:SetWidth(lado)
		piezas().Relleno(s, "sidebar")
		s.Glow = piezas().Bruma(s, { width = lado, height = 220 })
		local borde = piezas().Divisor(s, true)
		borde:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, 0)
		borde:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, 0)
		local bajoMarca = piezas().Divisor(s)
		bajoMarca:SetPoint("TOPLEFT", s, "TOPLEFT", LADO.pad, -ARRIBA.header)
		bajoMarca:SetPoint("TOPRIGHT", s, "TOPRIGHT", -LADO.pad, -ARRIBA.header)
		arrastra(f, s)
		f.Side = s
	end

	-- La cabecera: el lobo, ALFA, tu personaje, el buscador y la X.
	local cabeza = CreateFrame("Frame", nil, adentro)
	cabeza:SetPoint("TOPLEFT", adentro, "TOPLEFT", lado, 0)
	cabeza:SetPoint("TOPRIGHT", adentro, "TOPRIGHT", 0, 0)
	cabeza:SetHeight(ARRIBA.header)
	arrastra(f, cabeza)
	f.Header = cabeza
	local anchoCabeza = ancho - lado - 2
	f.Band = piel().Banda(cabeza, "BACKGROUND", -5)
	f.Band:SetAllPoints(cabeza)
	f.Band:SetTexCoord(piel().CoordsBanda(anchoCabeza, ARRIBA.header))
	f.Haze = piezas().Bruma(cabeza, { width = anchoCabeza * 0.9, height = ARRIBA.header })
	local conMarca = f.Side or cabeza
	f.Emblem = textura(conMarca, "ARTWORK", "emblem", "accent")
	f.Emblem:SetSize(ARRIBA.emblem, ARRIBA.emblem)
	if f.Side then
		f.Emblem:SetPoint("LEFT", f.Side, "TOPLEFT", 20, -ARRIBA.header / 2)
	else
		f.Emblem:SetPoint("LEFT", cabeza, "LEFT", 18, 0)
	end
	-- ALFA en mayúsculas espaciadas: la única palabra que va así.
	f.Brand = texto(conMarca, "display", "text")
	f.Brand:SetText("A L F A")
	f.Brand:SetPoint("LEFT", f.Emblem, "RIGHT", 12, 0)
	f.Close = botonCerrar(f, cabeza)
	f.Close:SetPoint("RIGHT", cabeza, "RIGHT", -14, 0)
	K.AlCambiarEstilo(function() f.Close:SetShown(not piel().Juego()) end)
	f.Search = piezas().CajaBusqueda(cabeza, op.searchPlaceholder or L["Buscar"], op.onSearch)
	f.Search:SetWidth(op.searchWidth or 220)
	f.Search:SetPoint("RIGHT", f.Close, "LEFT", -12, 0)

	-- La tarjeta de tu personaje: un panel elevado con la franja de tu clase.
	local tarjeta = CreateFrame("Frame", nil, cabeza)
	tarjeta:SetHeight(52)
	if f.Side then
		tarjeta:SetPoint("LEFT", cabeza, "LEFT", SH.pad - 8, 0)
	else
		tarjeta:SetPoint("LEFT", f.Brand, "RIGHT", 24, 0)
	end
	tarjeta:SetPoint("RIGHT", f.Search, "LEFT", -18, 0)
	piel().Pintar(tarjeta, "panel")
	tarjeta.Stripe = textura(tarjeta, "ARTWORK", nil, "class")
	tarjeta.Stripe:SetWidth(3)
	tarjeta.Stripe:SetPoint("TOPLEFT", tarjeta, "TOPLEFT", 1, -(piel().CORTE.panel + 1))
	tarjeta.Stripe:SetPoint("BOTTOMLEFT", tarjeta, "BOTTOMLEFT", 1, 1)
	tarjeta.XP = texto(tarjeta, "small", "textMuted")
	tarjeta.XP:SetJustifyH("RIGHT")
	tarjeta.XP:SetPoint("TOPRIGHT", tarjeta, "TOPRIGHT", -14, -11)
	tarjeta.Line = texto(tarjeta, "body", "classText")
	tarjeta.Line:SetPoint("TOPLEFT", tarjeta, "TOPLEFT", 16, -10)
	tarjeta.Line:SetPoint("RIGHT", tarjeta.XP, "LEFT", -12, 0)
	local barra = CreateFrame("Frame", nil, tarjeta)
	barra:SetHeight(4)
	barra:SetPoint("BOTTOMLEFT", tarjeta, "BOTTOMLEFT", 16, 11)
	barra:SetPoint("BOTTOMRIGHT", tarjeta, "BOTTOMRIGHT", -14, 11)
	barra.Track = textura(barra, "BACKGROUND", nil, "line")
	barra.Track:SetAllPoints(barra)
	barra.Rest = textura(barra, "BORDER", nil, "class")
	K.Colorear(barra.Rest, "class", 0.35)
	barra.Rest:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, 0)
	barra.Rest:SetPoint("BOTTOMLEFT", barra, "BOTTOMLEFT", 0, 0)
	barra.Fill = textura(barra, "ARTWORK", nil, "class")
	barra.Fill:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, 0)
	barra.Fill:SetPoint("BOTTOMLEFT", barra, "BOTTOMLEFT", 0, 0)
	tarjeta.Bar = barra
	barra:SetScript("OnSizeChanged", function() if f:IsShown() then Ar.Personaje(f) end end)
	f.Character = tarjeta
	rayaAbajo(cabeza)
	piezas().Aro(f)

	-- Las secciones.
	local nav = CreateFrame("Frame", nil, f.Side or adentro)
	local encima = cabeza
	if f.Side then
		-- En la barra lateral, bajo el lobo y ALFA.
		nav:SetPoint("TOPLEFT", f.Side, "TOPLEFT", 0, -(ARRIBA.header + 10))
		nav:SetPoint("BOTTOMRIGHT", f.Side, "BOTTOMRIGHT", 0, 6)
		f.SideRule = piezas().Divisor(nav)
		-- La cabecera de la página: su ícono, el título grande y para qué sirve.
		local cp = CreateFrame("Frame", nil, adentro)
		cp:SetPoint("TOPLEFT", cabeza, "BOTTOMLEFT", 0, 0)
		cp:SetPoint("TOPRIGHT", cabeza, "BOTTOMRIGHT", 0, 0)
		cp:SetHeight(LADO.pageHead)
		arrastra(f, cp)
		f.PageHead = cp
		local ficha = CreateFrame("Frame", nil, cp)
		ficha:SetSize(LADO.icon, LADO.icon)
		local c = piel().CORTE.control
		ficha.Ground = piel().Forma(ficha, c, c, "BACKGROUND", 0)
		ficha.Glyph = ficha:CreateTexture(nil, "ARTWORK")
		ficha.Glyph:SetSize(22, 22)
		ficha.Glyph:SetPoint("CENTER", ficha, "CENTER", 0, 0)
		K.Pintar(ficha, function(self)
			local r, g, bb = K.Acento()
			self.Ground:SetColor(r, g, bb, 0.16)
			self.Glyph:SetVertexColor(r, g, bb, 1)
		end)
		ficha:Hide()
		f.PageIcon = ficha
		encima = cp
	else
		nav:SetPoint("TOPLEFT", cabeza, "BOTTOMLEFT", 0, 0)
		nav:SetPoint("TOPRIGHT", cabeza, "BOTTOMRIGHT", 0, 0)
		nav:SetHeight(ARRIBA.nav)
		arrastra(f, nav)
		rayaAbajo(nav)
		encima = nav
	end
	f.Nav = nav

	-- Las pastillas (o el título y el subtítulo de la página).
	f.PillRow = CreateFrame("Frame", nil, adentro)
	f.PillRow:SetPoint("TOPLEFT", encima, "BOTTOMLEFT", 0, 0)
	f.PillRow:SetPoint("TOPRIGHT", encima, "BOTTOMRIGHT", 0, 0)
	f.PillRow:SetHeight(f.Side and 0.01 or ARRIBA.pills)
	f.Title = texto(f.PageHead or f.PillRow, f.Side and "pagina" or "title", "text")
	f.Subtitle = texto(f.PageHead or f.PillRow, "note", "textMuted")

	-- Las pestañas de la página, bajo las pastillas.
	f.TabRow = CreateFrame("Frame", nil, adentro)
	f.TabRow:SetPoint("TOPLEFT", f.PillRow, "BOTTOMLEFT", 0, 0)
	f.TabRow:SetPoint("TOPRIGHT", f.PillRow, "BOTTOMRIGHT", 0, 0)
	f.TabRow:SetHeight(ARRIBA.tabs)
	rayaAbajo(f.TabRow)

	-- El pie: su barra, la versión y el Discord.
	f.Footer = CreateFrame("Frame", nil, adentro)
	f.Footer:SetPoint("BOTTOMLEFT", adentro, "BOTTOMLEFT", lado, 0)
	f.Footer:SetPoint("BOTTOMRIGHT", adentro, "BOTTOMRIGHT", 0, 0)
	f.Footer:SetHeight(ARRIBA.footer)
	piezas().Relleno(f.Footer, "footer")
	rayaArriba(f.Footer)
	f.Status = texto(f.Footer, "small", "textMuted")
	f.Stage = piezas().Chip(f.Footer)
	f.Discord = piezas().BotonIcono(f.Footer, "discord", 24, nil, function() N.Emitir("SHOW_DISCORD") end, 16)
	K.Colorear(f.Discord.Icon, "discord")
	f.Discord.psOnLeave = function(self) K.Colorear(self.Icon, "discord") end
	f.Discord:HookScript("OnEnter", function(self)
		K.Colorear(self.Icon, "discord")
		piezas().Globo(self, "ANCHOR_TOP", L["Alfa en Discord"], { L["Informa de problemas, pide ayuda y entérate primero de las guías nuevas."] })
	end)

	-- El cuerpo.
	armarCuerpo(f, adentro, 260)
	f.BodyWidth = ancho - lado - 2 - SH.pad * 2
	Ar.Titulo(f, op.title, op.subtitle)
	Ar.Pestanas(f, nil)
	Ar.Pie(f, nil, nil)

	if op.scalePath then seguirEscala(f, op.scalePath) end
	principales[f] = true
	f:HookScript("OnShow", function(self)
		Ar.EstadoArriba(self)
		Ar.Personaje(self)
		K.ReescribirEn(self)
		K.Animar(self, "alpha", 0, 1, K.RAPIDO, "out")
	end)
	f:HookScript("OnHide", function() piezas().CerrarMenu() end)
	N.CerrarConEsc(nombre)
	return f
end

---------------------------------------------------------------------------
-- La ventana clásica: barra lateral (y riel), cabecera, pestañas, cuerpo, pie
---------------------------------------------------------------------------
function Ar.Ventana(nombre, op)
	op = op or {}
	if op.top then return ventanaPrincipal(nombre, op) end
	local riel = op.rail and SH.rail or 0
	local ancho, alto = op.width or (SH.width + riel), op.height or SH.height
	local barraAncho = op.sidebar or SH.sidebar
	local f = marcoVentana(nombre, ancho, alto, { psSidebar = barraAncho })
	f.navButtons, f.tabButtons, f.footerButtons, f.railButtons = {}, {}, { left = {}, right = {} }, {}
	f.psRail = riel
	local corteVentana = piel().CORTE.window - 2

	-- El riel de secciones: el lobo en la línea del título, un botón por sección.
	if riel > 0 then
		local r = CreateFrame("Frame", nil, f)
		r:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
		r:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
		r:SetWidth(riel)
		r.psCut = { corteVentana, 0 } -- toma el corte de la esquina de la ventana
		piel().Pintar(r, "sidebar")
		arrastra(f, r)
		f.Rail = r
		local raya = piezas().Divisor(r, true)
		raya:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -SH.brand)
		raya:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
	end

	-- La barra: marca, buscador, lista y la versión abajo.
	local barra = CreateFrame("Frame", nil, f)
	barra:SetPoint("TOPLEFT", f, "TOPLEFT", 1 + riel, -1)
	barra:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1 + riel, 1)
	barra:SetWidth(barraAncho)
	if riel == 0 then barra.psCut = { corteVentana, 0 } end
	piel().Pintar(barra, "sidebar")
	arrastra(f, barra)
	f.Sidebar = barra
	local borde = piezas().Divisor(barra, true)
	borde:SetPoint("TOPRIGHT", barra, "TOPRIGHT", 0, 0)
	borde:SetPoint("BOTTOMRIGHT", barra, "BOTTOMRIGHT", 0, 0)

	-- La marca centrada en la línea del título (centro a 47), colocada por su
	-- tinta: el lobo (44 de caja, su tinta empieza a 6 y mide 32) y ALFA.
	local TOPE_MARCA, LOBO, TINTA_LOBO, ANCHO_TINTA = 22, 44, 6, 32
	local marcoRiel = rawget(f, "Rail")
	local delLobo = marcoRiel or barra
	f.Emblem = textura(delLobo, "ARTWORK", "emblem", "accent")
	f.Emblem:SetSize(LOBO, LOBO)
	local xTexto = SH.side
	if marcoRiel then
		f.Emblem:SetPoint("TOP", marcoRiel, "TOP", 0, -(47 - LOBO / 2))
	else
		f.Emblem:SetPoint("TOPLEFT", barra, "TOPLEFT", SH.side - TINTA_LOBO, -(47 - LOBO / 2))
		xTexto = SH.side + ANCHO_TINTA + 12
	end
	-- (campos que algunos leen; el lobo de Alfa no lleva brillo)
	f.Emblem.Hot = textura(delLobo, "OVERLAY", "emblem-hot")
	f.Emblem.Hot:SetAllPoints(f.Emblem)
	f.Emblem.Hot:Hide()
	f.Emblem.Glow = textura(delLobo, "BORDER", "glow")
	f.Emblem.Glow:SetSize(LOBO * 2, LOBO * 2)
	f.Emblem.Glow:SetPoint("CENTER", f.Emblem, "CENTER", 0, 0)
	f.Emblem.Glow:Hide()
	f.Wordmark = texto(barra, "display", "text")
	f.Wordmark:SetText("A L F A")
	f.Wordmark:SetPoint("TOPLEFT", barra, "TOPLEFT", xTexto, -(TOPE_MARCA + 6))
	f.Tagline = texto(barra, "small", "textDim")
	f.Tagline:SetPoint("TOPLEFT", barra, "TOPLEFT", xTexto, -(TOPE_MARCA + 30))
	f.Tagline:SetText(L["Un proyecto comunitario"])
	local yBuscar = SH.header - 30
	f.Search = piezas().CajaBusqueda(barra, op.searchPlaceholder or L["Buscar"], op.onSearch)
	f.Search:SetPoint("TOPLEFT", barra, "TOPLEFT", SH.side, -yBuscar)
	f.Search:SetPoint("TOPRIGHT", barra, "TOPRIGHT", -SH.side, -yBuscar)
	f.psNavTop = yBuscar + 30 + 12
	-- La lista, con su propio desplazamiento hasta la línea del pie.
	f.NavScroll = piezas().Desplazable(barra)
	f.NavScroll:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, -f.psNavTop)
	f.NavScroll:SetPoint("BOTTOMRIGHT", barra, "BOTTOMRIGHT", -1, SH.footer)
	f.NavScroll.Child:SetWidth(barraAncho - 1)
	f.Status = texto(barra, "small", "textMuted")
	f.Status:SetPoint("BOTTOMLEFT", barra, "BOTTOMLEFT", SH.side, SH.foot)
	f.Stage = piezas().Chip(barra)
	f.Stage:SetPoint("LEFT", f.Status, "RIGHT", 8, 0)

	-- La cabecera: la noche, recortada sin estirarse.
	local columna = CreateFrame("Frame", nil, f)
	columna:SetPoint("TOPLEFT", barra, "TOPRIGHT", 0, 0)
	columna:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Main = columna
	local cabeza = CreateFrame("Frame", nil, columna)
	cabeza:SetPoint("TOPLEFT", columna, "TOPLEFT", 0, 0)
	cabeza:SetPoint("TOPRIGHT", columna, "TOPRIGHT", 0, 0)
	cabeza:SetHeight(SH.header)
	arrastra(f, cabeza)
	f.Header = cabeza
	local anchoColumna = ancho - riel - barraAncho - 2
	f.Band = piel().Banda(cabeza, "BACKGROUND", -5)
	f.Band:SetAllPoints(cabeza)
	f.Band:SetTexCoord(piel().CoordsBanda(anchoColumna, SH.header))
	f.Haze = piezas().Bruma(cabeza, { width = anchoColumna * 0.9, height = SH.header })
	f.Title = texto(cabeza, "hero", "text")
	f.Title:SetPoint("TOPLEFT", cabeza, "TOPLEFT", SH.pad, -32)
	f.Title:SetPoint("TOPRIGHT", cabeza, "TOPRIGHT", -(12 + 28 + 12), -32)
	-- El subtítulo: hasta dos líneas, cortado con «…» tras la segunda.
	f.Subtitle = texto(cabeza, "note", "textDim")
	f.Subtitle:SetPoint("TOPLEFT", f.Title, "BOTTOMLEFT", 0, -8)
	f.Subtitle:SetHeight(ALTO_SUBTITULO)
	f.Subtitle:SetWordWrap(true)
	f.Subtitle:SetJustifyV("TOP")
	f.Subtitle:SetSpacing(2)
	f.Close = botonCerrar(f, cabeza)
	f.Close:SetPoint("TOPRIGHT", cabeza, "TOPRIGHT", -12, -12)
	K.AlCambiarEstilo(function()
		f.Close:SetShown(not piel().Juego())
		if rawget(f, "HeaderTools") then f.HeaderTools:Place() end
	end)
	-- La X del marco del juego (en sus estilos) ya existe: pintar otra vez.
	piel().Repintar(f)
	if op.scalePath then
		f.HeaderTools = Ar.EscalaCabecera(f, op.scalePath)
		f.Title:SetPoint("TOPRIGHT", f.HeaderTools, "TOPLEFT", -16, -16)
	end
	-- La marca del acento en el borde de arriba.
	piezas().Aro(f, { offset = ancho * 0.1 })

	-- La fila de pestañas: se apoyan en su raya de abajo.
	f.TabRow = CreateFrame("Frame", nil, columna)
	f.TabRow:SetPoint("TOPLEFT", cabeza, "BOTTOMLEFT", 0, 0)
	f.TabRow:SetPoint("TOPRIGHT", cabeza, "BOTTOMRIGHT", 0, 0)
	f.TabRow:SetHeight(SH.tabs)
	rayaAbajo(f.TabRow)

	-- La barra del pie.
	f.Footer = CreateFrame("Frame", nil, columna)
	f.Footer:SetPoint("BOTTOMLEFT", columna, "BOTTOMLEFT", 0, 0)
	f.Footer:SetPoint("BOTTOMRIGHT", columna, "BOTTOMRIGHT", 0, 0)
	f.Footer:SetHeight(SH.footer)
	piezas().Relleno(f.Footer, "footer")
	rayaArriba(f.Footer)

	-- El cuerpo.
	armarCuerpo(f, columna, 300)
	f.BodyWidth = ancho - riel - barraAncho - 2 - SH.pad * 2
	Ar.Titulo(f, op.title, op.subtitle)
	-- Con otra letra, el subtítulo se acomoda de nuevo (aparte de su pintor de
	-- color: K.Pintar lleva uno solo por pieza).
	K.AlCambiarEstilo(function() acomodarLineas(f.Subtitle, f.psSubtitle or "", LINEAS_SUBTITULO) end)
	Ar.Pestanas(f, nil)

	if op.scalePath then seguirEscala(f, op.scalePath) end
	f:HookScript("OnShow", function(self)
		Ar.Estado(self)
		K.ReescribirEn(self)
		K.Animar(self, "alpha", 0, 1, K.RAPIDO, "out")
	end)
	-- Otra letra mide de nuevo la línea de la versión.
	piezas().AlCambiarLetra(function() if f:IsShown() then Ar.Estado(f) end end)
	f:HookScript("OnHide", function() piezas().CerrarMenu() end)
	N.CerrarConEsc(nombre)
	return f
end

---------------------------------------------------------------------------
-- El riel de secciones (op.rail): el ícono sobre su nombre; el elegido con el
-- lavado de elegido, la barra del acento al borde y el ícono en el acento.
---------------------------------------------------------------------------
local function botonRiel(f, i)
	local b = f.railButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.Rail)
	b:SetSize(f.psRail, FILA_RIEL)
	piezas().Resalte(b)
	b.Selected = b:CreateTexture(nil, "BACKGROUND")
	b.Selected:SetTexture(K.Medio(BLANCO))
	b.Selected:SetAllPoints(b)
	K.Pintar(b.Selected, function(t) t:SetVertexColor(piel().Lavado("selected")) end)
	b.Bar = b:CreateTexture(nil, "ARTWORK")
	b.Bar:SetTexture(K.Medio(BLANCO))
	b.Bar:SetWidth(2)
	b.Bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	K.Colorear(b.Bar, "accent")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(18, 18)
	b.Icon:SetPoint("TOP", b, "TOP", 0, -10)
	b.Label = texto(b, "caption", "textDim")
	b.Label:SetJustifyH("CENTER")
	b.Label:SetWidth(f.psRail - 4)
	b.Label:SetPoint("TOP", b.Icon, "BOTTOM", 0, -6)
	b:SetScript("OnClick", function(self) if self.psOnClick then self.psOnClick(self.psKey) end end)
	b:SetScript("OnEnter", mostrarGlobo)
	b:SetScript("OnLeave", quitarGlobo)
	b.psTipAnchor = "ANCHOR_RIGHT"
	f.railButtons[i] = b
	return b
end

-- El riel tan ancho como su nombre más largo («Nachschlagen»), Ar.MEDIDAS.rail
-- al menos; la ventana crece lo mismo (la barra y el cuerpo no cambian).
local function anchoRiel(f, items, abajo)
	local sonda = rawget(f, "psRailProbe")
	if not sonda then
		sonda = texto(f.Rail, "caption", "textDim")
		sonda:Hide()
		f.psRailProbe = sonda
	end
	local pide = 0
	for _, lista in ipairs({ items, abajo or {} }) do
		for _, item in ipairs(lista) do pide = max(pide, medir(sonda, item.label or "")) end
	end
	local nuevo = max(SH.rail, ceil(pide) + 8)
	local crece = nuevo - f.psRail
	if crece == 0 then return end
	f.psRail = nuevo
	f.Rail:SetWidth(nuevo)
	f.Sidebar:SetPoint("TOPLEFT", f, "TOPLEFT", 1 + nuevo, -1)
	f.Sidebar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1 + nuevo, 1)
	f:SetWidth(f:GetWidth() + crece)
	piezas().AcomodarAro(f)
	for _, b in ipairs(f.railButtons) do
		b:SetWidth(nuevo)
		b.Label:SetWidth(nuevo - 4)
	end
end

-- items: { { key, label, icon, tip, onClick } } desde la línea del contenido
-- hacia abajo; abajo: igual, desde el pie del riel hacia arriba. -> cuántos de
-- arriba cupieron.
function Ar.Riel(f, items, abajo, activa, alElegir)
	if not rawget(f, "Rail") or rawget(f, "psTop") then return 0 end
	anchoRiel(f, items, abajo)
	local cupieron = 0
	local function poner(item, i, y, desdeAbajo)
		local b = botonRiel(f, i)
		b.psKey, b.psOnClick = item.key, item.onClick or alElegir
		b.psTip = item.tip or item.label
		local on = item.key == activa
		b.Icon:SetTexture(K.Medio(item.icon or "compact"))
		b.Label:SetText(item.label)
		b.Selected:SetShown(on)
		b.Bar:SetShown(on)
		K.Colorear(b.Icon, on and "accent" or "textDim")
		K.Colorear(b.Label, on and "text" or "textDim")
		b:ClearAllPoints()
		if desdeAbajo then
			b:SetPoint("BOTTOMLEFT", f.Rail, "BOTTOMLEFT", 0, y)
		else
			b:SetPoint("TOPLEFT", f.Rail, "TOPLEFT", 0, -y)
		end
		b:Show()
	end
	local i, y = 0, 12
	for k = 1, #(abajo or {}) do
		i = i + 1
		poner(abajo[k], i, y, true)
		y = y + FILA_RIEL
	end
	local piso = f:GetHeight() - 2 - y -- donde empieza el grupo de abajo
	y = f.psNavTop -- la primera sección a la altura de la primera fila de la barra
	for k = 1, #items do
		if y + FILA_RIEL > piso then break end
		i = i + 1
		cupieron = cupieron + 1
		poner(items[k], i, y)
		y = y + FILA_RIEL
	end
	for k = i + 1, #f.railButtons do f.railButtons[k]:Hide() end
	f.psRailFloor = piso
	return cupieron
end
