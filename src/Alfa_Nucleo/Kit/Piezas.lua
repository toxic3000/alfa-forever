-- Alfa - Kit: las piezas de la ventana de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: las piezas con que se arma la ventana de ajustes de Alfa (y sus
-- páginas), escritas por Alfa con el aspecto de siempre de Alfa Forever. Cada
-- pieza se pinta con la piel del Kit (K.Piel) y la paleta (K.Color), y sigue
-- al aspecto: al cambiar el estilo, el acento o la letra, se repinta sola.
--   local P = AlfaNucleo.Kit.Piezas
--
-- Lo que da cada una (y lo que el que llama puede leer de lo que vuelve: los
-- campos ps* de siempre, para que las páginas viejas sigan andando):
--   P.Divisor(padre, vertical, alfa)            una raya de 1 px
--   P.Relleno(padre, color, capa, sub)          un fondo plano (respeta los cortes de su ventana)
--   P.CortesEsquina(marco) -> arriba, abajo     cuánto le toca de cada esquina cortada
--   P.Globo(dueno, ancla, titulo, lineas), P.OcultarGlobo(dueno), P.TeclaDe(dueno)
--   P.GloboObjeto / P.GloboHechizo(dueno, id, extra, lugar), P.ClicObjeto / P.ClicHechizo(id)
--   P.Resalte(marco, alfa)                      el velo bajo el ratón
--   P.BotonIcono(padre, icono, tam, globo, alClic, tamGlifo), P.PonerIcono, P.Enmarcar, P.EstadoIcono
--   P.Boton(padre, texto, alClic, op), P.TextoBoton(b, texto), P.RepintarBoton(b)
--   P.Enlace(padre, texto, alClic, op), P.TextoEnlace(b, texto), P.Confirmar(b, texto, fn)
--   P.Casilla(padre, alClic), P.Etiqueta(padre, w, h, corte), P.Pildora(padre, w, h)
--   P.Chip(padre), P.PonerChip(c, texto, tipo), P.ALTO_CHIP
--   P.Avance(padre, alto), P.PonerAvance(f, fraccion, ancho, animar)
--   P.Ligar(control, ruta, depende), P.ApagarCuando(control, fn), P.Prendido(control),
--   P.RefrescarTodo(), P.Cambiado(ruta), P.AlCambiarLetra(fn)
--   P.ALTO_FILA, P.AltoFila(), P.AcomodarFila(fila, ancho), P.DetallesFila(fila, op)
--   P.Interruptor, P.Llave, P.Deslizador, P.PielDeslizador, P.Desplegable, P.Muestra,
--   P.FilaInfo, P.FilaAccion, P.Mosaico, P.AcomodarMosaico
--   P.Menu(ancla, cosas, op), P.CerrarMenu(), P.MenuAbierto(dueno)
--   P.CajaBusqueda(padre, pista, alCambiar), P.PistaBusqueda(e, pista)
--   P.CajaCopiar(padre, op), P.TextoCopiar(e, texto), P.ElegirCopia(e)
--   P.Desplazable(padre), P.HijoDesplazable(sf, hijo), P.AltoDesplazable(sf, contenido, vista), P.DesplazarA(sf, y)
--   P.AcentoClaro(), P.Aro(marco, op), P.AcomodarAro(marco), P.Bruma(padre, op)
--   P.Modal(spec), P.CerrarModal(), P.ModalAbierto()
--   P.EncabezadoSeccion(padre, op), P.ALTO_SECCION, P.PanelFila(padre), P.PonerSeccion(h, texto, cuenta)
--   P.AlCrearMenu(fn)                           fn(menu, mando): para que la ventana lo lleve con el mando

local _, N = ...
local K = N.Kit
local Pi = K.Piel
local Base = AlfaBase
local P = {}
K.Piezas = P

local type, pairs, ipairs, floor, ceil, max, min, abs = type, pairs, ipairs, math.floor, math.ceil, math.max, math.min, math.abs
local L = K.L

local BLANCO = K.Medio("white")
local function T(es) return L[es] end

---------------------------------------------------------------------------
-- Ayudantes de pintura (todos sobre el Kit)
---------------------------------------------------------------------------
local function colorear(region, token, alfa) return K.Colorear(region, token, alfa) end
local function soltarColor(region) K.Colorear(region, nil) end

-- Quién pinta cada pieza: K.Pintar repinta, y aquí se recuerda para
-- volver a pintar una a pedido (P.RepintarBoton).
local pintorDe = setmetatable({}, { __mode = "k" })
local function pintor(obj, fn)
	pintorDe[obj] = fn
	return K.Pintar(obj, fn)
end

-- Texto de una línea, cortado con «…» a su ancho (la letra y el color del aspecto).
local rolDe = setmetatable({}, { __mode = "k" })
local function texto(padre, rol, color, capa)
	local fs = K.TextoAspecto(padre, rol or "body", color or "text", capa)
	rolDe[fs] = rol or "body"
	return fs
end

local function textura(padre, capa, medio, color, sub)
	return K.TexturaAspecto(padre, capa, medio, color, sub)
end

-- Tinta oscura sobre el acento (el texto de un botón principal): sin sombra
-- ni contorno, que sobre un fondo claro se ven como mancha. El Kit vuelve a
-- poner la letra (y su sombra) antes de cada repintado; el pintor del botón
-- la aplana otra vez después.
local planos = setmetatable({}, { __mode = "k" })
local function sinContorno(banderas)
	local s = (banderas or ""):gsub("THICKOUTLINE", ""):gsub("OUTLINE", "")
	s = s:gsub(",,+", ","):gsub("^,", ""):gsub(",$", "")
	return s
end
local function sombra(fs, con)
	if not (fs and fs.SetShadowColor) then return end
	if con then
		local era = planos[fs]
		planos[fs] = nil
		if era and rolDe[fs] then K.Letra(fs, rolDe[fs]) end
		return
	end
	planos[fs] = true
	local archivo, tam, banderas = fs:GetFont()
	if archivo and banderas and banderas:find("OUTLINE") then K.PonerCara(fs, archivo, tam, sinContorno(banderas)) end
	fs:SetShadowOffset(1, -1)
	if Pi.Clave() == "alfa" then
		local r, g, b = K.Color("shade")
		fs:SetShadowColor(r, g, b, 0)
	else
		fs:SetShadowColor(0, 0, 0, 0)
	end
end

local function px(region) return K.Pixel(region) end

-- El ancho del texto sin atarse a sus anclas (con `t` puesto antes, si viene).
local function anchoDe(fs, t)
	if t then fs:SetText(t) end
	if fs.GetUnboundedStringWidth then return K.AlDia(fs):GetUnboundedStringWidth() end
	return K.AlDia(fs):GetStringWidth()
end

---------------------------------------------------------------------------
-- Raya y relleno
---------------------------------------------------------------------------
function P.Divisor(padre, vertical, alfa)
	local t = padre:CreateTexture(nil, "BORDER")
	t:SetTexture(BLANCO)
	pintor(t, function(tx)
		local r, g, b, a = Pi.Lavado("divider")
		tx:SetVertexColor(r, g, b, a * (alfa or 1))
		if vertical then tx:SetWidth(px(padre)) else tx:SetHeight(px(padre)) end
	end)
	return t
end

-- La ventana de la casa en la que vive `marco` (pintada como "window"), o nil.
local function ventanaDe(marco)
	local f = marco
	for _ = 1, 16 do
		if not f then return nil end
		if Pi.Tipo(f) == "window" then return f end
		f = f.GetParent and f:GetParent()
	end
	return nil
end

-- En el aspecto de Alfa, lo que un marco pegado a una esquina cortada de su
-- ventana tiene que cortar para no tapar ese corte (en unidades del marco).
function P.CortesEsquina(marco)
	if Pi.Clave() ~= "alfa" then return 0, 0 end
	local v = ventanaDe(marco:GetParent())
	if not v or v == marco then return 0, 0 end
	local vl, vt, vr, vb = v:GetLeft(), v:GetTop(), v:GetRight(), v:GetBottom()
	local ml, mt, mr, mb = marco:GetLeft(), marco:GetTop(), marco:GetRight(), marco:GetBottom()
	if not (vl and vt and vr and vb and ml and mt and mr and mb) then return 0, 0 end
	local ev, em = v:GetEffectiveScale(), marco:GetEffectiveScale()
	if not (ev and em and ev > 0 and em > 0) then return 0, 0 end
	local k = em / ev
	local cArriba, cAbajo = Pi.CortesDe(v, "window")
	local arriba, abajo = 0, 0
	local dx, dy = ml * k - vl, vt - mt * k
	if dx > -0.5 and dy > -0.5 and dx + dy < cArriba then arriba = (cArriba - max(0, dx) - max(0, dy)) / k end
	dx, dy = vr - mr * k, mb * k - vb
	if dx > -0.5 and dy > -0.5 and dx + dy < cAbajo then abajo = (cAbajo - max(0, dx) - max(0, dy)) / k end
	return floor(arriba + 0.5), floor(abajo + 0.5)
end

-- Cada relleno: su marco, capa y los cuatro trozos que rodean un corte.
local rellenos = setmetatable({}, { __mode = "k" })
local rellenosDe = setmetatable({}, { __mode = "k" })

-- Los trozos siguen al relleno: color, opacidad y si se ve.
local function seguirRelleno(t, d)
	local function cada(fn) for i = 1, #d.trozos do fn(d.trozos[i]) end end
	hooksecurefunc(t, "SetVertexColor", function(_, r, g, b, a) cada(function(p) p:SetVertexColor(r, g, b, a) end) end)
	hooksecurefunc(t, "SetAlpha", function(_, a) cada(function(p) p:SetAlpha(a) end) end)
	hooksecurefunc(t, "Show", function() if d.arriba + d.abajo > 0 then cada(function(p) p:Show() end) end end)
	hooksecurefunc(t, "Hide", function() cada(function(p) p:Hide() end) end)
	hooksecurefunc(t, "SetShown", function(_, si)
		if not si or d.arriba + d.abajo > 0 then cada(function(p) p:SetShown(si and true or false) end) end
	end)
end

local function acomodarRelleno(t)
	local d = rellenos[t]
	if not d then return end
	local marco = d.marco
	local arriba, abajo = P.CortesEsquina(marco)
	if arriba == d.arriba and abajo == d.abajo then return end
	d.arriba, d.abajo = arriba, abajo
	if arriba + abajo > 0 and not d.trozos then
		d.trozos = {}
		for i = 1, 4 do
			local p = marco:CreateTexture(nil, d.capa, nil, d.sub)
			p:SetTexture(i <= 2 and BLANCO or K.Medio("cut"))
			d.trozos[i] = p
		end
		d.trozos[4]:SetTexCoord(1, 0, 1, 0)
		seguirRelleno(t, d)
	end
	t:ClearAllPoints()
	if arriba + abajo == 0 then
		t:SetAllPoints(marco)
		if d.trozos then for i = 1, 4 do d.trozos[i]:Hide() end end
		return
	end
	local tr = d.trozos
	t:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, -arriba)
	t:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", 0, abajo)
	for i = 1, 4 do tr[i]:ClearAllPoints() end
	-- la franja de arriba (pasado el corte), la de abajo y los dos triángulos
	tr[1]:SetPoint("TOPLEFT", marco, "TOPLEFT", arriba, 0)
	tr[1]:SetPoint("BOTTOMRIGHT", marco, "TOPRIGHT", 0, -arriba)
	tr[2]:SetPoint("TOPLEFT", marco, "BOTTOMLEFT", 0, abajo)
	tr[2]:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", -abajo, 0)
	tr[3]:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, 0)
	tr[3]:SetSize(max(arriba, 0.01), max(arriba, 0.01))
	tr[4]:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", 0, 0)
	tr[4]:SetSize(max(abajo, 0.01), max(abajo, 0.01))
	local r, g, b, a = t:GetVertexColor()
	local visto = t:IsShown()
	tr[1]:SetShown(visto and arriba > 0)
	tr[3]:SetShown(visto and arriba > 0)
	tr[2]:SetShown(visto and abajo > 0)
	tr[4]:SetShown(visto and abajo > 0)
	for i = 1, 4 do tr[i]:SetVertexColor(r, g, b, a) end
end

local function acomodarRellenosDe(marco)
	local lista = rellenosDe[marco]
	if lista then for i = 1, #lista do acomodarRelleno(lista[i]) end end
end

