-- Alfa - Kit: la piel de las ventanas de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrita para Alfa (antes la pintaba el tema del motor). Pinta un
-- marco según lo que es (ventana, panel, botón, desplegable, casilla...) en
-- el estilo de ahora, y lo repinta cuando cambia el aspecto:
--   la casa (Alfa, Cristal, nocturno, Fogata): el fondo con las esquinas
--     cortadas del diseño A, su línea de 1 px, el lavado al pasar el ratón y
--     la sombra de las ventanas;
--   Clásico WoW: el arte del propio juego (el cuadro de diálogo con su placa,
--     los cuadros de información, el botón rojo, la casilla, la barra
--     deslizante, el desplegable, la barra de desplazamiento y sus pestañas).
--   local Pi = AlfaNucleo.Kit.Piel
--
-- Pi.Pintar(marco, tipo) -> marco      tipo: "window", "panel", "sidebar", "inset",
--                                      "button", "dropdown", "tile", "editbox",
--                                      "checkbox", "tab", "close", "scrollbar"
-- Lo que el marco pide (lo pone quien lo arma, antes de pintarlo):
--   psBare (sin nada), psBgAlpha (la opacidad de la ventana), psCut (su corte:
--   un número o { arriba, abajo }), psFocused (caja con el foco), psSelected
--   (pestaña elegida), psTextButton (botón de texto: el rojo del juego),
--   psOnWorld (casilla sobre el mundo), psGuide / psLight (ventana ligera),
--   psTop (la ventana principal), psTitle (su título en Clásico WoW),
--   psClosable, psPressed; para la barra de desplazamiento thumb/psThumb y
--   psScroll. Son los mismos que leía el tema, así un marco del motor y uno
--   del Kit se piden igual.
-- Pi.Tipo(marco), Pi.Repintar(marco), Pi.PestanaElegida(tab, si), Pi.Enfocada(caja, si)
-- Pi.Forma(host, arriba, abajo, capa, sub, dueno) -> forma (5 texturas: :SetColor,
--   :SetShown, :SetCut, :SetBlendMode; .parts, .tl, .br)
-- Pi.Borde(marco, arriba, abajo, r, g, b, a, capa, tam), Pi.BordeRecto(marco, r, g, b, a, capa, tam)
-- Pi.OcultarBorde(marco), Pi.Arista(marco, r, g, b, a), Pi.Suelo(marco, r, g, b, a)
-- Pi.Banda(padre, capa, sub, arte), Pi.CoordsBanda(w, h, y), Pi.ALTO_BANDA
-- Pi.Velo(padre, pluma), Pi.PintarVelo(velo, alfa), Pi.SombraTexto(padre, fx, fy)
-- Pi.CORTE, Pi.CortesDe(marco, tipo), Pi.Metrica(clave, deLaCasa), Pi.Clave(), Pi.DelJuego()
-- El arte del juego (Clásico WoW) para las piezas: Pi.Juego() (nil en la
-- casa), Pi.JuegoBotonIcono, JuegoCasilla, JuegoDeslizador, JuegoFlecha,
-- JuegoPestana, JuegoFila, JuegoCabecera, JuegoTira, JuegoEstado, JuegoOcultar.

local _, N = ...
local K = N.Kit
local Pi = {}
K.Piel = Pi

local type, pairs, ipairs, max, min, floor, abs = type, pairs, ipairs, math.max, math.min, math.floor, math.abs

local function medio(nombre) return K.Medio(nombre) end
local function ajuste(ruta) if N.Ajuste then return N.Ajuste(ruta) end end
local function enLaCasa() return K.ClavePiel() == "alfa" end

---------------------------------------------------------------------------
-- Lo que se pregunta de la piel
---------------------------------------------------------------------------
Pi.Clave = K.ClavePiel
-- Si la piel de ahora (o `clave`) es la del juego: sus casillas, barras y botones.
function Pi.DelJuego(clave) return (clave or K.ClavePiel()) == "classic" end
Pi.EsCristal = K.EsCristal
Pi.Lavado, Pi.FondoMasClaro, Pi.FondoAcento = K.Lavado, K.FondoMasClaro, K.FondoAcento
Pi.BordeVentana, Pi.AlfaFondo, Pi.ConBanda = K.BordeVentana, K.AlfaFondo, K.ConBanda
Pi.Esquema, Pi.Esquemas = K.Esquema, K.Esquemas

-- Los estilos para elegir (los de K.ESTILOS, por su piel).
function Pi.Pieles()
	local out = {}
	for _, e in ipairs(K.ESTILOS) do out[#out + 1] = { value = e.piel, text = K.NombreEstilo(e.id) or e.nombre } end
	return out
end

-- Los cortes de las esquinas (unidades). Los mismos del Kit (K.CORTE).
Pi.CORTE = { window = K.CORTE.ventana, panel = K.CORTE.panel, control = K.CORTE.control, small = K.CORTE.chico, check = K.CORTE.casilla }
local CORTE = Pi.CORTE
local CORTE_DE = { window = CORTE.window, panel = CORTE.panel, button = CORTE.control, dropdown = CORTE.control,
	tile = CORTE.panel, editbox = CORTE.control }
-- -> arriba, abajo: el corte de un marco (psCut si quien lo armó le dio uno; si
-- no, el de su tipo). Recto en Clásico WoW.
function Pi.CortesDe(f, tipo)
	if not enLaCasa() then return 0, 0 end
	local c = rawget(f, "psCut")
	if type(c) == "table" then return c[1] or 0, c[2] or c[1] or 0 end
	if type(c) == "number" then return c, c end
	local k = CORTE_DE[tipo] or 0
	return k, k
end

-- Las medidas que cambian en Clásico WoW (filas, botones, menús, ventanas); en
-- la casa vale la de quien pregunta.
local MEDIDAS_JUEGO = {}
for _, grupo in ipairs({
	-- filas, casillas y menús
	{ row = 28, checkbox = 18, menuRow = 22, menuPad = 6, menuWidth = 260, servicesWidth = 290 },
	-- botones, desplegables y deslizadores
	{ buttonH = 22, buttonPad = 14, chevron = 10, chevronInset = 6, dropdownW = 170, dropdownH = 24, sliderW = 120, valueW = 56 },
	-- la ventana grande y la biblioteca
	{ shellW = 930, shellH = 690, shellPad = 28, shellSidebar = 200, shellTabs = 32, shellFooter = 56 },
	{ pickerW = 1100, pickerH = 640, pickerSidebar = 230, pickerDetail = 380 },
	-- la ventana de guía
	{ guidePad = 12, guideRow = 22, guideCheck = 15, guideIcon = 11, guideIconGap = 9, guideIconBtnW = 20, guideIconBtnH = 20 },
	{ guideTabs = 28, guideNav = 32, guideNavBtn = 20, guideNavIcon = 12, guideNavGap = 4, guideFoot = 28 },
	{ guideProgress = 14, guideGrip = 8, guideUpRow = 20, guideUpToggle = 26 },
}) do
	for clave, v in pairs(grupo) do MEDIDAS_JUEGO[clave] = v end
end
function Pi.Metrica(clave, deLaCasa)
	if enLaCasa() then return deLaCasa end
	local v = MEDIDAS_JUEGO[clave]
	if v == nil then return deLaCasa end
	return v
end

-- Íconos que el juego dibuja a su manera (Clásico WoW).
local ICONO_JUEGO = { bug = "flag", ["icon-goto"] = "house" }
function Pi.Icono(nombre)
	if enLaCasa() then return nombre end
	return ICONO_JUEGO[nombre] or nombre
end

-- El ícono de cada verbo de las guías (uno desconocido: la nota).
local VERBOS = {}
for _, v in ipairs({ "accept", "turnin", "complete", "kill", "collect", "goto", "talk", "interact", "use", "sethome",
	"hearth", "getfp", "fly", "train", "buy", "vendor", "level", "note", "skill", "learn", "craft", "rep", "explore", "achieve" }) do
	VERBOS[v] = "icon-" .. v
end
VERBOS.enter, VERBOS.cast, VERBOS.wait = VERBOS["goto"], VERBOS.use, "hourglass"
function Pi.IconoVerbo(t) return medio(VERBOS[t] or VERBOS.note) end

---------------------------------------------------------------------------
-- Líneas exactas
---------------------------------------------------------------------------
-- Un borde recto de cuatro texturas: un pixel, o `tam` pixeles hacia fuera.
function Pi.BordeRecto(f, r, g, b, a, capa, tam)
	local e = rawget(f, "alfaBorde")
	if not e then
		e = {}
		for i = 1, 4 do
			local t = f:CreateTexture(nil, capa or "BORDER", nil, 7)
			t:SetTexture(medio("white"))
			e[i] = t
		end
		f.alfaBorde = e
	end
	local px = K.Pixel(f)
	local n = (type(tam) == "number" and tam > 1) and floor(tam + 0.5) or 1
	local ancho, fuera = px * n, px * (n - 1)
	local arriba, abajo, izq, der = e[1], e[2], e[3], e[4]
	arriba:ClearAllPoints()
	arriba:SetPoint("TOPLEFT", f, "TOPLEFT", -fuera, fuera)
	arriba:SetPoint("TOPRIGHT", f, "TOPRIGHT", fuera, fuera)
	arriba:SetHeight(ancho)
	abajo:ClearAllPoints()
	abajo:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -fuera, -fuera)
	abajo:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", fuera, -fuera)
	abajo:SetHeight(ancho)
	izq:ClearAllPoints()
	izq:SetPoint("TOPLEFT", arriba, "BOTTOMLEFT", 0, 0)
	izq:SetPoint("BOTTOMLEFT", abajo, "TOPLEFT", 0, 0)
	izq:SetWidth(ancho)
	der:ClearAllPoints()
	der:SetPoint("TOPRIGHT", arriba, "BOTTOMRIGHT", 0, 0)
	der:SetPoint("BOTTOMRIGHT", abajo, "TOPRIGHT", 0, 0)
	der:SetWidth(ancho)
	for i = 1, 4 do
		e[i]:SetVertexColor(r, g, b, a)
		e[i]:Show()
	end
	f.alfaBordeTam = n
	return e
