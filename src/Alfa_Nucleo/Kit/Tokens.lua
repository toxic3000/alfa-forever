-- Alfa - Kit: tokens del diseño A (toxic3000 / La Jauría). GPL-3.0.
--
-- El Kit de Alfa son las piezas propias de la interfaz (docs/KIT.md): se
-- escribió desde cero para Alfa 1.0 y no deriva de los Widgets del motor.
--   local K = AlfaNucleo.Kit
-- Este archivo: medidas (rejilla de 8 px), cortes, colores, letra, íconos y
-- el repintado cuando cambia el aspecto (Ajustes > Apariencia).

local _, N = ...

local K = {}
N.Kit = K
K.L = N.Textos(N.EN)

local type, pairs, pcall, floor, ceil, max, min = type, pairs, pcall, math.floor, math.ceil, math.max, math.min

---------------------------------------------------------------------------
-- Medidas: todo cae en una rejilla de 8 px (4 para los ajustes finos).
---------------------------------------------------------------------------
K.ESP = { xs = 4, s = 8, m = 12, base = 16, l = 24, xl = 32, xxl = 48 }

-- Las esquinas cortadas del diseño A (arriba a la izquierda y abajo a la
-- derecha). Alfa no usa radios redondos: el "radio" de cada pieza es su corte.
-- 1.2.5: más finos (antes 10, 8, 8, 6, 4, 3), igual que el motor (Theme.CUT).
K.CORTE = { ventana = 8, panel = 6, tarjeta = 6, control = 4, chico = 4, casilla = 3 }

-- 1.5.1: la opacidad del fondo de lo que va sobre el mundo (fuera de la ventana
-- de Alfa, que usa K.AlfaFondo). Antes cada pieza traía la suya (0.82 a 0.94).
--   hud      lo que se queda en pantalla mientras juegas (medidor, maná, buffos)
--   tarjeta  lo que aparece un rato y se va (una ficha, una tarjeta, un aviso)
--   velo     una capa que oscurece lo de atrás sin taparlo
K.OPACIDAD = { hud = 0.85, tarjeta = 0.92, velo = 0.6 }

-- Alturas fijas de las piezas, para que todo alinee en la rejilla.
K.ALTO = {
	boton = 32, botonGrande = 40, botonChico = 24, control = 32, insignia = 20,
	fila = 36, filaCompacta = 28, seccion = 32, interruptor = 20, pildora = 28,
	cabecera = 56, pie = 56, compacta = 48,
}

-- Anchos de referencia.
K.ANCHO = { tarjeta = 256, ficha = 340, lista = 320, dialogo = 420, aviso = 360, info = 280 }

-- 1.3.9 (mejora 56): la tabla de medidas de Alfa, en un solo lugar. Cada
-- ventana, página y pieza usa estas (y la prueba de la 1.3.9 las revisa en
-- todas las páginas). Lo que no está aquí sale de K.ESP, K.ALTO y K.TIPO.
--   pagina      margen a los lados de una página de la ventana de Alfa
--               (el del marco del motor, N.MargenPagina) y entre sus bloques
--   ventana     margen dentro de una ventana propia (K.Ventana) y su pie
--   tarjeta     relleno de cada variante de tarjeta (Bloques.lua, VARIANTE)
--   rejilla     espacio entre tarjetas y el ancho mínimo de una columna
--   fila        alto mínimo de una fila de ajustes y su relleno
--   boton       los tres altos de botón y el espacio entre botones juntos
--   tiposBoton  los únicos estilos de botón: principal (primario), secundario,
--               fantasma (el de texto) y peligro; «acento» queda para un
--               botón elegido de un grupo. El principal va a la derecha.
K.MEDIDA = {
	pagina = { margen = 32, arriba = 16, entreBloques = 24, entreSecciones = 32 },
	ventana = { margen = 24, pie = 56 },
	tarjeta = { accion = 24, estado = 24, normal = 16, compacta = 12 },
	rejilla = { espacio = 16, espacioChico = 12, columna = 256 },
	fila = { alto = 48, relleno = 12, compacta = 28, lista = 36 },
	boton = { chico = 24, normal = 32, grande = 40, entre = 8 },
	tiposBoton = { primario = true, secundario = true, fantasma = true, peligro = true, acento = true },
}

---------------------------------------------------------------------------
-- Colores: los nombres del Kit y su token del tema. El tema resuelve el
-- esquema (Grafito, Noche, Pizarra), el acento propio y la legibilidad; sin
-- tema (pruebas) se usan los valores del diseño A.
---------------------------------------------------------------------------
local function hex(s, a)
	local r, g, b = s:match("(%x%x)(%x%x)(%x%x)")
	return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, a or 1 }
end

local DEL_TEMA = {
	fondo = "bg", panel = "panel", elevado = "panelAlt", hundido = "sidebar", pie = "footer",
	linea = "line", lineaFuerte = "lineStrong",
	texto = "text", textoSuave = "textDim", textoTenue = "textMuted",
	acento = "accent", sobreAcento = "onAccent",
	exito = "success", aviso = "warning", peligro = "danger", peligroRelleno = "dangerFill",
	info = "npc", -- 1.5.1: lo neutro que informa (el maná, el punto de buffo): un azul claro legible
	oro = "gold", mision = "quest", pnj = "npc", objeto = "item", lugar = "place",
	mazmorra = "dungeon", raro = "rare", clase = "class", claseTexto = "classText", velo = "scrim",
	titulo = "title", -- los títulos: el texto en Alfa y Cristal, el oro del juego en Clásico WoW
	-- 1.3.0: los perjuicios por su tipo (K.ColorPerjuicio), con su paleta para daltonismo
	debuffMagia = "debuffMagic", debuffMaldicion = "debuffCurse", debuffEnfermedad = "debuffDisease",
	debuffVeneno = "debuffPoison", debuffFisico = "debuffNone",
}
K.DEL_TEMA = DEL_TEMA

local DISENO_A = {
	fondo = hex("101412", 0.97), panel = hex("18201b", 0.98), elevado = hex("1f2a23"), hundido = hex("0d110f"),
	pie = hex("141a16"), linea = hex("26302a"), lineaFuerte = hex("34423a"),
	texto = hex("e6efe4"), textoSuave = hex("a3b1a4"), textoTenue = hex("8a998b"),
	acento = hex("8be04e"), sobreAcento = hex("0d1a08"),
	exito = { 0.42, 0.85, 0.6, 1 }, aviso = hex("f0b34a"), peligro = hex("e86b5a"), peligroRelleno = hex("e05a4f"),
	oro = hex("f2d06b"), mision = hex("f2d06b"), pnj = { 0.58, 0.79, 1, 1 }, info = { 0.58, 0.79, 1, 1 }, objeto = { 0.78, 0.68, 1, 1 },
	lugar = { 0.96, 0.68, 0.52, 1 }, mazmorra = { 0.64, 0.52, 1, 1 }, raro = { 1, 0.5, 0.32, 1 }, horda = hex("f27d6d"),
	clase = hex("8be04e"), claseTexto = hex("8be04e"), velo = hex("0b0e0c"), titulo = hex("e6efe4"),
	debuffMagia = { 0.2, 0.6, 1, 1 }, debuffMaldicion = { 0.6, 0, 1, 1 }, debuffEnfermedad = { 0.6, 0.4, 0, 1 },
	debuffVeneno = { 0, 0.6, 0, 1 }, debuffFisico = { 0.8, 0, 0, 1 },
}
K.DISENO_A = DISENO_A

---------------------------------------------------------------------------
-- 1.5.0: la paleta es del Kit (antes la armaba el tema del motor). Los
-- mismos colores de Alfa Forever, armados aquí:
--   el esquema (Grafito, Noche, Pizarra; el de nocturno y Fogata con su
--   estilo; el panel de EllesmereUI si está) o la piel de Clásico WoW,
--   > tu color de fondo y su brillo, > el piso de lectura (7:1 el texto,
--   4.5:1 el resto), > Cristal, > tu acento (el tuyo, el de tu clase o el de
--   EllesmereUI), > los lavados, el borde de ventana y la flecha, > los
--   retoques (K.Retoque: alto contraste, tu bando), > la ruta y tu clase.
-- Los nombres de los colores son los de siempre ("bg", "text", "accent"...;
-- el Kit los pide con los suyos por DEL_TEMA), así cada ventana, la del motor
-- incluida, lee lo mismo.
---------------------------------------------------------------------------
local function ajuste(ruta) if N.Ajuste then return N.Ajuste(ruta) end end
local function tres(c) return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" end
local function copia(c) return { c[1], c[2], c[3], c[4] or 1 } end

-- Lo que es igual en todo esquema: el estado y lo que nombra (una misión es
-- del mismo oro en todos lados).
local COMUNES = {
	success = { 0.42, 0.85, 0.6, 1 }, warning = hex("f0b34a"), danger = hex("e86b5a"), gold = hex("f2d06b"),
	quest = hex("f2d06b"), npc = { 0.58, 0.79, 1, 1 }, item = { 0.78, 0.68, 1, 1 }, place = { 0.96, 0.68, 0.52, 1 },
	object = { 0.86, 0.79, 0.66, 1 }, level = { 0.96, 0.97, 0.99, 1 }, skill = { 0.6, 0.88, 0.46, 1 },
	spell = { 0.47, 0.86, 0.93, 1 }, faction = { 0.97, 0.6, 0.79, 1 }, area = { 0.93, 0.75, 0.6, 1 },
	achievement = { 1, 0.64, 0.32, 1 }, dungeon = { 0.64, 0.52, 1, 1 }, rare = { 1, 0.5, 0.32, 1 },
}
-- Tintes sobre el arte del juego (el mapa) y el relleno del peligro; fuera
-- del piso de lectura.
local ARTE = { mapUnexplored = { 0.6, 0.66, 0.9, 1 }, haze = { 0, 0, 0, 0 }, dangerFill = hex("e05a4f") }
-- El color de una marca ajena, solo en su logo (Discord).
local MARCAS = { discord = { 0.345, 0.396, 0.949, 1 } }

-- Los esquemas: fondos (bg ventana, panel, panelAlt elevado, sidebar, footer,
-- sky la cabecera), la escalera de texto, las líneas, la tinta de los
-- lavados, la sombra, el velo, el texto sobre el acento y la sombra de la ventana.
local function esquema(bg, panel, alto, lado, pie, cielo, texto, suave, tenue, linea, fuerte, velo, sobre, sombra)
	return {
		bg = hex(bg, 0.97), panel = hex(panel, 0.98), panelAlt = hex(alto), sidebar = hex(lado), footer = hex(pie),
		sky = hex(cielo), text = hex(texto), textDim = hex(suave), textMuted = hex(tenue),
		line = hex(linea), lineStrong = hex(fuerte), ink = { 1, 1, 1, 1 }, star = hex(linea), shade = { 0, 0, 0, 1 },
		scrim = hex(velo), onAccent = hex(sobre), shadow = { 0, 0, 0, sombra },
	}
end
local ESQUEMAS = {
	dusk = esquema("101412", "18201b", "1f2a23", "0d110f", "141a16", "18201b", "e6efe4", "a3b1a4", "8a998b", "26302a", "34423a", "0b0e0c", "0d1a08", 0.55),
	night = esquema("0b0e0c", "121915", "19221c", "080a09", "0e1310", "121915", "e3ece1", "9dab9e", "849285", "1f2823", "2c3832", "070908", "0d1a08", 0.6),
	graphite = esquema("16191a", "1e2223", "262b2c", "121415", "1a1d1e", "1e2223", "eceeec", "b2b8b3", "959c97", "2c3233", "3a4142", "0e1011", "0d1a08", 0.55),
	nocturno = esquema("0b0f1a", "121829", "1a2236", "080b14", "0e1322", "141b2e", "e8edf7", "aab5ca", "8f9ab0", "222b40", "323d57", "070a12", "0b1020", 0.6),
	fogata = esquema("15110e", "1e1814", "28201a", "100c0a", "191410", "221b16", "f3eae0", "c2b4a5", "a09283", "302620", "43362c", "0d0a08", "1f0e04", 0.6),
}
K.ESQUEMAS = ESQUEMAS
-- Los estilos de la casa con su esquema y su acento de fábrica (ui.skin = su id).
local CASA = {
	nocturno = { esquema = "nocturno", acento = hex("c8d3e6") },
	fogata = { esquema = "fogata", acento = hex("ff9a4d") },
}
K.ESTILOS_CASA = CASA
local VERDE = hex("8be04e")
-- Acentos de fábrica de antes (el oro del motor, el verde): uno guardado igual
-- no fue una elección del jugador.
local ACENTOS_VIEJOS = { { 0.9, 0.73, 0.4 }, VERDE }