function P.Relleno(padre, color, capa, sub)
	capa, sub = capa or "BACKGROUND", sub or -6
	local t = padre:CreateTexture(nil, capa, nil, sub)
	t:SetTexture(BLANCO)
	t:SetAllPoints(padre)
	colorear(t, color)
	rellenos[t] = { marco = padre, capa = capa, sub = sub, arriba = 0, abajo = 0 }
	local lista = rellenosDe[padre]
	if not lista then
		lista = {}
		rellenosDe[padre] = lista
		if padre.HookScript then
			padre:HookScript("OnShow", acomodarRellenosDe)
			padre:HookScript("OnSizeChanged", acomodarRellenosDe)
		end
	end
	lista[#lista + 1] = t
	return t
end

-- Otro estilo mueve las esquinas (fuera del aspecto de Alfa no hay cortes).
K.AlCambiarEstilo(function()
	for marco in pairs(rellenosDe) do acomodarRellenosDe(marco) end
end)

---------------------------------------------------------------------------
-- Globos (el globo del juego; EllesmereUI lo viste si está)
---------------------------------------------------------------------------
-- lineas: textos, { left =, right = } en dos columnas o { texto, r, g, b }.
function P.Globo(dueno, ancla, titulo, lineas)
	local g = GameTooltip
	if not g then return end
	g:SetOwner(dueno, ancla or "ANCHOR_RIGHT")
	g:SetText(titulo or "", 1, 1, 1)
	local sr, sg, sb = K.Color("textDim")
	for _, l in ipairs(lineas or {}) do
		if type(l) ~= "table" then
			g:AddLine(l, sr, sg, sb, true)
		elseif l.right ~= nil then
			g:AddDoubleLine(l.left, l.right, sr, sg, sb, 1, 1, 1)
		else
			g:AddLine(l[1], l[2], l[3], l[4], true)
		end
	end
	-- La tecla que el jugador le puso a la acción del botón (dueno.psTecla).
	local tecla = P.TeclaDe(dueno)
	if tecla then
		local ar, ag, ab = K.Color("accent")
		g:AddLine(string.format(T("Atajo: %s"), tecla), ar, ag, ab, true)
	end
	g:Show()
end

function P.TeclaDe(dueno)
	local accion = type(dueno) == "table" and rawget(dueno, "psTecla")
	if type(accion) ~= "string" or not GetBindingKey then return nil end
	local ok, k = pcall(GetBindingKey, accion)
	if not (ok and type(k) == "string" and k ~= "") then return nil end
	if GetBindingText then
		local ok2, nombre = pcall(GetBindingText, k)
		if ok2 and type(nombre) == "string" and nombre ~= "" then return nombre end
	end
	return k
end

function P.OcultarGlobo(dueno)
	local g = GameTooltip
	if g and (not dueno or g:GetOwner() == dueno) then g:Hide() end
end

-- El globo de una pieza con su psTip (y psTipLines, psTipAnchor).
local function globoPropio(self)
	if self.psTip then P.Globo(self, self.psTipAnchor or "ANCHOR_TOP", self.psTip, self.psTipLines) end
end
local function sinGlobo(self) P.OcultarGlobo(self) end
P.GloboPropio, P.SinGlobo = globoPropio, sinGlobo

-- Los globos del juego para un objeto o un hechizo. Si el juego aún no lo
-- tiene, dice «Obteniendo información…» y no se vuelve a dibujar solo: el
-- globo se pone otra vez cuando llega ese id, si el mismo botón lo sigue teniendo.
local ultimo -- { dueno, tipo, id, extra, lugar }

local function ponerGloboJuego(dueno, tipo, id, extra, lugar)
	local g = GameTooltip
	if not (g and dueno and type(id) == "number") then return end
	local Cl = N.Cliente
	if tipo == "objeto" then
		if Cl and Cl.PedirObjeto then Cl.PedirObjeto(id) end
	elseif not g.SetSpellByID then
		return
	elseif Cl and Cl.PedirHechizo then
		Cl.PedirHechizo(id)
	end
	g:SetOwner(dueno, lugar and "ANCHOR_NONE" or "ANCHOR_RIGHT")
	if lugar then
		g:ClearAllPoints()
		lugar(g)
	end
	if tipo == "objeto" then g:SetHyperlink("item:" .. id) else g:SetSpellByID(id) end
	if extra then extra(g) end
	g:Show()
	ultimo = { dueno = dueno, tipo = tipo, id = id, extra = extra, lugar = lugar }
end

function P.GloboObjeto(dueno, id, extra, lugar) ponerGloboJuego(dueno, "objeto", id, extra, lugar) end
function P.GloboHechizo(dueno, id, extra, lugar) ponerGloboJuego(dueno, "hechizo", id, extra, lugar) end

local function loTiene(dueno)
	local g = GameTooltip
	if not g then return false end
	if g.IsOwned then return g:IsOwned(dueno) and true or false end
	return g.GetOwner and g:GetOwner() == dueno or false
end

local function llego(tipo, id)
	local u = ultimo
	if not (u and u.tipo == tipo and (id == nil or id == u.id)) then return end
	if GameTooltip and GameTooltip.IsShown and not GameTooltip:IsShown() then ultimo = nil return end
	if not loTiene(u.dueno) then ultimo = nil return end
	ponerGloboJuego(u.dueno, tipo, u.id, u.extra, u.lugar)
end

if N.Evento then
	N.Evento("GET_ITEM_INFO_RECEIVED", function(_, id) llego("objeto", id) end)
	N.Evento("SPELL_DATA_LOAD_RESULT", function(_, id) llego("hechizo", id) end)
end

-- Clic con Mayús/Ctrl/Alt en un objeto, como en las bolsas: el del juego
-- (enlace al chat, probador) y, con Alt, el de Alfa (lo guía). Sin enlace
-- todavía, se pide y el Alt sigue guiando.
function P.ClicObjeto(id)
	if type(id) ~= "number" or not (IsModifiedClick and IsModifiedClick()) then return false end
	local Cl = N.Cliente
	local enlace = Cl and Cl.EnlaceObjeto and Cl.EnlaceObjeto(id)
	if enlace and HandleModifiedItemClick then
		HandleModifiedItemClick(enlace)
	else
		if Cl and Cl.PedirObjeto then Cl.PedirObjeto(id) end
		if Base and Base.AlClicObjeto then Base.AlClicObjeto("item:" .. id) end
	end
	return true
end

-- Mayús+clic en un hechizo lo pone en el chat.
function P.ClicHechizo(id)
	if type(id) ~= "number" or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return false end
	local Cl = N.Cliente
	local enlace = Cl and Cl.EnlaceHechizo and Cl.EnlaceHechizo(id)
	local poner = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
	if enlace and poner then poner(enlace) end
	return true
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
function P.Resalte(marco, escala)
	local t = marco:CreateTexture(nil, "HIGHLIGHT")
	t:SetTexture(BLANCO)
	t:SetAllPoints(marco)
	pintor(t, function(tx)
		local r, g, b, a = Pi.Lavado("hover")
		tx:SetVertexColor(r, g, b, a * (escala or 1))
	end)
	return t
end

-- El cuadro de Hearth bajo un botón de ícono que lo pide (b.psFramed): «icon»
-- en bronce y «red» en rojo. En los otros aspectos no se ve; los aspectos del
-- juego ponen su propio arte (Pi.JuegoBotonIcono).
local CUADROS = {
	icon = { arriba = { 0.227, 0.173, 0.078 }, abajo = { 0.102, 0.075, 0.035 }, borde = { 0.541, 0.416, 0.165 } },
	red = { arriba = { 0.541, 0.11, 0.063 }, abajo = { 0.259, 0.043, 0.02 }, borde = { 0.78, 0.612, 0.243 } },
}
local function cuadroIcono(b)
	Pi.JuegoBotonIcono(b)
	local c = CUADROS[rawget(b, "psFramed") or ""]
	local hearth = c ~= nil and Pi.Clave() == "hearth"
	local f = rawget(b, "psFrame")
	if hearth and not f then
		f = b:CreateTexture(nil, "BACKGROUND", nil, -6)
		f:SetTexture(BLANCO)
		f:SetAllPoints(b)
		b.psFrame = f
	end
	if not f then return end
	f:SetShown(hearth)
	if hearth then
		if f.SetGradient and CreateColor then
			f:SetGradient("VERTICAL", CreateColor(c.abajo[1], c.abajo[2], c.abajo[3], 1), CreateColor(c.arriba[1], c.arriba[2], c.arriba[3], 1))
		else
			f:SetVertexColor(c.arriba[1], c.arriba[2], c.arriba[3], 1)
		end
		Pi.BordeRecto(b, c.borde[1], c.borde[2], c.borde[3], 1)
	else
		Pi.OcultarBorde(b)
	end
end

local function glifoIcono(b) return K.Medio(Pi.Icono(b.psIconName)) end

local function iconoSobre(self)
	if self:IsEnabled() then colorear(self.Icon, self.psActive and "accent" or "iconHover") end
	globoPropio(self)
	if self.psOnEnter then self.psOnEnter(self) end
end
local function iconoFuera(self)
	colorear(self.Icon, self.psActive and "accent" or "icon", self:IsEnabled() and 1 or 0.35)
	sinGlobo(self)
	if self.psOnLeave then self.psOnLeave(self) end
end

function P.BotonIcono(padre, icono, tam, globo, alClic, tamGlifo)
	tam = tam or 22
	local b = CreateFrame("Button", nil, padre)
	b:SetSize(tam, tam)
	P.Resalte(b)
	b.psIconName = icono
	local g = b:CreateTexture(nil, "ARTWORK")
	g:SetTexture(glifoIcono(b))
	local lado = tamGlifo or floor(tam * 0.6 + 0.5)
	g:SetSize(lado, lado)
	g:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = g
	colorear(g, "icon")
	b.psTip = globo
	pintor(b, function(self)
		self.Icon:SetTexture(glifoIcono(self))
		cuadroIcono(self)
	end)
	b:SetScript("OnEnter", iconoSobre)
	b:SetScript("OnLeave", iconoFuera)
	-- Al apretar, el glifo baja un pixel, como una tecla.
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.Icon:SetPoint("CENTER", self, "CENTER", 0, -1) end end)
	b:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("CENTER", self, "CENTER", 0, 0) end)
	if alClic then b:SetScript("OnClick", alClic) end
	return b
end

function P.PonerIcono(b, icono)
	b.psIconName = icono
	b.Icon:SetTexture(glifoIcono(b))
end

function P.Enmarcar(b, tipo)
	b.psFramed = tipo
	cuadroIcono(b)
end

-- Prendido (el glifo en el acento) o apagado (tenue).
function P.EstadoIcono(b, activo, habilitado)
	b.psActive = activo and true or false
	if habilitado == false then b:Disable() else b:Enable() end
	colorear(b.Icon, b.psActive and "accent" or "icon", b:IsEnabled() and 1 or 0.35)
end

-- El pintor de un botón de texto según el aspecto.
local function pintarBoton(self)
	local icono = rawget(self, "Icon")
	if not self.psHeight then self:SetHeight(Pi.Metrica("buttonH", 28)) end
	-- En los aspectos del juego, el botón rojo del juego (su arte lo pone la piel).
	local delJuego = Pi.DelJuego() and (self.psPrimary or Pi.Juego() ~= nil)
	if delJuego and not self.psGhost then
		colorear(self.Label, "buttonText")
		Pi.OcultarBorde(self)
		if icono then icono:SetVertexColor(K.Color("buttonText")) end
		sombra(self.Label, true)
		if rawget(self, "psTopHi") then self.psTopHi:Hide() end
		return
	end
	if rawget(self, "psTopHi") then self.psTopHi:Hide() end
	if self.psPrimary then
		-- El principal: relleno y borde del acento, tinta oscura encima.
		local r, g, b = K.Acento()
		if not self.psGhost then
			Pi.Suelo(self, r, g, b, 1)
			Pi.Arista(self, r, g, b, 1)
		end
		soltarColor(self.Label)
		self.Label:SetTextColor(K.Color("onAccent"))
		if icono then icono:SetVertexColor(K.Color("onAccent")) end
	else
		-- El de peligro de la casa: texto rojo, raya roja y un fondo rojo apenas.
		if self.psDanger and not self.psGhost and Pi.Clave() == "alfa" then
			local r, g, b = K.Color("dangerFill")
			Pi.Suelo(self, r, g, b, 0.08)
			Pi.Arista(self, r, g, b, 0.6)
		end
		if icono then icono:SetVertexColor(K.Color(self.psDanger and "danger" or "textDim")) end
	end
	sombra(self.Label, not self.psPrimary)
end

-- op: { primary, ghost, danger, width, icon, height }
function P.Boton(padre, txt, alClic, op)
	op = op or {}
	local b = CreateFrame("Button", nil, padre)
	b.psHeight = op.height
	b:SetHeight(op.height or Pi.Metrica("buttonH", 28))
	local etiqueta = texto(b, "label", op.danger and "danger" or "buttonText")
	etiqueta:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Label = etiqueta
	if op.icon then
		local g = b:CreateTexture(nil, "ARTWORK")
		g:SetTexture(K.Medio(op.icon))
		g:SetSize(13, 13)
		b.Icon = g
	end
	b.psPrimary, b.psGhost, b.psDanger = op.primary, op.ghost, op.danger
	b.psFixedWidth = op.width
	if op.ghost then
		P.Resalte(b)
	else
		b.psTextButton = true
		Pi.Pintar(b, "button")
	end
	pintor(b, pintarBoton)
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.Label:SetPoint("CENTER", self, "CENTER", self.psLabelX or 0, -1) end end)
	b:SetScript("OnMouseUp", function(self) self.Label:SetPoint("CENTER", self, "CENTER", self.psLabelX or 0, 0) end)
	b:SetScript("OnEnter", globoPropio)
	b:SetScript("OnLeave", sinGlobo)
	if alClic then b:SetScript("OnClick", alClic) end
	P.TextoBoton(b, txt)
	return b
end

function P.TextoBoton(b, txt)
	b.Label:SetText(txt or "")
	local w = K.AlDia(b.Label):GetStringWidth()
	local icono = rawget(b, "Icon")
	local anchoIcono = icono and 19 or 0
	if icono then
		b.psLabelX = anchoIcono / 2
		icono:ClearAllPoints()
		icono:SetPoint("RIGHT", b.Label, "LEFT", -6, 0)
	end
	b.Label:SetPoint("CENTER", b, "CENTER", b.psLabelX or 0, 0)
	-- Uno justo (los fantasmas del pie): 8 a cada lado y sin mínimo.
	local margen = b.psTight and 8 or Pi.Metrica("buttonPad", 16)
	b:SetWidth(b.psFixedWidth or max(b.psTight and 0 or 72, floor(w + anchoIcono + 2 * margen + 0.5)))