end

---------------------------------------------------------------------------
-- La forma de Alfa: las esquinas de arriba a la izquierda y de abajo a la
-- derecha cortadas a 45 grados. Un centro, dos bandas y dos triángulos
-- (Media/UI/cut, el de abajo es el de arriba dado vuelta).
---------------------------------------------------------------------------
local Forma = {}
Forma.__index = Forma

function Forma:SetVertexColor(r, g, b, a)
	for i = 1, #self.parts do self.parts[i]:SetVertexColor(r, g, b, a) end
end
Forma.SetColor = Forma.SetVertexColor

function Forma:SetShown(si)
	self.psOn = si and true or false
	local p, on = self.parts, self.psOn
	p[1]:SetShown(on)
	p[2]:SetShown(on and self.tl > 0)
	p[4]:SetShown(on and self.tl > 0)
	p[3]:SetShown(on and self.br > 0)
	p[5]:SetShown(on and self.br > 0)
end
function Forma:Show() self:SetShown(true) end
function Forma:Hide() self:SetShown(false) end
function Forma:IsShown() return self.psOn end
function Forma:SetBlendMode(modo) for i = 1, #self.parts do self.parts[i]:SetBlendMode(modo) end end

-- Los cortes en unidades (0: recto). Cada pieza va anclada a los bordes del
-- marco, así la forma sigue su tamaño.
function Forma:SetCut(arriba, abajo)
	arriba = floor((arriba or 0) + 0.5)
	abajo = floor((abajo or arriba or 0) + 0.5)
	if arriba < 0 then arriba = 0 end
	if abajo < 0 then abajo = 0 end
	self.tl, self.br = arriba, abajo
	local f, p = self.host, self.parts
	for i = 1, 5 do p[i]:ClearAllPoints() end
	-- el centro, entre los dos cortes
	p[1]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -arriba)
	p[1]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, abajo)
	-- la banda de arriba, a la derecha del corte
	p[2]:SetPoint("TOPLEFT", f, "TOPLEFT", arriba, 0)
	p[2]:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -arriba)
	-- la banda de abajo, a la izquierda del corte
	p[3]:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, abajo)
	p[3]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -abajo, 0)
	-- los dos triángulos
	p[4]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	p[4]:SetSize(max(arriba, 0.01), max(arriba, 0.01))
	p[5]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	p[5]:SetSize(max(abajo, 0.01), max(abajo, 0.01))
	self:SetShown(self.psOn ~= false)
end

function Pi.Forma(host, arriba, abajo, capa, sub, dueno)
	dueno = dueno or host
	local s = setmetatable({ host = host, parts = {}, psOn = true }, Forma)
	for i = 1, 5 do
		local t = dueno:CreateTexture(nil, capa or "BACKGROUND", nil, sub or -7)
		t:SetTexture(medio(i <= 3 and "white" or "cut"))
		s.parts[i] = t
	end
	s.parts[5]:SetTexCoord(1, 0, 1, 0)
	s.partes = s.parts
	s:SetCut(arriba, abajo)
	return s
end

-- La diagonal de 1 unidad de cada corte (Media/UI/cut-line<n>), la más cercana.
local LINEAS = { 4, 6, 8, 10 }
local function diagonal(c)
	local mejor, dif = 10, math.huge
	for _, n in ipairs(LINEAS) do
		local d = abs(n - c)
		if d < dif then mejor, dif = n, d end
	end
	return medio("cut-line" .. mejor)
end

local function ocultarBordeCorte(f)
	local e = rawget(f, "alfaBordeCorte")
	if not e then return end
	for i = 1, 4 do e.lados[i]:Hide() end
	for i = 1, #e.diag do e.diag[i]:Hide() end
end

-- La línea alrededor de la forma (tam: pixeles, 1-4).
function Pi.Borde(f, arriba, abajo, r, g, b, a, capa, tam)
	local e = rawget(f, "alfaBordeCorte")
	if not e then
		e = { lados = {}, diag = {} }
		for i = 1, 4 do
			local t = f:CreateTexture(nil, capa or "BORDER", nil, 7)
			t:SetTexture(medio("white"))
			e.lados[i] = t
		end
		f.alfaBordeCorte = e
	end
	arriba = floor((arriba or 0) + 0.5)
	abajo = floor((abajo or arriba or 0) + 0.5)
	local px = K.Pixel(f)
	local n = (type(tam) == "number" and tam > 1) and min(4, floor(tam + 0.5)) or 1
	local w = px * n
	local s, d, i, iz = e.lados[1], e.lados[2], e.lados[3], e.lados[4]
	s:ClearAllPoints(); s:SetPoint("TOPLEFT", f, "TOPLEFT", arriba, 0); s:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0); s:SetHeight(w)
	d:ClearAllPoints(); d:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -w); d:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, abajo); d:SetWidth(w)
	i:ClearAllPoints(); i:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); i:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -abajo, 0); i:SetHeight(w)
	iz:ClearAllPoints(); iz:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -arriba); iz:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, w); iz:SetWidth(w)
	for k = 1, 4 do
		e.lados[k]:SetVertexColor(r, g, b, a)
		e.lados[k]:Show()
	end
	-- Cada diagonal: una textura por pixel del borde, cada una un pixel más adentro.
	local usadas = 0
	local esquinas = { { arriba, "TOPLEFT", 1 }, { abajo, "BOTTOMRIGHT", -1 } }
	for _, esq in ipairs(esquinas) do
		local c = esq[1]
		if c > 0 then
			for paso = 0, n - 1 do
				usadas = usadas + 1
				local t = e.diag[usadas]
				if not t then
					t = f:CreateTexture(nil, capa or "BORDER", nil, 7)
					e.diag[usadas] = t
				end
				t:SetTexture(diagonal(c))
				if esq[3] > 0 then t:SetTexCoord(0, 1, 0, 1) else t:SetTexCoord(1, 0, 1, 0) end
				t:ClearAllPoints()
				t:SetSize(c, c)
				t:SetPoint(esq[2], f, esq[2], 0, -esq[3] * paso * px)
				t:SetVertexColor(r, g, b, a)
				t:Show()
			end
		end
	end
	for k = usadas + 1, #e.diag do e.diag[k]:Hide() end
	return e
end

-- Quita el borde (recto y cortado) de un marco.
function Pi.OcultarBorde(f)
	local e = rawget(f, "alfaBorde")
	if e then for i = 1, 4 do e[i]:Hide() end end
	ocultarBordeCorte(f)
end
local ocultarBorde = Pi.OcultarBorde

-- El color del borde que lleve (el cortado o el recto).
function Pi.Arista(f, r, g, b, a)
	local e = rawget(f, "alfaBordeCorte")
	if e and e.lados[1]:IsShown() then
		for i = 1, 4 do e.lados[i]:SetVertexColor(r, g, b, a) end
		for i = 1, #e.diag do e.diag[i]:SetVertexColor(r, g, b, a) end
	end
	local recto = rawget(f, "alfaBorde")
	if recto then for i = 1, 4 do recto[i]:SetVertexColor(r, g, b, a) end end
end