-- Perjuicios (como los del juego) y la paleta de Okabe e Ito (daltonismo).
local PERJUICIOS = {
	debuffMagic = { 0.2, 0.6, 1, 1 }, debuffCurse = { 0.6, 0, 1, 1 }, debuffDisease = { 0.6, 0.4, 0, 1 },
	debuffPoison = { 0, 0.6, 0, 1 }, debuffNone = { 0.8, 0, 0, 1 },
}
local DALTONICOS = {
	success = hex("56b4e9"), arrive = hex("56b4e9"), warning = hex("f0e442"), later = hex("f0e442"),
	danger = hex("f08a4b"), dangerFill = hex("d55e00"),
	debuffMagic = hex("56b4e9"), debuffCurse = hex("cc79a7"), debuffDisease = hex("e69f00"),
	debuffPoison = hex("009e73"), debuffNone = hex("d55e00"),
}
-- La ruta en los mapas: de qué color sale cada tramo, y en daltonismo.
local RUTA = { routeWalk = "arrow", routeFlight = "success", routeBoat = "npc", routeZeppelin = "place", routeTram = "object" }
local RUTA_DALTONICO = { routeFlight = hex("56b4e9"), routeBoat = hex("f0e442"), routeZeppelin = hex("e69f00"), routeTram = hex("cc79a7") }

-- Clásico WoW: los colores del juego (texto blanco, títulos en oro) con sus
-- fondos, líneas y lavados propios.
-- Por color (y su opacidad, si no es entera): los papeles que lo llevan.
local CLASICO = {}
for _, c in ipairs({
	{ "000000", nil, "panelAlt shade scrim inputBg control toggle track" },
	{ "000000", 0, "sidebar footer veil veilWindow" },
	{ "000000", 0.6, "chip" },
	{ "000000", 0.7, "shadow" },
	{ "000000", 0.75, "progress" },
	{ "000000", 0.92, "panel menuBg" },
	{ "101010", 0.85, "bg bgBottom" },
	{ "150F06", nil, "skyBottom" },
	{ "17130E", nil, "onAccent" },
	{ "1EFF00", nil, "success" },
	{ "2C200C", nil, "sky" },
	{ "5865F2", nil, "discord" },
	{ "58C04A", nil, "arrive" },
	{ "5C4518", nil, "frameEdgeDark" },
	{ "696969", nil, "border windowEdge" },
	{ "6B5420", nil, "titleLine" },
	{ "71D5FF", nil, "skipped" },
	{ "808080", nil, "textOff" },
	{ "8A7A5A", nil, "box" },
	{ "969696", 0.45, "separator divider" },
	{ "969696", 0.6, "accentLine" },
	{ "9A7A34", nil, "frameEdge" },
	{ "9D9D9D", nil, "textMuted" },
	{ "C77DFF", nil, "manual" },
	{ "CCCCCC", nil, "textDim" },
	{ "FF8040", nil, "warning later danger" },
	{ "FFD100", nil, "title accent todo icon buttonText personName tabRest rowLabel navRest link" },
	{ "FFD100", 0.12, "mover" },
	{ "FFD100", 0.14, "padSelect selected" },
	{ "FFD100", 0.16, "chipAccent" },
	{ "FFE27A", nil, "thumb" },
	{ "FFFFFF", nil, "text ink iconHover npc" },
	{ "FFFFFF", 0, "star" },
	{ "FFFFFF", 0.028, "watermark" },
	{ "FFFFFF", 0.06, "rowLine" },
	{ "FFFFFF", 0.08, "hover" },
	{ "FFFFFF", 0.25, "swatch" },
}) do
	for papel in c[3]:gmatch("%S+") do CLASICO[papel] = hex(c[1], c[2]) end
end

-- La tinta de los lavados, por papel (y un poco más en los esquemas claros y en Cristal).
local LAVADOS = {
	border = 0.08, divider = 0.08, hover = 0.06, selected = 0.09, progress = 0.08, track = 0.12,
	toggle = 0.14, box = 0.22, thumb = 0.22, swatch = 0.25, chip = 0.07, watermark = 0.028, mover = 0.06,
}
K.LAVADOS = LAVADOS
local MAS_TINTA = { border = 0.1, divider = 0.1, selected = 0.12, hover = 0.07 }
local LAVADO_ESQUEMA = {
	dusk = MAS_TINTA, graphite = MAS_TINTA, ellesmere = MAS_TINTA, nocturno = MAS_TINTA, fogata = MAS_TINTA,
	cristal = { border = 0.16, divider = 0.14, selected = 0.14, hover = 0.08 },
}
-- Cristal: la opacidad de cada fondo y de sus líneas, y la de la ventana.
local CRISTAL_FONDOS = { bg = 0.74, panel = 0.5, panelAlt = 0.62, sidebar = 0.42, footer = 0.46, sky = 0.5 }
local CRISTAL_LINEA, CRISTAL_LINEA_FUERTE, CRISTAL_VENTANA = 0.16, 0.28, 0.72
K.CRISTAL_FONDOS = CRISTAL_FONDOS

local FONDOS = { "bg", "panel", "panelAlt", "sidebar", "footer", "sky" }
local PISO = { text = 7, textDim = 4.5, textMuted = 4.5 }

-- Lo que la casa llama de otra manera en la piel del juego (y al revés).
local EQUIVALE = {
	line = "border", lineStrong = "border", dangerFill = "danger",
	textOff = "textMuted", title = "text", link = "npc", todo = "accent", later = "warning", arrive = "success",
	manual = "item", skipped = "spell", separator = "divider", rowLine = "divider", veil = "bg", veilWindow = "bg",
	menuBg = "panel", control = "panelAlt", icon = "textDim", iconHover = "text", buttonText = "text",
	personName = "npc", tabRest = "textDim", rowLabel = "text", navRest = "textDim",
}

-- Luz percibida (OKLab) para mover un fondo sin cambiarle el tono.
local function lineal(c)
	if c <= 0.04045 then return c / 12.92 end
	return ((c + 0.055) / 1.055) ^ 2.4
end
local function gamma(c)
	if c <= 0 then return 0 end
	c = c <= 0.0031308 and 12.92 * c or 1.055 * c ^ (1 / 2.4) - 0.055
	if c > 1 then return 1 end
	return c