end

-- Vuelve a pintar un botón (tras cambiarle psPrimary o psDanger).
function P.RepintarBoton(b)
	local fn = pintorDe[b]
	if not fn then return end
	if not b.psPrimary then colorear(b.Label, b.psDanger and "danger" or (b.psGhost and "textDim" or "text")) end
	fn(b)
end

-- Un enlace: una dirección en el acento, sin caja; bajo el ratón, en el color
-- del texto con una raya de acento debajo. El clic (alClic) la deja copiar.
function P.Enlace(padre, txt, alClic, op)
	local b = CreateFrame("Button", nil, padre)
	b.Label = texto(b, op and op.role or "label", "accent")
	b.Label:SetPoint("LEFT", b, "LEFT", 0, 0)
	local raya = b:CreateTexture(nil, "ARTWORK")
	raya:SetTexture(BLANCO)
	raya:SetPoint("TOPLEFT", b.Label, "BOTTOMLEFT", 0, -2)
	raya:SetPoint("TOPRIGHT", b.Label, "BOTTOMRIGHT", 0, -2)
	pintor(raya, function(t)
		t:SetHeight(px(b))
		t:SetVertexColor(K.Acento())
	end)
	raya:Hide()
	b.Line = raya
	b.psTip = T("Haz clic para copiar")
	b:SetScript("OnEnter", function(self)
		colorear(self.Label, "text")
		self.Line:Show()
		globoPropio(self)
	end)
	b:SetScript("OnLeave", function(self)
		colorear(self.Label, "accent")
		self.Line:Hide()
		sinGlobo(self)
	end)
	if alClic then b:SetScript("OnClick", alClic) end
	P.TextoEnlace(b, txt)
	return b
end

-- El texto de un enlace; su zona de clic lo abraza, 20 de alto.
function P.TextoEnlace(b, txt)
	b.Label:SetText(txt or "")
	b:SetSize(floor(K.AlDia(b.Label):GetStringWidth() + 0.5), 20)
end

-- Un botón que solo actúa con un segundo clic antes de 3 s.
function P.Confirmar(b, txt, fn)
	b.psConfirmText, b.psConfirmFn = txt, fn
	b:SetScript("OnClick", function(self)
		local ahora = GetTime()
		if self.psArmed and ahora - self.psArmed < 3 then
			self.psArmed = nil
			if self.psSetText then self.psSetText(self, self.psConfirmText) end
			self.psConfirmFn()
			return
		end
		self.psArmed = ahora
		if self.psSetText then self.psSetText(self, T("Haz clic otra vez para confirmar")) end
		N.Despues(3, function()
			if self.psArmed and GetTime() - self.psArmed >= 2.9 then
				self.psArmed = nil
				if self.psSetText then self.psSetText(self, self.psConfirmText) end
			end
		end)
	end)
	return b
end

-- Una casilla de verdad (CheckButton).
function P.Casilla(padre, alClic)
	local c = CreateFrame("CheckButton", nil, padre)
	c:SetSize(18, 18)
	Pi.Pintar(c, "checkbox")
	if alClic then c:SetScript("OnClick", alClic) end
	return c
end

---------------------------------------------------------------------------
-- Etiquetas, píldoras y chips
---------------------------------------------------------------------------
-- Una cajita con dos esquinas cortadas -> marco con .parts y :SetColor(r, g, b, a).
function P.Etiqueta(padre, w, h, corte)
	local f = CreateFrame("Frame", nil, padre)
	f:SetSize(w, h)
	corte = corte or K.CORTE.chico
	local forma = Pi.Forma(f, corte, corte, "ARTWORK")
	f.Shape, f.parts = forma, forma.parts
	function f.SetColor(self, r, g, b, a) self.Shape:SetColor(r, g, b, a) end
	return f
end

-- Una cápsula: dos medios círculos y el centro.
function P.Pildora(padre, w, h)
	local f = CreateFrame("Frame", nil, padre)
	f:SetSize(w, h)
	local function mitad(coordIzq, coordDer, lado)
		local t = f:CreateTexture(nil, "ARTWORK")
		t:SetTexture(K.Medio("circle"))
		t:SetTexCoord(coordIzq, coordDer, 0, 1)
		t:SetSize(h / 2, h)
		t:SetPoint(lado, f, lado, 0, 0)
		return t
	end
	local izq, der = mitad(0, 0.5, "LEFT"), mitad(0.5, 1, "RIGHT")
	local centro = f:CreateTexture(nil, "ARTWORK")
	centro:SetTexture(BLANCO)
	centro:SetPoint("TOPLEFT", izq, "TOPRIGHT", 0, 0)
	centro:SetPoint("BOTTOMRIGHT", der, "BOTTOMLEFT", 0, 0)
	f.parts = { izq, centro, der }
	function f.SetColor(self, r, g, b, a)
		for i = 1, 3 do self.parts[i]:SetVertexColor(r, g, b, a) end
	end
	return f
end

-- Un chip con texto (rangos de nivel, razas, estados).
-- tipo: "neutral" | "accent" | "class" | "success" | "warning" | "dungeon"
P.ALTO_CHIP = 20
function P.Chip(padre)
	local c = CreateFrame("Frame", nil, padre)
	c:SetHeight(P.ALTO_CHIP)
	c.Bg = P.Etiqueta(c, 40, P.ALTO_CHIP)
	c.Bg:SetAllPoints(c)
	c.Text = texto(c, "caption", "textDim")
	c.Text:SetPoint("CENTER", c, "CENTER", 0, 0)
	return c
end

local TONO_CHIP = { success = 0.14, warning = 0.14, dungeon = 0.14 }
function P.PonerChip(c, txt, tipo)
	c.Text:SetText(txt)
	local w = floor(K.AlDia(c.Text):GetStringWidth() + 18 + 0.5)
	c:SetWidth(w)
	c.Bg:SetSize(w, P.ALTO_CHIP)
	if tipo == "accent" then
		local r, g, b = K.Acento()
		c.Bg:SetColor(r, g, b, 0.16)
		colorear(c.Text, "accent")
	elseif tipo == "class" then
		local r, g, b = K.Color("class")
		c.Bg:SetColor(r, g, b, 0.18)
		colorear(c.Text, "classText")
	elseif TONO_CHIP[tipo] then
		local r, g, b = K.Color(tipo)
		c.Bg:SetColor(r, g, b, TONO_CHIP[tipo])
		colorear(c.Text, tipo)
	else
		c.Bg:SetColor(Pi.Lavado("chip"))
		colorear(c.Text, "textDim")
	end
	c:Show()
	return w
end

-- Una línea de avance fina: el riel y el relleno en el acento.
function P.Avance(padre, alto)
	local f = CreateFrame("Frame", nil, padre)
	f:SetHeight(alto or 2)
	local riel = f:CreateTexture(nil, "BACKGROUND")
	riel:SetTexture(BLANCO)
	riel:SetAllPoints(f)
	pintor(riel, function(t) t:SetVertexColor(Pi.Lavado("progress")) end)
	f.Track = riel
	local lleno = f:CreateTexture(nil, "ARTWORK")
	lleno:SetTexture(BLANCO)
	lleno:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	lleno:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	lleno:SetWidth(0.01)
	colorear(lleno, "accent")
	f.Fill = lleno
	f.psFrac = 0
	return f
end

-- La fracción de una línea de avance; animar la lleva suave desde la de antes.
function P.PonerAvance(f, fraccion, ancho, animar)
	fraccion = max(0, min(1, fraccion))
	local w = max(0.01, (ancho or f:GetWidth()) * fraccion)
	if animar and f.psFrac ~= fraccion and f.Fill:GetWidth() > 0 then
		K.Animar(f.Fill, "width", f.Fill:GetWidth(), w, K.ANIM.lento, "out")
	elseif not K.Animando(f.Fill, "width") then
		f.Fill:SetWidth(w)
	end
	f.Fill:SetShown(fraccion > 0)
	f.psFrac = fraccion
end

---------------------------------------------------------------------------
-- Controles ligados a un ajuste: leen N.Ajuste, guardan con N.PonerAjuste y
-- se repintan con SETTING_CHANGED (un cambio hecho en cualquier lado se ve
-- en todos). control.Refresh(control) lo pinta con el valor de ahora.
---------------------------------------------------------------------------
local ligados = {}     -- ruta -> { control, ... }
local dependen = {}    -- ruta -> { control, ... }
local condicionados = setmetatable({}, { __mode = "k" })