---------------------------------------------------------------------------
-- Sombras y velos (Media/UI/shadow: su forma en los 24 texeles del medio,
-- difuminada 22 texeles alrededor del borde)
---------------------------------------------------------------------------
-- Las ocho piezas de fuera alrededor de `s`: esquinas de `lado` unidades,
-- cada una `corte` de la textura desde su borde. -> las ocho (esquinas primero)
local function cajaSuave(s, lado, corte)
	local tex = medio("shadow")
	local p = {}
	local esquinas = {
		{ "TOPLEFT", 0, corte, 0, corte }, { "TOPRIGHT", 1 - corte, 1, 0, corte },
		{ "BOTTOMLEFT", 0, corte, 1 - corte, 1 }, { "BOTTOMRIGHT", 1 - corte, 1, 1 - corte, 1 },
	}
	for i, e in ipairs(esquinas) do
		local t = s:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(e[2], e[3], e[4], e[5])
		t:SetSize(lado, lado)
		t:SetPoint(e[1], s, e[1], 0, 0)
		p[i] = t
	end
	local function entre(de, a, u0, u1, v0, v1)
		local t = s:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(u0, u1, v0, v1)
		t:SetPoint("TOPLEFT", de[1], de[2], 0, 0)
		t:SetPoint("BOTTOMRIGHT", a[1], a[2], 0, 0)
		p[#p + 1] = t
	end
	entre({ p[1], "TOPRIGHT" }, { p[2], "BOTTOMLEFT" }, corte, 1 - corte, 0, corte)
	entre({ p[3], "TOPRIGHT" }, { p[4], "BOTTOMLEFT" }, corte, 1 - corte, 1 - corte, 1)
	entre({ p[1], "BOTTOMLEFT" }, { p[3], "TOPRIGHT" }, 0, corte, corte, 1 - corte)
	entre({ p[2], "BOTTOMLEFT" }, { p[4], "TOPRIGHT" }, 1 - corte, 1, corte, 1 - corte)
	return p
end

-- La sombra de una ventana: 16 unidades alrededor, 4 más abajo (se ve como
-- profundidad, no como un halo).
local SOMBRA_FUERA, SOMBRA_BAJA = 16, 4
local function sombraDe(f)
	local s = rawget(f, "alfaSombra")
	if s then return s end
	s = CreateFrame("Frame", nil, f)
	s:SetFrameLevel(max(0, f:GetFrameLevel() - 1))
	s:SetPoint("TOPLEFT", f, "TOPLEFT", -SOMBRA_FUERA, SOMBRA_FUERA - SOMBRA_BAJA)
	s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", SOMBRA_FUERA, -SOMBRA_FUERA - SOMBRA_BAJA)
	s.parts = cajaSuave(s, SOMBRA_FUERA + 6, 20 / 64)
	f.alfaSombra = s
	return s
end

-- Un velo sin borde para texto sobre el mundo: sus `pluma` unidades de fuera
-- suben de nada a lleno (la primera parte sin nada: s.psClear), así dos velos
-- juntos se funden sin costura. Pi.PintarVelo le da color.
local VELO_CORTE = 31 / 64
function Pi.Velo(padre, pluma)
	local s = CreateFrame("Frame", nil, padre)
	s:SetFrameLevel(padre:GetFrameLevel())
	local p = cajaSuave(s, pluma, VELO_CORTE)
	local centro = s:CreateTexture(nil, "BACKGROUND", nil, -8)
	centro:SetTexture(medio("white"))
	centro:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT", 0, 0)
	centro:SetPoint("BOTTOMRIGHT", p[4], "TOPLEFT", 0, 0)
	p[#p + 1] = centro
	s.parts = p
	s.psClear = floor(pluma * 9 / 31 + 0.5)
	return s
end

-- Una sombra suave para un texto sobre el mundo: el centro (parts[1], lo
-- acomoda quien la usa) y, alrededor, la subida de la sombra fx a los lados y
-- fy arriba y abajo.
function Pi.SombraTexto(padre, fx, fy)
	local tex, c = medio("shadow"), VELO_CORTE
	local function pieza(u0, u1, v0, v1)
		local t = padre:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(u0, u1, v0, v1)
		return t
	end
	local centro = padre:CreateTexture(nil, "BACKGROUND", nil, -8)
	centro:SetTexture(medio("white"))
	local si, sd, ii, id = pieza(0, c, 0, c), pieza(1 - c, 1, 0, c), pieza(0, c, 1 - c, 1), pieza(1 - c, 1, 1 - c, 1)
	for _, t in ipairs({ si, sd, ii, id }) do t:SetSize(fx, fy) end
	si:SetPoint("BOTTOMRIGHT", centro, "TOPLEFT", 0, 0)
	sd:SetPoint("BOTTOMLEFT", centro, "TOPRIGHT", 0, 0)
	ii:SetPoint("TOPRIGHT", centro, "BOTTOMLEFT", 0, 0)
	id:SetPoint("TOPLEFT", centro, "BOTTOMRIGHT", 0, 0)
	local arriba, abajo, izq, der = pieza(c, 1 - c, 0, c), pieza(c, 1 - c, 1 - c, 1), pieza(0, c, c, 1 - c), pieza(1 - c, 1, c, 1 - c)
	arriba:SetPoint("BOTTOMLEFT", centro, "TOPLEFT", 0, 0)
	arriba:SetPoint("BOTTOMRIGHT", centro, "TOPRIGHT", 0, 0)
	arriba:SetHeight(fy)
	abajo:SetPoint("TOPLEFT", centro, "BOTTOMLEFT", 0, 0)
	abajo:SetPoint("TOPRIGHT", centro, "BOTTOMRIGHT", 0, 0)
	abajo:SetHeight(fy)
	izq:SetPoint("TOPRIGHT", centro, "TOPLEFT", 0, 0)
	izq:SetPoint("BOTTOMRIGHT", centro, "BOTTOMLEFT", 0, 0)
	izq:SetWidth(fx)
	der:SetPoint("TOPLEFT", centro, "TOPRIGHT", 0, 0)
	der:SetPoint("BOTTOMLEFT", centro, "BOTTOMRIGHT", 0, 0)
	der:SetWidth(fx)
	return { parts = { centro, si, sd, ii, id, arriba, abajo, izq, der } }
end

-- El velo del esquema a `alfa` (en el color: una pieza nunca lleva SetAlpha).
function Pi.PintarVelo(s, alfa)
	local r, g, b = K.Color("scrim")
	for i = 1, #s.parts do s.parts[i]:SetVertexColor(r, g, b, alfa) end
end

---------------------------------------------------------------------------
-- La banda de cabecera: la textura del cielo teñida con "sky" y sus
-- estrellas con "star" (en la casa es lisa; queda de respaldo para el arte de
-- una zona que falta, `arte`). Mide 1024 x 128 a 1:1: cada cabecera enseña su
-- esquina de arriba a la izquierda, sin estirar.
---------------------------------------------------------------------------
Pi.ANCHO_BANDA, Pi.ALTO_BANDA = 1024, 128
function Pi.CoordsBanda(w, h, y)
	local x1 = min(1, w / Pi.ANCHO_BANDA)
	local y0 = (y or 0) / Pi.ALTO_BANDA
	local y1 = min(1, y0 + h / Pi.ALTO_BANDA)
	return 0, x1, y0, y1
end

local bandas = setmetatable({}, { __mode = "k" })
local function pintarBanda(cielo)
	local se = cielo.psArt or K.ConBanda()
	local r, g, b = K.Color("sky")
	cielo:SetVertexColor(r, g, b, se and 1 or 0)
	local er, eg, eb, ea = K.Color("star")
	cielo.psStars:SetVertexColor(er, eg, eb, se and (ea or 1) or 0)
end

function Pi.Banda(padre, capa, sub, arte)
	sub = sub or -5
	local cielo = padre:CreateTexture(nil, capa or "BACKGROUND", nil, sub)
	cielo:SetTexture(medio("band"))
	local estrellas = padre:CreateTexture(nil, capa or "BACKGROUND", nil, sub + 1)
	estrellas:SetTexture(medio("band-stars"))
	estrellas:SetAllPoints(cielo)
	cielo.psStars = estrellas
	cielo.psArt = arte and true or nil
	-- Lo que se le hace al cielo se le hace también a las estrellas.
	for _, metodo in ipairs({ "SetTexCoord", "Show", "Hide", "SetShown", "SetAlpha" }) do
		local suyo, de = cielo[metodo], estrellas[metodo]
		cielo[metodo] = function(self, ...)
			suyo(self, ...)
			de(estrellas, ...)
		end
	end
	bandas[cielo] = true
	pintarBanda(cielo)
	return cielo
end

---------------------------------------------------------------------------
-- Piezas de pintar (cada marco guarda las suyas en marco.alfaPiel)
---------------------------------------------------------------------------
local tipos = setmetatable({}, { __mode = "k" }) -- marco -> tipo

local function datos(f)
	local d = rawget(f, "alfaPiel")
	if not d then d = {} f.alfaPiel = d end
	return d
end

-- El relleno recto (todo el marco).
local function relleno(f, capa, sub)
	local d = datos(f)
	if not d.fondo then
		d.fondo = f:CreateTexture(nil, capa or "BACKGROUND", nil, sub or -7)
		d.fondo:SetTexture(medio("white"))
		d.fondo:SetAllPoints(f)
	end
	d.fondo:Show()
	return d.fondo
end

-- El relleno de la casa: la forma cortada en vez del recto.
local function rellenoCortado(f, arriba, abajo, capa, sub)
	local d = datos(f)
	if d.fondo then d.fondo:Hide() end
	if not d.forma then
		d.forma = Pi.Forma(f, arriba, abajo, capa or "BACKGROUND", sub or -7)
	elseif d.forma.tl ~= arriba or d.forma.br ~= abajo then
		d.forma:SetCut(arriba, abajo)
	end
	d.forma:Show()
	return d.forma
end

local function lavadoSobre(f)
	local d = datos(f)
	if not d.sobre then
		d.sobre = f:CreateTexture(nil, "HIGHLIGHT")
		d.sobre:SetTexture(medio("white"))
		d.sobre:SetAllPoints(f)
	end
	d.sobre:SetVertexColor(K.Lavado("hover"))
	return d.sobre
end

local function lavadoSobreCortado(f, arriba, abajo)
	local d = datos(f)
	if d.sobre then d.sobre:SetVertexColor(1, 1, 1, 0) end
	if not d.formaSobre then
		d.formaSobre = Pi.Forma(f, arriba, abajo, "HIGHLIGHT", 0)
	elseif d.formaSobre.tl ~= arriba or d.formaSobre.br ~= abajo then
		d.formaSobre:SetCut(arriba, abajo)
	end
	d.formaSobre:SetColor(K.Lavado("hover"))
	d.formaSobre:Show()
	return d.formaSobre
end

-- El color del fondo que lleve (el relleno de acento de un botón principal).
function Pi.Suelo(f, r, g, b, a)
	local d = rawget(f, "alfaPiel")
	if not d then return end
	if d.forma and d.forma:IsShown() then d.forma:SetColor(r, g, b, a) end
	if d.fondo and d.fondo:IsShown() then d.fondo:SetVertexColor(r, g, b, a) end
end

local function glifo(f, nombre, tam)
	local d = datos(f)
	if not d.glifo then
		d.glifo = f:CreateTexture(nil, "ARTWORK")
		d.glifo:SetPoint("CENTER", f, "CENTER", 0, 0)
	end
	d.glifo:SetTexture(medio(nombre))
	d.glifo:SetSize(tam, tam)
	d.glifo:Show()
	return d.glifo
end

local function bordeDe(f, arriba, abajo, color, tam)
	local r, g, b, a = K.Color(color)
	local recto = rawget(f, "alfaBorde")
	if recto then for i = 1, 4 do recto[i]:Hide() end end
	return Pi.Borde(f, arriba, abajo, r, g, b, a, nil, tam)
end

-- Sin piel (la ventana de guía transparente): nada de fondo, borde ni sombra.
local function desnudo(f)
	local d = datos(f)
	if d.fondo then d.fondo:Hide() end
	if d.forma then d.forma:Hide() end
	ocultarBorde(f)
	local s = rawget(f, "alfaSombra")
	if s then s:Hide() end
end

---------------------------------------------------------------------------
-- El arte del juego (Clásico WoW). Los archivos son los que usa la interfaz
-- del propio cliente (sus plantillas de FrameXML: menús desplegables,
-- pestañas de opciones, barras de desplazamiento, la de lanzamiento...). Cada
-- pieza se anota por carpeta con el tamaño en que se dibuja y, si no se usa
-- entera, el rectángulo que se toma en píxeles del archivo:
--   nombre = { archivo, ancho, alto [, { anchoArchivo, altoArchivo, x0, x1, y0, y1 }] }
-- y queda en ARTE[nombre] = { ruta, ancho, alto, izq, der, arriba, abajo }.
---------------------------------------------------------------------------
local ARTE = {}
do
	local CARPETAS = {
		["Interface\\Buttons\\"] = {
			check = { "UI-CheckBox-Up", 32, 32 },
			checkOn = { "UI-CheckBox-Check", 32, 32 },
			close = { "UI-Panel-MinimizeButton-Up", 32, 32 },
			closeDown = { "UI-Panel-MinimizeButton-Down", 32, 32 },
			closeLit = { "UI-Panel-MinimizeButton-Highlight", 32, 32 },
			prev = { "UI-SpellbookIcon-PrevPage-Up", 32, 32 },
			next = { "UI-SpellbookIcon-NextPage-Up", 32, 32 },
			selected = { "UI-Listbox-Highlight2", 128, 16 },
			slThumb = { "UI-SliderBar-Button-Horizontal", 32, 32 },
			ddArrow = { "UI-ScrollBar-ScrollDownButton-Up", 32, 32 },
			-- las flechas y el botón de la barra de desplazamiento, sin su orilla vacía
			scrollUp = { "UI-ScrollBar-ScrollUpButton-Up", 16, 16, { 20, 20, 4, 16, 5, 15 } },
			scrollDown = { "UI-ScrollBar-ScrollDownButton-Up", 16, 16, { 20, 20, 4, 16, 5, 15 } },
			knob = { "UI-ScrollBar-Knob", 16, 16, { 4, 4, 1, 3, 1, 3 } },
		},
		["Interface\\Glues\\CharacterCreate\\"] = {
			-- la caja del menú desplegable en tres partes (256 de ancho: 50 + 156 + 50)
			ddLeft = { "CharacterCreate-LabelFrame", 25, 64, { 256, 1, 0, 50, 0, 1 } },
			ddMiddle = { "CharacterCreate-LabelFrame", 115, 64, { 256, 1, 50, 206, 0, 1 } },
			ddRight = { "CharacterCreate-LabelFrame", 25, 64, { 256, 1, 206, 256, 0, 1 } },
		},
		["Interface\\OptionsFrame\\"] = {
			tab = { "UI-OptionsFrame-InActiveTab", 111, 25, { 128, 32, 9, 120, 7, 32 } },
			tabActive = { "UI-OptionsFrame-ActiveTab", 114, 31, { 128, 32, 7, 121, 0, 31 } },
		},
		["Interface\\CastingBar\\"] = {
			castbar = { "UI-CastingBar-Border", 224, 32, { 256, 64, 16, 240, 16, 48 } },
		},
		["Interface\\TargetingFrame\\"] = { statusFill = { "UI-StatusBar", 64, 8 } },
		["Interface\\QuestFrame\\"] = { rowLit = { "UI-QuestTitleHighlight", 128, 16 } },
		["Interface\\Tooltips\\"] = { tile = { "UI-Tooltip-Background", 64, 64 } },
		["Interface\\ChatFrame\\"] = { rim = { "ChatFrameTab", 64, 32 } },
		["Interface\\DialogFrame\\"] = { header = { "UI-DialogBox-Header", 256, 64 } },
	}
	for carpeta, piezas in pairs(CARPETAS) do
		for nombre, d in pairs(piezas) do
			local r = d[4]
			local izq, der, arriba, abajo = 0, 1, 0, 1
			if r then izq, der, arriba, abajo = r[3] / r[1], r[4] / r[1], r[5] / r[2], r[6] / r[2] end
			ARTE[nombre] = { carpeta .. d[1], d[2], d[3], izq, der, arriba, abajo }
		end
	end
end
-- Las piezas del juego por su papel (lo que preguntan las piezas del Kit).
local JUEGO = {
	source = "file",
	tab = { "tab" }, tabActive = { "tabActive" }, check = "check", checkOn = "checkOn",
	slThumb = "slThumb", ddArrow = "ddArrow", close = "close", closeDown = "closeDown", closeLit = "closeLit",
	prev = "prev", next = "next", rowLit = "rowLit", navLit = "selected",
	scroll = { up = "scrollUp", down = "scrollDown", knob = "knob", width = 16, inset = 16 },
}
-- El juego de piezas de la piel de ahora (Clásico WoW), o nil en la casa.
function Pi.Juego() if enLaCasa() then return nil end return JUEGO end

local DIALOGO = { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } }
local INFO = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }
local BARRA = { bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
	tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } }
Pi.FONDO_INFO, Pi.FONDO_BARRA = INFO, BARRA

-- Dibuja la pieza `nombre` en t (o la parte u0..u1, v0..v1 de su caja).
-- -> ancho, alto de la pieza entera (nil: no existe)
local function dibujar(t, nombre, u0, u1, v0, v1)
	local a = nombre and ARTE[nombre]
	if not a then t:Hide() return nil end
	t:SetTexture(a[1])
	u0, u1, v0, v1 = u0 or 0, u1 or 1, v0 or 0, v1 or 1
	local du, dv = a[5] - a[4], a[7] - a[6]
	t:SetTexCoord(a[4] + du * u0, a[4] + du * u1, a[6] + dv * v0, a[6] + dv * v1)
	t:SetVertexColor(1, 1, 1, 1)
	t:SetBlendMode("BLEND")
	t:Show()
	return a[2], a[3]
end
-- Un archivo del juego, estirado o en mosaico.
local function archivo(t, ruta, mosaico)
	t:SetTexture(ruta, mosaico and "REPEAT" or nil, mosaico and "REPEAT" or nil)
	t:SetTexCoord(0, 1, 0, 1)
	if t.SetHorizTile then t:SetHorizTile(mosaico and true or false); t:SetVertTile(mosaico and true or false) end
	t:SetVertexColor(1, 1, 1, 1)
	t:Show()
	return t
end

-- Lo que el juego pintó en un marco, hecho una vez y guardado.
local function juego(f)
	local d = datos(f)
	if not d.juego then d.juego = {} end
	return d.juego
end
local function textura(f, clave, capa, sub, host)
	local j = juego(f)
	local t = j[clave]
	if not t then
		t = (host or f):CreateTexture(nil, capa or "BACKGROUND", nil, sub or -6)
		j[clave] = t
	end
	return t