end
local function raizCubica(x) if x < 0 then return -((-x) ^ (1 / 3)) end return x ^ (1 / 3) end
local function aLab(r, g, b)
	r, g, b = lineal(r), lineal(g), lineal(b)
	local l = raizCubica(0.4122214708 * r + 0.5363151677 * g + 0.0514459929 * b)
	local m = raizCubica(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	local s = raizCubica(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
	return 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
end
local function deLab(luz, a, b)
	local l = (luz + 0.3963377774 * a + 0.2158037573 * b) ^ 3
	local m = (luz - 0.1055613458 * a - 0.0638541728 * b) ^ 3
	local s = (luz - 0.0894841775 * a - 1.291485548 * b) ^ 3
	return gamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
		gamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
		gamma(-0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s)
end
-- c con su luz movida dL (el croma por k), la misma opacidad.
local function conLuz(c, dL, k)
	local luz, a, b = aLab(c[1], c[2], c[3])
	luz = luz + dL
	if luz < 0 then luz = 0 elseif luz > 1 then luz = 1 end
	k = k or 1
	local r, g, bb = deLab(luz, a * k, b * k)
	return { r, g, bb, c[4] or 1 }
end

function K.Luminancia(r, g, b) return 0.2126 * lineal(r) + 0.7152 * lineal(g) + 0.0722 * lineal(b) end
function K.Contraste(c1, c2)
	local a, b = K.Luminancia(c1[1], c1[2], c1[3]), K.Luminancia(c2[1], c2[2], c2[3])
	if a < b then a, b = b, a end
	return (a + 0.05) / (b + 0.05)
end

-- Los fondos alrededor de un color (tu fondo, el panel de EllesmereUI): los
-- pasos de luz de Grafito alrededor de su ventana.
local ALREDEDOR = { sidebar = -0.03, footer = -0.02, bg = 0, panel = 0.02, panelAlt = 0.055, sky = 0.09 }
local function fondosDe(p, c)
	for nombre, dL in pairs(ALREDEDOR) do
		local g = conLuz(c, dL, nombre == "sky" and 1.6 or 1)
		g[4] = p[nombre][4]
		p[nombre] = g
	end
end

-- Lo peor que se lee (como parte de su piso; >= 1 se lee): el texto en cada
-- fondo y lo que nombra en todos menos la cabecera.
local function peorLectura(p)
	local peor = math.huge
	for _, f in ipairs(FONDOS) do
		for papel, piso in pairs(PISO) do
			local q = K.Contraste(p[papel], p[f]) / piso
			if q < peor then peor = q end
		end
		if f ~= "sky" then
			for papel in pairs(COMUNES) do
				local q = K.Contraste(p[papel], p[f]) / 4.5
				if q < peor then peor = q end
			end
		end
	end
	return peor
end

-- Si algo no se lee, oscurece todos los fondos juntos lo justo (búsqueda por mitades).
local function hastaQueSeLea(p)
	if peorLectura(p) >= 1 then return end
	local base = {}
	for _, f in ipairs(FONDOS) do base[f] = p[f] end
	local bien, mal = -1, 0
	for _ = 1, 14 do
		local medio = (bien + mal) / 2
		for _, f in ipairs(FONDOS) do p[f] = conLuz(base[f], medio) end
		if peorLectura(p) >= 1 then bien = medio else mal = medio end
	end
	for _, f in ipairs(FONDOS) do p[f] = conLuz(base[f], bien) end
end

-- EllesmereUI (Comun.lua lo recibe): su acento y su panel.
local function externo() return K.AspectoExterno and K.AspectoExterno() end
local function acentoExterno()
	local S = externo()
	if S and S.GetAccentColor then
		local ok, r, g, b = pcall(S.GetAccentColor)
		if ok and type(r) == "number" then return r, g, b end
	end
end
local function panelExterno()
	local S = externo()
	if S and S.GetPanelColor then
		local ok, r, g, b, a = pcall(S.GetPanelColor)
		if ok and type(r) == "number" then return { r, g, b, type(a) == "number" and a or 1 } end
	end
end

-- El color de tu clase, del cliente (sin respaldo: sin clase no hay color). -> r, g, b | nil
local function colorDeMiClase()
	if not UnitClass then return nil end
	local _, archivo = UnitClass("player")
	if not archivo or (issecretvalue and issecretvalue(archivo)) then return nil end
	local CC = rawget(_G, "C_ClassColor")
	local c = type(CC) == "table" and CC.GetClassColor and CC.GetClassColor(archivo)
	if not (c and type(c.r) == "number") then
		local R = rawget(_G, "RAID_CLASS_COLORS")
		c = type(R) == "table" and R[archivo]
	end
	if c and type(c.r) == "number" then return c.r, c.g, c.b end
	return nil
end
local function sigueClase()
	if tres(ajuste("ui.accent")) or not ajuste("ui.classAccent") then return false end
	return colorDeMiClase() ~= nil
end
local function sigueExterno()
	if not externo() or tres(ajuste("ui.accent")) or sigueClase() then return false end
	return ajuste("ui.matchAccent") and true or K.Esquema() == "ellesmere"
end

-- c llevado hacia el texto t hasta leerse a 4.5:1 sobre `fondo`. -> r, g, b
local function subirHasta(fondo, t, c)
	local r, g, b = c[1], c[2], c[3]
	for _ = 1, 24 do
		if K.Contraste({ r, g, b }, fondo) >= 4.5 then break end
		r, g, b = r + (t[1] - r) * 0.15, g + (t[2] - g) * 0.15, b + (t[3] - b) * 0.15
	end
	return r, g, b
end
-- El lugar más claro donde se lee un nombre: el panel bajo el lavado de una fila elegida.
local function masClaroDe(p)
	local f, w = p.panel, p.selected
	local a = w[4] or 0
	return { f[1] + (w[1] - f[1]) * a, f[2] + (w[2] - f[2]) * a, f[3] + (w[3] - f[3]) * a }
end

-- La piel en uso: "classic" (Clásico WoW) o "alfa" (la casa: Alfa, Cristal,
-- nocturno, Fogata). Las pieles viejas del motor que ya no se ofrecen se ven como Alfa.
function K.ClavePiel() return ajuste("ui.skin") == "classic" and "classic" or "alfa" end
-- El esquema de colores (ui.scheme): EllesmereUI solo mientras está; uno
-- desconocido, Grafito.
function K.Esquema()
	local k = ajuste("ui.scheme")
	if k == "ellesmere" then return externo() and "ellesmere" or "dusk" end
	return ESQUEMAS[k] and k or "dusk"
end
local function esCristal() return ajuste("ui.skin") == "cristal" end
K.EsCristal = esCristal

-- Los retoques de la paleta (alto contraste, tu bando): cada uno recibe la
-- paleta ya armada y la cambia en su lugar; uno que falla no detiene a los demás.
K.RETOQUES = K.RETOQUES or {}
function K.Retoque(fn) if type(fn) == "function" then K.RETOQUES[#K.RETOQUES + 1] = fn end end
function K.CorrerRetoques(p)
	for i = 1, #K.RETOQUES do
		local ok, err = pcall(K.RETOQUES[i], p)
		if not ok then N.Error(err) end
	end
end

local function daltonico() return ajuste("nucleo.daltonico") and true or false end
local function perjuicios(p)
	for n, c in pairs(PERJUICIOS) do p[n] = copia(c) end
	if daltonico() then for n, c in pairs(DALTONICOS) do p[n] = copia(c) end end
end
local function ruta(p)
	for n, de in pairs(RUTA) do
		local c = p[de] or p.accent
		if c then p[n] = copia(c) end
	end
	if daltonico() then for n, c in pairs(RUTA_DALTONICO) do p[n] = copia(c) end end
end
-- Tu clase como segundo acento: "class" tal cual (rellenos, franjas) y
-- "classText" llevado a que se lea (un nombre). Sin clase, el acento.
local function deTuClase(p)
	local r, g, b = colorDeMiClase()
	p.class = r and { r, g, b, 1 } or copia(p.accent)
	local tr, tg, tb = subirHasta(masClaroDe(p), p.text, p.class)
	p.classText = { tr, tg, tb, 1 }
end
local function base(p, desde)
	for n, c in pairs(COMUNES) do p[n] = copia(c) end
	for n, c in pairs(ARTE) do p[n] = copia(c) end
	for n, c in pairs(MARCAS) do p[n] = copia(c) end
	for n, c in pairs(desde) do p[n] = copia(c) end
end
-- El acento que elegiste (el tuyo, el de tu clase o el de EllesmereUI). -> r, g, b | nil
local function acentoElegido(p, clarito)
	local propio = ajuste("ui.accent")
	if tres(propio) then return propio[1], propio[2], propio[3] end
	if sigueClase() then
		if clarito then return subirHasta(p.panel, p.text, { colorDeMiClase() }) end
		return colorDeMiClase()
	end
	if sigueExterno() then return acentoExterno() end
end
local function bordeYFlecha(p, r, g, b, bordeDeFabrica)
	local borde = ajuste("ui.borderColor")
	if tres(borde) then
		p.windowBorder = { borde[1], borde[2], borde[3], 1 }
	elseif ajuste("ui.borderAccent") then
		p.windowBorder = { r, g, b, 0.8 }
	else
		p.windowBorder = copia(bordeDeFabrica)
	end
end

local function armarClasico()
	local p = {}
	base(p, CLASICO)
	local r, g, b = acentoElegido(p, false)
	if r then p.accent = { r, g, b, 1 } end
	r, g, b = p.accent[1], p.accent[2], p.accent[3]
	p.scheme, p.skin = "classic", "classic"
	bordeYFlecha(p, r, g, b, p.windowEdge or p.border)
	local lejos, cerca = ajuste("nav.arrowColor"), ajuste("nav.arrowNearColor")
	p.arrow = tres(lejos) and { lejos[1], lejos[2], lejos[3], 1 } or copia(p.accent)
	p.arrowText = copia(p.arrow)
	-- Las líneas de la casa, con el borde de esta piel.
	if not p.line then p.line = copia(p.border) end
	if not p.lineStrong then p.lineStrong = copia(p.border) end
	perjuicios(p)
	p.arrowNear = tres(cerca) and { cerca[1], cerca[2], cerca[3], 1 } or copia(p.arrive)
	p.arrowNearText = copia(p.arrowNear)
	K.CorrerRetoques(p)
	ruta(p)
	deTuClase(p)
	return p
end

local function armarCasa()
	local clave = K.Esquema()
	local casa = CASA[ajuste("ui.skin")]
	if casa then clave = casa.esquema end
	local p = {}
	base(p, ESQUEMAS[clave == "ellesmere" and "graphite" or clave])
	perjuicios(p)
	if clave == "ellesmere" then
		local panel = panelExterno()
		if panel then
			fondosDe(p, panel)
			p.bg[4] = panel[4]
		end
	end
	local propio = ajuste("ui.bgColor")
	if tres(propio) then fondosDe(p, propio) end
	if tres(propio) or clave == "ellesmere" then
		p.line, p.lineStrong = conLuz(p.bg, 0.075), conLuz(p.bg, 0.125)
		p.line[4], p.lineStrong[4] = 1, 1
	end
	local brillo = ajuste("ui.brightness")
	if type(brillo) == "number" and brillo ~= 0 then
		for _, f in ipairs(FONDOS) do p[f] = conLuz(p[f], brillo * 0.2) end
		p.line, p.lineStrong = conLuz(p.line, brillo * 0.2), conLuz(p.lineStrong, brillo * 0.2)
	end
	hastaQueSeLea(p)
	local cristal = esCristal()
	if cristal then
		for f, a in pairs(CRISTAL_FONDOS) do if p[f] then p[f][4] = a end end
		local t = p.text
		p.line = { t[1], t[2], t[3], CRISTAL_LINEA }
		p.lineStrong = { t[1], t[2], t[3], CRISTAL_LINEA_FUERTE }
		p.shadow = { 0, 0, 0, 0.3 }
	end
	p.star = copia(p.line)
	p.border, p.divider = copia(p.line), copia(p.line)
	local r, g, b = acentoElegido(p, true)
	if not r then
		local fab = casa and casa.acento or VERDE
		r, g, b = fab[1], fab[2], fab[3]
	end
	p.accent = { r, g, b, 1 }
	if K.Contraste(p.text, p.accent) > K.Contraste(p.onAccent, p.accent) then p.onAccent = copia(p.text) end
	p.scheme = clave
	local tinta = cristal and LAVADO_ESQUEMA.cristal or LAVADO_ESQUEMA[clave]
	for n, a in pairs(LAVADOS) do
		if not p[n] then p[n] = { p.ink[1], p.ink[2], p.ink[3], (tinta and tinta[n]) or a } end
	end
	bordeYFlecha(p, r, g, b, p.border)
	local lejos, cerca = ajuste("nav.arrowColor"), ajuste("nav.arrowNearColor")
	p.arrow = tres(lejos) and { lejos[1], lejos[2], lejos[3], 1 } or copia(p.accent)
	p.arrowNear = tres(cerca) and { cerca[1], cerca[2], cerca[3], 1 } or copia(p.success)
	local claro = masClaroDe(p)
	p.arrowText = { subirHasta(claro, p.text, p.arrow) }
	p.arrowNearText = { subirHasta(claro, p.text, p.arrowNear) }
	p.arrowText[4], p.arrowNearText[4] = 1, 1
	for n, de in pairs(EQUIVALE) do
		if not p[n] then p[n] = copia(p[de]) end
	end
	p.accentLine = { r, g, b, 0.35 }
	p.padSelect = { r, g, b, 0.12 }
	p.chipAccent = { r, g, b, 0.16 }
	p.inputBg = { p.shade[1], p.shade[2], p.shade[3], 0.35 }
	p.skin = "alfa"
	K.CorrerRetoques(p)
	ruta(p)
	deTuClase(p)
	return p
end

local PALETA -- la armada; nil = se arma en la siguiente lectura
-- La paleta entera (solo para leer: pruebas, la ventana de ajustes).
function K.Paleta()
	if not PALETA then PALETA = K.ClavePiel() == "classic" and armarClasico() or armarCasa() end
	return PALETA
end
-- La paleta se vuelve a armar en la siguiente lectura.
function K.EnsuciarPaleta() PALETA = nil end

-- token (nombre del Kit, del tema, o { r, g, b, a }) -> r, g, b, a
function K.Color(token)
	if type(token) == "table" then return token[1] or 1, token[2] or 1, token[3] or 1, token[4] or 1 end
	local p = K.Paleta()
	local c = p[DEL_TEMA[token] or token] or p.text
	return c[1], c[2], c[3], c[4] or 1
end

-- Un lavado de tinta (LAVADOS) como color; lo que no es lavado, el del borde.
function K.Lavado(nombre)
	local c = K.Paleta()[LAVADOS[nombre] and nombre or "border"]
	return c[1], c[2], c[3], c[4]
end
-- El lugar más claro de la paleta (el panel bajo una fila elegida). -> { r, g, b }
function K.FondoMasClaro() return masClaroDe(K.Paleta()) end
-- Un fondo teñido de acento: `parte` del acento sobre el de la ventana, menos
-- si el texto ya no se lee a 7:1 encima. -> r, g, b, a
function K.FondoAcento(parte)
	local p = K.Paleta()
	local g, a, t = p.bg, p.accent, p.text
	local k = parte
	while true do
		local c = { g[1] + (a[1] - g[1]) * k, g[2] + (a[2] - g[2]) * k, g[3] + (a[3] - g[3]) * k }
		if k <= 0 or K.Contraste(t, c) >= 7 then return c[1], c[2], c[3], g[4] or 1 end
		k = math.max(0, k - 0.02)
	end
end
-- El borde de las ventanas: si se ve (ui.border) y su grosor en pixeles (ui.borderSize, 1-4).
function K.BordeVentana()
	if ajuste("ui.border") == false then return false, 0 end
	local n = ajuste("ui.borderSize")
	if type(n) ~= "number" then n = 1 end
	return true, math.max(1, math.min(4, floor(n + 0.5)))
end
-- La opacidad del fondo de las ventanas (ui.bgOpacity; en Cristal, menos).
function K.AlfaFondo()
	local a = ajuste("ui.bgOpacity")
	if type(a) ~= "number" then a = 0.94 end
	if esCristal() then a = a * CRISTAL_VENTANA end
	return a
end
-- Si se dibuja la banda de cabecera: nunca en la casa (Alfa la tiene lisa).
function K.ConBanda() return ajuste("ui.band") ~= false and K.ClavePiel() ~= "alfa" end

-- Los esquemas para elegir.
function K.Esquemas()
	local out = {
		{ value = "dusk", text = K.L["Grafito"] }, { value = "night", text = K.L["Noche"] },
		{ value = "graphite", text = K.L["Pizarra"] },
	}
	if externo() then out[#out + 1] = { value = "ellesmere", text = "EllesmereUI" } end
	return out
end

-- Al entrar con un acento guardado igual a uno de fábrica de antes, ese
-- acento no fue una elección: se quita (en un estilo de la casa con acento
-- propio, el verde sí lo es).
local function acentoViejo()
	local db = N.BaseAjustes and N.BaseAjustes()
	local ui = db and db.settings and db.settings.ui
	if type(ui) ~= "table" then return end
	local c = ui.accent
	if tres(c) and CASA[ui.skin] then
		-- se queda
	elseif tres(c) then
		for _, viejo in ipairs(ACENTOS_VIEJOS) do
			local igual = true
			for i = 1, 3 do if math.abs(c[i] - viejo[i]) > 0.002 then igual = false end end
			if igual then ui.accent = nil end
		end
	elseif c ~= nil then
		ui.accent = nil
	end
	PALETA = nil
end
if N.AlCargar then N.AlCargar(acentoViejo) end

-- El mismo color con otra opacidad.
function K.ConAlfa(token, alfa)
	local r, g, b = K.Color(token)
	return r, g, b, alfa
end

-- "ffrrggbb" para |c...|r.
-- 1.4.7 (O13): guardado por token hasta el siguiente repintado (K.Repintar
-- sube K.genPintado con cada cambio de tema, estilo, bando o paleta).
local hexCache, hexGen = {}, nil
function K.Hex(token)
	local guardar = type(token) ~= "table" and token ~= nil
	if guardar then
		if hexGen ~= K.genPintado then hexCache, hexGen = {}, K.genPintado end
		local h = hexCache[token]
		if h then return h end
	end
	local r, g, b = K.Color(token)
	local h = ("ff%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
	if guardar then hexCache[token] = h end
	return h
end

---------------------------------------------------------------------------
-- 1.3.0: accesibilidad (Ajustes > Estilo y sonido). Los ajustes viven en
-- "nucleo.*" y el tema los lee (motor/Alfa/Theme/Theme.lua):
--   nucleo.daltonico    bien, aviso, peligro y perjuicios en una paleta que
--                       no depende del rojo contra el verde (Okabe e Ito)
--   nucleo.letraGrande  todo el texto de Alfa un escalón más grande (Theme.Escalon)
-- Los módulos leen los colores con los tokens de siempre (exito, aviso,
-- peligro, peligroRelleno) y los de los perjuicios con K.ColorPerjuicio.
---------------------------------------------------------------------------
if N.Fabrica then
	N.Fabrica("nucleo", { daltonico = false, letraGrande = false, ligero = false })
end

function K.Daltonico() return N.Ajuste and N.Ajuste("nucleo.daltonico") and true or false end

---------------------------------------------------------------------------
-- 1.5.0 (U24): la letra en tres escalones (nucleo.letra): "normal", "grande"
-- (un escalón más de la escala: lo que era «Letra más grande») y "enorme"
-- (dos). nucleo.letraGrande sigue y va de la mano: prendido es «grande o
-- más»; el interruptor de antes sigue mandando (apagarlo vuelve a normal,
-- prenderlo da grande). La migración 8 deja en «grande» a quien la tenía.
--   K.NivelLetra() -> 0 | 1 | 2      K.PonerNivelLetra(n)
--   K.NIVELES_LETRA = { "normal", "grande", "enorme" }
-- Lya (lya.letra) puede seguirlo: K.NivelLetra() 1 = su globoGrande, 2 = su globoEnorme.
---------------------------------------------------------------------------
if N.Fabrica then N.Fabrica("nucleo", { letra = "normal" }) end
K.NIVELES_LETRA = { "normal", "grande", "enorme" }
local NIVEL = { normal = 0, grande = 1, enorme = 2 }
-- 1.5.0 (rendimiento): K.NivelLetra y K.Estilo se leen por cada texto y cada forma
-- (una página: ~800 lecturas de "ui.skin" y ~200 de cada ajuste de letra). Lo leído se
-- recuerda durante el cuadro (GetTime) y se olvida con cualquier cambio de un ajuste
-- (SETTING_CHANGED, abajo): el mismo valor, sin buscarlo cada vez.
local memoT, memoNivel, memoEstilo
local function memoVale()
	local t = GetTime and GetTime() or nil
	if t == nil or t ~= memoT then memoT, memoNivel, memoEstilo = t, nil, nil end
end
function K.OlvidarMemoAspecto() memoT, memoNivel, memoEstilo = nil, nil, nil end
function K.NivelLetra()
	memoVale()
	if memoNivel then return memoNivel end
	local v = NIVEL[N.Ajuste and N.Ajuste("nucleo.letra") or "normal"] or 0
	if v == 0 and N.Ajuste and N.Ajuste("nucleo.letraGrande") then v = 1 end
	if memoT then memoNivel = v end
	return v
end
function K.LetraGrande() return K.NivelLetra() >= 1 end
function K.PonerNivelLetra(n)
	if not N.PonerAjuste then return end
	n = math.max(0, math.min(2, math.floor(tonumber(n) or 0)))
	N.PonerAjuste("nucleo.letra", K.NIVELES_LETRA[n + 1])
	N.PonerAjuste("nucleo.letraGrande", n >= 1)
end
-- Los dos ajustes de la mano: el interruptor de antes y los escalones.
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function() K.OlvidarMemoAspecto() end)
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if not (N.Ajuste and N.PonerAjuste) then return end
		local letra, grande = N.Ajuste("nucleo.letra"), N.Ajuste("nucleo.letraGrande") and true or false
		if ruta == "nucleo.letraGrande" then
			if grande and letra ~= "grande" and letra ~= "enorme" then N.PonerAjuste("nucleo.letra", "grande")
			elseif not grande and letra ~= "normal" and letra ~= nil then N.PonerAjuste("nucleo.letra", "normal") end
		elseif ruta == "nucleo.letra" then
			local quiere = (letra == "grande" or letra == "enorme")
			if quiere ~= grande then N.PonerAjuste("nucleo.letraGrande", quiere) end
		end
	end)
end
-- Migración 8 (U24): «Letra más grande» prendido -> el escalón grande.
function K.MigrarLetra(db)
	local nu = type(db) == "table" and type(db.settings) == "table" and db.settings.nucleo
	if type(nu) ~= "table" then return end
	if nu.letraGrande == true and (nu.letra == nil or nu.letra == "normal") then nu.letra = "grande" end
end
if N.Migracion then N.Migracion(8, K.MigrarLetra) end

---------------------------------------------------------------------------
-- 1.4.0 (66): «Alto contraste» (nucleo.altoContraste, apagado de fábrica).
-- Un retoque de la paleta del tema (Theme.Retoque, motor/Alfa/Theme): el
-- texto blanco puro, los textos secundarios más claros, los fondos opacos y
-- un poco más oscuros (también en Cristal), las líneas y bordes visibles y
-- el acento con 7:1 sobre cualquier fondo. Vale en los 3 estilos y se suma a
-- «Colores para daltonismo» y «Letra más grande».
---------------------------------------------------------------------------
if N.Fabrica then N.Fabrica("nucleo", { altoContraste = false }) end
function K.AltoContraste() return N.Ajuste and N.Ajuste("nucleo.altoContraste") and true or false end

-- c llevado hacia el blanco (o el negro, sobre fondos claros) hasta que se
-- lea con `minimo` sobre cada fondo. -> { r, g, b, 1 }
-- 1.4.8: K.Legible(r, g, b) (tres números) -> r, g, b: un color de fuera de la
-- paleta (una calidad de objeto, la dificultad de una misión) llevado hacia el
-- texto hasta que se lea sobre el fondo más claro (lo que era Theme.Legible).
-- 1.4.8 (F): el contraste (WCAG) es del Kit: K.Luminancia(r, g, b), K.Contraste(c1, c2) (arriba).

-- El lugar más claro donde se lee un nombre: el panel bajo el resalte de una
-- fila elegida. -> { r, g, b }
local function masClaro()
	local pr, pg, pb = K.Color("panel")
	local sr, sg, sb, sa = K.Color("selected")
	sa = sa or 0
	return { pr + (sr - pr) * sa, pg + (sg - pg) * sa, pb + (sb - pb) * sa }
end

function K.Legible(c, fondos, minimo)
	if type(c) == "number" then
		-- Hacia el color del texto hasta 4.5:1 sobre el fondo más claro.
		local r, g, b = c, fondos, minimo
		if type(g) ~= "number" or type(b) ~= "number" then return r, g, b end
		local suelo = masClaro()
		local tr, tg, tb = K.Color("texto")
		for _ = 1, 24 do
			if K.Contraste({ r, g, b }, suelo) >= 4.5 then break end
			r, g, b = r + (tr - r) * 0.15, g + (tg - g) * 0.15, b + (tb - b) * 0.15
		end
		return r, g, b
	end
	local x = { c[1], c[2], c[3], 1 }
	local function basta(y)
		for _, f in ipairs(fondos) do
			if type(f) == "table" and K.Contraste(y, f) < minimo then return false end
		end
		return true
	end
	if basta(x) then return x end
	local claro = true
	local f1 = fondos[1]
	if type(f1) == "table" and K.Luminancia(f1[1], f1[2], f1[3]) > 0.4 then claro = false end
	local d = claro and 1 or 0
	-- Primero más brillo con el mismo tono (un rojo sigue rojo, no rosa);
	-- luego, si hace falta, hacia el blanco.
	if claro then
		local m = math.max(c[1], c[2], c[3], 0.01)
		for i = 1, 10 do
			local k = 1 + (1 / m - 1) * i / 10
			local y = { math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1 }
			if basta(y) then return y end
		end
		x = { c[1] / m, c[2] / m, c[3] / m, 1 }
		c = x
	end
	for i = 1, 20 do
		local t = i * 0.05
		local y = { c[1] + (d - c[1]) * t, c[2] + (d - c[2]) * t, c[3] + (d - c[3]) * t, 1 }
		if basta(y) then return y end
	end
	return { d, d, d, 1 }
end

local FONDOS_CONTRASTE = { "bg", "panel", "panelAlt", "sidebar", "footer" }
do
	K.Retoque(function(out)
		if not K.AltoContraste() then return end
		local claro = out.bg and K.Luminancia(out.bg[1], out.bg[2], out.bg[3]) > 0.4
		for _, n in ipairs(FONDOS_CONTRASTE) do
			local g = out[n]
			if type(g) == "table" then
				local k = claro and 1 or 0.7
				out[n] = claro and { g[1], g[2], g[3], 1 } or { g[1] * k, g[2] * k, g[3] * k, 1 }
			end
		end
		local fondos = {}
		for _, n in ipairs(FONDOS_CONTRASTE) do fondos[#fondos + 1] = out[n] end
		out.text = claro and { 0, 0, 0, 1 } or { 1, 1, 1, 1 }
		if out.textDim then out.textDim = K.Legible(out.textDim, fondos, 9) end
		if out.textMuted then out.textMuted = K.Legible(out.textMuted, fondos, 7) end
		-- 1.5.0 (U72): un color que también va como texto sobre su propia ficha
		-- (el acento sobre lo elegido, el morado de una mazmorra sobre su chapa:
		-- ese color a un 14-28 % sobre el fondo) se mide también contra ella.
		local function conFicha(c)
			for _ = 1, 3 do
				local todos = {}
				for _, f in ipairs(fondos) do
					todos[#todos + 1] = f
					for _, a in ipairs({ 0.14, 0.22, 0.28 }) do
						todos[#todos + 1] = { f[1] * (1 - a) + c[1] * a, f[2] * (1 - a) + c[2] * a, f[3] * (1 - a) + c[3] * a, 1 }
					end
				end
				local y = K.Legible(c, todos, 7)
				if y[1] == c[1] and y[2] == c[2] and y[3] == c[3] then return y end
				c = y
			end
			return c
		end
		if out.accent then
			out.accent = conFicha(K.Legible(out.accent, fondos, 7))
			local r, g, b = out.accent[1], out.accent[2], out.accent[3]
			out.accentLine, out.padSelect, out.chipAccent = { r, g, b, 0.6 }, { r, g, b, 0.22 }, { r, g, b, 0.28 }
			local tinta = { 0.04, 0.04, 0.04, 1 }
			out.onAccent = (K.Contraste(tinta, out.accent) >= K.Contraste(out.text, out.accent)) and tinta or { out.text[1], out.text[2], out.text[3], 1 }
		end
		local t = out.text
		out.line = { t[1], t[2], t[3], 0.35 }
		out.lineStrong = { t[1], t[2], t[3], 0.6 }
		out.border, out.divider = { t[1], t[2], t[3], 0.35 }, { t[1], t[2], t[3], 0.35 }
		out.windowBorder = { t[1], t[2], t[3], 0.85 }
		for _, n in ipairs({ "success", "warning", "danger", "gold", "quest", "npc", "item", "place", "rare", "dungeon", "achievement" }) do
			if type(out[n]) == "table" then out[n] = conFicha(K.Legible(out[n], fondos, 7)) end
		end
	end)
end

-- Los tipos de perjuicio del juego ("Magic", "Curse", "Disease", "Poison", "" o
-- nil) y sus nombres en español, a su token del Kit.
local PERJUICIO = {
	Magic = "debuffMagia", Curse = "debuffMaldicion", Disease = "debuffEnfermedad", Poison = "debuffVeneno",
	magia = "debuffMagia", maldicion = "debuffMaldicion", enfermedad = "debuffEnfermedad", veneno = "debuffVeneno",
}
K.PERJUICIO = PERJUICIO
function K.TokenPerjuicio(tipo)
	if issecretvalue and issecretvalue(tipo) then return "debuffFisico" end
	return PERJUICIO[tipo or ""] or "debuffFisico"
end
-- -> r, g, b, a del color de un tipo de perjuicio (sigue el modo para daltonismo)
function K.ColorPerjuicio(tipo) return K.Color(K.TokenPerjuicio(tipo)) end

-- Texto en un color: K.Tenir("acento", "Seguir").
function K.Tenir(token, texto) return "|c" .. K.Hex(token) .. tostring(texto) .. "|r" end

-- La clase del jugador (el segundo acento): { archivo, nombre, r, g, b, hex, texto = { r, g, b } }.
function K.Clase()
	local nombre, archivo
	if UnitClass then nombre, archivo = UnitClass("player") end
	-- En mazmorras puede llegar secreto: ni se une ni se usa de clave.
	if issecretvalue and issecretvalue(nombre) then nombre = nil end
	if issecretvalue and issecretvalue(archivo) then archivo = nil end
	local r, g, b
	if type(archivo) == "string" and K.ColorClase then r, g, b = K.ColorClase(archivo) end
	if not r then r, g, b = K.Color("acento") end
	local tr, tg, tb = K.Color("claseTexto")
	return {
		archivo = archivo, nombre = nombre or "", r = r, g = g, b = b,
		hex = ("ff%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)),
		texto = { tr, tg, tb },
	}
end

-- Los tonos de las piezas (insignias, tarjetas de estado, avisos): su color
-- de relleno y el de su texto.
K.TONOS = {
	acento = { "acento", "acento" }, clase = { "clase", "claseTexto" }, exito = { "exito", "exito" },
	aviso = { "aviso", "aviso" }, peligro = { "peligroRelleno", "peligro" }, neutro = { "textoTenue", "textoSuave" },
	oro = { "oro", "oro" }, mazmorra = { "mazmorra", "mazmorra" }, raro = { "raro", "raro" },
}
function K.Tono(tono)
	local t = K.TONOS[tono or "neutro"] or K.TONOS.neutro
	return t[1], t[2]
end

---------------------------------------------------------------------------
-- Repintado: cada pieza registra cómo se pinta; un cambio de aspecto (tema,
-- acento, letra, tamaño de texto) las repinta todas.
---------------------------------------------------------------------------
local pintores = setmetatable({}, { __mode = "k" })

-- Lo que se rehace antes de repintar (las formas que cambian de corte con el estilo).
local antes = {}
function K.AntesDeRepintar(fn) antes[#antes + 1] = fn end

-- 1.3.6: la generación del pintado. Las piezas que no se repintan si nada
-- cambió (Caja:Estilo, las tarjetas, el interruptor, las páginas del Kit)
-- recuerdan con qué generación se pintaron: al subirla aquí, todas se pintan
-- de nuevo aunque sus datos sean los mismos (el token ya da otro color).
K.genPintado = 0

-- 1.5.0 (O14): un cambio de aspecto pinta ya solo lo que se ve. Lo que está
-- en una ventana o página cerrada se pinta al abrirse (OnShow del marco
-- oculto más cercano). Los textos se pintan siempre: su letra cambia lo que
-- miden, y quien acomoda una página al abrirla los mide antes que nadie.
-- 1.7.2 (2): los textos que no se ven, también después (eran 2 900 de una sesión larga, con todo lo demás 426-688 ms en
-- el clic): en el fondo, unos por cuadro (K.AlFondo); y antes, si alguien los mide (K.AltoTexto, K.AnchoTexto...) o
-- abre su página (K.DespertarEn).
local dormidos = setmetatable({}, { __mode = "k" })   -- obj -> { fn, ... } que faltan, en orden
local esperando = setmetatable({}, { __mode = "k" })  -- marco oculto -> { [obj] = true }
local enganchado = setmetatable({}, { __mode = "k" }) -- marco -> true (su OnShow ya avisa)
local TEXTO = { FontString = true, EditBox = true }

-- 1.7.0: en el juego la opacidad de una textura (o de un texto) y la de su color
-- son una sola: pintarla otra vez dejaba sólido lo que alguien puso tenue o
-- escondido con SetAlpha (la banda clara que tapaba la meta del rastreador, tras
-- el color de clase al entrar). Al repintar se le devuelve la suya, si no era la
-- de su color.
local REGION = { Texture = true, FontString = true, Line = true }
local pintada = setmetatable({}, { __mode = "k" }) -- región -> con qué opacidad la dejó su color (sin anotar: 1)
local function opacidad(obj)
	-- (lo de K.AntesDeRepintar no pinta a nadie; y hay pintores de marcos, que no tienen color)
	if type(obj) ~= "table" or type(obj.GetObjectType) ~= "function" or not REGION[obj:GetObjectType()] then return nil end
	local a = obj:GetAlpha()
	if issecretvalue and issecretvalue(a) then return nil end
	return a
end
-- La que alguien le puso a mano (nil: la de su color).
local function opacidadPuesta(obj)
	local a = opacidad(obj)
	if a and a ~= (pintada[obj] or 1) then return a end
	return nil
end
local function trasPintar(obj, puesta)
	if puesta then obj:SetAlpha(puesta) return end
	local a = opacidad(obj)
	if a then pintada[obj] = a ~= 1 and a or nil end
end

local function correr(fn, obj)
	local puesta = opacidadPuesta(obj)
	local ok, err = pcall(fn, obj)
	if not ok then N.Error(err) end
	trasPintar(obj, puesta)
end

-- El marco que hace visible a obj (una textura o un texto: su padre). nil = no se sabe.
-- (1.7.2: una caja, una marca: piezas del Kit que son una tabla con su `marco`; antes se pintaban siempre, 1 391 de 1 600 sin verse)
local tipos = setmetatable({}, { __mode = "k" }) -- obj -> su tipo (no cambia: se pregunta una vez)
local function duenoDe(obj)
	if type(obj) ~= "table" then return nil end
	local tipo = tipos[obj]
	if not tipo then
		if type(obj.GetObjectType) ~= "function" then tipo = "pieza"
		else
			local ok, t = pcall(obj.GetObjectType, obj)
			if not ok then return nil end
			tipo = t
		end
		tipos[obj] = tipo
	end
	if tipo == "pieza" then
		local m = rawget(obj, "marco")
		return type(m) == "table" and type(m.IsShown) == "function" and m or nil
	end
	if tipo == "Texture" or tipo == "Line" or tipo == "MaskTexture" or TEXTO[tipo] then return obj.GetParent and obj:GetParent() or nil, tipo end
	return obj, tipo
end
-- El marco oculto más cercano desde m hacia arriba (nil: todo a la vista).
-- 1.7.2: en una pasada por miles de piezas (K.Repintar) cada marco se mira una vez: `visto`.
local visto -- marco -> el marco oculto que lo tapa | false
local function ocultoDesde(m, n)
	n = n or 1
	if n > 64 or type(m) ~= "table" or type(m.IsShown) ~= "function" then return nil end
	local v = visto and visto[m]
	if v ~= nil then return v or nil end
	v = not m:IsShown() and m or ocultoDesde(m.GetParent and m:GetParent() or nil, n + 1)
	if visto then visto[m] = v or false end
	return v
end

-- Lo que falta en el fondo, del iFondo al nFondo: cola[i] y, si es otra cosa que pintar, su función en colaFn[i] (K.AlFondo).
local cola, colaFn, iFondo, nFondo, marcoFondo = {}, {}, 1, 0, nil

local despertar
local function despierta(self) despertar(self) end
-- obj se pintará con fn cuando se vea `oculto`. 1.7.2: aquí solo se anota (son miles en el clic); de qué marco espera cada uno
-- (`esperando`) se arma en el fondo, y mientras tanto un marco que se muestra busca entre todos.
local function dormir(obj, fn, oculto)
	local d = dormidos[obj]
	if d == nil then
		dormidos[obj] = fn
		nFondo = nFondo + 1
		cola[nFondo] = obj
		if not (marcoFondo and marcoFondo:IsShown()) then K.AndarFondo() end
	elseif type(d) == "table" then
		local esta = false
		for i = 1, #d do esta = esta or d[i] == fn end
		if not esta then d[#d + 1] = fn end
	elseif d ~= fn then dormidos[obj] = { d, fn } end
	if not enganchado[oculto] and oculto.HookScript then
		enganchado[oculto] = true
		pcall(oculto.HookScript, oculto, "OnShow", despierta)
	end
end

-- El marco que tapa a obj, o nil si se ve (o si lo tapa él mismo: un marco
-- cuyo pintor lo muestra o esconde se pinta siempre, si no nunca despertaría).
local function quienTapa(obj)
	local m, tipo = duenoDe(obj)
	local oculto = m and ocultoDesde(m)
	if oculto == obj then return nil end
	return oculto, tipo
end

-- Pinta obj con fn ya si se ve; si no, cuando se vea.
function K.PintarCuandoSeVea(obj, fn)
	local oculto = quienTapa(obj)
	if oculto then dormir(obj, fn, oculto) return false end
	correr(fn, obj)
	return true
end

-- Pinta ya lo que esperaba de obj (para quien lo va a medir o enseñar a mano).
function K.Despertar(obj)
	local d = dormidos[obj]
	if not d then return end
	dormidos[obj] = nil
	if type(d) == "table" then for i = 1, #d do correr(d[i], obj) end else correr(d, obj) end
end
local despertarTexto = K.Despertar
-- fs, con su letra al día: quien mide un texto con las funciones del juego lo pide así (K.AlDia(fs):GetStringWidth()).
function K.AlDia(fs)
	if dormidos[fs] then despertarTexto(fs) end
	return fs
end

-- Lo que esperaba y ya se ve (uno que se mostró por su padre, uno que cambió de padre): nada se queda con el color viejo.
local function despertarVisibles()
	local listos, antes = {}, visto
	visto = {}
	for obj in pairs(dormidos) do
		if not quienTapa(obj) then listos[#listos + 1] = obj end
	end
	visto = antes
	for i = 1, #listos do K.Despertar(listos[i]) end
end
local red = false -- (ya se pidió mirarlos todos)
local function mirarTodos() red = false despertarVisibles() end
-- Acomodar una página muestra y esconde decenas de marcos: entre K.JuntarDespertar(true) y (false) se anotan y se miran una
-- vez al final. Vale solo en ese cuadro (si lo de en medio falla, no se queda puesto).
local juntando, hubo = nil, false
function K.JuntarDespertar(si)
	if si then juntando, hubo = GetTime(), false return end
	juntando = nil
	if hubo then hubo = false despertarVisibles() end
end
despertar = function(marco)
	if next(dormidos) == nil then return end
	if juntando and juntando == GetTime() then hubo = true return end
	if iFondo <= nFondo then return despertarVisibles() end -- (aún no se sabe quién espera a quién)
	local lista = esperando[marco]
	esperando[marco] = nil
	if lista then
		for obj in pairs(lista) do
			if dormidos[obj] then
				local oculto = quienTapa(obj)
				-- Si sigue sin verse (otro marco más arriba), espera a ese.
				if oculto then K.AlFondo(obj) if not enganchado[oculto] and oculto.HookScript then enganchado[oculto] = true pcall(oculto.HookScript, oculto, "OnShow", despierta) end
				else K.Despertar(obj) end
			end
		end
	end
	-- (los demás, una vez por cuadro: abrir una página muestra decenas de marcos)
	if not red and N.Despues then red = true N.Despues(0, mirarTodos) elseif not N.Despues then despertarVisibles() end
end

-- 1.7.2 (2): lo que no se ve y hay que dejar al día de todos modos (los textos, por su letra; las esquinas de Formas.lua):
-- unos por cuadro, nunca en la pelea.
--   K.AlFondo(obj, fn?)   fn(obj) en el fondo (sin fn: si ya se ve o es un texto, se pinta; si no, se anota a quién espera)
--   K.FaltaFondo() -> cuántos faltan ; K.TerminarFondo()  todo ya (pruebas)
local FONDO_MS, SIN_RELOJ = 4, 40
local function unoDelFondo()
	local obj, fn = cola[iFondo], colaFn[iFondo]
	cola[iFondo], colaFn[iFondo] = nil, nil
	iFondo = iFondo + 1
	if fn then
		local ok, err = pcall(fn, obj)
		if not ok then N.Error(err) end
	elseif obj and dormidos[obj] then
		local oculto, tipo = quienTapa(obj)
		if not oculto or TEXTO[tipo] then return K.Despertar(obj) end
		local lista = esperando[oculto]
		if not lista then lista = setmetatable({}, { __mode = "k" }) esperando[oculto] = lista end
		lista[obj] = true
	end
end
local function pedazoFondo(self)
	if InCombatLockdown and InCombatLockdown() then return end
	local T = N.Tarea
	if T and T.Cede and T.Cede() then return end
	local reloj = debugprofilestop
	local lim = T and T.Limite and T.Limite(FONDO_MS, 0.5) or FONDO_MS
	local tt = T and T.Abrir and T.Abrir()
	local t0, n = reloj and reloj(), 0
	visto = {}
	while iFondo <= nFondo do
		unoDelFondo()
		n = n + 1
		if t0 then if n % 8 == 0 and reloj() - t0 >= lim then break end
		elseif n >= SIN_RELOJ then break end
	end
	visto = nil
	if T and T.Cerrar then T.Cerrar(tt, "Kit: repintar lo oculto") end
	if iFondo > nFondo then cola, colaFn, iFondo, nFondo = {}, {}, 1, 0 self:Hide() end
end
function K.AndarFondo()
	if not marcoFondo then
		marcoFondo = CreateFrame("Frame")
		marcoFondo:SetScript("OnUpdate", pedazoFondo)
	end
	marcoFondo:Show()
end
function K.AlFondo(obj, fn)
	nFondo = nFondo + 1
	cola[nFondo], colaFn[nFondo] = obj, fn
	if not (marcoFondo and marcoFondo:IsShown()) then K.AndarFondo() end
end
function K.FaltaFondo() return math.max(0, nFondo - iFondo + 1) end
function K.TerminarFondo() while iFondo <= nFondo do unoDelFondo() end end

-- 1.7.2 (2): todo lo de una página que se va a acomodar, antes de medirla (sus textos, y sus botones, que se miden solos al
-- pintarse: si no, la fila queda con el ancho que tenían antes). Una vez por cambio de aspecto.
local despiertos = setmetatable({}, { __mode = "k" }) -- marco -> K.genPintado
function K.DespertarEn(marco)
	if despiertos[marco] == K.genPintado then return end
	despiertos[marco] = K.genPintado
	if next(dormidos) == nil then return end
	local dentro = { [marco] = true }
	local function esta(m, n)
		if type(m) ~= "table" or n > 64 then return false end
		local v = dentro[m]
		if v == nil then v = esta(m.GetParent and m:GetParent() or nil, n + 1) dentro[m] = v end
		return v
	end
	local l = {}
	for obj in pairs(dormidos) do
		if esta((duenoDe(obj)), 1) then l[#l + 1] = obj end
	end
	for i = 1, #l do K.Despertar(l[i]) end
end
-- Cuántos objetos esperan a verse (pruebas).
function K.Dormidos()
	local n = 0
	for _ in pairs(dormidos) do n = n + 1 end
	return n
end

function K.Pintar(obj, fn)
	-- (lo que esperaba de su pintor de antes ya no hace falta; lo demás, como su letra, sí)
	local d, viejo = dormidos[obj], pintores[obj]
	if d and d == viejo then dormidos[obj] = nil
	elseif type(d) == "table" then
		for i = #d, 1, -1 do if d[i] == viejo then table.remove(d, i) end end
		if #d == 0 then dormidos[obj] = nil end
	end
	pintores[obj] = fn
	local puesta = opacidadPuesta(obj)
	fn(obj)
	trasPintar(obj, puesta)
	return obj
end

function K.Repintar()
	K.genPintado = K.genPintado + 1
	visto = {}
	for i = 1, #antes do correr(antes[i]) end
	for obj, fn in pairs(pintores) do K.PintarCuandoSeVea(obj, fn) end
	-- (un marco que su propio pintor mostró en esta pasada: lo suyo, ya)
	local abiertos = false
	for m, v in pairs(visto) do if v == m and m:IsShown() then abiertos = true break end end
	visto = nil
	if abiertos then despertarVisibles() end
	if K.alRepintar then
		for i = 1, #K.alRepintar do pcall(K.alRepintar[i]) end
	end
end

-- Algo que se rehace tras un cambio de aspecto (una plantilla que mide de nuevo).
-- 1.7.2 (2): luego = true, si es pesado (acomodar una página entera): en los cuadros que siguen, uno por cuadro; ya está
-- pintado con lo nuevo y solo le falta acomodarse. Sin reloj (al cargar), como siempre.
function K.AlRepintar(fn, luego)
	K.alRepintar = K.alRepintar or {}
	K.alRepintar[#K.alRepintar + 1] = luego and function() K.PorCuadro(fn) end or fn
end
local porCuadro, andando = {}, false
local function unoPorCuadro()
	local fn = table.remove(porCuadro, 1)
	andando = #porCuadro > 0
	if andando then N.Despues(0, unoPorCuadro) end
	if fn then
		local ok, err = pcall(fn)
		if not ok then N.Error(err) end
	end
end
-- fn() en uno de los cuadros que siguen, uno por cuadro (la misma no se apunta dos veces).
function K.PorCuadro(fn)
	if not N.Despues then return fn() end
	for i = 1, #porCuadro do if porCuadro[i] == fn then return end end
	porCuadro[#porCuadro + 1] = fn
	if not andando then andando = true N.Despues(0, unoPorCuadro) end
end

---------------------------------------------------------------------------
-- 1.5.0: cuándo cambia el aspecto (antes lo avisaba el tema del motor). Un
-- ajuste del aspecto, el aviso de EllesmereUI, la clase al entrar o
-- K.Refrescar() vuelven a armar la paleta y repintan todo.
---------------------------------------------------------------------------
local ASPECTO = {
	["ui.accent"] = true, ["ui.font"] = true, ["ui.textSize"] = true, ["ui.skin"] = true, ["ui.scheme"] = true,
	["ui.bgColor"] = true, ["ui.bgOpacity"] = true, ["ui.brightness"] = true, ["ui.matchAccent"] = true,
	["ui.classAccent"] = true, ["ui.matchFont"] = true, ["ui.border"] = true, ["ui.borderColor"] = true,
	["ui.borderAccent"] = true, ["ui.borderSize"] = true, ["ui.band"] = true, ["ui.shadow"] = true,
	["nav.arrowColor"] = true, ["nav.arrowNearColor"] = true, ["nav.mapIcons"] = true,
	["ui"] = true, ["nav"] = true, [""] = true,
	["nucleo.daltonico"] = true, ["nucleo.letraGrande"] = true, ["nucleo.letra"] = true, ["nucleo"] = true,
	["nucleo.bando"] = true, ["nucleo.altoContraste"] = true,
}
K.AJUSTES_ASPECTO = ASPECTO
-- Un color propio a la vez: elegir uno apaga sus rivales (el tuyo, el de tu
-- clase, el de EllesmereUI; para el borde, el tuyo o el acento).
local COLORES = { ["ui.accent"] = true, ["ui.borderColor"] = true }
-- Los ajustes que se excluyen: elegir uno de un grupo apaga los demás.
local RIVALES = {}
for _, grupo in ipairs({ { "ui.accent", "ui.matchAccent", "ui.classAccent" }, { "ui.borderColor", "ui.borderAccent" } }) do
	for _, ruta in ipairs(grupo) do
		local otros = {}
		for _, x in ipairs(grupo) do if x ~= ruta then otros[#otros + 1] = x end end
		RIVALES[ruta] = otros
	end
end
local function apagar(ruta)
	if COLORES[ruta] then
		if not tres(ajuste(ruta)) then return false end
		N.PonerAjuste(ruta, nil)
	else
		if not ajuste(ruta) then return false end
		N.PonerAjuste(ruta, false)
	end
	return true
end

local function aspectoCambio()
	PALETA = nil
	K.Repintar()
end
-- Vuelve a armar la paleta y repinta todo (tras cambiar algo que lee un
-- retoque, como el bando de prueba). Las ventanas que pinta el motor oyen ALFA_PALETA.
function K.Refrescar()
	aspectoCambio()
	if N.Emitir then pcall(N.Emitir, "ALFA_PALETA") end
end

-- La paleta se ensucia antes de guardarse el ajuste: quien lea un color
-- mientras se reparte el aviso ya lee la nueva.
local Base = rawget(_G, "AlfaBase")
if type(Base) == "table" and type(Base.AntesDePoner) == "function" then
	Base.AntesDePoner(function(ruta) if ASPECTO[ruta] or ruta == nil then PALETA = nil end end)
end
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(ruta, valor)
		local rivales = RIVALES[ruta]
		if rivales and N.PonerAjuste and (COLORES[ruta] and tres(valor) or not COLORES[ruta] and valor) then
			local cambio = false
			for _, r in ipairs(rivales) do cambio = apagar(r) or cambio end
			-- Cada rival apagado ya repintó con su propio aviso.
			if cambio then return end
		end
		if ASPECTO[ruta] then aspectoCambio() end
	end)
	N.Escuchar("ALFA_ASPECTO_EXTERNO", aspectoCambio)
end
-- Con la clase ya segura (al entrar) se lee otra vez la paleta (sus tokens de clase).
if N.AlConectar then N.AlConectar(aspectoCambio) end

---------------------------------------------------------------------------
-- Estilos (docs/KIT.md, "Estilos"): tres maneras de verse que se cambian en
-- un clic y lo repintan todo, el Kit y las ventanas del motor.
--   alfa     el diseño A: grafito, esquinas cortadas, el verde de La Jauría
--   clasico  el propio juego: los marcos y fondos del cuadro de diálogo y de
--            los cuadros de información, los botones rojos y la letra del
--            juego con sus títulos en oro (la piel "classic" del motor)
--   cristal  el diseño A con fondos de cristal (se ve el mundo detrás) y el
--            acento que elijas (K.ACENTOS)
-- Cada estilo recuerda su acento: al volver a uno, vuelve el suyo.
---------------------------------------------------------------------------
K.ESTILOS = {
	{ id = "alfa", piel = "alfa", nombre = "Alfa", icono = "ic-lobo",
		texto = "Grafito con esquinas cortadas y el verde de La Jauría. El de siempre." },
	{ id = "clasico", piel = "classic", nombre = "Clásico WoW", icono = "ic-ventana",
		texto = "Los marcos, fondos, botones y letras del propio juego, con títulos en oro." },
	{ id = "cristal", piel = "cristal", nombre = "Cristal", icono = "ic-apariencia",
		texto = "Fondos transparentes para ver el mundo detrás y el color de acento que elijas." },
	-- 1.3.0: la casa con su propio esquema y acento (Theme.ESTILOS_CASA)
	{ id = "nocturno", piel = "nocturno", nombre = "La Jauría nocturno", icono = "ic-lobo", acento = "plata",
		texto = "Azul de medianoche casi negro con detalles en plata de luna. Para cazar de noche." },
	{ id = "fogata", piel = "fogata", nombre = "Fogata", icono = "ic-lobo", acento = "brasa",
		texto = "Carbón cálido y el naranja de las brasas, como la manada junto al fuego." },
}
local ESTILO = {}
for _, e in ipairs(K.ESTILOS) do ESTILO[e.id] = e end
-- -> "alfa" | "clasico" | "cristal" | "nocturno" | "fogata"
-- El estilo sale solo de "ui.skin": "classic" es Clásico WoW, "cristal",
-- "nocturno" y "fogata" son ellos; lo demás (también las pieles viejas del
-- motor que ya no se ofrecen) es Alfa. Una lectura y una tabla: se lee
-- muchísimo (cada pintado, cada corte).
local ESTILO_DE = { classic = "clasico", cristal = "cristal", nocturno = "nocturno", fogata = "fogata" }
function K.Estilo()
	memoVale()
	if memoEstilo then return memoEstilo end
	local crudo = N.Ajuste and N.Ajuste("ui.skin")
	local e = type(crudo) == "string" and ESTILO_DE[crudo] or "alfa"
	if memoT then memoEstilo = e end
	return e
end
function K.Clasico() return K.Estilo() == "clasico" end
function K.Cristal() return K.Estilo() == "cristal" end
-- 1.3.0: si en este estilo se elige el acento (Cristal, nocturno, Fogata).
function K.EligeAcento() local e = K.Estilo() return e ~= "alfa" and e ~= "clasico" end

function K.DatosEstilo(id) return ESTILO[id or K.Estilo()] end
function K.NombreEstilo(id)
	local e = ESTILO[id]
	return e and K.L[e.nombre] or nil
end

local function memoria()
	local d = N.Datos and N.Datos("kit") or {}
	d.acentos = type(d.acentos) == "table" and d.acentos or {}
	return d.acentos
end

local function esColor(c) return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" end

-- Cambia de estilo. El acento propio del estilo que dejas se guarda y vuelve
-- el del estilo nuevo (nada si sigues el color de tu clase).
function K.SetEstilo(id)
	local e = ESTILO[id]
	if not (e and N.PonerAjuste and N.Ajuste) then return false end
	local antes = K.Estilo()
	if antes == id and N.Ajuste("ui.skin") == e.piel then return true end
	if not N.Ajuste("ui.classAccent") then
		local mem = memoria()
		local propio = N.Ajuste("ui.accent")
		mem[antes] = esColor(propio) and { propio[1], propio[2], propio[3] } or false
		local nuevo = mem[id]
		if esColor(nuevo) then
			N.PonerAjuste("ui.accent", { nuevo[1], nuevo[2], nuevo[3] })
		elseif esColor(propio) then
			N.PonerAjuste("ui.accent", nil)
		end
	end
	N.PonerAjuste("ui.skin", e.piel)
	return true
end

-- Los acentos para elegir (sobre todo en Cristal). El primero es el verde de
-- La Jauría: el acento de Alfa y de Cristal por omisión.
K.ACENTOS = {
	{ id = "jauria", nombre = "Verde de La Jauría", color = hex("8be04e") },
	{ id = "hielo", nombre = "Hielo", color = hex("6fd3ff") },
	{ id = "lavanda", nombre = "Lavanda", color = hex("b39cff") },
	{ id = "ambar", nombre = "Ámbar", color = hex("f0b34a") },
	{ id = "coral", nombre = "Coral", color = hex("ff7a68") },
	{ id = "rosa", nombre = "Rosa", color = hex("f590c8") },
	{ id = "luna", nombre = "Luna", color = hex("e6efe4") },
	-- 1.3.0: los acentos de fábrica de La Jauría nocturno y de Fogata
	{ id = "plata", nombre = "Plata de luna", color = hex("c8d3e6") },
	{ id = "brasa", nombre = "Brasa", color = hex("ff9a4d") },
}

-- El acento con el que viene un estilo: el de su tema (nocturno, fogata) o
-- el verde de La Jauría. -> { r, g, b }
function K.AcentoDeFabrica(id)
	id = id or K.Estilo()
	local casa = CASA[id]
	if casa and casa.acento then return casa.acento end
	return K.ACENTOS[1].color
end

-- Un color del Kit en un estilo que no es el de ahora (para quien viste
-- algo con otro estilo, como el chat): el de ahora sale del tema; los
-- estilos de la casa, de su esquema; los demás, del diseño A.
function K.ColorEstilo(id, token)
	if id == nil or id == K.Estilo() then return K.Color(token) end
	local casa = CASA[id]
	local esquema = casa and ESQUEMAS[casa.esquema]
	if esquema then
		if token == "acento" then
			local c = casa.acento
			return c[1], c[2], c[3], 1
		end
		local c = esquema[DEL_TEMA[token] or token]
		if type(c) == "table" then return c[1], c[2], c[3], c[4] or 1 end
	end
	local c = DISENO_A[token] or DISENO_A.texto
	return c[1], c[2], c[3], c[4] or 1
end

local function igual(a, b)
	if not (esColor(a) and esColor(b)) then return false end
	for i = 1, 3 do if math.abs(a[i] - b[i]) > 0.004 then return false end end
	return true
end
K.MismoColor = igual

-- Pone el acento: un { r, g, b } o un id de K.ACENTOS; nil vuelve al del estilo.
function K.SetAcento(c)
	if not (N.PonerAjuste) then return end
	-- Elegir cualquier acento deja de usar el color de la clase (si no, volver
	-- al verde de La Jauría no cambiaba nada).
	if N.Ajuste and N.Ajuste("ui.classAccent") then N.PonerAjuste("ui.classAccent", false) end
	if type(c) == "string" then
		for _, a in ipairs(K.ACENTOS) do if a.id == c then c = a.color end end
	end
	if not esColor(c) then N.PonerAjuste("ui.accent", nil) return end
	-- El acento de fábrica del estilo (el verde de La Jauría en Alfa y Cristal,
	-- la plata en nocturno, la brasa en Fogata) no se guarda como propio.
	if not K.Clasico() and igual(c, K.AcentoDeFabrica()) then N.PonerAjuste("ui.accent", nil) return end
	N.PonerAjuste("ui.accent", { c[1], c[2], c[3] })
end

-- El id de K.ACENTOS del acento de ahora, o nil (uno propio de otro color).
function K.AcentoActual()
	local r, g, b = K.Color("acento")
	for _, a in ipairs(K.ACENTOS) do if igual(a.color, { r, g, b }) then return a.id end end
	return nil
end

---------------------------------------------------------------------------
-- Letra: Inter (Alfa/Media/Fonts), con la escala de texto del jugador.
-- Coreano y chino usan la letra del juego; el ruso, Fira Sans cuando el
-- jugador eligió la letra del juego (la del juego no tiene el punto medio).
---------------------------------------------------------------------------
local FUENTES = "Interface\\AddOns\\Alfa\\Media\\Fonts\\"
local FAMILIAS = {
	inter = { regular = "Inter-Regular.ttf", medium = "Inter-Medium.ttf", semibold = "Inter-SemiBold.ttf" },
	fira = { regular = "FiraSans-Regular.ttf", medium = "FiraSans-Medium.ttf", semibold = "FiraSans-SemiBold.ttf" },
	opensans = { regular = "OpenSans-Regular.ttf", medium = "OpenSans-Regular.ttf", semibold = "OpenSans-Bold.ttf" },
}
local CJK = { zhCN = true, zhTW = true, koKR = true }

-- La escala tipográfica: { peso, tamaño }.
K.TIPO = {
	portada = { "semibold", 26 },    -- el título de una portada ("¿Qué hacemos hoy?")
	titulo = { "semibold", 18 },     -- título de ventana, de la acción recomendada
	subtitulo = { "semibold", 15 },  -- título de tarjeta
	encabezado = { "semibold", 13 }, -- encabezado de sección
	cuerpo = { "medium", 13 },       -- texto principal de filas
	texto = { "regular", 13 },       -- párrafos
	etiqueta = { "medium", 12 },     -- controles
	boton = { "semibold", 12 },      -- botones
	botonGrande = { "semibold", 14 },
	nota = { "regular", 12 },        -- descripciones
	pequeno = { "medium", 11 },      -- líneas secundarias
	insignia = { "semibold", 11 },   -- insignias y píldoras
	mayus = { "semibold", 10 },      -- sobretítulos en mayúsculas ("RECOMENDADO")
	numero = { "semibold", 13 },     -- contadores
	cifra = { "semibold", 22 },      -- números grandes
	-- 1.2.6: el globo de Lya, en grande o muy grande (lya.letra)
	globoGrande = { "medium", 15 },
	globoEnorme = { "medium", 18 },
	-- 1.2.7: el nombre grande del anuncio animado (Anuncio.lua)
	anuncio = { "semibold", 30 },
	-- 1.4.0 (77): el nombre en la franja de cine del anuncio (baja a `anuncio` si no cabe)
	cine = { "semibold", 36 },
}

local function letraDelJuego()
	return type(STANDARD_TEXT_FONT) == "string" and STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end
K.LetraDelJuego = letraDelJuego

function K.Cara(peso)
	local loc = GetLocale and GetLocale()
	if CJK[loc] then return letraDelJuego() end
	local clave = K.FamiliaLetra and K.FamiliaLetra() or (K.Clasico() and "game" or "inter")
	if clave == "game" then
		if loc ~= "ruRU" then return letraDelJuego() end
		clave = "fira"
	end
	local fam = FAMILIAS[clave] or FAMILIAS.inter
	return FUENTES .. (fam[peso] or fam.medium)
end

local function escalaTexto()
	local v = K.EscalaTexto and K.EscalaTexto()
	return type(v) == "number" and v or 1
end

-- El tamaño en pantalla de un rol (con la escala de texto del jugador).
function K.Tamano(rol)
	local spec = K.TIPO[rol] or K.TIPO.cuerpo
	-- 1.3.0: con «Letra más grande», un escalón más de la escala (Theme.Escalon).
	local base = K.Escalon and K.Escalon(spec[2]) or spec[2]
	return floor(base * escalaTexto() * 2 + 0.5) / 2
end

function K.Fuente(fs, rol)
	rol = rol or fs.alfaRol or "cuerpo"
	fs.alfaRol = rol
	local spec = K.TIPO[rol] or K.TIPO.cuerpo
	local tam = K.Tamano(rol)
	local ruta = fs.alfaEscritura or K.Cara(spec[1])
	local ok, cargo = pcall(fs.SetFont, fs, ruta, tam, "")
	if not (ok and cargo) then fs:SetFont(letraDelJuego(), tam, "") end
	-- La sombra: ninguna en Alfa; la dura del juego en Clásico WoW; una suave
	-- en Cristal, para leer sobre el mundo que se ve detrás.
	local estilo = K.Estilo()
	if estilo == "clasico" then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
	elseif estilo == "cristal" then
		-- 1.2.5: más suave (antes 0.55): se lee igual y se ve más fino.
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 0.4)
	else
		fs:SetShadowOffset(0, 0)
	end
end

-- Los roles de título: en Clásico WoW, el texto principal de estos roles va
-- en el oro de los títulos del juego (GameFontNormal).
local TITULARES = { portada = true, titulo = true, subtitulo = true, encabezado = true }
K.TITULARES = TITULARES

function K.ColorDeTexto(fs)
	local c = fs.alfaColor or "texto"
	if c == "texto" and TITULARES[fs.alfaRol] and K.Clasico() then return "titulo" end
	return c
end

local function pintarTexto(fs)
	K.Fuente(fs)
	fs:SetTextColor(K.Color(K.ColorDeTexto(fs)))
end

-- Un texto del Kit: rol de K.TIPO y color (token). Una línea por omisión.
function K.Texto(padre, rol, color, capa)
	local fs = padre:CreateFontString(nil, capa or "OVERLAY", "GameFontNormalSmall")
	fs.alfaRol, fs.alfaColor = rol or "cuerpo", color or "texto"
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	K.Pintar(fs, pintarTexto)
	K.TEXTOS[fs] = true
	return fs
end

---------------------------------------------------------------------------
-- 1.4.0: Forever no vuelve a acomodar un texto hasta que su texto cambia
-- (tras GX_RESTARTED, DISPLAY_SIZE_CHANGED, UI_SCALE_CHANGED o un cambio de
-- tamaño de UIParent, como al volver de Dos pantallas): se quedaba con la
-- medida de antes (grande, encimado o cortado). Tras uno de esos cambios,
-- cada texto del Kit a la vista se pinta y se escribe otra vez (lo mismo que
-- hace Bolsas con B.Refrescar), la ventana de Alfa también, y ALFA_PANTALLA
-- avisa a quien se acomoda solo (Hoy).
---------------------------------------------------------------------------
K.TEXTOS = setmetatable({}, { __mode = "k" })

local function otraVez(fs)
	if fs.HasFocus and fs:HasFocus() then return end
	local t = fs.GetText and fs:GetText()
	if issecretvalue and issecretvalue(t) then return end
	if type(t) == "string" and t ~= "" then
		fs:SetText(t .. " ")
		fs:SetText(t)
	end
end

-- -> cuántos textos se escribieron otra vez
function K.ReescribirTextos()
	local n = 0
	for fs in pairs(K.TEXTOS) do
		if fs.IsVisible and fs:IsVisible() then
			local ok = pcall(otraVez, fs)
			if ok then n = n + 1 end
		end
	end
	return n
end

function K.PantallaCambio()
	if InCombatLockdown and InCombatLockdown() and N.FueraDeCombate then
		return N.FueraDeCombate("kit.pantalla", K.PantallaCambio)
	end
	pcall(K.Repintar)
	local n = K.ReescribirTextos()
	local O = N.Ventana
	if O and O.frame and O.frame:IsShown() and K.ReescribirEn then pcall(K.ReescribirEn, O.frame) end
	if N.Emitir then pcall(N.Emitir, "ALFA_PANTALLA") end
	return n
end

local function pantallaLuego()
	if N.Una then N.Una("kit.pantalla", 0.2, K.PantallaCambio) else K.PantallaCambio() end
end
if N.Evento then
	for _, ev in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "GX_RESTARTED" }) do
		N.Evento(ev, pantallaLuego)
	end
end
if UIParent and UIParent.HookScript then UIParent:HookScript("OnSizeChanged", pantallaLuego) end

function K.ColorTexto(fs, color)
	fs.alfaColor = color
	local puesta = opacidadPuesta(fs)
	fs:SetTextColor(K.Color(K.ColorDeTexto(fs)))
	trasPintar(fs, puesta)
end

---------------------------------------------------------------------------
-- Mayúsculas que entienden UTF-8 (string.upper solo cambia la A-Z): las
-- letras con acento y las de otros alfabetos latinos (á é í ó ú ü ñ à è ç ö
-- ä ł ś ż č ř...) y el cirílico. Lo que no tiene mayúsculas (chino, coreano)
-- queda igual, y los códigos del juego (|c...|r, |T...|t, |H...|h) también.
--   K.Mayus("La Jauría") -> "LA JAURÍA"
---------------------------------------------------------------------------
local schar = string.char

local function mayusDe(c)
	local a, b = c:byte(1, 2)
	local cp = (a - 192) * 64 + (b - 128)
	local up = cp
	if cp >= 0xE0 and cp <= 0xFE and cp ~= 0xF7 then up = cp - 32      -- à..þ (sin ÷)
	elseif cp == 0xFF then up = 0x178                                   -- ÿ
	elseif cp == 0x131 then return "I"                                  -- ı (sin punto)
	elseif cp >= 0x100 and cp <= 0x137 then if cp % 2 == 1 then up = cp - 1 end   -- ā..ķ
	elseif cp >= 0x139 and cp <= 0x148 then if cp % 2 == 0 then up = cp - 1 end   -- ĺ..ň
	elseif cp >= 0x14A and cp <= 0x177 then if cp % 2 == 1 then up = cp - 1 end   -- ŋ..ŷ
	elseif cp >= 0x179 and cp <= 0x17E then if cp % 2 == 0 then up = cp - 1 end   -- ź ż ž
	elseif cp >= 0x430 and cp <= 0x44F then up = cp - 32                -- а..я
	elseif cp >= 0x450 and cp <= 0x45F then up = cp - 80                -- ѐ..џ (ё)
	end
	if up == cp then return c end
	return schar(192 + floor(up / 64), 128 + up % 64)
end

-- La A-Z por bytes (string.upper depende del locale de C y podría tocar
-- bytes de otras letras), y luego las letras de dos bytes.
local function mayusAscii(c) return schar(c:byte() - 32) end
local function mayusTexto(t)
	return (t:gsub("[a-z]", mayusAscii):gsub("[\195-\197\208\209][\128-\191]", mayusDe))
end

function K.Mayus(s)
	if s == nil then return "" end
	s = tostring(s)
	if not s:find("|", 1, true) then return mayusTexto(s) end
	local out, i, n = {}, 1, #s
	while i <= n do
		local j = s:find("|", i, true)
		if not j then
			out[#out + 1] = mayusTexto(s:sub(i))
			break
		end
		if j > i then out[#out + 1] = mayusTexto(s:sub(i, j - 1)) end
		local codigo = s:match("^|c%x%x%x%x%x%x%x%x", j) or s:match("^|T.-|t", j) or s:match("^|H.-|h", j)
			or s:match("^|[rhn|]", j) or "|"
		out[#out + 1] = codigo
		i = j + #codigo
	end
	return table.concat(out)
end

-- Pone el texto; un nombre en coreano o chino en un cliente latino toma la
-- letra del juego para esa escritura (sin ella saldrían cuadros).
function K.Escribir(fs, texto)
	-- Un texto secreto va tal cual: no se puede leer (1.2.0).
	if issecretvalue and issecretvalue(texto) then
		fs:SetText(texto)
		return
	end
	texto = texto ~= nil and tostring(texto) or ""
	local otra = K.LetraDeEscritura and K.LetraDeEscritura(texto) or nil
	if type(otra) ~= "string" then otra = nil end
	if otra ~= fs.alfaEscritura then
		fs.alfaEscritura = otra
		K.Fuente(fs)
	end
	-- 1.3.5: el mismo texto no se vuelve a poner (el juego lo mediría y
	-- acomodaría otra vez): las ventanas que se repintan seguido solo
	-- cambian lo que cambió. Se compara con lo que el texto tiene de verdad.
	-- (Lo que tenía antes puede ser secreto: eso no se compara.)
	if texto ~= "" and fs.GetText then
		local antes = fs:GetText()
		if not (issecretvalue and issecretvalue(antes)) and antes == texto then return end
	end
	fs:SetText(texto)
end

---------------------------------------------------------------------------
-- Medir. El cliente puede devolver nada antes del primer dibujo: siempre
-- un número.
---------------------------------------------------------------------------
-- 1.4.0: un número secreto del juego (en combate o mazmorras) no se usa: 'd'.
local function num(v, d)
	if issecretvalue and issecretvalue(v) then return d or 0 end
	return type(v) == "number" and v or (d or 0)
end
K.num = num

-- (1.3.8 revisión) El cursor en unidades de UIParent, medido desde su esquina
-- de abajo a la izquierda: con el escritorio de dos pantallas UIParent no
-- empieza en el borde de la pantalla y un menú anclado al cursor salía corrido.
-- Para SetPoint(punto, UIParent, "BOTTOMLEFT", x, y). -> x, y
function K.CursorEnUI()
	local x, y = 0, 0
	if GetCursorPosition then x, y = GetCursorPosition() end
	local U = UIParent
	local s = num(U and U.GetEffectiveScale and U:GetEffectiveScale(), 1)
	if s <= 0 then s = 1 end
	local l = num(U and U.GetLeft and U:GetLeft(), 0)
	local b = num(U and U.GetBottom and U:GetBottom(), 0)
	return num(x, 0) / s - l, num(y, 0) / s - b
end

function K.AnchoTexto(fs)
	if dormidos[fs] then despertarTexto(fs) end -- (1.7.2: con la letra de ahora)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	return ceil(num(w))
end

-- 1.4.5 (20): lo que mide un texto de una línea a `tam` puntos, por sus
-- letras (sin preguntarle al juego). Sirve de piso cuando el juego todavía
-- no lo dibujó y mide de menos (las pestañas en ruso salían «Оруж…»): las
-- letras del ruso y las mayúsculas son más anchas que las minúsculas latinas,
-- y el chino o el coreano ocupan casi un cuadro entero. Los códigos de color
-- y texturas no cuentan.
local function anchoLetra(c, sig)
	if c < 128 then
		if c == 32 then return 0.3 end
		-- 1.5.0: la «m» y la «w» miden casi un cuadro («Comment» salía «Comm…»).
		if c == 77 or c == 87 then return 1.0 end
		if c == 109 or c == 119 then return 0.9 end
		if c >= 65 and c <= 90 then return 0.72 end
		if c >= 97 and c <= 122 then return 0.56 end
		if c >= 48 and c <= 57 then return 0.62 end
		return 0.4
	end
	if c >= 0xE0 then return 1.0 end -- tres bytes: chino, coreano, japonés
	-- Cirílico: D0 80..D0 AF son las mayúsculas (Ё, А-Я).
	if c == 0xD0 and sig and sig <= 0xAF then return 0.78 end
	if c == 0xD0 or c == 0xD1 then return 0.68 end
	return 0.64 -- latinas con acento (á, ü, ß, ç...)
end

function K.AnchoEstimado(texto, tam)
	if issecretvalue and issecretvalue(texto) then return 0 end
	if type(texto) ~= "string" or texto == "" then return 0 end
	local t = texto:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  ")
	local w, i, n = 0, 1, #t
	while i <= n do
		local c = t:byte(i)
		w = w + anchoLetra(c, t:byte(i + 1))
		if c < 128 then i = i + 1
		elseif c >= 0xF0 then i = i + 4
		elseif c >= 0xE0 then i = i + 3
		elseif c >= 0xC0 then i = i + 2
		else i = i + 1 end
	end
	return ceil(w * num(tam, 12))
end

-- 1.4.2 (Toxic: «el tiempo sale del recuadro»): que un texto de una línea
-- quepa en `ancho`. Prueba los roles de la escala del Kit en orden (del más
-- grande al más chico, p. ej. { "cifra", "titulo", "subtitulo" }) y se queda con
-- el primero que cabe; si ni el más chico cabe, lo deja en ese con «…» al final
-- (el texto completo en su cuadro de ayuda). -> el rol que quedó, true si cupo
-- 1.4.7 (O15): recuerda el último texto, ancho y roles (y la generación del
-- pintado): lo mismo otra vez no vuelve a medir, solo pone el rol que quedó.
local function mismosRoles(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do if a[i] ~= b[i] then return false end end
	return true
end
function K.Encajar(fs, ancho, roles)
	ancho = max(1, floor(num(ancho, 1)))
	roles = type(roles) == "table" and roles or { fs.alfaRol or "cuerpo" }
	fs:SetWordWrap(false)
	if dormidos[fs] then despertarTexto(fs) end
	local texto = fs:GetText()
	local e = rawget(fs, "alfaEncajado")
	if e and not (issecretvalue and issecretvalue(texto)) and e.texto == texto and e.ancho == ancho and e.gen == K.genPintado
		and type(texto) == "string" and mismosRoles(e.roles, roles) then
		if fs.alfaRol ~= e.rol then K.Fuente(fs, e.rol) end
		fs:SetWidth(e.cupo and 0 or ancho)
		return e.rol, e.cupo
	end
	fs:SetWidth(0)
	local rol, cupo = roles[#roles], false
	for _, r in ipairs(roles) do
		if fs.alfaRol ~= r then K.Fuente(fs, r) end
		if K.AnchoTexto(fs) <= ancho then rol, cupo = r, true break end
	end
	-- (ni el más chico: se corta con «…» en vez de salirse)
	if not cupo then fs:SetWidth(ancho) end
	if type(texto) == "string" and not (issecretvalue and issecretvalue(texto)) then
		local copia = {}
		for i = 1, #roles do copia[i] = roles[i] end
		fs.alfaEncajado = { texto = texto, ancho = ancho, gen = K.genPintado, roles = copia, rol = rol, cupo = cupo }
	end
	return rol, cupo
end

function K.AltoTexto(fs)
	-- (1.7.8: un texto secreto no se compara con "": se mide igual)
	local t = fs:GetText()
	if not (issecretvalue and issecretvalue(t)) and (t == nil or t == "") then return 0 end
	if dormidos[fs] then despertarTexto(fs) end
	return ceil(num(fs:GetStringHeight()))
end

-- Un párrafo de `ancho`: lo envuelve y devuelve su alto.
function K.Parrafo(fs, ancho, lineas)
	fs:SetWidth(max(1, floor(ancho)))
	fs:SetWordWrap(true)
	if lineas then fs:SetMaxLines(lineas) end
	fs:SetJustifyV("TOP")
	return K.AltoTexto(fs)
end

-- Pone una letra con respaldo: si la del estilo no carga, la del juego (un
-- texto o una caja sin letra dan "Font not set" al escribirles).
function K.FuenteSegura(obj, cara, tam, banderas)
	local ok = obj:SetFont(cara, tam, banderas or "")
	if not ok and obj.SetFontObject then
		local caja = obj.GetObjectType and obj:GetObjectType() == "EditBox"
		obj:SetFontObject(caja and ChatFontNormal or GameFontNormal)
	end
end

-- 1.9.1: el número que el juego pone sobre una recarga (Cooldown), a la medida de su cuadro. La letra de fábrica es para
-- botones de 36 o más: en uno de 24, «1:32» se salía y tapaba al de junto. Y más de un minuto va corto («15 m» cabe).
function K.LetraRecarga(cd, lado)
	if type(cd) ~= "table" then return end
	if cd.SetCountdownAbbrevThreshold then pcall(cd.SetCountdownAbbrevThreshold, cd, 0) end
	local ok, fs = false, nil
	if cd.GetCountdownFontString then ok, fs = pcall(cd.GetCountdownFontString, cd) end
	if ok and type(fs) == "table" and fs.SetFont then
		K.FuenteSegura(fs, K.Cara("semibold"), max(8, min(16, floor(lado * 0.34))), "OUTLINE")
	end
end

-- Ajusta el ancho de un texto de una línea a lo que mide, sin pasar de `tope`.
function K.Ajustar(fs, tope)
	fs:SetWidth(0)
	local w = K.AnchoTexto(fs)
	if tope and w > tope then w = tope end
	fs:SetWidth(max(1, w + 1))
	return w
end

-- Un píxel de la pantalla en las unidades de `region` (1.4.8: del Kit).
function K.Pixel(region)
	local escala = 1
	if region and region.GetEffectiveScale then
		local ok, s = pcall(region.GetEffectiveScale, region)
		if ok and type(s) == "number" and not (issecretvalue and issecretvalue(s)) then escala = s end
	end
	local PU = rawget(_G, "PixelUtil")
	if type(PU) == "table" and type(PU.GetNearestPixelSize) == "function" then
		local ok, v = pcall(PU.GetNearestPixelSize, 1, escala, 1)
		if ok and type(v) == "number" and v > 0 then return v end
	end
	return 1
end

---------------------------------------------------------------------------
-- Íconos: los nombres son texturas de Alfa/Media/UI (ic-*, sec-*, lobo-*);
-- un número (fileID) o una ruta completa pasan tal cual.
---------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\Alfa\\Media\\UI\\"

function K.Ruta(nombre)
	if type(nombre) ~= "string" then return nombre end
	if nombre:find("\\", 1, true) or nombre:find("/", 1, true) then return nombre end
	return MEDIA .. nombre
end

-- Las variantes del lobo (tools/iconos.py): normal, atento, aullando, dormido, vacio.
function K.Lobo(variante) return MEDIA .. "lobo-" .. (variante or "normal") end

local function pintarIcono(t)
	if t.alfaColor then t:SetVertexColor(K.Color(t.alfaColor)) else t:SetVertexColor(1, 1, 1, 1) end
end

function K.SetIcono(t, nombre, color)
	t:SetTexture(K.Ruta(nombre))
	t.alfaColor = color
	K.Pintar(t, pintarIcono)
end

function K.Icono(padre, nombre, tam, color, capa)
	local t = padre:CreateTexture(nil, capa or "ARTWORK")
	t:SetSize(tam or 16, tam or 16)
	K.SetIcono(t, nombre, color)
	return t
end

-- Un rectángulo de color (líneas, rellenos planos).
function K.Plano(padre, color, capa, sub)
	local t = padre:CreateTexture(nil, capa or "BACKGROUND", nil, sub or 0)
	t:SetColorTexture(1, 1, 1, 1)
	t.alfaColor = color
	K.Pintar(t, pintarIcono)
	return t
end

function K.ColorPlano(t, color)
	t.alfaColor = color
	local puesta = opacidadPuesta(t)
	pintarIcono(t)
	trasPintar(t, puesta)
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------

-- Llama fn sin dejar que un error rompa la pieza (lo reporta).
function K.Llamar(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then N.Error(err) end
	return ok
end

-- Un temporizador que se puede cancelar (para búsquedas mientras escribes).
function K.Despues(seg, fn)
	-- (1.7.8: protegido y medido, N.Temporizador)
	return N.Temporizador(seg, fn)
end

-- La capa de Alfa (AlfaCapa: se oculta con "Ocultar Alfa"; motor/Alfa/Base/Capa.lua).
function K.Raiz()
	return N.Capa or UIParent
end