local function anotar(mapa, ruta, control)
	local lista = mapa[ruta]
	if not lista then
		lista = {}
		mapa[ruta] = lista
	end
	lista[#lista + 1] = control
end

function P.Ligar(control, ruta, depende)
	control.psPath, control.psDepends = ruta, depende
	if ruta then anotar(ligados, ruta, control) end
	if depende then anotar(dependen, depende, control) end
	control:Refresh()
	return control
end

-- Un control con una función que dice cuándo se apaga (se mira con cada ajuste).
function P.ApagarCuando(control, fn)
	control.psDisabledFn = fn
	condicionados[control] = fn and true or nil
	if control.Refresh then control:Refresh() end
end

function P.Prendido(control)
	local fn = control.psDisabledFn
	if fn then
		local ok, apagado = pcall(fn)
		if ok and apagado then return false end
	end
	if not control.psDepends then return true end
	return N.Ajuste(control.psDepends) and true or false
end

local function refrescar(lista)
	if not lista then return end
	for i = 1, #lista do lista[i]:Refresh() end
end

function P.RefrescarTodo()
	for _, lista in pairs(ligados) do refrescar(lista) end
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	ruta = ruta or ""
	if ruta == "" or not ruta:find(".", 1, true) then
		-- Se restableció una sección entera (o todo).
		local pre = ruta .. "."
		for r, lista in pairs(ligados) do
			if ruta == "" or r:sub(1, #pre) == pre then refrescar(lista) end
		end
		for r, lista in pairs(dependen) do
			if ruta == "" or r:sub(1, #pre) == pre then refrescar(lista) end
		end
		return
	end
	refrescar(ligados[ruta])
	refrescar(dependen[ruta])
	for control in pairs(condicionados) do control:Refresh() end
end)

K.AlCambiarEstilo(P.RefrescarTodo)

-- fn() cuando cambia la letra (ui.font, la de EllesmereUI): lo que se midió
-- con ella se acomoda otra vez. Los cambios de color no la llaman.
local alLetra, letraVista = {}, nil
function P.AlCambiarLetra(fn) alLetra[#alLetra + 1] = fn end
K.AlCambiarEstilo(function()
	local archivo, _, banderas = K.Letra("body")
	local clave = tostring(archivo) .. "|" .. tostring(banderas)
	if clave == letraVista then return end
	letraVista = clave
	for _, fn in ipairs(alLetra) do K.PorCuadro(fn) end -- (1.7.2: una por cuadro; todas juntas, 21 ms en el clic)
end)

-- Igualdad profunda (los números, con redondeo).
local function igual(a, b)
	if type(a) == "table" and type(b) == "table" then
		for k, v in pairs(a) do if not igual(v, b[k]) then return false end end
		for k in pairs(b) do if a[k] == nil then return false end end
		return true
	end
	if type(a) == "number" and type(b) == "number" then return abs(a - b) < 1e-6 end
	return a == b
end

-- Si un ajuste tiene algo distinto de su valor de fábrica.
function P.Cambiado(ruta)
	if not (ruta and N.AjusteDeFabrica) then return false end
	local f = N.AjusteDeFabrica(ruta)
	if f == nil then return false end
	return not igual(N.Ajuste(ruta), f)
end

---------------------------------------------------------------------------
-- Filas de ajustes: la etiqueta a la izquierda (en varias líneas antes que
-- cortada), el control a la derecha y una raya tenue abajo. La descripción
-- es el globo de la fila, o va bajo la etiqueta (P.DetallesFila).
---------------------------------------------------------------------------
P.ALTO_FILA = 40
function P.AltoFila() return Pi.Metrica("row", P.ALTO_FILA) end

local function nuevaFila(padre, etiqueta, desc)
	local fila = CreateFrame("Button", nil, padre)
	fila:SetHeight(P.AltoFila())
	P.Resalte(fila, 0.6)
	fila.Rule = P.Divisor(fila, false, 0.6)
	fila.Rule:SetPoint("BOTTOMLEFT", fila, "BOTTOMLEFT", 0, 0)
	fila.Rule:SetPoint("BOTTOMRIGHT", fila, "BOTTOMRIGHT", 0, 0)
	-- La etiqueta de un ajuste: el color del texto (en oro en los aspectos del juego).
	fila.Label = texto(fila, "body", "rowLabel")
	fila.Label:SetWordWrap(true)
	fila.Label:SetText(etiqueta)
	fila.Label:SetPoint("LEFT", fila, "LEFT", 12, 0)
	fila.psLabel, fila.psDesc = etiqueta, desc
	fila.psTip = etiqueta
	fila.psTipLines = desc and { desc } or nil
	fila.psTipAnchor = "ANCHOR_TOPLEFT"
	return fila
end

-- La etiqueta termina a 10 del control; cuanto(fila, ancho) -> lo que el
-- control toma desde el borde derecho (sus 12 y esos 10 incluidos).
local function hastaControl(fila, control, cuanto)
	fila.Label:SetPoint("RIGHT", control, "LEFT", -10, 0)
	fila.psSpan = cuanto
end

-- Mide una fila a `ancho`: el control lo que pide su texto y la etiqueta lo
-- que queda, en las líneas que necesite (más alta que ALTO_FILA si no cabe).
-- Con P.DetallesFila, la descripción bajo la etiqueta (50 al menos) y las
-- dos centradas en la línea del control. -> alto
local RELLENO_FILA, MINIMO_FILA, AYUDA_MAX, ANCHO_RESTABLECER = 9, 50, 440, 22
function P.AcomodarFila(fila, ancho)
	fila:SetWidth(ancho)
	local toma = fila.psSpan and fila.psSpan(fila, ancho) or 22
	if not fila.psDetails then
		fila.Label:SetWidth(max(1, ancho - 12 - toma))
		local h = max(P.ALTO_FILA, ceil(K.AlDia(fila.Label):GetStringHeight()) + 16)
		fila.psLaidH = h
		fila:SetHeight(h)
		return h
	end
	toma = toma + (fila.psKitGap or 0)
	local sangria = fila.psInset or 12
	local anchoEtiqueta = max(1, ancho - sangria - toma - (fila.psMarks and ANCHO_RESTABLECER + 8 or 0))
	local etiqueta, ayuda = fila.Label, fila.Help
	etiqueta:ClearAllPoints()
	etiqueta:SetWidth(anchoEtiqueta)
	local altoEtiqueta = ceil(K.AlDia(etiqueta):GetStringHeight())
	-- 50 al menos en la casa; los otros aspectos guardan su alto de fila.
	local minimo = Pi.Clave() == "alfa" and MINIMO_FILA or P.AltoFila()
	local h, arriba
	if ayuda:IsShown() then
		ayuda:SetWidth(min(anchoEtiqueta, AYUDA_MAX))
		local todo = altoEtiqueta + 2 + ceil(K.AlDia(ayuda):GetStringHeight())
		h = max(minimo, todo + 2 * RELLENO_FILA)
		arriba = floor((h - todo) / 2)
	else
		h = max(minimo, altoEtiqueta + 2 * RELLENO_FILA)
		arriba = floor((h - altoEtiqueta) / 2)
	end
	etiqueta:SetPoint("TOPLEFT", fila, "TOPLEFT", sangria, -arriba)
	-- El conector de una fila hija: baja desde arriba y entra a la primera línea.
	local c = fila.psConnector
	if c then
		local grosor = px(fila)
		local medio = arriba + 8
		c[1]:ClearAllPoints()
		c[1]:SetPoint("TOPLEFT", fila, "TOPLEFT", sangria - 18, 0)
		c[1]:SetSize(grosor, medio)
		c[2]:ClearAllPoints()
		c[2]:SetPoint("TOPLEFT", fila, "TOPLEFT", sangria - 18, -medio)
		c[2]:SetSize(8, grosor)
	end
	local volver = fila.psResetButton
	if volver then
		volver:ClearAllPoints()
		volver:SetPoint("RIGHT", fila, "RIGHT", -(toma - 2), 0)
	end
	fila.psLaidH = h
	fila:SetHeight(h)
	return h
end

local function marcar(fila)
	if not fila.psMarks then return end
	local cambiado = P.Cambiado(fila.psPath)
	fila.psModified = cambiado
	fila.ModDot:SetShown(cambiado)
	if not (cambiado and P.Prendido(fila) and fila.IsMouseOver and fila:IsMouseOver()) then fila.psResetButton:Hide() end
end

local function atenuar(fila, prendida)
	fila:SetAlpha(prendida and 1 or 0.45)
	if prendida then fila:Enable() else fila:Disable() end
	marcar(fila)
end

-- La fila como la muestra la ventana de ajustes: la descripción a la vista
-- bajo la etiqueta (sin globo entonces), la etiqueta desde `inset`, un punto
-- de acento si el ajuste no está de fábrica y, bajo el ratón, el cuadrito
-- para volver a como venía. op: { inset = 12, child = true, marks = true }.
function P.DetallesFila(fila, op)
	op = op or {}
	fila.psDetails, fila.psInset = true, op.inset
	if not rawget(fila, "Help") then
		fila.Help = texto(fila, "note", "textMuted")
		fila.Help:SetWordWrap(true)
		fila.Help:SetSpacing(2)
		fila.Help:SetJustifyV("TOP")
		fila.Help:SetPoint("TOPLEFT", fila.Label, "BOTTOMLEFT", 0, -2)
	end
	local desc = fila.psDesc
	fila.Help:SetText(desc or "")
	fila.Help:SetShown(desc ~= nil and desc ~= "")
	if fila.Help:IsShown() then fila.psTip, fila.psTipLines = nil, nil end
	if op.child and not fila.psConnector then
		local c = {}
		for i = 1, 2 do
			c[i] = fila:CreateTexture(nil, "BORDER")
			c[i]:SetTexture(BLANCO)
			pintor(c[i], function(t) t:SetVertexColor(Pi.Lavado("border")) end)
		end
		fila.psConnector = c
	end
	if op.marks ~= false and fila.psPath and not fila.psMarks then
		fila.psMarks = true
		fila.ModDot = textura(fila, "ARTWORK", "circle", "accent")
		fila.ModDot:SetSize(6, 6)
		fila.ModDot:SetPoint("RIGHT", fila.Label, "TOPLEFT", -6, -8)
		local b = CreateFrame("Button", nil, fila)
		b:SetSize(ANCHO_RESTABLECER, ANCHO_RESTABLECER)
		b.Ground = textura(b, "BACKGROUND")
		b.Ground:SetAllPoints(b)
		pintor(b, function(self)
			self.Ground:SetVertexColor(Pi.Lavado("hover"))
			Pi.BordeRecto(self, Pi.Lavado("border"))
		end)
		b.Glyph = textura(b, "ARTWORK", "reset", "textDim")
		b.Glyph:SetSize(11, 11)
		b.Glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.psTip = T("Restablecer valor predeterminado")
		b:SetScript("OnEnter", function(self) colorear(self.Glyph, "text") globoPropio(self) end)
		b:SetScript("OnLeave", function(self) colorear(self.Glyph, "textDim") sinGlobo(self) end)
		b:SetScript("OnClick", function()
			local clic = fila:GetScript("OnClick")
			if clic and P.Prendido(fila) then clic(fila, "RightButton") end
			b:Hide()
		end)
		-- Se va en cuanto el ratón sale de la fila (sus controles están dentro).
		b:SetScript("OnUpdate", function(self)
			if not (fila.IsMouseOver and fila:IsMouseOver()) then self:Hide() end
		end)
		b:Hide()
		fila.psResetButton = b
		fila:HookScript("OnEnter", function(self)
			if self.psModified and P.Prendido(self) then self.psResetButton:Show() end
		end)
		marcar(fila)
	end
	return fila
end

---------------------------------------------------------------------------
-- Interruptor: una píldora con su perilla. La perilla corre (rápido, suave);
-- con «Menos movimiento» solo llega.
---------------------------------------------------------------------------
local ANCHO_LLAVE, ALTO_LLAVE, PERILLA = 30, 16, 12

-- La perilla: un cuadro de esquinas cortadas en la casa, redonda en los demás.
local function artePerilla(t)
	t:SetTexture(K.Medio(Pi.Clave() == "alfa" and "knob" or "circle"))
end

local function valorLlave(self)
	if self.psGet then return self.psGet() and true or false end
	return N.Ajuste(self.psPath) and true or false
end

local CASILLA_JUEGO, PALOMITA_JUEGO = "Interface\\Buttons\\UI-CheckBox-Up", "Interface\\Buttons\\UI-CheckBox-Check"

-- En los aspectos del juego, su casilla en lugar de la píldora (Hearth la
-- vieja; los demás la de su piel). -> true si la puso.
local function casillaJuego(self, prendida)
	local juego, piel = Pi.DelJuego(), Pi.Juego()
	local vieja = juego and not piel
	local caja = rawget(self, "psGameBox")
	local dondeVa = self.Track:GetParent()
	if vieja and not caja then
		caja = dondeVa:CreateTexture(nil, "ARTWORK")
		caja:SetTexture(CASILLA_JUEGO)
		caja:SetSize(24, 24)
		caja:SetPoint("CENTER", self.Track, "CENTER", 0, 0)
		local palomita = dondeVa:CreateTexture(nil, "OVERLAY")
		palomita:SetTexture(PALOMITA_JUEGO)
		palomita:SetAllPoints(caja)
		caja.Check = palomita
		self.psGameBox = caja
	end
	for i = 1, #self.Track.parts do self.Track.parts[i]:SetShown(not juego) end
	self.Knob:SetShown(not juego)
	if caja then
		caja:SetShown(vieja)
		caja.Check:SetShown(vieja and prendida)
	end
	if piel then
		Pi.JuegoCasilla(self, dondeVa, self.Track, prendida)
	else
		Pi.JuegoOcultar(self, "toggle")
		Pi.JuegoOcultar(self, "toggleCheck")
	end
	return juego
end

local function ponerPerilla(perilla, x)
	perilla:ClearAllPoints()
	perilla:SetPoint("LEFT", perilla.alfaRiel, "LEFT", x, 0)
end

local function refrescarLlave(self)
	local prendida = valorLlave(self)
	if self.SetHeight and self.psRow then self:SetHeight(max(P.AltoFila(), self.psDetails and self.psLaidH or 0)) end
	atenuar(self, P.Prendido(self))
	if casillaJuego(self, prendida) then
		self.psOn, self.checked = prendida, prendida
		return
	end
	local perilla = self.Knob
	artePerilla(perilla)
	if prendida then
		local r, g, b = K.Acento()
		self.Track:SetColor(r, g, b, 1)
		perilla:SetVertexColor(K.Color("onAccent"))
	else
		self.Track:SetColor(Pi.Lavado("toggle"))
		perilla:SetVertexColor(K.Color("textDim"))
	end
	local x = prendida and (ANCHO_LLAVE - PERILLA - 2) or 2
	perilla.alfaRiel = self.Track
	if self.psOn ~= nil and self.psOn ~= prendida then
		-- Corre desde donde estaba hasta su lado.
		local desde = (self.psKnobX or x) - x
		perilla.alfaAlValor = function(p, v) ponerPerilla(p, x + v) end
		K.Animar(perilla, "valor", desde, 0, K.ANIM.rapido, "out")
	else
		K.PararAnimacion(perilla, "valor")
		ponerPerilla(perilla, x)
	end
	self.psKnobX = x
	self.psOn, self.checked = prendida, prendida
end

local function armarLlave(dueno, donde)
	dueno.Track = P.Etiqueta(dueno, ANCHO_LLAVE, ALTO_LLAVE, K.CORTE.chico)
	dueno.Track:SetPoint(donde[1], dueno, donde[1], donde[2], 0)
	local perilla = dueno.Track:CreateTexture(nil, "OVERLAY")
	perilla:SetTexture(K.Medio("circle"))
	perilla:SetSize(PERILLA, PERILLA)
	dueno.Knob = perilla
end

-- op.get() / op.set(v): para un interruptor que vale por varios ajustes o por
-- algo que no es un ajuste (ruta nil); set(nil) con clic derecho = de fábrica.
-- op.gear = { tip, onClick }: un engranaje antes del interruptor.
local ENGRANE, ENTRE_ENGRANE = 22, 6
function P.Interruptor(padre, etiqueta, ruta, desc, depende, op)
	local fila = nuevaFila(padre, etiqueta, desc)
	fila.psRow = true
	armarLlave(fila, { "RIGHT", -12 })
	fila.psGet, fila.psSet = op and op.get, op and op.set
	local engrane = op and op.gear
	if engrane then
		fila.Gear = P.BotonIcono(fila, "gear", ENGRANE, engrane.tip, function() engrane.onClick() end)
		fila.Gear:SetPoint("RIGHT", fila.Track, "LEFT", -ENTRE_ENGRANE, 0)
		hastaControl(fila, fila.Gear, function() return 12 + ANCHO_LLAVE + ENTRE_ENGRANE + ENGRANE + 10 end)
	else
		hastaControl(fila, fila.Track, function() return 12 + ANCHO_LLAVE + 10 end)
	end
	-- Clic: lo voltea; clic derecho: de fábrica.
	fila:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	fila:SetScript("OnClick", function(self, boton)
		if not P.Prendido(self) then return end
		if self.psSet then
			if boton == "RightButton" then self.psSet(nil) else self.psSet(not valorLlave(self)) end
			self:Refresh()
		elseif boton == "RightButton" then
			N.PonerAjuste(self.psPath, nil)
		else
			N.PonerAjuste(self.psPath, not N.Ajuste(self.psPath))
		end
	end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	fila.Refresh = refrescarLlave
	return P.Ligar(fila, ruta, depende)
end

-- El mismo interruptor sin fila ni ajuste: get() -> prendido, set(v).
function P.Llave(padre, get, set, globo)
	local b = CreateFrame("Button", nil, padre)
	b:SetSize(ANCHO_LLAVE + 8, 24)
	armarLlave(b, { "CENTER", 0 })
	b.psGet, b.psTip = get, globo
	b:SetScript("OnClick", function(self)
		set(not valorLlave(self))
		self:Refresh()
	end)
	b:SetScript("OnEnter", globoPropio)
	b:SetScript("OnLeave", sinGlobo)
	b.Refresh = refrescarLlave
	return pintor(b, refrescarLlave)
end

---------------------------------------------------------------------------
-- Deslizador: un Slider del juego para arrastrar, dibujado como un riel de 2
-- con el relleno en el acento y una perilla, y el valor a su derecha. La
-- rueda lo mueve un paso.
---------------------------------------------------------------------------
local ANCHO_RIEL, RIEL_MINIMO, ANCHO_VALOR = 112, 64, 44
local PERILLA_JUEGO = "Interface\\Buttons\\UI-SliderBar-Button-Horizontal"

local function redondear(v, paso) return floor(v / paso + 0.5) * paso end

local function textoValor(self, v)
	local f = self.psFormat
	if type(f) == "function" then return f(v) end
	return string.format(f or "%.2f", v)
end

local function pintarRiel(self, valor)
	local s = self.Slider
	local lo, hi = s:GetMinMaxValues()
	local v = valor or s:GetValue()
	local w = self.psTrackW or Pi.Metrica("sliderW", ANCHO_RIEL)
	local fr = hi > lo and (v - lo) / (hi - lo) or 0
	self.Fill:SetWidth(max(0.01, w * fr))
	self.Value:SetText(textoValor(self, v))
end

local function leerValor(self)
	if self.psGet then return self.psGet() end
	return N.Ajuste(self.psPath)
end

local function guardarValor(self, v)
	if self.psSet then
		self.psSet(v)
		self:Refresh()
	else
		N.PonerAjuste(self.psPath, v)
	end
end

local function refrescarDeslizador(self)
	local v = leerValor(self)
	if type(v) ~= "number" then v = self.psMin end
	self.psRefreshing = true
	self.Slider:SetValue(v)
	self.psRefreshing = false
	atenuar(self, P.Prendido(self))
	P.PielDeslizador(self)
	pintarRiel(self)
end

-- Las partes de un deslizador según el aspecto (filas y los de la guía).
function P.PielDeslizador(self)
	local s = self.Slider
	if self.psRow then
		self:SetHeight(max(P.AltoFila(), self.psDetails and self.psLaidH or 0))
		s:SetWidth(self.psTrackW or Pi.Metrica("sliderW", ANCHO_RIEL))
		-- (lo que midió tomaDeslizador manda: antes la piel lo volvía a 56 y el valor se cortaba)
		self.Value:SetWidth(max(Pi.Metrica("valueW", ANCHO_VALOR), self.psValorW or 0))
	end
	self.Thumb:SetTexCoord(0, 1, 0, 1)
	-- En los aspectos del juego, su riel y su perilla (y el botón de atrás a la
	-- izquierda del riel: la etiqueta termina más lejos).
	local delJuego = Pi.JuegoDeslizador(self, s, self.Thumb)
	self.psKitGap = delJuego and 10 or 0
	if self.psRow and self.Label and not self.psDetails then
		self.Label:SetPoint("RIGHT", s, "LEFT", delJuego and -20 or -10, 0)
	end
	if delJuego then
		self.Track:Hide()
		self.Fill:Hide()
		Pi.OcultarBorde(s)
		if self.Value then colorear(self.Value, "accent") end
		return
	end
	self.Track:Show()
	if Pi.Clave() == "hearth" then
		self.Track:SetHeight(8)
		self.Track:SetVertexColor(0, 0, 0, 1)
		Pi.BordeRecto(s, 0.42, 0.42, 0.42, 1)
		self.Fill:Hide()
		self.Thumb:SetTexture(PERILLA_JUEGO)
		self.Thumb:SetSize(32, 32)
		self.Thumb:SetVertexColor(1, 1, 1, 1)
		if self.Value then colorear(self.Value, "accent") end
		return
	end
	self.Track:SetHeight(2)
	self.Track:SetVertexColor(Pi.Lavado("track"))
	Pi.OcultarBorde(s)
	self.Fill:Show()
	self.Fill:SetVertexColor(K.Acento())
	artePerilla(self.Thumb)
	self.Thumb:SetSize(12, 12)
	self.Thumb:SetVertexColor(K.Color("text"))
	if self.Value then colorear(self.Value, "textDim") end
end

local function partesDeslizador(dueno, padre, ancho)
	local s = CreateFrame("Slider", nil, padre)
	s:SetOrientation("HORIZONTAL")
	s:SetSize(ancho, 16)
	s:EnableMouseWheel(true)
	s:SetObeyStepOnDrag(true)
	local riel = s:CreateTexture(nil, "BACKGROUND")
	riel:SetTexture(BLANCO)
	riel:SetHeight(2)
	riel:SetPoint("LEFT", s, "LEFT", 0, 0)
	riel:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	pintor(riel, function(t) t:SetVertexColor(Pi.Lavado("track")) end)
	local lleno = s:CreateTexture(nil, "ARTWORK")
	lleno:SetTexture(BLANCO)
	lleno:SetHeight(2)
	lleno:SetPoint("LEFT", riel, "LEFT", 0, 0)
	local perilla = s:CreateTexture(nil, "OVERLAY")
	perilla:SetTexture(K.Medio("circle"))
	perilla:SetSize(12, 12)
	s:SetThumbTexture(perilla)
	dueno.Track, dueno.Fill, dueno.Thumb, dueno.Slider = riel, lleno, perilla, s
	return s
end

-- El control de una fila con deslizador: el valor tan ancho como su extremo
-- más largo y el riel cediendo a la etiqueta hasta RIEL_MINIMO.
local function tomaDeslizador(fila, ancho)
	local v = fila.Value
	local visto = v:GetText()
	local pide = max(anchoDe(v, textoValor(fila, fila.psMin)), anchoDe(v, textoValor(fila, fila.psMax)))
	-- 1.5.0 (paridad con la 1.4.6): también los de en medio («Solo si falta», «5 % de nivel»
	-- salían cortados), hasta 20 pasos repartidos.
	local lo, hi, paso = fila.psMin, fila.psMax, fila.psStep
	if type(lo) == "number" and type(hi) == "number" and hi > lo then
		local n = min(20, floor((hi - lo) / (paso and paso > 0 and paso or (hi - lo)) + 0.5))
		for i = 1, n - 1 do pide = max(pide, anchoDe(v, textoValor(fila, redondear(lo + (hi - lo) * i / n, paso or 1)))) end
	end
	v:SetText(visto or "")
	local anchoValor = max(ANCHO_VALOR, ceil(pide))
	fila.psValorW = anchoValor
	v:SetWidth(anchoValor)
	local fijo = 12 + anchoValor + 8 + 10
	local riel = max(RIEL_MINIMO, min(ANCHO_RIEL, ancho - 12 - fijo - ceil(anchoDe(fila.Label))))
	fila.Slider:SetWidth(riel)
	fila.psTrackW = riel
	pintarRiel(fila)
	return fijo + riel
end

-- op.release: guarda al soltar, no en cada paso (un ajuste que cambia la
-- escala de la ventana donde está). op.get()/op.set(v) como en el interruptor.
function P.Deslizador(padre, etiqueta, ruta, lo, hi, paso, formato, desc, depende, op)
	local fila = nuevaFila(padre, etiqueta, desc)
	fila.psRow = true
	fila.psGet, fila.psSet = op and op.get, op and op.set
	fila.psMin, fila.psMax, fila.psStep, fila.psFormat = lo, hi, paso, formato
	fila.Value = texto(fila, "number", "textDim")
	fila.Value:SetJustifyH("RIGHT")
	fila.Value:SetWidth(ANCHO_VALOR)
	fila.Value:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	local s = partesDeslizador(fila, fila, ANCHO_RIEL)
	s:SetPoint("RIGHT", fila.Value, "LEFT", -8, 0)
	if K.ConInfo then K.ConInfo(s, etiqueta, desc) end -- 1.7.2 (39)
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(paso)
	hastaControl(fila, s, tomaDeslizador)
	s:SetScript("OnValueChanged", function(_, valor, delJugador)
		valor = redondear(valor, paso)
		pintarRiel(fila, valor)
		if delJugador and not fila.psRefreshing and P.Prendido(fila) and leerValor(fila) ~= valor then
			if op and op.release then fila.psPending = valor else guardarValor(fila, valor) end
		end
	end)
	s:SetScript("OnMouseUp", function()
		if fila.psPending ~= nil then
			local v = fila.psPending
			fila.psPending = nil
			guardarValor(fila, v)
		end
	end)
	s:SetScript("OnMouseWheel", function(_, delta)
		if not P.Prendido(fila) then return end
		local v = redondear((leerValor(fila) or lo) + delta * paso, paso)
		guardarValor(fila, min(hi, max(lo, v)))
	end)
	-- Clic derecho en la fila: de fábrica.
	fila:RegisterForClicks("RightButtonUp")
	fila:SetScript("OnClick", function(self, boton)
		if boton == "RightButton" and P.Prendido(self) then guardarValor(self, nil) end
	end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	fila.Refresh = refrescarDeslizador
	return P.Ligar(fila, ruta, depende)
end

---------------------------------------------------------------------------
-- Menú: una sola lista emergente (el menú de arriba, las opciones de una
-- lista). Un clic en otro lado o Esc la cierran. Sobre el panel con su
-- raya, filas de 26 en texto suave; la elegida en el color del texto con la
-- palomita de acento; la de bajo el ratón, en el texto sobre el velo. Entra
-- con un fundido corto y bajando 4 (con «Menos movimiento», solo aparece).
---------------------------------------------------------------------------
local menu, atrapa
local FILA_MENU, ENTRE_MENU, RELLENO_MENU = 26, 9, 4
local alCrearMenu = {}

local function pintarFilaMenu(fila, encima)
	local cosa = fila.psItem
	if not cosa then return end
	local apagada = cosa.disabled and 0.45 or 1
	local viva = (encima and not cosa.disabled) or cosa.checked
	local color = cosa.color or (viva and "text" or "textDim")
	colorear(fila.Text, color, apagada)
	if cosa.icon then colorear(fila.Icon, color, apagada) end
end

-- Lo que pide confirmar (confirm = true) necesita un segundo clic.
local function clicFilaMenu(self)
	local cosa = self.psItem
	if not cosa or cosa.disabled then return end
	if cosa.confirm and not self.psArmed then
		self.psArmed = true
		self.Text:SetText(T("Haz clic otra vez para confirmar"))
		colorear(self.Text, "danger")
		return
	end
	P.CerrarMenu()
	if cosa.onClick then cosa.onClick(cosa) end
end

local MANDO_MENU = {
	rows = function()
		local out = {}
		for _, f in ipairs(menu and menu.rows or {}) do
			if f:IsShown() and not (f.psItem and f.psItem.disabled) then out[#out + 1] = f end
		end
		return out
	end,
	initial = function(filas)
		for i, f in ipairs(filas) do if f.psItem and f.psItem.checked then return i end end
	end,
	back = function() P.CerrarMenu() end,
}
P.MANDO_MENU = MANDO_MENU

-- fn(menu, mando) al armar el menú (y al momento si ya está): quien sabe
-- llevar la ventana con el mando lo registra ahí.
function P.AlCrearMenu(fn)
	if type(fn) ~= "function" then return end
	alCrearMenu[#alCrearMenu + 1] = fn
	if menu then N.LlamarProtegido(fn, menu, MANDO_MENU) end
end

local function armarMenu()
	atrapa = CreateFrame("Button", nil, UIParent)
	atrapa:SetAllPoints(UIParent)
	atrapa:SetFrameStrata("FULLSCREEN_DIALOG")
	atrapa:SetFrameLevel(1)
	atrapa:RegisterForClicks("AnyUp")
	atrapa:SetScript("OnClick", function() P.CerrarMenu() end)
	atrapa:Hide()
	menu = CreateFrame("Frame", "AlfaMenu", UIParent)
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetFrameLevel(20)
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	menu.psCut = K.CORTE.control
	Pi.Pintar(menu, "panel")
	menu.rows, menu.seps = {}, {}
	menu:SetScript("OnHide", function() atrapa:Hide() end)
	menu:Hide()
	K.CerrarConEsc("AlfaMenu")
	for _, fn in ipairs(alCrearMenu) do N.LlamarProtegido(fn, menu, MANDO_MENU) end
end

local function filaMenu(i)
	local f = menu.rows[i]
	if f then return f end
	f = CreateFrame("Button", nil, menu)
	f:SetHeight(FILA_MENU)
	P.Resalte(f)
	f.Icon = f:CreateTexture(nil, "ARTWORK")
	f.Icon:SetSize(14, 14)
	f.Icon:SetPoint("LEFT", f, "LEFT", 10, 0)
	f.Text = texto(f, "label", "text")
	f.Text:SetPoint("LEFT", f, "LEFT", 32, 0)
	f.Check = f:CreateTexture(nil, "ARTWORK")
	f.Check:SetTexture(K.Medio("check"))
	f.Check:SetSize(12, 12)
	f.Check:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	f:SetScript("OnClick", clicFilaMenu)
	f:SetScript("OnEnter", function(self)
		if not self.psArmed then pintarFilaMenu(self, true) end
		if self.psItem and self.psItem.tip then P.Globo(self, "ANCHOR_RIGHT", self.psItem.text, { self.psItem.tip }) end
	end)
	f:SetScript("OnLeave", function(self)
		if not self.psArmed then pintarFilaMenu(self, false) end
		sinGlobo(self)
	end)
	menu.rows[i] = f
	return f
end

local function anclarMenu(m, v)
	local a = m.alfaAncla
	m:ClearAllPoints()
	m:SetPoint(a[1], a[2], a[3], a[4], a[5] + v)
end

-- cosas: { { text, icon, checked, disabled, onClick, tip, color, confirm }, { separator = true }, ... }
-- op: { point = "TOPRIGHT", relPoint = "BOTTOMRIGHT", x = 0, y = -4, minWidth, wide }
function P.Menu(ancla, cosas, op)
	if not menu then armarMenu() end
	-- Uno solo a la vez: si la ventana vieja dejó el suyo abierto, se cierra.
	local otro = rawget(_G, "AlfaMenu")
	if otro and otro ~= menu and otro.IsShown and otro:IsShown() then otro:Hide() end
	op = op or {}
	local relleno, alto = Pi.Metrica("menuPad", RELLENO_MENU), Pi.Metrica("menuRow", FILA_MENU)
	local y = -relleno
	local ancho = op.minWidth or Pi.Metrica(op.wide and "servicesWidth" or "menuWidth", 176)
	local conIcono = false
	for i = 1, #cosas do if cosas[i].icon then conIcono = true end end
	for i = 1, #menu.rows do menu.rows[i]:Hide() end
	for i = 1, #menu.seps do menu.seps[i]:Hide() end
	local nf, ns = 0, 0
	local x0 = conIcono and 32 or 12
	for i = 1, #cosas do
		local cosa = cosas[i]
		if cosa.separator then
			ns = ns + 1
			local sep = menu.seps[ns]
			if not sep then
				sep = P.Divisor(menu)
				menu.seps[ns] = sep
			end
			sep:ClearAllPoints()
			sep:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, y - 4)
			sep:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -8, y - 4)
			sep:Show()
			y = y - ENTRE_MENU
		else
			nf = nf + 1
			local f = filaMenu(nf)
			f.psItem, f.psArmed = cosa, nil
			f.Text:SetText(cosa.text)
			f.Text:SetPoint("LEFT", f, "LEFT", x0, 0)
			if cosa.icon then
				f.Icon:SetTexture(K.Medio(Pi.Icono(cosa.icon)))
				f.Icon:Show()
			else
				f.Icon:Hide()
			end
			pintarFilaMenu(f, false)
			f.Check:SetShown(cosa.checked and true or false)
			colorear(f.Check, "accent")
			f:ClearAllPoints()
			f:SetHeight(alto)
			f:SetPoint("TOPLEFT", menu, "TOPLEFT", 1, y)
			f:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -1, y)
			f:Show()
			ancho = max(ancho, K.AlDia(f.Text):GetStringWidth() + x0 + 36)
			y = y - alto
		end
	end
	menu:SetSize(floor(ancho + 0.5), -y + relleno)
	menu.psOwner = ancla
	menu.alfaAncla = { op.point or "TOPRIGHT", ancla, op.relPoint or "BOTTOMRIGHT", op.x or 0, op.y or -4 }
	menu.alfaAlValor = anclarMenu
	anclarMenu(menu, 0)
	atrapa:Show()
	menu:Show()
	-- Sale de quien lo abrió: un fundido corto y 4 de caída.
	K.Animar(menu, "alpha", 0, 1, K.ANIM.rapido, "out")
	K.Animar(menu, "valor", 4, 0, K.ANIM.rapido, "out")
	return menu
end

function P.CerrarMenu()
	if menu and menu:IsShown() then menu:Hide() end
end

function P.MenuAbierto(dueno)
	return menu and menu:IsShown() and (not dueno or menu.psOwner == dueno) or false
end

-- El menú vive en UIParent (no en la capa de Alfa): el del botón del
-- minimapa sirve con Alfa oculto. Si Alfa se oculta con uno abierto, se cierra.
N.Escuchar("ALFA_HIDDEN", function(oculto) if oculto then P.CerrarMenu() end end)

---------------------------------------------------------------------------
-- Desplegable: un botón con la opción de ahora; la lista es el menú.
-- opciones: una lista o una función que la da. op.get()/op.set(v) cuando lo
-- que se ve sale de otro lado (la letra: Inter, o la de EllesmereUI).
---------------------------------------------------------------------------
local ANCHO_CAJA, CAJA_MINIMA = 150, 72
local FLECHA_JUEGO = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up"

local function opcionesDe(fila)
	local c = fila.psChoices
	if type(c) == "function" then return c() or {} end
	return c
end

local function valorDe(fila)
	if fila.psGet then return fila.psGet() end
	return N.Ajuste(fila.psPath)
end

local function textoDeOpcion(lista, v)
	for i = 1, #lista do
		if lista[i].value == v then return lista[i].text end
	end
	return tostring(v == nil and "" or v)
end

local function refrescarDesplegable(self)
	local b = self.Button
	b.Label:SetText(textoDeOpcion(opcionesDe(self), valorDe(self)))
	self:SetHeight(max(P.AltoFila(), self.psDetails and self.psLaidH or 0))
	b:SetSize(self.psBoxW or Pi.Metrica("dropdownW", ANCHO_CAJA), Pi.Metrica("dropdownH", 28))
	local delJuego = Pi.DelJuego()
	local piel = Pi.Juego()
	local lado = delJuego and 22 or Pi.Metrica("chevron", 12)
	b.Arrow:SetTexture(delJuego and FLECHA_JUEGO or K.Medio("chevron-down"))
	b.Arrow:SetTexCoord(0, 1, 0, 1)
	b.Arrow:SetAlpha(1)
	-- La lista de los ajustes del juego centra su valor.
	b.Label:SetJustifyH((piel and piel.dropdown) and "CENTER" or "LEFT")
	b.Arrow:SetSize(lado, lado)
	Pi.JuegoFlecha(b.Arrow)
	b.Arrow:ClearAllPoints()
	local x = delJuego and (piel and -3 or 0) or -Pi.Metrica("chevronInset", 9)
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", x, 0)
	if delJuego then
		soltarColor(b.Arrow)
		b.Arrow:SetVertexColor(1, 1, 1, 1)
	else
		colorear(b.Arrow, "textDim")
	end
	atenuar(self, P.Prendido(self))
end

local function abrirOpciones(self)
	local fila = self.psRow
	if P.MenuAbierto(self) then return P.CerrarMenu() end
	local cosas = {}
	local ahora = valorDe(fila)
	for i, c in ipairs(opcionesDe(fila)) do
		cosas[i] = { text = c.text, checked = c.value == ahora, onClick = function()
			if fila.psSet then fila.psSet(c.value) else N.PonerAjuste(fila.psPath, c.value) end
		end }
	end
	P.Menu(self, cosas, { minWidth = self:GetWidth() })
end

-- La palabra más ancha de la etiqueta: lo menos a lo que puede doblarse entera.
local function palabraMasAncha(fila)
	local w = 0
	for palabra in (fila.psLabel or ""):gmatch("%S+") do w = max(w, anchoDe(fila.Label, palabra)) end
	fila.Label:SetText(fila.psLabel)
	return w
end

-- Tan ancha como su opción más larga (ANCHO_CAJA al menos), sin dejar a la
-- etiqueta sin lugar para su palabra más ancha: la caja cede primero.
local function tomaDesplegable(fila, ancho)
	local b = fila.Button
	local visto = b.Label:GetText()
	local pide = 0
	for _, c in ipairs(opcionesDe(fila)) do pide = max(pide, anchoDe(b.Label, c.text)) end
	b.Label:SetText(visto or "")
	local quiere = max(ANCHO_CAJA, ceil(pide) + 36)
	local cabe = ancho - 12 - 10 - 12 - ceil(palabraMasAncha(fila))
	local w = max(CAJA_MINIMA, min(quiere, cabe))
	b:SetWidth(w)
	fila.psBoxW = w
	return 12 + w + 10
end

function P.Desplegable(padre, etiqueta, ruta, opciones, desc, depende, op)
	local fila = nuevaFila(padre, etiqueta, desc)
	fila.psChoices = opciones
	fila.psGet, fila.psSet = op and op.get, op and op.set
	local b = CreateFrame("Button", nil, fila)
	b:SetSize(ANCHO_CAJA, 28)
	b:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	b.Label = texto(b, "label", "text")
	-- Donde la caja cedió, la opción toma una segunda línea (caben dos en 28).
	b.Label:SetWordWrap(true)
	b.Label:SetMaxLines(2)
	b.Label:SetPoint("LEFT", b, "LEFT", 10, 0)
	b.Label:SetPoint("RIGHT", b, "RIGHT", -26, 0)
	b.Arrow = b:CreateTexture(nil, "ARTWORK")
	b.Arrow:SetTexture(K.Medio("chevron-down"))
	b.Arrow:SetSize(12, 12)
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", -9, 0)
	colorear(b.Arrow, "textDim")
	Pi.Pintar(b, "dropdown")
	b.psRow = fila
	b:SetScript("OnClick", abrirOpciones)
	fila.Button = b
	hastaControl(fila, b, tomaDesplegable)
	fila:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	fila:SetScript("OnClick", function(_, boton)
		if boton == "RightButton" then
			if P.Prendido(fila) then
				P.CerrarMenu()
				N.PonerAjuste(ruta, nil)
			end
			return
		end
		abrirOpciones(b)
	end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	fila.Refresh = refrescarDesplegable
	return P.Ligar(fila, ruta, depende)
end

---------------------------------------------------------------------------
-- Muestra de color: abre el selector de color del juego; clic derecho lo
-- deja de fábrica. op: shown() -> r, g, b (el que vale sin uno propio),
-- source() -> de dónde sale ese, linked = { rutas que un «Cancelar» devuelve }.
---------------------------------------------------------------------------
local function colorDeMuestra(self)
	local c = N.Ajuste(self.psPath)
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3], true end
	if self.psShown then
		local r, g, b = self.psShown()
		return r, g, b, false
	end
	c = N.AjusteDeFabrica(self.psPath)
	if type(c) == "table" then return c[1], c[2], c[3], false end
	return 1, 1, 1, false
end

local function refrescarMuestra(self)
	local r, g, b, propio = colorDeMuestra(self)
	self.Chip:SetVertexColor(r, g, b, 1)
	self.Note:SetText((not propio and self.psSource and self.psSource()) or "")
	atenuar(self, P.Prendido(self))
end

local function abrirSelector(self)
	local sel = ColorPickerFrame
	if not (sel and sel.SetupColorPickerAndShow) then return end
	local ruta = self.psPath
	local r, g, b = colorDeMuestra(self)
	local antes = N.Ajuste(ruta)
	local otros = {}
	for i, p in ipairs(self.psLinked or {}) do otros[i] = N.Ajuste(p) end
	sel:SetupColorPickerAndShow({
		r = r, g = g, b = b,
		hasOpacity = false,
		swatchFunc = function()
			local nr, ng, nb = sel:GetColorRGB()
			N.PonerAjuste(ruta, { nr, ng, nb })
		end,
		cancelFunc = function()
			N.PonerAjuste(ruta, antes)
			for i, p in ipairs(self.psLinked or {}) do N.PonerAjuste(p, otros[i]) end
		end,
	})
end

function P.Muestra(padre, etiqueta, ruta, desc, op)
	op = op or {}
	local fila = nuevaFila(padre, etiqueta, desc)
	fila.psShown, fila.psSource, fila.psLinked = op.shown, op.source, op.linked
	local chip = CreateFrame("Frame", nil, fila)
	chip:SetSize(34, 18)
	chip:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	local lleno = chip:CreateTexture(nil, "ARTWORK")
	lleno:SetTexture(BLANCO)
	lleno:SetPoint("TOPLEFT", chip, "TOPLEFT", 2, -2)
	lleno:SetPoint("BOTTOMRIGHT", chip, "BOTTOMRIGHT", -2, 2)
	pintor(chip, function(f) Pi.BordeRecto(f, Pi.Lavado("swatch")) end)
	fila.Chip = lleno
	fila.Note = texto(fila, "small", "textMuted")
	fila.Note:SetPoint("RIGHT", chip, "LEFT", -8, 0)
	hastaControl(fila, fila.Note, function(self) return 12 + 34 + 8 + ceil(anchoDe(self.Note)) + 10 end)
	fila:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	fila:SetScript("OnClick", function(self, boton)
		if not P.Prendido(self) then return end
		if boton == "RightButton" then N.PonerAjuste(self.psPath, nil) else abrirSelector(self) end
	end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	fila.Refresh = refrescarMuestra
	return P.Ligar(fila, ruta)
end

---------------------------------------------------------------------------
-- Fila de solo lectura (páginas de estado): etiqueta y valor.
---------------------------------------------------------------------------
function P.FilaInfo(padre, etiqueta, desc)
	local fila = nuevaFila(padre, etiqueta, desc)
	fila.Value = texto(fila, "label", "textDim")
	fila.Value:SetJustifyH("RIGHT")
	fila.Value:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	hastaControl(fila, fila.Value, function(self) return 12 + ceil(anchoDe(self.Value)) + 10 end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	return fila
end

---------------------------------------------------------------------------
-- Fila de acción: etiqueta (y descripción) y un botón que hace algo. El clic
-- es alClic(fila); con P.ApagarCuando la fila se atenúa y el botón se apaga.
-- op: { icon, danger }
---------------------------------------------------------------------------
local function refrescarAccion(self)
	local si = P.Prendido(self)
	atenuar(self, si)
	if si then self.Button:Enable() else self.Button:Disable() end
end

function P.FilaAccion(padre, etiqueta, desc, txt, alClic, op)
	op = op or {}
	local fila = nuevaFila(padre, etiqueta, desc)
	local b = P.Boton(fila, txt, function() if P.Prendido(fila) then alClic(fila) end end, { icon = op.icon, danger = op.danger })
	b:SetPoint("RIGHT", fila, "RIGHT", -12, 0)
	fila.Button = b
	hastaControl(fila, b, function(self) return 12 + ceil(self.Button:GetWidth()) + 10 end)
	fila:SetScript("OnEnter", globoPropio)
	fila:SetScript("OnLeave", sinGlobo)
	fila.Refresh = refrescarAccion
	return fila
end

---------------------------------------------------------------------------
-- Mosaico de acción: ícono, título y descripción, para lo que tiene peso
-- (restablecer todo). op.confirm: actúa al segundo clic. P.AcomodarMosaico lo mide.
---------------------------------------------------------------------------
local ALTO_MOSAICO, RELLENO_MOSAICO = 60, 13

function P.Mosaico(padre, icono, titulo, desc, alClic, op)
	op = op or {}
	local b = CreateFrame("Button", nil, padre)
	b:SetHeight(ALTO_MOSAICO)
	Pi.Pintar(b, "tile")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetTexture(K.Medio(icono))
	b.Icon:SetSize(18, 18)
	b.Icon:SetPoint("LEFT", b, "LEFT", 16, 0)
	colorear(b.Icon, op.danger and "danger" or "accent")
	b.Title = texto(b, "body", "text")
	b.Title:SetWordWrap(true)
	b.Title:SetPoint("TOPLEFT", b, "TOPLEFT", 48, -RELLENO_MOSAICO)
	b.Title:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -RELLENO_MOSAICO)
	b.Title:SetText(titulo)
	b.Desc = texto(b, "small", "textMuted")
	b.Desc:SetWordWrap(true)
	b.Desc:SetPoint("TOPLEFT", b.Title, "BOTTOMLEFT", 0, -5)
	b.Desc:SetPoint("TOPRIGHT", b.Title, "BOTTOMRIGHT", 0, -5)
	b.Desc:SetText(desc or "")
	b.psTitle = titulo
	b.psSetText = function(self, t)
		self.Title:SetText(t)
		colorear(self.Title, t == self.psTitle and "text" or "danger")
	end
	if op.confirm then P.Confirmar(b, titulo, alClic) else b:SetScript("OnClick", alClic) end
	return b
end

-- Lo mide a `ancho`, tan alto como su título y su descripción (también el
-- «Haz clic otra vez…» del título), ALTO_MOSAICO al menos. -> alto
function P.AcomodarMosaico(b, ancho)
	b:SetWidth(ancho)
	local w = max(1, ancho - 48 - 12)
	b.Title:SetWidth(w)
	b.Desc:SetWidth(w)
	local altoTitulo = K.AlDia(b.Title):GetStringHeight()
	if b.psConfirmText then
		local visto = b.Title:GetText()
		b.Title:SetText(T("Haz clic otra vez para confirmar"))
		altoTitulo = max(altoTitulo, K.AlDia(b.Title):GetStringHeight())
		b.Title:SetText(visto)
	end
	local altoDesc = (b.Desc:GetText() or "") ~= "" and (5 + K.AlDia(b.Desc):GetStringHeight()) or 0
	local h = max(ALTO_MOSAICO, ceil(RELLENO_MOSAICO + altoTitulo + altoDesc + RELLENO_MOSAICO))
	b:SetHeight(h)
	return h
end

---------------------------------------------------------------------------
-- Buscador
---------------------------------------------------------------------------
local PISTA_X, PISTA_MARGEN = 30, 10

-- La pista toma la primera de sus maneras (la más larga primero) que cabe;
-- la última se corta con «…» si ni ella cabe.
local function acomodarPista(e)
	local pista, lista = e.Placeholder, e.psPlaceholders
	if not lista then return end
	local cabe = floor(e:GetWidth() - PISTA_X - PISTA_MARGEN)
	for i, t in ipairs(lista) do
		pista:SetWidth(0)
		pista:SetText(t)
		if i == #lista or cabe <= 0 or K.AlDia(pista):GetStringWidth() <= cabe then break end
	end
	if cabe > 0 then pista:SetWidth(cabe) end
end

-- pista: un texto o una lista de maneras de decirlo, la más larga primero.
function P.PistaBusqueda(e, pista)
	e.psPlaceholders = type(pista) == "table" and pista or { pista or T("Buscar") }
	acomodarPista(e)
end

function P.CajaBusqueda(padre, pista, alCambiar)
	local e = CreateFrame("EditBox", nil, padre)
	e:SetHeight(30)
	e:SetAutoFocus(false)
	e:SetTextInsets(30, 26, 0, 0)
	K.Letra(e, "label")
	colorear(e, "text")
	-- La lupa y la pista van en un marco encima de la caja.
	local adorno = CreateFrame("Frame", nil, e)
	adorno:SetAllPoints(e)
	e.Icon = adorno:CreateTexture(nil, "ARTWORK")
	e.Icon:SetTexture(K.Medio("search"))
	e.Icon:SetSize(13, 13)
	e.Icon:SetPoint("LEFT", e, "LEFT", 10, 0)
	colorear(e.Icon, "textMuted")
	e.Placeholder = texto(adorno, "label", "textMuted")
	e.Placeholder:SetPoint("LEFT", e, "LEFT", PISTA_X, 0)
	P.PistaBusqueda(e, pista)
	e:HookScript("OnSizeChanged", acomodarPista)
	-- (en el adorno: la pista ya tiene su pintor, el de su color)
	pintor(adorno, function() acomodarPista(e) end)
	e.Clear = P.BotonIcono(e, "close", 20, nil, function()
		e:SetText("")
		e:ClearFocus()
		if alCambiar then alCambiar("") end
	end)
	e.Clear:SetPoint("RIGHT", e, "RIGHT", -4, 0)
	e.Clear:Hide()
	Pi.Pintar(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Pi.Enfocada(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Pi.Enfocada(self, false) end)
	-- Esc con algo escrito lo borra (sigues en el campo); otro Esc sale.
	e:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" then
			self:SetText("")
			return
		end
		self:ClearFocus()
	end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self)
		local t = self:GetText() or ""
		self.Placeholder:SetShown(t == "")
		self.Clear:SetShown(t ~= "")
		if alCambiar then alCambiar(t) end
	end)
	return e
end

-- Un campo de solo lectura con algo para copiar: el pozo y el borde del
-- buscador, todo elegido al tomar el foco; escribir lo devuelve. op.lines > 1:
-- varias líneas; op.well: el marco que dibuja el pozo (uno más alto que su vista).
function P.CajaCopiar(padre, op)
	op = op or {}
	local e = CreateFrame("EditBox", nil, padre)
	local pozo = op.well or e
	local lineas = op.lines or 1
	e:SetAutoFocus(false)
	K.Letra(e, "label")
	colorear(e, "text")
	if lineas > 1 then
		e:SetMultiLine(true)
		e:SetHeight(lineas * 16 + 16)
		e:SetTextInsets(10, 10, 8, 8)
	else
		e:SetHeight(30)
		e:SetTextInsets(10, 10, 0, 0)
	end
	Pi.Pintar(pozo, "editbox")
	e:SetScript("OnEditFocusGained", function(self)
		Pi.Enfocada(pozo, true)
		self:HighlightText()
	end)
	e:SetScript("OnEditFocusLost", function(self)
		Pi.Enfocada(pozo, false)
		self:HighlightText(0, 0)
	end)
	e:SetScript("OnMouseUp", function(self) P.ElegirCopia(self) end)
	-- Ctrl+A (Cmd+A en Mac) lo elige todo otra vez.
	e:SetScript("OnKeyDown", function(self, tecla)
		if tecla == "A" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) then self:HighlightText() end
	end)
	-- Ctrl+C dice «¡Copiado!».
	if K.AlCopiar then K.AlCopiar(e, op.well) end
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, delJugador)
		if delJugador and self:GetText() ~= self.psText then
			self:SetText(self.psText or "")
			self:HighlightText()
		end
	end)
	return e
end

-- Llena una caja de copiar con el cursor al principio. El mismo texto otra
-- vez no cambia nada (la selección del jugador se queda). -> si cambió.
function P.TextoCopiar(e, t)
	t = t or ""
	if e.psText == t and e:GetText() == t then return false end
	e.psText = t
	e:SetText(t)
	e:SetCursorPosition(0)
	return true
end

-- Con el foco y todo elegido, para Ctrl+C: ya, y otra vez en el cuadro que
-- sigue (cuando el juego ya acomodó la caja), salvo que el jugador se fue a
-- otro campo.
function P.ElegirCopia(e)
	e:SetFocus()
	e:HighlightText()
	N.Despues(0, function()
		if not e:IsVisible() then return end
		local foco = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
		if foco and foco ~= e then return end
		if not foco then e:SetFocus() end
		e:HighlightText()
	end)
end

---------------------------------------------------------------------------
-- Área que se desplaza: un ScrollFrame con una tira fina; la rueda lo mueve
-- y la tira se arrastra.
---------------------------------------------------------------------------
local function acomodarTira(sf)
	local vista = sf.psView or sf:GetHeight()
	local contenido = sf.psContent or 0
	local rango = max(0, contenido - vista)
	local va = min(rango, max(0, sf:GetVerticalScroll()))
	if va ~= sf:GetVerticalScroll() then sf:SetVerticalScroll(va) end
	local tira = sf.Bar
	if rango <= 0 or vista <= 0 then
		tira:Hide()
		return
	end
	tira:Show()
	-- La de un aspecto del juego deja sus flechas en las puntas (psInset).
	local margen = tira.psInset or 0
	local riel = max(1, vista - 2 * margen)
	local h = max(24, riel * vista / contenido)
	tira.Thumb:SetHeight(h)
	tira.Thumb:ClearAllPoints()
	tira.Thumb:SetPoint("TOPRIGHT", tira, "TOPRIGHT", 0, -(margen + (riel - h) * (va / rango)))
end

local function arrastrarTira(tira)
	local sf = tira.psScroll
	local _, y = GetCursorPosition()
	local escala = tira:GetEffectiveScale()
	local vista = sf.psView or sf:GetHeight()
	local rango = max(0, (sf.psContent or 0) - vista)
	local h = tira.Thumb:GetHeight()
	local riel = vista - 2 * (tira.psInset or 0)
	if riel - h <= 0 then return end
	local dy = tira.psStartY - y / escala
	sf:SetVerticalScroll(min(rango, max(0, tira.psStartScroll + dy * rango / (riel - h))))
	acomodarTira(sf)
end

function P.Desplazable(padre)
	local sf = CreateFrame("ScrollFrame", nil, padre)
	local hijo = CreateFrame("Frame", nil, sf)
	hijo:SetSize(1, 1)
	sf:SetScrollChild(hijo)
	sf.Child = hijo
	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(self:GetVerticalScroll() - delta * 60)
		acomodarTira(self)
	end)
	sf:SetScript("OnSizeChanged", acomodarTira)
	local tira = CreateFrame("Button", nil, sf)
	tira:SetWidth(6)
	tira:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -2, 0)
	tira:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -2, 0)
	tira.Thumb = tira:CreateTexture(nil, "OVERLAY")
	tira.Thumb:SetTexture(BLANCO)
	tira.Thumb:SetWidth(2)
	tira.psScroll, tira.psThumb = sf, tira.Thumb
	tira:SetScript("OnMouseDown", function(self)
		local _, y = GetCursorPosition()
		self.psStartY = y / self:GetEffectiveScale()
		self.psStartScroll = sf:GetVerticalScroll()
		self:SetScript("OnUpdate", N.Protegido(arrastrarTira))
	end)
	tira:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
	-- Esc puede cerrar la ventana a medio arrastre, antes de soltar.
	tira:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
	-- La de la casa se ensancha bajo el ratón; la de un aspecto del juego guarda su arte.
	tira:SetScript("OnEnter", function(self) if not Pi.Juego() then self.Thumb:SetWidth(4) end end)
	tira:SetScript("OnLeave", function(self) if not Pi.Juego() then self.Thumb:SetWidth(2) end end)
	tira:Hide()
	sf.Bar = tira
	Pi.Pintar(tira, "scrollbar")
	return sf