end
local function hijo(f, clave, sube, tipo)
	local j = juego(f)
	local o = j[clave]
	if not o then
		o = CreateFrame(tipo or "Frame", nil, f)
		j[clave] = o
	end
	o:SetFrameLevel(max(0, f:GetFrameLevel() + (sube or 6)))
	o:Show()
	return o
end
-- Esconde una pieza del juego (o un grupo) de un marco.
function Pi.JuegoOcultar(f, clave)
	local d = rawget(f, "alfaPiel")
	local v = d and d.juego and d.juego[clave]
	if not v then return end
	if v.Hide then v:Hide() else for _, t in pairs(v) do if type(t) == "table" and t.Hide then t:Hide() end end end
end
local ocultarJuego = Pi.JuegoOcultar

-- Tres piezas a lo ancho: las puntas de `punta` unidades, el centro estirado.
local function tresPiezas(f, clave, nombres, host, punta, capa, sub)
	local j = juego(f)
	local p = j[clave]
	if not p then
		p = {}
		for i = 1, 3 do p[i] = host:CreateTexture(nil, capa or "BACKGROUND", nil, sub or -5) end
		j[clave] = p
	end
	local h = host:GetHeight()
	local wl, hl
	if #nombres == 1 then
		-- una sola pieza cortada al 16/112 de cada lado
		local corte = 16 / 112
		wl, hl = dibujar(p[1], nombres[1], 0, corte, 0, 1)
		dibujar(p[2], nombres[1], corte, 1 - corte, 0, 1)
		dibujar(p[3], nombres[1], 1 - corte, 1, 0, 1)
		if wl then wl = wl * corte end
	else
		wl, hl = dibujar(p[1], nombres[1])
		dibujar(p[2], nombres[2])
		dibujar(p[3], nombres[3])
	end
	local ancho = punta or ((wl and hl and hl > 0 and h > 0) and wl * h / hl) or 8
	for i = 1, 3 do p[i]:ClearAllPoints() end
	p[1]:SetPoint("TOPLEFT", host, "TOPLEFT"); p[1]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT"); p[1]:SetWidth(ancho)
	p[3]:SetPoint("TOPRIGHT", host, "TOPRIGHT"); p[3]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT"); p[3]:SetWidth(ancho)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	return p
end

-- El marco de un cuadro del juego (BackdropTemplate), `fuera` unidades más allá de f.
local function cuadro(f, clave, spec, r, g, b, a, fuera, sube, host)
	local j = juego(f)
	local o = j[clave]
	if not o then
		o = CreateFrame("Frame", nil, host or f, BackdropTemplateMixin and "BackdropTemplate" or nil)
		o:EnableMouse(false)
		j[clave] = o
	end
	fuera = fuera or 0
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", f, "TOPLEFT", -fuera, fuera)
	o:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", fuera, -fuera)
	o:SetFrameLevel(max(0, f:GetFrameLevel() + (sube or 0)))
	if o.SetBackdrop then
		o:SetBackdrop(spec)
		o:SetBackdropColor(r or 0, g or 0, b or 0, a or 1)
		if o.SetBackdropBorderColor then o:SetBackdropBorderColor(1, 1, 1, 1) end
	end
	o:Show()
	return o
end

-- El borde de 5 unidades de la pestaña del chat (las esquinas de abajo, las
-- de arriba dadas vuelta), alrededor de host.
local BORDE_CHAT = {
	{ "TOPLEFT", 0.03125, 0.109375, 0.28125, 0.4375 }, { "TOPRIGHT", 0.890625, 0.96875, 0.28125, 0.4375 },
	{ "BOTTOMLEFT", 0.03125, 0.109375, 0.4375, 0.28125 }, { "BOTTOMRIGHT", 0.890625, 0.96875, 0.4375, 0.28125 },
	{ "TOP", 0.375, 0.5, 0.28125, 0.4375 }, { "BOTTOM", 0.375, 0.5, 0.4375, 0.28125 },
	{ "LEFT", 0.03125, 0.109375, 0.625, 0.75 }, { "RIGHT", 0.890625, 0.96875, 0.625, 0.75 },
}
local function bordeChat(f, host)
	local j = juego(f)
	local p = j.rim
	if not p then
		p = {}
		for i = 1, 8 do
			local t = host:CreateTexture(nil, "BORDER", nil, 1)
			t:SetTexture(ARTE.rim[1])
			local c = BORDE_CHAT[i]
			t:SetTexCoord(c[2], c[3], c[4], c[5])
			p[i] = t
		end
		for i = 1, 4 do p[i]:SetSize(5, 5); p[i]:SetPoint(BORDE_CHAT[i][1], host, BORDE_CHAT[i][1]) end
		p[5]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[2], "BOTTOMLEFT")
		p[6]:SetPoint("TOPLEFT", p[3], "TOPRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMLEFT")
		p[7]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[7]:SetPoint("BOTTOMRIGHT", p[3], "TOPRIGHT")
		p[8]:SetPoint("TOPLEFT", p[2], "BOTTOMLEFT"); p[8]:SetPoint("BOTTOMRIGHT", p[4], "TOPRIGHT")
		j.rim = p
	end
	for i = 1, 8 do p[i]:Show() end
end

-- El botón de cerrar del juego: normal, apretado y su brillo.
local function arteCerrar(b, tam)
	local j = juego(b)
	local n, d, l = j.closeN, j.closeD, j.closeL
	if not n then
		n = b:CreateTexture(nil, "ARTWORK", nil, 1)
		d = b:CreateTexture(nil, "ARTWORK", nil, 2)
		l = b:CreateTexture(nil, "HIGHLIGHT")
		j.closeN, j.closeD, j.closeL = n, d, l
		local function abajo() if Pi.Juego() then j.closeN:SetAlpha(0); j.closeD:SetAlpha(1) end end
		local function arriba() j.closeN:SetAlpha(1); j.closeD:SetAlpha(0) end
		if K.Enganchar then
			K.Enganchar(b, "OnMouseDown", abajo)
			K.Enganchar(b, "OnMouseUp", arriba)
		else
			b:HookScript("OnMouseDown", abajo)
			b:HookScript("OnMouseUp", arriba)
		end
	end
	for _, t in ipairs({ n, d, l }) do
		t:ClearAllPoints()
		t:SetPoint("CENTER", b, "CENTER", 0, 0)
		t:SetSize(tam, tam)
	end
	dibujar(n, JUEGO.close)
	dibujar(d, JUEGO.closeDown)
	d:SetAlpha(0)
	n:SetAlpha(1)
	dibujar(l, JUEGO.closeLit)
	l:SetBlendMode("ADD")
end

local function opacidad(f) return min(1, (f.psBgAlpha or K.AlfaFondo()) / 0.94) end

-- El cuerpo de la ventana dentro de su rect (el relleno de la casa, con otro color).
local function cuerpo(f, r, g, b, a, margen)
	local t = relleno(f)
	datos(f).rellenoJuego = true
	t:ClearAllPoints()
	margen = margen or 0
	t:SetPoint("TOPLEFT", f, "TOPLEFT", margen, -margen)
	t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -margen, margen)
	t:SetTexture(medio("white"))
	t:SetTexCoord(0, 1, 0, 1)
	if t.SetHorizTile then t:SetHorizTile(false); t:SetVertTile(false) end
	t:SetVertexColor(r, g, b, a)
	return t
end

-- El título de la ventana (la letra del juego a 12, en oro).
local function titulo(f, host, punto, rel, x, y)
	local j = juego(f)
	local fs = j.title
	if not fs then
		fs = host:CreateFontString(nil, "OVERLAY")
		K.Letra(fs, "label")
		fs:SetWordWrap(false)
		j.title = fs
	end
	fs:SetParent(host)
	fs:SetDrawLayer("OVERLAY", 7)
	fs:ClearAllPoints()
	fs:SetPoint(punto, rel, punto, x, y)
	fs:SetText(f.psTitle or "Alfa")
	fs:SetTextColor(K.Color("title"))
	fs:Show()
	return fs
end

-- La franja para arrastrar la ventana por su título.
local function franjaArrastre(f, host)
	local bar = hijo(f, "drag", 7, "Button")
	bar:SetParent(host)
	bar:SetFrameLevel(host:GetFrameLevel() + 1)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	if not bar.alfaListo then
		bar:SetScript("OnDragStart", function() if f:IsMovable() then f:StartMoving() end end)
		bar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
		bar.alfaListo = true
	end
	return bar
end

local function botonCerrar(f, host, tam, punto, x, y)
	local b = hijo(f, "closeButton", 9, "Button")
	b:SetParent(host)
	b:SetFrameLevel(host:GetFrameLevel() + 4)
	b:SetSize(tam, tam)
	b:ClearAllPoints()
	b:SetPoint(punto, host, punto, x, y)
	if not b.alfaListo then
		b:SetScript("OnClick", function()
			local c = rawget(f, "Close")
			if c and c.Click then c:Click() else f:Hide() end
		end)
		if K.ConInfo then K.ConInfo(b, K.L["Cerrar"]) end -- 1.7.2 (39)
		b.alfaListo = true
	end
	arteCerrar(b, tam)
	b:SetShown(rawget(f, "Close") ~= nil or f.psClosable == true)
	return b