end

-- Desplaza `hijo` mismo (creado con el área de padre) en lugar de su hijo
-- propio: una caja de texto, como las del juego.
function P.HijoDesplazable(sf, hijo)
	if sf.Child and sf.Child ~= hijo then sf.Child:Hide() end
	sf:SetScrollChild(hijo)
	sf.Child = hijo
	return hijo
end

-- El alto del contenido y de la vista (vista nil = el del área). Solo si
-- cambió el alto se le pide al juego que tome el tamaño del hijo ya (así una
-- caja de texto dentro guarda su selección).
function P.AltoDesplazable(sf, contenido, vista)
	local cambio = sf.psContent ~= contenido or not sf.psSized
	sf.psSized, sf.psContent, sf.psView = true, contenido, vista
	sf.Child:SetHeight(max(1, contenido))
	if cambio and sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
	acomodarTira(sf)
end

function P.DesplazarA(sf, y)
	sf:SetVerticalScroll(max(0, y or 0))
	acomodarTira(sf)
end

---------------------------------------------------------------------------
-- La marca de la ventana: en el aspecto de Alfa, una rayita de acento en el
-- borde de arriba, justo pasado el corte. Nada en los otros aspectos ni en
-- un marco pelón (psBare).
---------------------------------------------------------------------------
-- El acento llevado hacia el blanco.
function P.AcentoClaro()
	local r, g, b = K.Acento()
	return r + (1 - r) * 0.4, g + (1 - g) * 0.4, b + (1 - b) * 0.4
end

local RAYA_W, RAYA_H, RAYA_ENTRE = 44, 2, 8

local function acomodarAro(aro)
	local dueno = aro.psOwner
	local corte = Pi.CortesDe(dueno, Pi.Tipo(dueno) or "window")
	local raya = aro.parts[1]
	raya:ClearAllPoints()
	raya:SetPoint("TOPLEFT", dueno, "TOPLEFT", corte + RAYA_ENTRE, 0)
	raya:SetSize(RAYA_W, RAYA_H)
end

local function pintarAro(aro)
	local visto = Pi.Clave() == "alfa" and not aro.psOwner.psBare
	aro:SetShown(visto)
	if not visto then return end
	local p = aro.parts
	p[1]:SetVertexColor(K.Acento())
	p[1]:Show()
	for i = 2, 4 do p[i]:Hide() end
	aro.Throw:Hide()
	acomodarAro(aro)
end

-- op (width, offset, height) se guardan para quien los pasa; la raya mide siempre lo mismo.
function P.Aro(marco, op)
	op = op or {}
	local aro = rawget(marco, "psRim")
	if aro then
		aro.psWidth, aro.psOffset, aro.psHeight = op.width, op.offset, op.height
		pintarAro(aro)
		return aro
	end
	aro = CreateFrame("Frame", nil, marco)
	aro:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, 0)
	aro:SetPoint("TOPRIGHT", marco, "TOPRIGHT", 0, 0)
	aro:SetHeight(RAYA_H)
	aro:SetFrameLevel(marco:GetFrameLevel() + 30)
	aro.psOwner, aro.psWidth, aro.psOffset, aro.psHeight = marco, op.width, op.offset, op.height
	local p = {}
	for i = 1, 4 do
		p[i] = aro:CreateTexture(nil, "OVERLAY", nil, 7)
		p[i]:SetTexture(BLANCO)
	end
	aro.parts = p
	aro.Throw = aro:CreateTexture(nil, "OVERLAY", nil, 6)
	aro.Throw:SetTexture(BLANCO)
	aro.Throw:Hide()
	marco.psRim = aro
	marco:HookScript("OnSizeChanged", function() acomodarAro(aro) end)
	-- La marca se esconde sola en los otros aspectos: su pintor va en un marco
	-- que siempre se ve con su ventana (el Kit no repinta lo oculto hasta que
	-- se muestra, y la marca solo se muestra al repintarse).
	local llave = CreateFrame("Frame", nil, marco)
	llave:SetSize(1, 1)
	llave:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, 0)
	aro.alfaPintor = llave
	pintor(llave, function() pintarAro(aro) end)
	return aro