end

-- El botón rojo del juego (UI-Panel-Button: izquierda 12, centro, derecha 12).
local BOTON_ROJO = { "Interface\\Buttons\\UI-Panel-Button-Up", "Interface\\Buttons\\UI-Panel-Button-Down",
	"Interface\\Buttons\\UI-Panel-Button-Disabled", "Interface\\Buttons\\UI-Panel-Button-Highlight" }
local function botonRojo(f)
	local d = datos(f)
	if not d.rojo then
		local rojo = {}
		for i, c in ipairs({ { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }) do
			local t = f:CreateTexture(nil, "BACKGROUND", nil, -6)
			t:SetTexCoord(c[1], c[2], 0, 0.6875)
			rojo[i] = t
		end
		rojo[1]:SetPoint("TOPLEFT"); rojo[1]:SetPoint("BOTTOMLEFT"); rojo[1]:SetWidth(12)
		rojo[3]:SetPoint("TOPRIGHT"); rojo[3]:SetPoint("BOTTOMRIGHT"); rojo[3]:SetWidth(12)
		rojo[2]:SetPoint("TOPLEFT", rojo[1], "TOPRIGHT"); rojo[2]:SetPoint("BOTTOMRIGHT", rojo[3], "BOTTOMLEFT")
		local brillo = f:CreateTexture(nil, "HIGHLIGHT")
		brillo:SetTexture(BOTON_ROJO[4])
		brillo:SetTexCoord(0, 0.625, 0, 0.6875)
		brillo:SetBlendMode("ADD")
		brillo:SetAllPoints(f)
		rojo.brillo = brillo
		d.rojo = rojo
	end
	local prendido = not (f.IsEnabled and not f:IsEnabled())
	local ruta = prendido and (f.psPressed and BOTON_ROJO[2] or BOTON_ROJO[1]) or BOTON_ROJO[3]
	for i = 1, 3 do
		d.rojo[i]:SetTexture(ruta)
		d.rojo[i]:SetVertexColor(1, 1, 1, 1)
		d.rojo[i]:Show()
	end
	d.rojo.brillo:Show()
	return d.rojo
end

-- Esconde lo que otra piel pintó en un marco antes de pintarlo en esta.
local function esconderTodo(v)
	if type(v) ~= "table" then return end
	if v.Hide then v:Hide() return end
	for _, x in pairs(v) do esconderTodo(x) end
end
local function limpiar(f)
	local d = datos(f)
	if d.fondo then
		d.fondo:Hide()
		if d.rellenoJuego then
			-- El juego dibujó su arte en el relleno: vuelve a ser blanco y sin mosaico.
			d.fondo:SetTexture(medio("white"))
			d.fondo:SetTexCoord(0, 1, 0, 1)
			if d.fondo.SetHorizTile then d.fondo:SetHorizTile(false); d.fondo:SetVertTile(false) end
			d.fondo:ClearAllPoints()
			d.fondo:SetAllPoints(f)
			d.rellenoJuego = nil
		end
	end
	ocultarBorde(f)
	if d.forma then d.forma:Hide() end
	if d.formaSobre then d.formaSobre:Hide() end
	if d.caja then
		local dc = rawget(d.caja, "alfaPiel")
		if dc and dc.forma then dc.forma:Hide() end
		ocultarBorde(d.caja)
	end
	local s = rawget(f, "alfaSombra")
	if s then s:Hide() end
	if d.rojo then for i = 1, 3 do d.rojo[i]:Hide() end; d.rojo.brillo:Hide() end
	if d.linea then d.linea:Hide() end
	if d.sobre then d.sobre:SetVertexColor(1, 1, 1, 0) end
	if d.juego then esconderTodo(d.juego) end
end

---------------------------------------------------------------------------
-- La casa: cada tipo de marco
---------------------------------------------------------------------------
local CASA = {}

-- Una ventana: su fondo a la opacidad que elegiste, con su corte; el borde de
-- ventana (si se ve, su color y grosor) por el mismo corte; y la sombra.
function CASA.window(f)
	if f.psBare then return desnudo(f) end
	local a1, a2 = Pi.CortesDe(f, "window")
	local r, g, b = K.Color("bg")
	local alfa = f.psBgAlpha or K.AlfaFondo()
	rellenoCortado(f, a1, a2):SetColor(r, g, b, alfa)
	local se, tam = K.BordeVentana()
	if se then bordeDe(f, a1, a2, "windowBorder", tam) else ocultarBorde(f) end
	if ajuste("ui.shadow") == false then
		local s = rawget(f, "alfaSombra")
		if s then s:Hide() end
		return
	end
	local s = sombraDe(f)
	local sr, sg, sb, sa = K.Color("shadow")
	for i = 1, #s.parts do s.parts[i]:SetVertexColor(sr, sg, sb, sa * min(1, alfa + 0.1)) end
	s:Show()
end
function CASA.panel(f)
	if f.psBare then return desnudo(f) end
	local a1, a2 = Pi.CortesDe(f, "panel")
	rellenoCortado(f, a1, a2):SetColor(K.Color("panel"))
	bordeDe(f, a1, a2, "line")
end
function CASA.sidebar(f)
	local a1, a2 = Pi.CortesDe(f, "sidebar")
	rellenoCortado(f, a1, a2):SetColor(K.Color("sidebar"))
end
function CASA.inset(f)
	local r, g, b = K.Color("shade")
	relleno(f):SetVertexColor(r, g, b, 0.25)
	ocultarBorde(f)
end
-- Botón, desplegable y tarjeta: el fondo elevado, su línea y el lavado al pasar.
local function elevado(tipo, linea)
	return function(f)
		local a1, a2 = Pi.CortesDe(f, tipo)
		rellenoCortado(f, a1, a2):SetColor(K.Color("panelAlt"))
		bordeDe(f, a1, a2, linea)
		lavadoSobreCortado(f, a1, a2)
	end
end
CASA.button = elevado("button", "lineStrong")
CASA.dropdown = elevado("dropdown", "lineStrong")
CASA.tile = elevado("tile", "line")
function CASA.editbox(f)
	local a1, a2 = Pi.CortesDe(f, "editbox")
	local r, g, b = K.Color("shade")
	rellenoCortado(f, a1, a2):SetColor(r, g, b, 0.35)
	if f.psFocused then
		local ar, ag, ab = K.Acento()
		Pi.Borde(f, a1, a2, ar, ag, ab, 0.85)
	else
		bordeDe(f, a1, a2, "lineStrong")
	end
end
function CASA.checkbox(f)
	local d = datos(f)
	if not d.caja then
		d.caja = CreateFrame("Frame", nil, f)
		d.caja:SetPoint("CENTER", f, "CENTER", 0, 0)
		d.caja:SetSize(14, 14)
		if f.SetCheckedTexture then
			local marca = f:CreateTexture(nil, "OVERLAY")
			marca:SetTexture(medio("check"))
			marca:SetSize(12, 12)
			marca:SetPoint("CENTER", f, "CENTER", 0, 0)
			f:SetCheckedTexture(marca)
			d.marca = marca
		end
	end
	local c = CORTE.check
	if f.psOnWorld then
		-- Sobre el mundo (la ventana de guía transparente): el velo adentro y un borde de tinta.
		local r, g, b = K.Color("scrim")
		rellenoCortado(d.caja, c, c):SetColor(r, g, b, 0.6)
		local tr, tg, tb = K.Color("textDim")
		Pi.Borde(d.caja, c, c, tr, tg, tb, 0.7)
	else
		local r, g, b = K.Color("shade")
		rellenoCortado(d.caja, c, c):SetColor(r, g, b, 0.35)
		Pi.Borde(d.caja, c, c, K.Color("lineStrong"))
	end
	if d.marca then d.marca:SetVertexColor(K.Acento()) end
	d.caja:Show()
	lavadoSobre(f)
end
function CASA.tab(f)
	local d = datos(f)
	if not d.barra then
		d.barra = f:CreateTexture(nil, "OVERLAY")
		d.barra:SetTexture(medio("white"))
		d.barra:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		d.barra:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	end
	d.barra:SetHeight(2)
	d.barra:SetVertexColor(K.Acento())
	d.barra:SetShown(f.psSelected and true or false)
	lavadoSobre(f)
	-- De vuelta de la pestaña del juego (su texto iba sobre el arte).
	local etiqueta = rawget(f, "Label")
	if d.etiquetaJuego and etiqueta then
		etiqueta:ClearAllPoints()
		etiqueta:SetPoint("CENTER", f, "CENTER", 0, 0)
		d.etiquetaJuego = nil
	end
end
function CASA.close(f)
	glifo(f, "close", 14):SetVertexColor(K.Color("textDim"))
	lavadoSobre(f):SetVertexColor(K.Lavado("hover"))
end
function CASA.scrollbar(f)
	-- De vuelta de la barra del juego: el pulgar fino y blanco.
	local pulgar = f.thumb or f.psThumb
	if f.psInset then
		f.psInset = nil
		f:SetWidth(6)
		if pulgar and pulgar.SetTexture then
			pulgar:SetTexture(medio("white"))
			pulgar:SetTexCoord(0, 1, 0, 1)
			pulgar:SetWidth(2)
		end
	end
	if pulgar and pulgar.SetVertexColor then pulgar:SetVertexColor(K.Lavado("thumb")) end
end

---------------------------------------------------------------------------
-- Clásico WoW: cada tipo de marco en el arte del juego
---------------------------------------------------------------------------
local JUEGO_PINTA = {}

-- Las ventanas ligeras (la guía, los avisos: psGuide / psLight): el mosaico
-- de la ventanita de información, oscuro, con el borde de la pestaña del chat.
local function ventanaLigera(f)
	local a = opacidad(f)
	local t = cuerpo(f, 0.063, 0.063, 0.063, 0.9 * a, 3)
	t:SetTexture(ARTE.tile[1], "REPEAT", "REPEAT")
	if t.SetHorizTile then t:SetHorizTile(true); t:SetVertTile(true) end
	local o = hijo(f, "edge", 6)
	o:EnableMouse(false)
	o:SetAllPoints(f)
	bordeChat(f, o)
end
-- Las ventanas grandes: el cuadro de diálogo del juego (su borde 11 adentro),
-- la placa del título arriba y el botón de cerrar en su esquina.
local function ventanaGrande(f)
	local a = opacidad(f)
	cuerpo(f, 0, 0, 0, a)
	local d = cuadro(f, "dialog", DIALOGO, 1, 1, 1, a, 11, 0)
	local o = hijo(f, "metal", 500)
	o:EnableMouse(false)
	o:SetAllPoints(d)
	local placa = textura(f, "plate", "ARTWORK", 0, o)
	archivo(placa, ARTE.header[1])
	placa:ClearAllPoints()
	placa:SetPoint("TOP", o, "TOP", 0, 12)
	placa:SetSize(256, 64)
	titulo(f, o, "TOP", placa, 0, -14)
	-- Sin la placa en la ventana principal (tapaba tu personaje).
	placa:SetShown(not f.psTop)
	if f.psTop and juego(f).title then juego(f).title:Hide() end
	local bar = franjaArrastre(f, o)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", placa, "TOPLEFT", 50, 0)
	bar:SetPoint("BOTTOMRIGHT", placa, "BOTTOMRIGHT", -50, 24)
	botonCerrar(f, o, 32, "TOPRIGHT", -4, -4)
end
function JUEGO_PINTA.window(f)
	if f.psBare then
		desnudo(f)
		for _, k in ipairs({ "edge", "band", "dialog", "frame", "metal", "streaks" }) do ocultarJuego(f, k) end
		return
	end
	ocultarBorde(f)
	local s = rawget(f, "alfaSombra")
	if s then s:Hide() end
	if f.psGuide or f.psLight then ventanaLigera(f) else ventanaGrande(f) end
end
-- Menús y paneles: el cuadro de información del juego.
function JUEGO_PINTA.panel(f)
	if f.psBare then return desnudo(f) end
	relleno(f):Hide()
	cuadro(f, "tipBd", INFO, 0, 0, 0, 0.92, 0, 0)
end
-- Los cuadros de opciones (barra lateral, recuadros): el de información a 40 % de gris.
local function recuadro(f)
	relleno(f):Hide()
	local o = cuadro(f, "tipBd", INFO, 0.1, 0.1, 0.1, 0.5, 0, 0)
	if o.SetBackdropBorderColor then o:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
end
JUEGO_PINTA.sidebar, JUEGO_PINTA.inset = recuadro, recuadro
local function tarjeta(f)
	relleno(f):Hide()
	local o = cuadro(f, "tipBd", INFO, 0.1, 0.1, 0.1, 0.6, 0, 0)
	if o.SetBackdropBorderColor then o:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
	lavadoSobre(f)
end
function JUEGO_PINTA.button(f)
	if f.psTextButton then return botonRojo(f) end
	tarjeta(f)
end
JUEGO_PINTA.tile = tarjeta
-- El desplegable: el marco de UIDropDownMenu (64 de alto alrededor de sus 32).
function JUEGO_PINTA.dropdown(f)
	local host = hijo(f, "ddHost", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("TOPLEFT", f, "TOPLEFT", -16, 19)
	host:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 16, -21)
	tresPiezas(f, "ddArt", { "ddLeft", "ddMiddle", "ddRight" }, host, 25, "ARTWORK", 0)
	lavadoSobre(f):SetVertexColor(1, 1, 1, 0)
end
function JUEGO_PINTA.editbox(f)
	relleno(f):Hide()
	cuadro(f, "tipBd", INFO, 0, 0, 0, 0.8, 0, 0)
end
function JUEGO_PINTA.checkbox(f)
	CASA.checkbox(f)
	local d = datos(f)
	d.caja:Hide()
	local caja = textura(f, "check", "ARTWORK", 0)
	-- El arte (30 x 29 con su brillo) a 26 x 25 sobre una caja de 18, y en esa
	-- proporción en una más chica, para que no se salga del control.
	local function medir()
		local lado = max(f:GetWidth(), f:GetHeight())
		if lado <= 0 then lado = 18 end
		local w, h = lado * 26 / 18, lado * 25 / 18
		caja:SetSize(w, h)
		if d.marca then d.marca:SetSize(w, h) end
	end
	dibujar(caja, JUEGO.check)
	caja:ClearAllPoints()
	caja:SetPoint("CENTER", f, "CENTER", 0, 0)
	if d.marca then
		dibujar(d.marca, JUEGO.checkOn)
		d.marca:SetVertexColor(1, 1, 1, 1)
	end
	medir()
	local j = juego(f)
	if not j.checkMedida then
		j.checkMedida = true
		f:HookScript("OnSizeChanged", function() if j.check and j.check:IsShown() then medir() end end)
	end
	lavadoSobre(f):SetVertexColor(1, 1, 1, 0)
end
function JUEGO_PINTA.tab(f)
	Pi.JuegoPestana(f, f.psSelected and true or false, rawget(f, "Label"))
	local d = datos(f)
	if d.barra then d.barra:Hide() end
	lavadoSobre(f):SetVertexColor(1, 1, 1, 0)
end
-- La barra de desplazamiento del juego: 16 de ancho, sus flechas y el botón.
function JUEGO_PINTA.scrollbar(bar)
	local s = JUEGO.scroll
	local pulgar = bar.thumb or bar.psThumb
	bar:SetWidth(s.width)
	bar.psInset = s.inset
	local sf = bar.psScroll
	local function flecha(clave, nombre, punto, dir)
		local b = hijo(bar, clave, 1, "Button")
		b:SetSize(16, 16)
		b:ClearAllPoints()
		b:SetPoint(punto, bar, punto, 0, 0)
		local t = textura(b, clave .. "Art", "ARTWORK", 0)
		dibujar(t, nombre)
		t:SetAllPoints(b)
		if not b.alfaListo then
			b.alfaObvio = true -- (1.7.2, 39: la flecha de una barra de desplazamiento; un globo ahí solo estorba)
			b:SetScript("OnClick", function()
				if sf then
					sf:SetVerticalScroll(max(0, sf:GetVerticalScroll() + dir * 40))
					local fn = sf:GetScript("OnMouseWheel")
					if fn then fn(sf, 0) end
				end
			end)
			b.alfaListo = true
		end
	end
	flecha("up", s.up, "TOP", -1)
	flecha("down", s.down, "BOTTOM", 1)
	if not pulgar then return end
	pulgar:SetWidth(s.width)
	dibujar(pulgar, s.knob)
end
-- (cerrar: el de la casa también en Clásico WoW)

---------------------------------------------------------------------------
-- Pintar, repintar
---------------------------------------------------------------------------
local function pintar(f, tipo)
	local d = datos(f)
	local piel = K.ClavePiel()
	if d.piel ~= piel then
		if d.piel then limpiar(f) end
		d.piel = piel
	end
	local fn = (piel == "classic" and JUEGO_PINTA[tipo]) or CASA[tipo] or CASA.panel
	fn(f)
end

function Pi.Pintar(f, tipo)
	if type(f) ~= "table" then return f end
	tipo = tipo or "panel"
	tipos[f] = tipo
	pintar(f, tipo)
	return f
end
-- El tipo con que se pintó un marco ("window", "panel"...), o nil.
function Pi.Tipo(f) return tipos[f] end
-- Lo pinta otra vez (tras cambiar psBare, psBgAlpha o psCut).
function Pi.Repintar(f)
	local tipo = tipos[f]
	if tipo then pintar(f, tipo) end
end
function Pi.PestanaElegida(tab, si)
	tab.psSelected = si and true or false
	if tipos[tab] then pintar(tab, "tab") end
end
-- Una caja de texto enciende su borde en el acento mientras tiene el foco.
function Pi.Enfocada(caja, si)
	caja.psFocused = si and true or false
	if tipos[caja] == "editbox" then pintar(caja, "editbox") end
end

-- Con sombra (la del aspecto) o sin ella (tinta oscura sobre un relleno de
-- acento: sin sombra ni contorno). Sigue al cambiar el aspecto.
function Pi.PonerSombra(fs, si) if K.SinSombra then K.SinSombra(fs, not si) end end
-- La letra de un rol del aspecto (K.Letra).
function Pi.Letra(fs, rol) return K.Letra(fs, rol) end

-- Con cada cambio de aspecto: las bandas y los marcos pintados (lo oculto, al abrirse).
local function repintarUno(f) local tipo = tipos[f] if tipo then pintar(f, tipo) end end
K.AntesDeRepintar(function()
	for cielo in pairs(bandas) do pintarBanda(cielo) end
	for f in pairs(tipos) do
		if K.PintarCuandoSeVea then K.PintarCuandoSeVea(f, repintarUno) else repintarUno(f) end
	end
end)

---------------------------------------------------------------------------
-- El arte del juego para las piezas (Clásico WoW); en la casa no hace nada.
---------------------------------------------------------------------------
-- Tapa (o destapa) el glifo de la casa bajo el arte del juego.
local function velar(icono, oculto)
	icono.alfaVelado = oculto or nil
	icono:SetAlpha(oculto and 0 or 1)
	if not oculto and K.Recolorear then K.Recolorear(icono) end
end

-- Un botón de ícono: el arte de cerrar, o las flechas de página para ‹ ›.
-- Lee b.psFramed, b.psIconName y b.Icon. -> true si el juego lo dibujó
function Pi.JuegoBotonIcono(b)
	local enmarcado = rawget(b, "psFramed")
	local cerrar = rawget(b, "psIconName") == "close"
	for _, k in ipairs({ "plate", "plateLit", "closeN", "closeD", "closeL" }) do ocultarJuego(b, k) end
	if enLaCasa() or not (enmarcado or cerrar) then
		if b.Icon then velar(b.Icon, false) end
		return false
	end
	if cerrar then
		arteCerrar(b, min(32, b:GetWidth() + 2))
		velar(b.Icon, true)
		return true
	end
	if enmarcado == "red" then
		local t = textura(b, "plate", "ARTWORK", 1)
		dibujar(t, b.psIconName == "chevron-left" and JUEGO.prev or JUEGO.next)
		t:ClearAllPoints()
		t:SetPoint("CENTER", b, "CENTER", 0, 0)
		t:SetSize(b:GetWidth() + 4, b:GetHeight() + 4)
		velar(b.Icon, true)
	else
		velar(b.Icon, false)
	end
	return true
end

-- La casilla del juego en lugar del interruptor, en host alrededor de ancla. -> la caja (.Check la marca)
function Pi.JuegoCasilla(dueno, host, ancla, prendida)
	local j = juego(dueno)
	local caja = j.toggle
	if not caja then
		caja = host:CreateTexture(nil, "ARTWORK")
		caja.Check = host:CreateTexture(nil, "OVERLAY")
		j.toggle, j.toggleCheck = caja, caja.Check
	end
	caja:Show()
	dibujar(caja, JUEGO.check)
	caja:SetSize(26, 25)
	caja:ClearAllPoints()
	caja:SetPoint("CENTER", ancla, "CENTER", 0, 0)
	dibujar(caja.Check, JUEGO.checkOn)
	caja.Check:SetAllPoints(caja)
	caja.Check:SetShown(prendida and true or false)
	return caja
end

-- La barra deslizante del juego (su fondo de 17 y su botón). -> true si la dibujó
function Pi.JuegoDeslizador(dueno, s, pulgar)
	for _, k in ipairs({ "trackBd", "trackHost", "back", "forward" }) do ocultarJuego(dueno, k) end
	if enLaCasa() then return false end
	local o = cuadro(dueno, "trackBd", BARRA, 1, 1, 1, 1, 0, 0, s)
	o:ClearAllPoints()
	o:SetPoint("LEFT", s, "LEFT", 0, 0)
	o:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	o:SetHeight(17)
	o:SetFrameLevel(s:GetFrameLevel())
	dibujar(pulgar, JUEGO.slThumb)
	pulgar:SetSize(32, 32)
	return true
end

-- La flecha del desplegable: el botón de flecha del juego. -> true si la dibujó
function Pi.JuegoFlecha(flecha)
	if enLaCasa() then return false end
	dibujar(flecha, JUEGO.ddArrow)
	flecha:SetSize(26, 26)
	flecha:SetAlpha(1)
	return true
end

-- Una pestaña en el arte del juego (las de opciones; la elegida, 4 más alta)
-- con su texto encima: abajo a 6 la elegida, a 4 las demás. -> true
function Pi.JuegoPestana(b, elegida, etiqueta)
	if enLaCasa() then
		ocultarJuego(b, "tab")
		return false
	end
	local host = hijo(b, "tab", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	ocultarJuego(b, "tabLit")
	host:SetHeight(elegida and 28 or 24)
	tresPiezas(b, "tabArt", elegida and JUEGO.tabActive or JUEGO.tab, host, 14, "BACKGROUND", 0)
	if etiqueta then
		datos(b).etiquetaJuego = true
		etiqueta:ClearAllPoints()
		etiqueta:SetPoint("BOTTOM", b, "BOTTOM", 0, elegida and 6 or 4)
	end
	return true
end
-- Si la pestaña lleva su texto sobre el arte del juego (para devolverlo al centro).
function Pi.EtiquetaEnJuego(b) local d = rawget(b, "alfaPiel") return d and d.etiquetaJuego or false end

-- El resalte de una fila (el paso de ahora, la sección elegida): el del
-- título de misión o el de la lista del juego. -> true si lo dibujó
function Pi.JuegoFila(r, se, clave, margen)
	clave = clave or "rowLit"
	ocultarJuego(r, clave .. "Edge")
	ocultarJuego(r, clave .. "Hover")
	if enLaCasa() or not se then
		ocultarJuego(r, clave)
		return false
	end
	local t = textura(r, clave, "BACKGROUND", -4)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", r, "TOPLEFT", margen or 4, 0)
	t:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(margen or 4), 0)
	dibujar(t, (clave == "navLit" and JUEGO.navLit) or JUEGO.rowLit)
	t:SetBlendMode("ADD")
	return true
end

-- La cabecera de la ventana de guía y la franja de pestañas: Clásico WoW no
-- tiene arte para ellas.
function Pi.JuegoCabecera(f) ocultarJuego(f, "header") return false end
function Pi.JuegoTira(f) ocultarJuego(f, "strip") return false end

-- Una barra de avance (StatusBar con su .Bg) en el arte del juego: la barra
-- verde y el marco de la barra de lanzamiento. -> true si la dibujó
function Pi.JuegoEstado(b)
	for _, k in ipairs({ "statusFrame", "statusEdge", "statusArt", "statusNine", "statusFill" }) do ocultarJuego(b, k) end
	local propia = b:GetStatusBarTexture()
	if propia then propia:SetAlpha(1) end
	if enLaCasa() then return false end
	b:SetStatusBarTexture(ARTE.statusFill[1])
	local lleno = b:GetStatusBarTexture()
	lleno:SetTexCoord(0, 1, 0, 1)
	-- 1.5.1: el verde del juego; con el modo para daltonismo, el «bien» del Kit.
	if K.Daltonico and K.Daltonico() then lleno:SetVertexColor(K.Color("exito")) else lleno:SetVertexColor(0, 0.8, 0, 1) end
	archivo(b.Bg, medio("white"))
	b.Bg:SetVertexColor(0, 0, 0, 0.5)
	local o = hijo(b, "statusFrame", 2)
	o:EnableMouse(false)
	o:SetAllPoints(b)
	-- El marco de la barra de lanzamiento al 60 %: puntas de 19, bandas de 7.
	local j = juego(b)
	local p = j.statusNine
	if not p then
		p = {}
		for i = 1, 9 do p[i] = o:CreateTexture(nil, "ARTWORK", nil, 0) end
		j.statusNine = p
	end
	local cu, cv, cw, ch, fuera = 32 / 224, 12 / 32, 19, 7, { 10, 7, 10, 7 }
	local us = { { 0, cu }, { cu, 1 - cu }, { 1 - cu, 1 } }
	local vs = { { 0, cv }, { cv, 1 - cv }, { 1 - cv, 1 } }
	for fila = 1, 3 do
		for col = 1, 3 do
			local i = (fila - 1) * 3 + col
			dibujar(p[i], "castbar", us[col][1], us[col][2], vs[fila][1], vs[fila][2])
			p[i]:ClearAllPoints()
		end
	end
	p[5]:Hide()
	p[1]:SetPoint("TOPLEFT", o, "TOPLEFT", -fuera[1], fuera[2]); p[1]:SetSize(cw, ch)
	p[3]:SetPoint("TOPRIGHT", o, "TOPRIGHT", fuera[3], fuera[2]); p[3]:SetSize(cw, ch)
	p[7]:SetPoint("BOTTOMLEFT", o, "BOTTOMLEFT", -fuera[1], -fuera[4]); p[7]:SetSize(cw, ch)
	p[9]:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", fuera[3], -fuera[4]); p[9]:SetSize(cw, ch)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
	p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
	p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
	p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
	local recto = rawget(b, "alfaBorde")
	if recto then for i = 1, 4 do recto[i]:Hide() end end
	return true
end