end

function P.AcomodarAro(marco)
	local aro = rawget(marco, "psRim")
	if aro then acomodarAro(aro) end
end

-- La bruma de la cabecera de noche: la mitad baja del brillo, ancha y plana,
-- colgada de arriba de `padre`. Solo en la casa con la banda prendida.
-- op: { width (80 % del padre), height = 120, offset, layer = "BACKGROUND", sub = -4 }
function P.Bruma(padre, op)
	op = op or {}
	local t = padre:CreateTexture(nil, op.layer or "BACKGROUND", nil, op.sub or -4)
	t:SetTexture(K.Medio("glow"))
	t:SetTexCoord(0, 1, 0.5, 1)
	t:SetPoint("TOP", padre, "TOP", op.offset or 0, 0)
	pintor(t, function(tx)
		local w = op.width or (padre:GetWidth() or 0) * 0.8
		tx:SetSize(max(1, w), op.height or 120)
		tx:SetVertexColor(K.Color("haze"))
		tx:SetShown(Pi.Clave() == "alfa" and Pi.ConBanda())
	end)
	return t
end

---------------------------------------------------------------------------
-- El diálogo para confirmar: un velo sobre la pantalla, una caja de 400 en
-- el fondo de ventana con su marca, el título (con un glifo antes, si
-- viene), el texto y un pie con Cancelar y la acción. Esc, Cancelar o un
-- clic en el velo lo cierran.
--   P.Modal({ title, text, icon, action, danger, onAccept, cancel, onCancel })
---------------------------------------------------------------------------
local modal
local ANCHO_MODAL, RELLENO_MODAL, PIE_MODAL, VELO_MODAL = 400, 24, 54, 0.55

function P.CerrarModal()
	if modal and modal:IsShown() then modal:Hide() end
end

function P.ModalAbierto()
	return modal ~= nil and modal:IsShown()
end

local function cerrarModal(aceptar)
	local spec = modal.psSpec
	modal:Hide()
	local fn = spec and (aceptar and spec.onAccept or (not aceptar and spec.onCancel))
	if fn then fn() end
end

local function armarModal()
	local s = CreateFrame("Button", "AlfaModal", N.Capa)
	s:SetAllPoints(UIParent)
	s:SetFrameStrata("FULLSCREEN_DIALOG")
	s:EnableMouse(true)
	s:Hide()
	-- La fuerza del velo va en su color (no SetAlpha: en el juego la opacidad
	-- de una textura es la de su color, y un repintado la dejaba sólida).
	s.Scrim = colorear(P.Relleno(s, "scrim", "BACKGROUND"), "scrim", VELO_MODAL)
	s:SetScript("OnClick", function() cerrarModal(false) end)
	local caja = CreateFrame("Frame", nil, s)
	caja:SetWidth(ANCHO_MODAL)
	caja:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	caja:EnableMouse(true)
	-- Una ventana opaca sobre el velo; en los aspectos del juego, el marco claro.
	caja.psLight, caja.psBgAlpha = true, 1
	Pi.Pintar(caja, "window")
	s.Box = caja
	caja.Icon = textura(caja, "ARTWORK")
	caja.Icon:SetSize(16, 16)
	caja.Title = texto(caja, "title", "text")
	caja.Text = texto(caja, "note", "textDim")
	caja.Text:SetWordWrap(true)
	caja.Text:SetSpacing(3)
	caja.Text:SetJustifyV("TOP")
	caja.Text:SetWidth(ANCHO_MODAL - 2 * RELLENO_MODAL)
	local pie = CreateFrame("Frame", nil, caja)
	pie:SetPoint("BOTTOMLEFT", caja, "BOTTOMLEFT", 0, 0)
	pie:SetPoint("BOTTOMRIGHT", caja, "BOTTOMRIGHT", 0, 0)
	pie:SetHeight(PIE_MODAL)
	P.Relleno(pie, "footer")
	local raya = P.Divisor(pie)
	raya:SetPoint("TOPLEFT", pie, "TOPLEFT", 0, 0)
	raya:SetPoint("TOPRIGHT", pie, "TOPRIGHT", 0, 0)
	caja.Foot = pie
	caja.Action = P.Boton(pie, "", function() cerrarModal(true) end)
	caja.Action:SetPoint("RIGHT", pie, "RIGHT", -16, 0)
	caja.Cancel = P.Boton(pie, T("Cancelar"), function() cerrarModal(false) end)
	caja.Cancel:SetPoint("RIGHT", caja.Action, "LEFT", -8, 0)
	P.Aro(caja, { width = ANCHO_MODAL * 0.7 })
	-- Esc cierra el diálogo; las demás teclas siguen al juego. (1.7.1: armado en plena pelea no
	-- toma el teclado: el juego no deja decirle que deje pasar las teclas y se las comería todas.)
	local function dejarPasar()
		if caja.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
			caja:SetPropagateKeyboardInput(true)
			caja:EnableKeyboard(true)
		end
	end
	dejarPasar()
	s:HookScript("OnHide", dejarPasar)
	s:HookScript("OnShow", dejarPasar)
	caja:SetScript("OnKeyDown", function(self, tecla)
		local esc = tecla == "ESCAPE"
		if self.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
			self:SetPropagateKeyboardInput(not esc)
		end
		if esc then cerrarModal(false) end
	end)
	s:HookScript("OnShow", function(self) K.Animar(self, "alpha", 0, 1, K.ANIM.rapido, "out") end)
	modal = s
	-- En combate el velo no se queda con el ratón: el diálogo se aparta sin
	-- cancelarse y vuelve al salir de la pelea.
	if N.Evento then
		N.Evento("PLAYER_REGEN_DISABLED", function()
			if s:IsShown() then s.psApartado = true s:Hide() end
		end)
		N.Evento("PLAYER_REGEN_ENABLED", function()
			if s.psApartado then
				s.psApartado = nil
				if s.psSpec then s:Show() end
			end
		end)
	end
end

function P.Modal(spec)
	if not modal then armarModal() end
	P.CerrarMenu()
	-- Uno solo: si la ventana vieja tiene el suyo abierto, se cierra.
	local otro = rawget(_G, "AlfaModal")
	if otro and otro ~= modal and otro.IsShown and otro:IsShown() then otro:Hide() end
	local caja = modal.Box
	modal.psSpec = spec
	local x = RELLENO_MODAL
	caja.Icon:SetShown(spec.icon ~= nil)
	if spec.icon then
		caja.Icon:SetTexture(K.Medio(spec.icon))
		colorear(caja.Icon, spec.danger and "danger" or "accent")
		caja.Icon:ClearAllPoints()
		caja.Icon:SetPoint("TOPLEFT", caja, "TOPLEFT", RELLENO_MODAL, -(RELLENO_MODAL + 2))
		x = x + 16 + 10
	end
	caja.Title:ClearAllPoints()
	caja.Title:SetPoint("TOPLEFT", caja, "TOPLEFT", x, -RELLENO_MODAL)
	caja.Title:SetPoint("RIGHT", caja, "RIGHT", -RELLENO_MODAL, 0)
	caja.Title:SetText(spec.title or "")
	if caja.Icon:IsShown() then
		caja.Icon:ClearAllPoints()
		caja.Icon:SetPoint("RIGHT", caja.Title, "LEFT", -10, 0)
		caja.Icon:SetPoint("TOP", caja.Title, "TOP", 0, 0)
	end
	local altoTitulo = ceil(K.AlDia(caja.Title):GetStringHeight())
	caja.Text:ClearAllPoints()
	caja.Text:SetPoint("TOPLEFT", caja, "TOPLEFT", RELLENO_MODAL, -(RELLENO_MODAL + altoTitulo + 8))
	caja.Text:SetText(spec.text or "")
	caja.Text:SetShown((spec.text or "") ~= "")
	local cuerpo = caja.Text:IsShown() and ceil(K.AlDia(caja.Text):GetStringHeight()) + 8 or 0
	caja:SetHeight(RELLENO_MODAL + altoTitulo + cuerpo + 20 + PIE_MODAL)
	local a = caja.Action
	a.psDanger, a.psPrimary = spec.danger and true or false, not spec.danger
	P.TextoBoton(a, spec.action or T("Entendido"))
	P.RepintarBoton(a)
	P.TextoBoton(caja.Cancel, spec.cancel or T("Cancelar"))
	modal:Show()
	modal:Raise()
	return modal
end

---------------------------------------------------------------------------
-- Secciones de una página
---------------------------------------------------------------------------
-- El encabezado de una sección: el título y una raya después. op.plain: el
-- título solo sobre un panel de filas (ALTO_SECCION, el texto 8 arriba del
-- panel), sin raya. En el aspecto de Alfa, una faceta de acento antes.
P.ALTO_SECCION = 30
function P.EncabezadoSeccion(padre, op)
	local solo = op and op.plain
	local h = CreateFrame("Frame", nil, padre)
	h:SetHeight(solo and P.ALTO_SECCION or 44)
	h.Text = texto(h, "heading", "text")
	h.Facet = CreateFrame("Frame", nil, h)
	h.Facet:SetSize(4, 14)
	h.Facet:SetPoint("RIGHT", h.Text, "LEFT", -8, 0)
	local faceta = Pi.Forma(h.Facet, 2, 2, "ARTWORK", 1)
	pintor(h, function(self)
		local casa = Pi.Clave() == "alfa"
		self.Facet:SetShown(casa)
		faceta:SetColor(K.Color("accent"))
		self.Text:ClearAllPoints()
		self.Text:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", casa and 12 or 0, solo and 8 or 10)
	end)
	h.Rule = P.Divisor(h)
	h.Rule:SetPoint("LEFT", h.Text, "RIGHT", 12, 0)
	h.Rule:SetPoint("RIGHT", h, "RIGHT", 0, 0)
	h.Rule:SetShown(not solo)
	h.Count = texto(h, "number", "textMuted")
	h.Count:SetJustifyH("RIGHT")
	h.Count:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, solo and 8 or 10)
	h.Count:Hide()
	return h
end

-- El panel donde van las filas de una sección (bajo ellas, al nivel de su padre).
function P.PanelFila(padre)
	local p = CreateFrame("Frame", nil, padre)
	p:SetFrameLevel(padre:GetFrameLevel())
	Pi.Pintar(p, "panel")
	return p
end

function P.PonerSeccion(h, txt, cuenta)
	h.Text:SetText(txt)
	if cuenta then
		h.Count:SetText(cuenta)
		h.Count:Show()
		h.Rule:SetPoint("RIGHT", h.Count, "LEFT", -12, 0)
	else
		h.Count:Hide()
		h.Rule:SetPoint("RIGHT", h, "RIGHT", 0, 0)
	end
end
