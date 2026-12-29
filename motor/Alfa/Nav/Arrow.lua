-- Alfa - la flecha que te lleva (motor/Alfa/Nav/Arrow.lua). toxic3000 / La Jauría. GPL-3.0.
--
-- Un disco que gira hacia el destino y, debajo, la distancia, la meta (dos
-- renglones a lo más) y el tiempo; con una misión con tiempo, su cuenta entre
-- la distancia y la meta. Al acercarte pasa del color de lejos al de llegada;
-- al llegar le deja su lugar a la placa de llegada; en otro continente dice la
-- zona del destino, y donde el juego no da tu posición (el tranvía) lo avisa.
--
-- 1.5.0 (oleada 3): el núcleo de la flecha (sus piezas, los estilos, el giro
-- suavizado, los modos, la muestra del mundo, el arrastre y los ajustes) se
-- escribió de cero para Alfa: ya no queda nada del de Polestar. Lo demás del
-- archivo (placas de llegada y de la piedra, tarjetas de viaje, la flecha
-- encima de las ventanas, el latido) ya era de Alfa.
--
-- Estilos (nav.arrowStyle; «skin», el de fábrica, toma el de la piel del Kit):
--   dardo   1.8.0, el de fábrica (Alfa y Clásico WoW): el dardo con la huella de
--           Lya (Media/Nav/dardo-lya*, tools/flecha_dardo.py), girado: el dardo
--           teñido con su halo y la huella negra fija encima; al llegar, la
--           huella dentro del aro, como el lobo
--   lobo    la cabeza del lobo vista desde arriba, el hocico por punta
--           (Media/Nav/lobo-flecha*, tools/flecha_lobo.py), girada, sobre su
--           contorno oscuro; al llegar, la huella dentro del aro
--   3d      la flecha tendida en el suelo: una hoja de HOJA.n cuadros, uno por
--           rumbo (tools/media/nav/arrow3d.js), teñida, con su brillo encima
--   flat    el dardo plano con facetas, girado
--   halo, hearth  los dardos de las pieles (con su borde oscuro), girados; a
--           40 m toman el color de llegada; al llegar, un aro y una palomita
--
-- Lo que cuesta: nada escondida. A la vista, el mundo se mira cada CADA
-- segundos (según dónde estés) y el giro se mueve en cada cuadro sin crear
-- tablas: se suaviza el rumbo en el mapa (un muelle con GIRO.rigidez y un tope
-- de GIRO.tope por segundo) y tu orientación se quita en el acto, así que
-- girar la cámara mueve la flecha sin retraso y un destino nuevo la hace dar
-- la vuelta con calma. Lo que la esconde (sin destino, en vuelo, en una
-- mazmorra) lo revisa el repaso de cada segundo de N.Viaje. Con Alfa
-- escondido se esconde también, salvo «Conservar la flecha».
local ADDON = ...
local V = AlfaViaje
local function Tx(es) return V._p.T(es) end

local exp, sin, abs, floor, min, max, pi = math.exp, math.sin, math.abs, math.floor, math.min, math.max, math.pi
local TAU = 2 * pi
-- Un ángulo llevado a (-pi, pi].
local function normal(a)
	a = a % TAU
	return a > pi and a - TAU or a
end
local function nucleoKit()
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and Nu.Kit or nil
	return type(K) == "table" and K or nil
end
-- El tinte que dice «se puede mover» al pasar el ratón (el del Kit; sin él, uno dorado tenue).
local function lavadoMover()
	local K = nucleoKit()
	if K and type(K.Lavado) == "function" then return K.Lavado("mover") end
	return 1, 0.82, 0, 0.06
end

local RUTA_NAV = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\"
local RUTA_UI = "Interface\\AddOns\\" .. ADDON .. "\\Media\\UI\\"

-- Cada cuánto se mira el mundo, en segundos (1.4.8, O23: una muestra cuesta
-- tu posición, la ruta y los textos). Lejos la distancia cambia despacio y
-- parado no cambia nada (el giro de la cámara se ve igual en cada cuadro).
local CADA = {
	cerca = 0.05,                -- caminando, cerca del destino
	lejos = 0.12, lejosYd = 400, -- de camino, a más de lejosYd
	quieto = 0.25,               -- nada cambió desde la muestra de antes (estás parado)
	otro = 0.15,                 -- llegando, buscando, otro continente, sin posición, un tramo de viaje
}
local GIRO = { rigidez = 12, tope = 3.5 } -- el muelle del giro (1/s) y lo más que gira por segundo (rad, unos 200°)
local CERCA_YD = 250                      -- en estas yardas el color pasa del de lejos al de llegada
local DISCO, ANCHO, ALTO_TEXTO = 64, 200, 66 -- el disco; el marco entero (el disco y los renglones de abajo)

AlfaBase.Fabrica("nav", { arrowStyle = "skin", arrowMinimo = false,
	flechaPorPersonaje = true, viajeCompacto = true }) -- 1.4.0 (33, 69)
AlfaBase.AjusteLibre("nav", "arrowPos", "placasPos") -- dónde las pusiste

-- Lo de las pieles (halo, hearth): su dardo y su aro (en unidades del disco
-- de 64), las yardas a las que el dardo toma el color de llegada (40 m), el
-- borde oscuro de cada dardo (#17130E, de cerca #0B1A0C; #2A1A00) y cuándo
-- sale la palomita al llegar.
local PIEL = {
	estilo = { alfa = "dardo", halo = "halo", hearth = "hearth", forever = "hearth", blizzard = "hearth", classic = "dardo" },
	conHuella = { lobo = true, dardo = true }, -- 1.8.0: los que llegan con la huella en el aro
	dardo = 54, aro = 48, cercaYd = 43.7, palomitaTras = 0.6,
	borde = { halo = { 0.09, 0.075, 0.055 }, haloNear = { 0.043, 0.102, 0.047 }, hearth = { 0.165, 0.102, 0 } },
}
-- La hoja 3D: n cuadros en filas de `columnas`, cada uno de `celda` pixeles en
-- una textura de `lado` (lo mismo que LAYOUT en tools/media/nav/arrow3d.js).
local HOJA = { n = 100, columnas = 10, celda = 102, lado = 1024 }
local marco = CreateFrame("Frame", "AlfaNavArrow", UIParent)
marco:SetSize(ANCHO, DISCO + ALTO_TEXTO)
marco:SetFrameStrata("MEDIUM")
marco:SetClampedToScreen(true)
marco:SetMovable(true)
marco:RegisterForDrag("LeftButton")
marco:EnableMouse(true) -- se mueve arrastrando (con ui.lockHud, Mayús+arrastrar)
marco:Hide()

local disco = CreateFrame("Frame", nil, marco)
disco:SetSize(DISCO, DISCO)
disco:SetPoint("TOP", marco, "TOP", 0, 0)

-- El tinte de «se puede mover», detrás de lo que toma el ratón mientras está encima.
local lavado = marco:CreateTexture(nil, "BACKGROUND", nil, -8)
lavado:SetColorTexture(lavadoMover())
lavado:Hide()

-- Solo el disco toma el ratón: los renglones de abajo se tragarían los clics
-- y arrastres que iban al mundo (más con la flecha grande). Sin disco (otro
-- continente, sin posición) los renglones son lo único que hay: entonces ellos.
local function tomarRaton(conDisco)
	local lado = conDisco and (ANCHO - DISCO) / 2 or 0
	marco:SetHitRectInsets(lado, lado, conDisco and 0 or DISCO, conDisco and ALTO_TEXTO or 0)
	lavado:ClearAllPoints()
	if conDisco then
		lavado:SetAllPoints(disco)
		return
	end
	lavado:SetPoint("TOPLEFT", marco, "TOPLEFT", 0, -DISCO)
	lavado:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", 0, 0)
end
tomarRaton(true)

-- Las piezas del disco, en el orden en que se dibujan las de la misma capa:
-- nombre, textura, capa, subcapa, lado, mezcla, si empieza escondida.
local P = {}
for _, d in ipairs({
	{ "brillo", RUTA_NAV .. "arrow-glow", "BACKGROUND", nil, DISCO * 1.25, "ADD" },
	{ "cuerpo", RUTA_NAV .. "arrow", "ARTWORK", nil, DISCO },
	{ "faceta", RUTA_NAV .. "arrow-facet", "ARTWORK", 1, DISCO },
	{ "hoja", RUTA_NAV .. "arrow3d", "ARTWORK", nil, DISCO * 1.5 },
	{ "hojaLuz", RUTA_NAV .. "arrow3d-spec", "ARTWORK", 2, DISCO * 1.5, "ADD" },
	{ "resplandor", RUTA_NAV .. "glow", "BACKGROUND", nil, DISCO * 1.4, "ADD" },
	{ "aro", RUTA_NAV .. "arrived", "ARTWORK", nil, DISCO },
	-- la flecha de Alfa: el contorno oscuro debajo, el lobo encima; al llegar, la huella
	{ "loboBorde", RUTA_NAV .. "lobo-flecha-borde", "ARTWORK", 0, DISCO * 0.95, nil, true },
	{ "lobo", RUTA_NAV .. "lobo-flecha", "ARTWORK", 1, DISCO * 0.95, nil, true },
	{ "huella", RUTA_NAV .. "lobo-llegada", "ARTWORK", 2, DISCO * 0.5, nil, true },
	-- 1.8.0: el dardo de Lya: lo teñido (el dardo y su halo) y encima lo fijo (la huella y el contorno)
	{ "dardoLya", RUTA_NAV .. "dardo-lya", "ARTWORK", 0, DISCO * 0.95, nil, true },
	{ "dardoLyaHuella", RUTA_NAV .. "dardo-lya-huella", "ARTWORK", 1, DISCO * 0.95, nil, true },
	-- los dardos de las pieles y su llegada (el velo del Halo bajo el aro)
	{ "dardo", RUTA_UI .. "dart", "ARTWORK", nil, PIEL.dardo, nil, true },
	{ "dardoBorde", RUTA_UI .. "dart-edge", "ARTWORK", 1, PIEL.dardo, nil, true },
	{ "velo", RUTA_UI .. "circle", "BACKGROUND", nil, PIEL.aro - 2, nil, true },
	{ "aroPiel", RUTA_UI .. "skin-ring", "ARTWORK", nil, PIEL.aro * 60 / 48, nil, true }, -- el aro es 48 de las 60 unidades
	{ "palomita", RUTA_UI .. "skin-check", "ARTWORK", 1, PIEL.aro * 60 / 48, nil, true },
	-- un tramo de viaje (piedra, portal, vuelo, barco, elevador) no tiene a dónde
	-- apuntar: el disco enseña qué hacer, en el acento
	{ "tramo", nil, "ARTWORK", nil, DISCO * 0.6, nil, true },
}) do
	local t = disco:CreateTexture(nil, d[3], nil, d[4])
	if d[2] then t:SetTexture(d[2]) end
	t:SetSize(d[5], d[5])
	t:SetPoint("CENTER")
	if d[6] then t:SetBlendMode(d[6]) end
	if d[7] then t:Hide() end
	P[d[1]] = t
end
local aro, resplandor, huella, velo, aroPiel, palomita, icoTramo = P.aro, P.resplandor, P.huella, P.velo, P.aroPiel, P.palomita, P.tramo
local ICONO_TRAMO = { hearth = "icon-hearth", teleport = "icon-use", fly = "icon-fly", boat = "icon-boat", zeppelin = "icon-boat",
	tram = "icon-boat", portal = "icon-gate", lift = "icon-lift" }

-- Los renglones bajo el disco.
local function renglon(debajoDe, separa)
	local fs = marco:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	fs:SetPoint("TOP", debajoDe, "BOTTOM", 0, separa)
	fs:SetJustifyH("CENTER")
	return fs
end
local txtDist = renglon(disco, -12) -- lejos de la punta del dardo y de la sombra de la flecha 3D
-- La cuenta de una misión con tiempo (alDiaCuenta): entre la distancia y la meta.
local txtCuenta = renglon(txtDist, -4)
txtCuenta:Hide()
-- La meta: tan ancha como el renglón más largo de la distancia («Usa tu piedra
-- a El Cruce: te ahorras 3 min»), así un nombre de misión así de largo cabe en
-- uno; si no, dos (#1581).
local ANCHO_META = 300
local txtMeta = renglon(txtDist, -5)
txtMeta:SetWidth(ANCHO_META)
txtMeta:SetWordWrap(true)
txtMeta:SetMaxLines(2)
local txtEta = renglon(txtMeta, -4)

---------------------------------------------------------------------------
-- Alfa 1.4.0 (2, bug que Toxic vio en el juego): «Consigue Mena de estaño de
-- Filón de estaño» se salía de su renglón y el juego la cortaba a medias. La
-- meta cabe siempre en META_LINEAS renglones de LABEL_WIDTH: si no cabe, se
-- acorta por palabras con un «…» limpio (nunca a media letra ni a media
-- clave de color). Con un aviso debajo («Pueblo enemigo»), la meta va en un
-- renglón y el aviso en el otro. Entera sale en el cuadro al pasar el ratón.
--   Arrow.AcortarMeta(texto) -> lo que cabe     Arrow.Meta() -> mostrada, entera
---------------------------------------------------------------------------
local Meta = { entera = "", mostrada = "" } -- lo que dice la meta entera y lo que se ve
local ponerMeta, acortarMeta, acortarCon
do
local META_LINEAS = 2
local META_HOLGURA = 0.9 -- lo que de verdad se llena de un renglón al envolver por palabras
local PUNTOS = "\226\128\166" -- «…»
local medidor = marco:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
medidor:Hide()

local function anchoTexto(t, fuente)
	local f, s, fl = (fuente or txtMeta):GetFont()
	if f then pcall(medidor.SetFont, medidor, f, s, fl or "") end
	medidor:SetText(t)
	local w = medidor.GetUnboundedStringWidth and medidor:GetUnboundedStringWidth() or medidor:GetStringWidth()
	return tonumber(w) or 0
end

-- Cierra una clave de color que quedó abierta al cortar.
local function cerrarColor(t)
	local abiertas = 0
	for c in t:gmatch("|([cr])") do
		if c == "c" then abiertas = abiertas + 1 elseif abiertas > 0 then abiertas = abiertas - 1 end
	end
	return abiertas > 0 and (t .. "|r") or t
end

-- Lo más largo de `t` que mide como mucho `tope`, con «…» al final.
local function cortarA(t, tope, fuente)
	if anchoTexto(t, fuente) <= tope then return t end
	local palabras = {}
	for p in t:gmatch("%S+") do palabras[#palabras + 1] = p end
	local hecho = ""
	for i, p in ipairs(palabras) do
		local prueba = i == 1 and p or (hecho .. " " .. p)
		if anchoTexto(cerrarColor(prueba) .. PUNTOS, fuente) > tope then break end
		hecho = prueba
	end
	if hecho == "" then
		-- Una sola palabra larguísima: por letras (UTF-8 entero, sin partir una letra).
		local letras = {}
		for ch in (palabras[1] or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do letras[#letras + 1] = ch end
		for i = 1, #letras do
			local prueba = table.concat(letras, "", 1, i)
			if anchoTexto(prueba .. PUNTOS, fuente) > tope then break end
			hecho = prueba
		end
	end
	-- Sin coma ni dos puntos colgando antes del «…».
	hecho = hecho:gsub("[%s,;:%-]+$", "")
	return cerrarColor(hecho) .. PUNTOS
end

-- 1.4.0 (76): un renglón de cualquier texto de la flecha, con la letra de `fs`.
function acortarCon(fs, t, ancho)
	if not AlfaBase.Texto(t) then return t end -- (1.7.8: el secreto primero)
	return cortarA(t, ancho, fs)
end

function acortarMeta(texto)
	if issecretvalue and issecretvalue(texto) then return texto end -- (1.7.8: el secreto primero)
	texto = type(texto) == "string" and texto or ""
	if texto == "" then return texto end
	local renglon = ANCHO_META * META_HOLGURA
	local partes = {}
	for p in (texto .. "\n"):gmatch("(.-)\n") do partes[#partes + 1] = p end
	-- ¿Cuántos renglones pide cada parte?
	local total = 0
	for _, p in ipairs(partes) do total = total + math.max(1, math.ceil(anchoTexto(p) / renglon)) end
	if total <= META_LINEAS then return texto end
	if #partes == 1 then return cortarA(texto, renglon * META_LINEAS) end
	-- La meta en un renglón, lo demás (el aviso) en el que queda.
	local meta = cortarA(partes[1], renglon)
	local resto = table.concat(partes, " ", 2)
	return meta .. "\n" .. cortarA(resto, renglon * (META_LINEAS - 1))
end

-- Todo lo que va en el renglón de la meta pasa por aquí.
function ponerMeta(texto)
	texto = texto or ""
	if issecretvalue and issecretvalue(texto) then
		Meta.entera, Meta.mostrada = "", ""
		txtMeta:SetText(texto)
		return
	end
	if texto == Meta.entera and txtMeta:GetText() == Meta.mostrada then return end
	Meta.entera = texto
	Meta.mostrada = acortarMeta(texto)
	txtMeta:SetText(Meta.mostrada)
end
end

-- Sube o baja al piso del destino (V.Piso), a la izquierda de la distancia.
local icoPiso = marco:CreateTexture(nil, "OVERLAY")
icoPiso:SetSize(12, 12)
icoPiso:SetPoint("RIGHT", txtDist, "LEFT", -3, 0)
icoPiso:Hide()

-- La flecha para los demás (los nombres de campo de siempre: el banco, Acomodar, Alfa_Rutas/Flecha.lua...).
local Arrow = {
	AcortarMeta = acortarMeta, AcortarA = acortarCon, Meta = function() return Meta.mostrada, Meta.entera end,
	frame = marco, dial = disco, mover = lavado, distText = txtDist, timerText = txtCuenta, labelText = txtMeta,
	etaText = txtEta, floorIcon = icoPiso, legIcon = icoTramo,
	body = P.cuerpo, facet = P.faceta, glow = P.brillo, sheet = P.hoja, sheetSpec = P.hojaLuz, ring = aro, halo = resplandor,
	dart = P.dardo, dartEdge = P.dardoBorde, skinRing = aroPiel, skinCheck = palomita, skinDisc = velo,
	wolf = P.lobo, wolfEdge = P.loboBorde, wolfPaw = huella,
	lyaDart = P.dardoLya, lyaDartPaw = P.dardoLyaHuella, -- 1.8.0
}
V.Flecha = function() return Arrow end

-- La hoja 3D: el cuadro de un giro (radianes, a la izquierda, 0 = de frente;
-- el cuadro i es la flecha girada i/HOJA.n de vuelta) y sus coordenadas, ya
-- hechas una vez para los HOJA.n cuadros (izquierda, derecha, arriba, abajo).
local HOJA_UV = {}
do
	local k = HOJA.celda / HOJA.lado
	for i = 0, HOJA.n - 1 do
		local c = i % HOJA.columnas
		local f = (i - c) / HOJA.columnas
		HOJA_UV[i] = { c * k, (c + 1) * k, f * k, (f + 1) * k }
	end
end
local function hojaDe(a)
	local i = floor(a % TAU * HOJA.n / TAU + 0.5)
	return i >= HOJA.n and i - HOJA.n or i
end
Arrow.Hoja = hojaDe
function Arrow.HojaCoords(i)
	local uv = HOJA_UV[i] or HOJA_UV[0]
	return uv[1], uv[2], uv[3], uv[4]
end
-- 1.4.9: los colores de la flecha con los del Kit (los mismos tokens del tema:
-- arrow, arrowNear, text...); antes de que cargue el núcleo, los de siempre.
do
	-- (los mismos nombres que tenía la paleta de la flecha; otro nombre era el
	-- color del texto, y así se queda: «npc» y «textMuted» salían en «text»)
	local RESPALDO = {
		arrow = { 0.902, 0.729, 0.4 }, arrowNear = { 0.42, 0.85, 0.6 }, arrowText = { 0.902, 0.729, 0.4 },
		arrowNearText = { 0.42, 0.85, 0.6 }, text = { 0.969, 0.973, 0.992 }, textDim = { 0.765, 0.793, 0.868 },
		place = { 0.96, 0.68, 0.52 }, ink = { 1, 1, 1 }, shade = { 0, 0, 0 },
	}
	function Arrow.RGB(nombre)
		if not RESPALDO[nombre] then nombre = "text" end
		local N = rawget(_G, "AlfaNucleo")
		local K = type(N) == "table" and N.Kit or nil
		if type(K) == "table" and type(K.Color) == "function" then
			local r, g, b = K.Color(nombre)
			if type(r) == "number" then return r, g, b end
		end
		local c = RESPALDO[nombre] or RESPALDO.text
		return c[1], c[2], c[3]
	end
	-- 1.5.1: el velo bajo la llegada del Halo, del Kit (el token «velo»: scrim del
	-- estilo); antes del núcleo, el café oscuro de siempre. -> r, g, b, a
	function Arrow.ColorVelo()
		local N = rawget(_G, "AlfaNucleo")
		local K = type(N) == "table" and N.Kit or nil
		if type(K) == "table" and type(K.Color) == "function" then
			local r, g, b = K.Color("velo")
			if type(r) == "number" then return r, g, b, 0.45 end
		end
		return 0.031, 0.024, 0.016, 0.45
	end
end

---------------------------------------------------------------------------
-- El estado de la flecha (números y banderas: nada se crea en cada cuadro)
---------------------------------------------------------------------------
local modo              -- "travel" | "arrived" | "search" | "far" | "instruction" | "nopos" | nil
local acumulado = 0     -- segundos desde la última muestra
local giroVisto = 0     -- el giro en pantalla (el rumbo menos tu orientación)
local rumboMeta = 0     -- a dónde va el rumbo (del mapa si se sabe tu orientación; si no, el giro)
local rumbo = 0         -- el rumbo suavizado
local conRumbo = false  -- ya hubo un rumbo
local enMapa = false    -- rumboMeta y rumbo son del mapa (se sabe tu orientación)
local function orientacion()
	local Cl = AlfaBase.Cliente
	return Cl and Cl.Orientacion and Cl.Orientacion() or nil
end
local ydVistas, etaVista   -- lo último escrito en la distancia y en el tiempo
local pisoVisto            -- la flecha de piso a la vista ("up" | "down") o nil
local distAntes, cierre = nil, 0 -- la distancia de la muestra de antes y con qué velocidad te acercas
local enLlegada = 0        -- segundos desde la llegada (la palomita de las pieles)
local conTiempo = true     -- nav.arrowEta
local minimo = false       -- Alfa 1.3.9: nav.arrowMinimo, solo la flecha y la distancia
local rutaVista = -1       -- la versión de la ruta que dice la meta; -1 = la meta del destino
local caminataVista = -1   -- la versión de la ruta de una caminata sola cuyo aviso ya se pidió
local AVISO_SEG = 8        -- lo que dura el aviso «Pueblo enemigo» bajo su tramo
local aviso, avisoHasta    -- ese aviso y hasta cuándo (GetTime)
local estilo = "3d"        -- nav.arrowStyle, ya resuelto
local hojaVista = -1       -- el cuadro de la hoja 3D en pantalla (-1 = ninguno todavía)

-- El aviso del destino mismo (`warning` de V.Destino: una mazmorra que se
-- entra por tierra enemiga) va bajo la meta mientras sea el destino.
-- 1.6.2 (cuevas, pedido de Toxic): si el camino de la flecha acaba bajo tierra (V.CuevaDe, Senderos.lua),
-- la meta lo dice: antes de entrar, que la flecha va a la entrada; ya dentro, que sigas por la cueva.
-- -> "fuera" | "dentro" | nil
-- (Forjaz y Entrañas están bajo tierra, pero son ciudades: ahí no se habla de cuevas)
-- (todo en Arrow.Cueva: el archivo ya está en el tope de 200 locales de Lua)
Arrow.Cueva = { CAPITALES = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true } }
function Arrow.Cueva.EnCiudad(t)
	local m = t and tonumber(t.map)
	if not m then return false end
	if Arrow.Cueva.CAPITALES[m] then return true end
	local f = C_Map and C_Map.IsCityMap
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, m)
	return ok and si == true
end
function Arrow.Cueva.Estado()
	if Arrow.Cueva.EnCiudad(V.DestinoActual()) then return nil end
	local g = V.CaminoFlecha and V.CaminoFlecha()
	local cv = g and g.pts and V.CuevaDe and V.CuevaDe(g.pts)
	if not cv then return nil end
	if cv.dentro then return "dentro" end
	-- (ya entraste por el camino de antes: tu piso va bajo tierra o por dentro)
	local Se = V._p and V._p.Senderos
	local R, C, k
	if V.MiPiso then R, C, k = V.MiPiso() end
	if type(R) == "number" and type(C) == "number" and type(k) == "number" and Se and g.c and (Se.BajoTierra(g.c, R, C, k) or Se.InteriorDe(g.c, R, C, k) == true) then return "dentro" end
	return "fuera"
end
-- (cada segundo, mientras hay cueva: lo de «ya dentro» cambia al caminar, sin camino nuevo)
function Arrow.Cueva.Revisar()
	if Arrow.Cueva.vista == nil then return end
	local ahora = GetTime()
	if ahora < (Arrow.Cueva.prox or 0) then return end
	Arrow.Cueva.prox = ahora + 1
	Arrow.Cueva.AlCamino()
end
function Arrow.Cueva.Linea()
	local e = Arrow.Cueva.Estado()
	if e == "fuera" then return Tx("En una cueva: la flecha va a la entrada") end
	if e == "dentro" then return Tx("Ya en la cueva: sigue la flecha") end
	return nil
end
Arrow.EstadoCueva, Arrow.LineaCueva = Arrow.Cueva.Estado, Arrow.Cueva.Linea

local function conAvisoDestino(texto)
	local t = V.DestinoActual()
	local av = t and t.warning
	local cv = Arrow.Cueva.Linea()
	if cv then av = av and (av .. "\n" .. cv) or cv end
	if not av then return texto end
	return texto ~= "" and (texto .. "\n" .. av) or av
end

-- La meta con ruta: lo que pide el tramo de ahora y, debajo mientras dura,
-- el aviso de la caminata («Pueblo enemigo»).
local function textoRuta(T)
	local texto = conAvisoDestino(T.CurrentLabel() or "")
	if not aviso then return texto end
	return texto ~= "" and (texto .. "\n" .. aviso) or aviso
end

local tr, tg, tb = Arrow.RGB("arrow") -- el último tinte de la flecha

-- El renglón del tiempo: el color del texto al 80%.
local function colorEta()
	local r, g, b = Arrow.RGB("text")
	txtEta:SetTextColor(r, g, b, 0.8)
end

local function esPiel() return estilo == "halo" or estilo == "hearth" end

-- Qué piezas son de cada estilo mientras vas de camino, y cuáles giran.
local DE_CAMINO = { P.lobo, P.loboBorde, P.cuerpo, P.faceta, P.brillo, P.hoja, P.hojaLuz, P.dardo, P.dardoBorde,
	P.dardoLya, P.dardoLyaHuella }
local GIRAN = {
	dardo = { P.dardoLya, P.dardoLyaHuella },
	lobo = { P.lobo, P.loboBorde },
	flat = { P.cuerpo, P.faceta, P.brillo },
	["3d"] = { P.hoja, P.hojaLuz },
	halo = { P.dardo, P.dardoBorde },
	hearth = { P.dardo, P.dardoBorde },
}
local SUYAS = {}
for e, lista in pairs(GIRAN) do
	SUYAS[e] = {}
	for _, t in ipairs(lista) do SUYAS[e][t] = true end
end

-- Gira la flecha del estilo: la 3D cambia de cuadro (solo si es otro); las
-- demás giran sus piezas.
local function girar(a)
	if estilo == "3d" then
		local i = hojaDe(a)
		if i == hojaVista then return end
		hojaVista = i
		local uv = HOJA_UV[i]
		P.hoja:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
		P.hojaLuz:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
		return
	end
	local lista = GIRAN[estilo]
	for i = 1, #lista do lista[i]:SetRotation(a) end
end

-- Las piezas del estilo a la vista (de camino) o ninguna.
local function verFlecha(si)
	local suyas = si and SUYAS[estilo] or nil
	for i = 1, #DE_CAMINO do
		local t = DE_CAMINO[i]
		t:SetShown(suyas ~= nil and suyas[t] == true)
	end
end

-- La llegada de las pieles: el aro, el velo debajo (solo el Halo) y la
-- palomita, que sale después (PIEL.palomitaTras, en el cuadro). -> si es de piel.
local function llegadaPiel(si)
	local suya = si and esPiel()
	aroPiel:SetShown(suya)
	velo:SetShown(suya and estilo == "halo")
	palomita:SetShown(false)
	return suya
end
---------------------------------------------------------------------------
-- Alfa 1.2.9/1.2.10: la llegada con la cara de La Jauría. Al llegar (o al
-- buscar en un área) el aro y la huella de antes se van: en su lugar sale una
-- placa de Alfa entera. A la izquierda un medallón con el lobo (atento y
-- olfateando cuando hay que buscar; aullando cuando llegaste) con su halo que
-- respira; a la derecha, en mayúsculas y en el color de llegada, «Busca por
-- aquí» o «Llegaste», lo que hay que hacer en palabras llanas (el texto de la
-- meta; el de nivel, «Sube al nivel 30: te falta 20%»), el avance como un
-- rastro de huellas («4 de 6») o una barra con su porcentaje (experiencia), y
-- en un área con varios lugares el botón «Siguiente lugar» (fuera de combate;
-- en combate no toma el ratón: el clic en la flecha sigue sirviendo). Entra
-- subiendo. La letra, el panel y los colores son los del Kit de Alfa
-- (AlfaNucleo.Kit, se lee al llegar: el núcleo carga después del motor). Sin
-- el Kit, la llegada de antes.
--
-- 1.3.1: la placa sin nada que contar no se queda. Con avance que seguir
-- (las huellas o la barra: «1 de 10», la experiencia) se queda mientras dure,
-- como antes. Sin él («Completa “Campamento básico: Peletería”», un
-- «Llegaste» suelto) entra, se queda QUEDA (1.3.9: con «Siguiente lugar» se
-- queda, y la flecha sigue tomando el clic mientras haya otro lugar)
-- segundos y se desvanece sola; solo vuelve, un rato más corto
-- (QUEDA_CAMBIO), cuando cambia lo que dice de verdad: otro paso, otro
-- destino o el estado (su firma), y si aparece un avance vuelve y se queda.
-- Un repintado igual no la trae de vuelta. Al irte (la flecha vuelve a
-- apuntar) se olvida: al llegar a otro lugar sale entera, como siempre. Ya
-- ida, la flecha tampoco toma el ratón (no queda un área invisible que atrape
-- clics). Se ancla una vez (solo se mueve mientras entra) y con
-- ui.reduceMotion ni sube, ni respira, ni olfatea: solo aparece y se va con
-- un fundido corto.
---------------------------------------------------------------------------
local llegada        -- la placa (se arma la primera vez)
local llegadaVista = false -- en modo llegada (la placa a la vista o ya ida)
local piedraVista = false  -- 1.3.3: la placa dice «usa tu piedra de hogar» (pintarPiedra)
local PLACA_ANCHO = 264   -- la placa entera
local PLACA_PAD = 12      -- su margen (1.5.1: K.ESP.m de la rejilla del Kit; antes 10)
local MEDALLA = 46        -- el círculo del lobo, a la izquierda
local COLUMNA = PLACA_ANCHO - PLACA_PAD * 3 - MEDALLA -- lo que queda para el texto
local HUELLAS_MAX = 8
-- 1.4.0 (79): la placa crece con lo que dice: más ancha (hasta Arrow.PL.MAX) y,
-- si aún no cabe, más líneas. Nunca «te ahorras 2 min…».
-- (todo en Arrow.PL, sin locales nuevos: el archivo ya roza el tope de 200 de Lua)
Arrow.PL = { MAX = 360, LINEAS = 3, TOPE = 6 } -- ancho tope; líneas antes de ensanchar; líneas tope

-- 1.4.0 (78/79): las placas (llegada, piedra de hogar, viaje) tienen su
-- propia ancla, AlfaNavPlacas. De fábrica va arriba del disco (la placa
-- ocupa el lugar de la flecha, como siempre); si la mueves («Acomodar la
-- pantalla» o Mayús+arrastre), nav.placasPos la deja aparte de la flecha.
-- «Volver a su lugar» la junta otra vez con ella.
Arrow.PL.ancla = CreateFrame("Frame", "AlfaNavPlacas", UIParent)
Arrow.PL.ancla:SetSize(PLACA_ANCHO, 72)
Arrow.PL.ancla:SetFrameStrata("MEDIUM")
Arrow.PL.ancla:SetClampedToScreen(true)
Arrow.PL.ancla:EnableMouse(false)
function Arrow.PL.aparte()
	local p = AlfaBase.Ajuste("nav.placasPos")
	return type(p) == "table" and type(p.point) == "string"
end
function Arrow.PL.poner()
	Arrow.PL.ancla:ClearAllPoints()
	local p = AlfaBase.Ajuste("nav.placasPos")
	if type(p) == "table" and type(p.point) == "string" then
		Arrow.PL.ancla:SetPoint(p.point, UIParent, p.relPoint or p.point, tonumber(p.x) or 0, tonumber(p.y) or 0)
	else
		Arrow.PL.ancla:SetPoint("TOP", disco, "TOP", 0, 0)
	end
	-- La que está a la vista, a su lugar nuevo (solo se ancla al entrar).
	for _, nombre in ipairs({ "AlfaNavLlegada", "AlfaNavViaje" }) do
		local f = rawget(_G, nombre)
		if type(f) == "table" and f.IsShown and f:IsShown() then
			f:ClearAllPoints()
			Arrow.PL.anclar(f, nombre == "AlfaNavViaje" and f.alfaAbajo or false, 0)
		end
	end
end
-- La placa a la vista se ancla a ella; con la flecha, la tarjeta del camino
-- (abajo) va debajo del disco.
function Arrow.PL.anclar(f, abajo, dy)
	dy = dy or 0
	if Arrow.PL.aparte() then
		f:SetPoint("TOP", Arrow.PL.ancla, "TOP", 0, dy)
	elseif abajo then
		f:SetPoint("TOP", disco, "BOTTOM", 0, -6 + dy)
	else
		f:SetPoint("TOP", disco, "TOP", 0, dy)
	end
end
Arrow.PL.poner()
-- La placa a la vista (llegada, piedra o viaje), o nil.
function Arrow.PL.vista()
	for _, nombre in ipairs({ "AlfaNavLlegada", "AlfaNavViaje" }) do
		local f = rawget(_G, nombre)
		if type(f) == "table" and f.IsVisible and f:IsVisible() and not f.alfaOculta and not f.alfaCerrada then return f end
	end
	return nil
end
Arrow.PlacaVista = Arrow.PL.vista
-- Las deja aparte justo donde están ahora (al empezar a moverlas solas).
function Arrow.SepararPlacas()
	if Arrow.PL.aparte() then return true end
	local src = Arrow.PL.vista() or Arrow.PL.ancla
	local l, t = src:GetLeft(), src:GetTop()
	if type(l) ~= "number" or type(t) ~= "number" then return false end
	local us = UIParent:GetEffectiveScale()
	local k = (src:GetEffectiveScale() or 1) / ((us and us > 0) and us or 1)
	local ul, ub = UIParent:GetLeft() or 0, UIParent:GetBottom() or 0
	-- (en la escala de la flecha, la misma del ancla)
	AlfaBase.PonerAjuste("nav.placasPos", { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = math.floor(l - ul / k + 0.5), y = math.floor(t - ub / k + 0.5) })
	return true
end
-- El ancla mide lo que la placa (para el recuadro de «Acomodar la pantalla»).
function Arrow.PL.medir(f)
	local w, h = f:GetWidth(), f:GetHeight()
	if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then Arrow.PL.ancla:SetSize(w, h) end
end
Arrow.placas, Arrow.PonerPlacas, Arrow.PlacasAparte = Arrow.PL.ancla, Arrow.PL.poner, Arrow.PL.aparte
-- 1.4.0: qué tramo es (el mismo viaje aunque Travel rehaga el plan).
function Arrow.PL.claveTramo(leg)
	if type(leg) ~= "table" then return nil end
	local de, a = type(leg.from) == "table" and leg.from or {}, type(leg.to) == "table" and leg.to or {}
	return table.concat({ tostring(leg.kind), tostring(de.name or de.c), tostring(a.name or a.c),
		tostring(leg.transport and leg.transport.id or "") }, "|")
end

local ENTRA_PLACA = 0.3   -- segundos que tarda en entrar subiendo
local QUEDA = 6           -- segundos a la vista al llegar
local QUEDA_CAMBIO = 3.5  -- segundos a la vista cuando vuelve por un cambio
local SALE = 0.6          -- segundos del fundido al irse
local QUIETA_ENTRA, QUIETA_SALE = 0.15, 0.2 -- con ui.reduceMotion: fundidos cortos
local LOBO_TAM = MEDALLA * 0.62
Arrow.PLACA = { QUEDA = QUEDA, QUEDA_CAMBIO = QUEDA_CAMBIO, SALE = SALE, ENTRA = ENTRA_PLACA } -- (para el banco)
-- Alfa 1.3.7c: el estimado sin moverte (yardas por segundo corriendo y en
-- una montura de nivel 40, y desde cuántas yardas se dice).
Arrow.PASO_A_PIE, Arrow.PASO_MONTADO, Arrow.ESTIMA_DESDE = 7, 11.2, 40

-- Alfa 1.4.7 (C49): la velocidad con que te acercas, acotada a ±40 yd/s
-- (CIERRE_TOPE: nada en el juego va más rápido), y desde cero ante un salto:
-- la piedra, un portal, un teletransporte o el aterrizaje mueven la distancia
-- de golpe (más de lo que dejan 40 yd/s, con CIERRE_SALTO yardas de margen) y
-- un paso de más de CIERRE_PAUSA segundos (una pantalla de carga, un tirón)
-- tampoco cuenta. Antes, un salto daba un estimado de segundos o de horas.
-- -> la velocidad nueva, y true si hubo salto (empieza de nuevo).
Arrow.CIERRE_TOPE, Arrow.CIERRE_SALTO, Arrow.CIERRE_PAUSA = 40, 20, 1
function Arrow.NuevaVelocidad(antes, desde, dist, elapsed)
	antes = antes or 0
	if not desde or not dist or not elapsed or elapsed <= 0 then return antes, false end
	local d = desde - dist
	if elapsed > Arrow.CIERRE_PAUSA or abs(d) > Arrow.CIERRE_TOPE * elapsed + Arrow.CIERRE_SALTO then
		return 0, true
	end
	local tope = Arrow.CIERRE_TOPE
	local v = max(-tope, min(tope, d / elapsed))
	return antes + (v - antes) * min(1, elapsed * 2), false
end

local function kit()
	local N = rawget(_G, "AlfaNucleo")
	local K = type(N) == "table" and N.Kit or nil
	return type(K) == "table" and type(K.Cara) == "function" and type(K.Tamano) == "function" and K or nil
end

-- 1.3.1: PLAYER_REGEN_DISABLED llega antes del bloqueo de combate (ahí
-- InCombatLockdown todavía es false): sin esta bandera, «Siguiente lugar»
-- seguía tomando el ratón al empezar la pelea. Entre REGEN_DISABLED y
-- REGEN_ENABLED cuenta como combate.
local pelea = false
local function enCombate() return pelea or (InCombatLockdown and InCombatLockdown()) or false end

-- 1.3.9: el clic en la flecha lleva a «otro lugar». Primero el de la guía (un
-- área con varios lugares, V.OtroPunto); si no, quien guía la flecha con una
-- ruta propia (Recolección, buscar un material...) se apunta en
-- V.OtroLugar = { disponible = fn() -> bool, ir = fn() -> bool }.
local function hayOtroLugar()
	local t = V.DestinoActual()
	if t and (t.spots or V.HayOtroPunto and V.HayOtroPunto()) then return true end
	local o = V.OtroLugar
	if type(o) == "table" and type(o.disponible) == "function" then
		local ok, si = pcall(o.disponible)
		return ok and si and true or false
	end
	return false
end

local function irOtroLugar()
	if V.OtroPunto() then return true end
	local o = V.OtroLugar
	if type(o) == "table" and type(o.ir) == "function" then
		local ok, si = pcall(o.ir)
		return ok and si and true or false
	end
	return false
end
Arrow.OtroLugar, Arrow.HayOtroLugar = irOtroLugar, hayOtroLugar

-- 1.7.9 (36): lo que haces con la flecha se cuenta, solo en tu PC (N.Uso, «flecha»: Alfa_Rutas/Flecha.lua pone quién
-- cuenta con Arrow.AlUsar(fn(clave))). Aquí: el clic que te llevó a otro lugar («clic»), «Siguiente lugar» de la placa
-- («placaSiguiente»), moverla («mover») y cerrar la tarjeta de viaje («tarjetaCerrar»). Campos y no locales: el
-- archivo está cerca del tope de Lua.
function Arrow.AlUsar(fn) Arrow.alUsar = type(fn) == "function" and fn or nil end
function Arrow.Usar(clave)
	local fn = Arrow.alUsar
	if fn then AlfaBase.Intentar("flecha.uso", fn, clave) end
end

-- 1.7.1: dónde se le puede hacer clic a la flecha ahora: la placa de llegada si trae a dónde más ir; si no, la flecha.
-- nil en combate, escondida o encima de una ventana. -> el marco | nil   (Comodidades/BlancoFlecha.lua)
function Arrow.AlMasCerca() -- ¿el clic va a lo más cercano (un bicho, un objeto) y no a «el siguiente lugar» de una lista?
	local t = V.DestinoActual()
	return t and not t.spots and V.HayOtroPunto and V.HayOtroPunto() or false
end
function Arrow.ZonaClic()
	if enCombate() or not marco:IsVisible() or (marco:GetEffectiveAlpha() or 1) < 0.05 then return nil end
	if llegada and llegada:IsVisible() then
		local b = llegada.Siguiente
		return not llegada.alfaOculta and b and b:IsShown() and b:IsMouseEnabled() and llegada or nil
	end
	return marco:IsMouseEnabled() and disco:IsVisible() and marco or nil
end

-- La letra de Alfa para un rol del Kit, con la sombra del tema (la placa ya
-- da el fondo: sin contorno grueso).
local function letra(K, fs, rol)
	local spec = K.TIPO and K.TIPO[rol] or { "medium", 12 }
	local ok = pcall(fs.SetFont, fs, K.Cara(spec[1]), K.Tamano(rol), "")
	if not ok then fs:SetFont(STANDARD_TEXT_FONT, K.Tamano(rol), "") end
	local r, g, b = Arrow.RGB("shade")
	fs:SetShadowColor(r, g, b, 0.9)
	fs:SetShadowOffset(1, -1)
	fs.alfaRol = rol
end

-- 1.3.1: se fue sola. Oculta (su OnUpdate ya no corre) y la flecha sin
-- ratón mientras siga la llegada: nada invisible atrapa clics.
local function desvanecida(self)
	self.alfaOculta = true
	self:Hide()
	-- 1.3.9: si hay otro lugar a dónde ir, la flecha sigue tomando el clic,
	-- pero nunca en combate: ahí no se ve nada y no debe atrapar el ratón.
	marco:EnableMouse(hayOtroLugar() and not enCombate())
end

-- La placa anima sola mientras se ve: entra subiendo, el halo respira y el
-- lobo olfatea (busca) o levanta el hocico (llegaste); al cumplir su rato se
-- desvanece. Nada se crea aquí, y solo se ancla mientras entra (1.3.1).
local function animarPlaca(self, dt)
	if self.alfaOculta then return end
	dt = tonumber(dt) or 0
	local quieta = self.alfaQuieta
	local t = (self.alfaT or 0) + dt
	self.alfaT = t
	local entra = quieta and QUIETA_ENTRA or ENTRA_PLACA
	local e = t < entra and t / entra or 1
	e = e * e * (3 - 2 * e)
	-- Su rato a la vista y después el fundido.
	local queda = (self.alfaQueda or QUEDA) - dt
	self.alfaQueda = queda
	local sale = 1
	if queda < 0 then
		sale = 1 + queda / (quieta and QUIETA_SALE or SALE)
		if sale <= 0 then desvanecida(self) return end
	end
	self:SetAlpha(e * sale * (self.alfaVisible or 1))
	if not self.alfaAnclada then
		self:ClearAllPoints()
		if quieta or e >= 1 then
			Arrow.PL.anclar(self, false, 0)
			self.alfaAnclada = true
		else
			Arrow.PL.anclar(self, false, -(1 - e) * 10)
		end
	end
	if quieta then return end
	self.Halo:SetAlpha(0.3 + 0.2 * (0.5 + 0.5 * sin(t * 2.4)))
	if self.Lobo.SetRotation then
		if self.alfaBusca then
			self.Lobo:SetRotation(0.12 * sin(t * 3.1))
		else
			self.Lobo:SetRotation(0)
		end
	end
	local s = 1 + 0.04 * (0.5 + 0.5 * sin(t * (self.alfaBusca and 3.1 or 1.8)))
	self.Lobo:SetSize(LOBO_TAM * s, LOBO_TAM * s)
end

local function armarLlegada(K)
	if llegada then return llegada end
	local f = CreateFrame("Frame", "AlfaNavLlegada", marco)
	f:SetSize(PLACA_ANCHO, 72)
	Arrow.PL.anclar(f, false, 0)
	f:EnableMouse(false)
	f:Hide()
	-- La placa: el panel de Alfa con su corte, la franja de color a la
	-- izquierda y la marca arriba, como una tarjeta de acción del Kit.
	f.caja = K.Caja(f, { corte = K.CORTE.tarjeta, rol = "panel", alfaFondo = (K.OPACIDAD and K.OPACIDAD.tarjeta) or 0.92 }) -- (1.5.1: el token del Kit)
	f.Franja = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Franja:SetColorTexture(1, 1, 1, 1)
	f.Franja:SetWidth(3)
	f.Franja:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -K.CORTE.tarjeta - 4)
	f.Franja:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, K.CORTE.tarjeta + 4)
	-- El medallón: un círculo oscuro con su aro, el halo y el lobo.
	f.Medalla = CreateFrame("Frame", nil, f)
	f.Medalla:SetSize(MEDALLA, MEDALLA)
	f.Medalla:SetPoint("TOPLEFT", f, "TOPLEFT", PLACA_PAD + 2, -PLACA_PAD)
	f.Halo = f.Medalla:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.Halo:SetTexture(RUTA_NAV .. "glow")
	f.Halo:SetBlendMode("ADD")
	f.Halo:SetSize(MEDALLA * 1.7, MEDALLA * 1.7)
	f.Halo:SetPoint("CENTER")
	f.Fondo = f.Medalla:CreateTexture(nil, "BACKGROUND", nil, 2)
	f.Fondo:SetTexture(RUTA_UI .. "circle")
	f.Fondo:SetAllPoints()
	f.Aro = f.Medalla:CreateTexture(nil, "ARTWORK")
	f.Aro:SetTexture(RUTA_NAV .. "ring")
	f.Aro:SetAllPoints()
	f.Lobo = f.Medalla:CreateTexture(nil, "ARTWORK", nil, 2)
	f.Lobo:SetPoint("CENTER", f.Medalla, "CENTER", 0, 0)
	f.Lobo:SetSize(MEDALLA * 0.62, MEDALLA * 0.62)
	-- La columna de texto.
	local x = PLACA_PAD * 2 + 2 + MEDALLA
	f.Sobre = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Sobre:SetPoint("TOPLEFT", f, "TOPLEFT", x, -PLACA_PAD - 1)
	f.Sobre:SetWidth(COLUMNA)
	f.Sobre:SetJustifyH("LEFT")
	f.Accion = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Accion:SetWidth(COLUMNA)
	f.Accion:SetJustifyH("LEFT")
	f.Accion:SetWordWrap(true)
	f.Accion:SetMaxLines(3)
	f.Avance = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Avance:SetJustifyH("RIGHT")
	-- 1.3.3: las líneas chicas de «usa tu piedra» (después, la piedra, cuánto falta).
	f.Nota = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Nota:SetWidth(COLUMNA)
	f.Nota:SetJustifyH("LEFT")
	f.Nota:SetWordWrap(true)
	f.Nota:Hide()
	-- El avance: un rastro de huellas (hasta 8 lugares) o, para la
	-- experiencia y lo largo, una barra con su porcentaje.
	if K.Huellas then f.Huellas = K.Huellas(f, { tam = 13, max = HUELLAS_MAX, gap = 3 }) f.Huellas:Hide() end
	f.Pista = f:CreateTexture(nil, "ARTWORK")
	f.Pista:SetHeight(5)
	f.Relleno = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Relleno:SetPoint("TOPLEFT", f.Pista, "TOPLEFT", 0, 0)
	f.Relleno:SetPoint("BOTTOMLEFT", f.Pista, "BOTTOMLEFT", 0, 0)
	if K.Boton then
		f.Siguiente = K.Boton(f, Tx("Siguiente lugar"), function()
			if not enCombate() and irOtroLugar() then Arrow.Usar("placaSiguiente") end
		end, { tam = "chico", icono = "ic-huella" })
		f.Siguiente:Hide()
	end
	f:SetScript("OnUpdate", animarPlaca)
	llegada = f
	Arrow.llegada = f
	return f
end

-- Lo que dice la meta a la que llegaste: { accion, cur, max, avance, xp } o nil.
-- (la vista del paso la da la guía: V.Guia().Vista(i) y .Guia())
local function metaDeLlegada(target)
	local G = V.Guia and V.Guia(target)
	local vista = G and G.Vista
	if not (target and type(vista) == "function" and target.stepIndex and target.goalIndex) then return nil end
	local ok, v = pcall(vista, target.stepIndex)
	local gv = ok and type(v) == "table" and type(v.goals) == "table" and v.goals[target.goalIndex] or nil
	if type(gv) ~= "table" then return nil end
	local d = {}
	if gv.t == "level" then
		local xpMax = V._p.Numero(UnitXPMax and UnitXPMax("player")) or 0
		local falta = tonumber(gv.xpLeft)
		local okG, goal = false, nil
		if type(G.Guia) == "function" then okG, goal = pcall(G.Guia) end
		local step = okG and type(goal) == "table" and goal.steps and goal.steps[target.stepIndex]
		local g = step and step.goals and step.goals[target.goalIndex]
		local lvl = tonumber(gv.level) or (g and tonumber(g.level))
		if lvl and falta and xpMax > 0 then
			if falta <= xpMax then
				d.accion = Tx("Sube al nivel %d: te falta %d %%"):format(lvl, math.max(1, math.ceil(falta / xpMax * 100)))
				d.cur, d.max, d.xp = xpMax - falta, xpMax, true
			else
				d.accion = Tx("Sube al nivel %d: te faltan %s de experiencia"):format(lvl, BreakUpLargeNumbers and BreakUpLargeNumbers(falta) or tostring(falta))
			end
		elseif lvl then
			d.accion = Tx("Sube al nivel %d"):format(lvl)
		end
		return d
	end
	local pr = gv.progress
	if type(pr) == "table" and tonumber(pr.cur) and tonumber(pr.max) and pr.max > 1 then
		d.cur, d.max = pr.cur, pr.max
		d.avance = Tx("%d de %d"):format(pr.cur, pr.max)
	end
	return d
end

local function altoTexto(K, fs, base)
	return K.num and K.num(fs:GetStringHeight(), base) or base
end

-- 1.4.0 (79): el ancho de una sola línea de un texto (sin cortar).
function Arrow.PL.anchoSuelto(fs)
	local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
	local ok, w = pcall(fn, fs)
	w = ok and tonumber(w) or 0
	if issecretvalue and issecretvalue(w) then return 0 end
	return w
end

-- La placa a la medida de su acción: hasta Arrow.PL.LINEAS líneas en el
-- ancho de siempre; si no caben, más ancha (hasta Arrow.PL.MAX); y si ni así,
-- las líneas que hagan falta (hasta Arrow.PL.TOPE). -> la columna del texto
function Arrow.PL.ajustarAncho(f, largo)
	local extra = PLACA_ANCHO - COLUMNA
	local col = COLUMNA
	if largo > COLUMNA * Arrow.PL.LINEAS then
		col = math.min(Arrow.PL.MAX - extra, math.ceil(largo / Arrow.PL.LINEAS * 1.1))
	end
	f:SetWidth(col + extra)
	for _, fs in ipairs({ f.Sobre, f.Accion, f.Nota }) do if fs then fs:SetWidth(col) end end
	f.Accion:SetMaxLines(Arrow.PL.TOPE)
	f.alfaColumna = col
	return col
end
Arrow.PLACA.MAX, Arrow.PLACA.LINEAS = Arrow.PL.MAX, Arrow.PL.TOPE -- (para el banco)

-- Esconde lo de la llegada de antes (el aro, la huella, el halo, la palomita
-- de las otras apariencias): la placa ocupa su lugar.
local function sinLlegadaVieja()
	aro:Hide()
	resplandor:Hide()
	huella:Hide()
	aroPiel:Hide()
	velo:Hide()
	palomita:Hide()
end

-- 1.3.1: lo que dice la placa, en una línea: si cambia, la placa vuelve.
local function firmaDe(m, accion, texto, d, t, otro)
	t = type(t) == "table" and t or {}
	return table.concat({ m, accion, texto or "", tostring(d.cur or ""), tostring(d.max or ""),
		tostring(t.map or ""), tostring(t.x or ""), tostring(t.y or ""), tostring(t.stepIndex or ""),
		tostring(t.goalIndex or ""), otro and "1" or "0" }, "|")
end

local function pintarLlegada(m)
	local K = kit()
	if not K then return false end
	local f = armarLlegada(K)
	local target = V.DestinoActual()
	local d = metaDeLlegada(target) or {}
	local accion = d.accion or (target and target.label) or ""
	if issecretvalue and issecretvalue(accion) then accion = "" end
	local hay = d.max and d.max > 0
	local frac = hay and math.max(0, math.min(1, (d.cur or 0) / d.max)) or 0
	local texto = d.avance or (d.xp and ("%d%%"):format(math.floor(frac * 100)) or nil)
	-- 1.3.9: «otro lugar» del motor (un área con varios lugares) o de quien
	-- guía la flecha con su ruta (Nav.OtroLugar: Recolección...).
	local otro = hayOtroLugar()
	local firma = firmaDe(m, accion, texto, d, target, otro)
	local cambio = firma ~= f.alfaFirma
	if not cambio and f.alfaOculta then
		-- Ya se fue y nada cambió: sigue ida, y lo de la llegada de antes también.
		-- Sin la placa, la flecha no se ve: en combate no toma el ratón (1.3.9).
		marco:EnableMouse(otro and not enCombate())
		sinLlegadaVieja()
		txtDist:Hide()
		txtMeta:Hide()
		txtEta:Hide()
		llegadaVista = true
		return true
	end
	f.alfaModo = m
	f.alfaBusca = m == "search"
	if f.Nota then f.Nota:Hide() end
	local nr, ng, nb = Arrow.RGB("arrowNear")
	local tr, tg, tb = Arrow.RGB("arrowNearText")
	-- Los colores: la llegada del jugador (verde de fábrica) en la franja, el
	-- lobo, su aro y su halo; el fondo del medallón, el panel hundido.
	f.Franja:SetVertexColor(nr, ng, nb, 1)
	f.Aro:SetVertexColor(nr, ng, nb, 0.9)
	f.Halo:SetVertexColor(nr, ng, nb, 1)
	f.Lobo:SetVertexColor(nr, ng, nb, 1)
	f.Fondo:SetVertexColor(K.ConAlfa("hundido", 0.95))
	f.Lobo:SetTexture(K.Lobo(f.alfaBusca and "atento" or "aullando"))
	letra(K, f.Sobre, "mayus")
	f.Sobre:SetTextColor(tr, tg, tb, 1)
	f.Sobre:SetText(K.Mayus(m == "search" and Tx("Busca por aquí") or Tx("Llegaste")))
	letra(K, f.Accion, "cuerpo")
	f.Accion:SetTextColor(K.Color("texto"))
	f.Accion:SetText(accion)
	local columna = Arrow.PL.ajustarAncho(f, Arrow.PL.anchoSuelto(f.Accion))
	local x = PLACA_PAD * 2 + 2 + MEDALLA
	local y = PLACA_PAD + 1 + altoTexto(K, f.Sobre, 10)
	f.Accion:ClearAllPoints()
	f.Accion:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 3))
	f.Accion:SetShown(accion ~= "")
	if accion ~= "" then y = y + 3 + altoTexto(K, f.Accion, 14) end
	-- El avance: huellas para «4 de 6», barra con su porcentaje para la
	-- experiencia o para muchos lugares.
	f.Avance:ClearAllPoints()
	f.Pista:ClearAllPoints()
	local conHuellas = hay and f.Huellas and not d.xp and d.max <= HUELLAS_MAX
	letra(K, f.Avance, "pequeno")
	f.Avance:SetTextColor(K.Color("textoSuave"))
	f.Avance:SetText(texto or "")
	f.Avance:SetShown(texto ~= nil)
	local anchoAvance = texto and math.ceil(f.Avance:GetStringWidth() or 0) + 6 or 0
	if conHuellas then
		f.Huellas:Set(d.cur or 0, d.max)
		f.Huellas:ClearAllPoints()
		f.Huellas:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 6))
		f.Huellas:Show()
		f.Pista:Hide()
		f.Relleno:Hide()
		local alto = K.num and K.num(f.Huellas:GetHeight(), 18) or 18
		f.Avance:SetPoint("RIGHT", f, "TOPRIGHT", -PLACA_PAD - 2, -(y + 6 + alto / 2))
		y = y + 6 + alto
	elseif hay then
		if f.Huellas then f.Huellas:Hide() end
		local ancho = columna - anchoAvance
		f.Pista:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 8))
		f.Pista:SetWidth(ancho)
		f.Pista:SetColorTexture(K.ConAlfa("hundido", 0.95))
		f.Relleno:SetColorTexture(nr, ng, nb, 1)
		f.Relleno:SetWidth(math.max(1, ancho * frac))
		f.Relleno:SetShown(frac > 0)
		f.Pista:Show()
		f.Avance:SetPoint("RIGHT", f, "TOPRIGHT", -PLACA_PAD - 2, -(y + 10))
		y = y + 13
	else
		if f.Huellas then f.Huellas:Hide() end
		f.Pista:Hide()
		f.Relleno:Hide()
		f.Avance:Hide()
	end
	-- «Siguiente lugar»: un área con varios lugares (el clic en la flecha
	-- también lo hace). En combate se ve pero no toma el ratón.
	local b = f.Siguiente
	if b then
		if otro then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 8))
			local dice = Arrow.AlMasCerca() and Tx("Al más cercano") or Tx("Siguiente lugar") -- (1.7.1)
			if b.alfaDice ~= dice then b.alfaDice = dice b:SetText(dice) end
			local peleando = enCombate()
			b:EnableMouse(not peleando)
			b:SetAlpha(peleando and 0.5 or 1)
			b:Show()
			y = y + 8 + (K.ALTO and K.ALTO.botonChico or 24)
		else
			b:Hide()
		end
	end
	y = math.max(y, PLACA_PAD + MEDALLA) + PLACA_PAD
	f:SetHeight(y)
	-- 1.3.1: su rato a la vista. Con algo que contar (huellas o barra) se
	-- queda mientras dure. Sin avance que seguir: al llegar, QUEDA; si vuelve
	-- por un cambio, QUEDA_CAMBIO. Si ya se había ido, entra otra vez. Un
	-- repintado igual no le cambia el rato.
	f.alfaQuieta = AlfaBase.Ajuste("ui.reduceMotion") and true or false
	f.alfaCuenta = hay and true or false
	if cambio then
		-- 1.3.9: con «Siguiente lugar» (otro) también se queda: su botón sigue a la mano.
		local queda = (hay or otro) and math.huge or (f.alfaFirma == nil and QUEDA or QUEDA_CAMBIO)
		f.alfaFirma = firma
		if f.alfaOculta or not f:IsShown() then
			f.alfaT, f.alfaAnclada = 0, false
			f.alfaQueda = queda
		elseif hay or otro or f.alfaQueda == math.huge or (f.alfaQueda or 0) < queda then
			-- (de contar a no contar: ahora sí corre su rato)
			f.alfaQueda = queda
		end
		f.alfaOculta = false
	end
	if f.alfaQuieta then
		-- Sin movimiento: el halo y el lobo quietos (animarPlaca no los toca).
		f.Halo:SetAlpha(0.4)
		if f.Lobo.SetRotation then f.Lobo:SetRotation(0) end
		f.Lobo:SetSize(LOBO_TAM, LOBO_TAM)
	end
	-- 1.4.0 (78): con las placas aparte, el lugar vacío de la flecha no toma el ratón.
	marco:EnableMouse(not Arrow.PL.aparte())
	f:Show()
	Arrow.PL.medir(f)
	sinLlegadaVieja()
	-- La placa es más ancha que la flecha: que no se salga de la pantalla.
	local sobra = Arrow.PL.aparte() and 0 or math.max(0, ((f:GetWidth() or PLACA_ANCHO) - ANCHO) / 2)
	if marco.SetClampRectInsets then marco:SetClampRectInsets(-sobra, sobra, 0, 0) end
	txtDist:Hide()
	txtMeta:Hide()
	txtEta:Hide()
	txtCuenta:ClearAllPoints()
	txtCuenta:SetPoint("TOP", f, "BOTTOM", 0, -4)
	llegadaVista = true
	return true
end

local function quitarLlegada()
	if llegada then
		llegada:Hide()
		-- 1.3.1: te fuiste: la próxima llegada sale entera.
		llegada.alfaFirma, llegada.alfaOculta = nil, false
		if llegada.Nota then llegada.Nota:Hide() end
	end
	piedraVista = false
	marco:EnableMouse(true)
	if marco.SetClampRectInsets then marco:SetClampRectInsets(0, 0, 0, 0) end
	if not llegadaVista then return end
	llegadaVista = false
	txtDist:Show()
	txtMeta:Show()
	txtCuenta:ClearAllPoints()
	txtCuenta:SetPoint("TOP", txtDist, "BOTTOM", 0, -4)
end

---------------------------------------------------------------------------
-- 1.3.3: «Usa tu piedra de hogar». Cuando la ruta del motor va por un tramo
-- `hearth` (Nav/Travel.lua), en lugar de «Piedra de hogar a X: ahorra 9 min»
-- y «2:16 en total», la placa de la llegada lo dice claro: a dónde vuelves,
-- cuántas misiones entregas ahí (AlfaRuta.EntregasPiedra, Hogar.lua), cuánto
-- te ahorras (leg.saved y leg.place, parches de Nav/Travel.lua), lo que sigue
-- después, si tu piedra está lista y en cuánto llegas. El botón seguro es el
-- del motor (AlfaHearthButton: Buttons.WantsHearth también dice sí con este
-- tramo, parche de QoL/Buttons.lua). Se queda mientras dure el tramo: se va
-- al usar la piedra (la ruta pasa al tramo siguiente).
---------------------------------------------------------------------------
local PIEDRA = 6948

local function estadoPiedra()
	local C = C_Item
	if C and type(C.GetItemCount) == "function" then
		local ok, cuenta = pcall(C.GetItemCount, PIEDRA)
		if ok and type(cuenta) == "number" and cuenta < 1 then return Tx("No traes tu piedra de hogar.") end
	end
	local fn = (C_Container and C_Container.GetItemCooldown) or (C and C.GetItemCooldown)
	if type(fn) == "function" then
		local ok, inicio, dura = pcall(fn, PIEDRA)
		if ok and not (issecretvalue and (issecretvalue(inicio) or issecretvalue(dura))) then
			inicio, dura = tonumber(inicio) or 0, tonumber(dura) or 0
			local falta = inicio > 0 and dura > 1.5 and (inicio + dura - GetTime()) or 0
			if falta > 0 then return Tx("Tu piedra está lista en %d min."):format(math.max(1, math.ceil(falta / 60))) end
		end
	end
	return Tx("Tu piedra está lista.")
end

local function textoPiedra(leg)
	local lugar = leg.place
	lugar = AlfaBase.Texto(lugar) -- (1.7.8: el secreto primero)
	local min = tonumber(leg.saved) and math.floor(leg.saved / 60) or nil
	if min and min < 1 then min = nil end
	local R = rawget(_G, "AlfaRuta")
	local n = 0
	if type(R) == "table" and type(R.EntregasPiedra) == "function" then
		local ok, k = pcall(R.EntregasPiedra)
		n = ok and tonumber(k) or 0
	end
	if not lugar then return Tx("Usa tu piedra de hogar: te lleva a tu posada.") end
	if n > 0 and min then
		if n == 1 then return Tx("Vuelves a %s: entregas 1 misión y te ahorras %d min caminando."):format(lugar, min) end
		return Tx("Vuelves a %s: entregas %d misiones y te ahorras %d min caminando."):format(lugar, n, min)
	end
	if min then return Tx("Vuelves a %s y te ahorras %d min caminando."):format(lugar, min) end
	return Tx("Vuelves a %s."):format(lugar)
end

local function pintarPiedra(leg)
	local K = kit()
	if not (K and leg) then return false end
	local f = armarLlegada(K)
	local target = V.DestinoActual()
	local accion = textoPiedra(leg)
	local lineas = {}
	local meta = target and target.label
	if AlfaBase.Texto(meta) then -- (1.7.8: el secreto primero)
		lineas[#lineas + 1] = Tx("Después: %s"):format(meta)
	end
	lineas[#lineas + 1] = estadoPiedra()
	local T = V.Seguimiento()
	local okR, secs = false, nil
	if T and T.Remaining then okR, secs = pcall(T.Remaining, nil) end
	if okR and tonumber(secs) then lineas[#lineas + 1] = Tx("Llegas en unos %d min"):format(math.max(1, math.ceil(secs / 60))) end
	local nota = table.concat(lineas, "\n")
	local firma = "piedra|" .. accion .. "|" .. nota
	local cambio = firma ~= f.alfaFirma
	f.alfaModo, f.alfaBusca = "piedra", false
	local nr, ng, nb = Arrow.RGB("arrowNear")
	local tr, tg, tb = Arrow.RGB("arrowNearText")
	f.Franja:SetVertexColor(nr, ng, nb, 1)
	f.Aro:SetVertexColor(nr, ng, nb, 0.9)
	f.Halo:SetVertexColor(nr, ng, nb, 1)
	f.Lobo:SetVertexColor(nr, ng, nb, 1)
	f.Fondo:SetVertexColor(K.ConAlfa("hundido", 0.95))
	f.Lobo:SetTexture(K.Lobo("atento"))
	letra(K, f.Sobre, "mayus")
	f.Sobre:SetTextColor(tr, tg, tb, 1)
	f.Sobre:SetText(K.Mayus(Tx("Usa tu piedra de hogar")))
	letra(K, f.Accion, "cuerpo")
	f.Accion:SetTextColor(K.Color("texto"))
	f.Accion:SetText(accion)
	Arrow.PL.ajustarAncho(f, Arrow.PL.anchoSuelto(f.Accion))
	local x = PLACA_PAD * 2 + 2 + MEDALLA
	local y = PLACA_PAD + 1 + altoTexto(K, f.Sobre, 10)
	f.Accion:ClearAllPoints()
	f.Accion:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 3))
	f.Accion:Show()
	y = y + 3 + altoTexto(K, f.Accion, 14)
	letra(K, f.Nota, "pequeno")
	f.Nota:SetTextColor(K.Color("textoSuave"))
	f.Nota:SetText(nota)
	f.Nota:ClearAllPoints()
	f.Nota:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 4))
	f.Nota:Show()
	y = y + 4 + altoTexto(K, f.Nota, 12)
	f.Avance:Hide()
	if f.Huellas then f.Huellas:Hide() end
	f.Pista:Hide()
	f.Relleno:Hide()
	if f.Siguiente then f.Siguiente:Hide() end
	y = math.max(y, PLACA_PAD + MEDALLA) + PLACA_PAD
	f:SetHeight(y)
	f.alfaQuieta = AlfaBase.Ajuste("ui.reduceMotion") and true or false
	f.alfaCuenta = true
	if cambio then
		f.alfaFirma = firma
		if f.alfaOculta or not f:IsShown() then f.alfaT, f.alfaAnclada = 0, false end
		f.alfaQueda = math.huge -- se queda mientras dure el tramo
		f.alfaOculta = false
	end
	if f.alfaQuieta then
		f.Halo:SetAlpha(0.4)
		if f.Lobo.SetRotation then f.Lobo:SetRotation(0) end
		f.Lobo:SetSize(LOBO_TAM, LOBO_TAM)
	end
	-- 1.4.0 (78): con las placas aparte, el lugar vacío de la flecha no toma el ratón.
	marco:EnableMouse(not Arrow.PL.aparte())
	f:Show()
	Arrow.PL.medir(f)
	sinLlegadaVieja()
	icoTramo:Hide()
	local sobra = Arrow.PL.aparte() and 0 or math.max(0, ((f:GetWidth() or PLACA_ANCHO) - ANCHO) / 2)
	if marco.SetClampRectInsets then marco:SetClampRectInsets(-sobra, sobra, 0, 0) end
	txtDist:Hide()
	txtMeta:Hide()
	txtEta:Hide()
	txtCuenta:ClearAllPoints()
	txtCuenta:SetPoint("TOP", f, "BOTTOM", 0, -4)
	llegadaVista, piedraVista = true, true
	return true
end
Arrow.PintarPiedra = pintarPiedra

---------------------------------------------------------------------------
-- Alfa 1.3.8: el mensaje de un viaje, a la manera de Alfa (pedido de Toxic).
-- Antes, sobre el muelle: «Toma el barco a Isla Theramore / Barco: espera
-- promedio 2:55 / Ve a 23.8, 77.3 / 18 min 55 s en total» (el texto del
-- motor heredado). Ahora, tres líneas claras y sin coordenadas sueltas:
--   «Toma el barco a Isla Theramore · sale en ~3 min»   (sin horario medido)
--   «Toma el barco a Isla Theramore · sale en 1:20»     (cuenta real, al segundo)
--   «¡Ya está en el muelle! Sale en 0:40»               (atracado)
--   debajo, el siguiente: «Si lo pierdes, el siguiente sale en 14 min», o
--   «Hora aproximada: aún nadie lo ha medido»; y al final «Llegas en 19 min».
-- Lo mismo para el zepelín, el tranvía, un portal y un vuelo. Los horarios
-- son los del motor (Nav/Transit.lua: lo mismo que ven el aviso de barcos,
-- Nav/Alerts.lua, y los muelles del mapa, Alfa_Rutas/Barcos.lua).
--   Arrow.TextoViaje(leg) -> linea, debajo, llegas | nil
--   Arrow.Viaje() -> { linea, debajo, llegas, kind } | nil   (lo que se ve)
---------------------------------------------------------------------------
local VIAJE = {
	boat = { toma = "Toma el barco a %s", abordo = "En el barco a %s", aqui = "¡El barco ya está en el muelle! Sale en %s" },
	zeppelin = { toma = "Toma el zepelín a %s", abordo = "En el zepelín a %s", aqui = "¡El zepelín ya está en la torre! Sale en %s" },
	tram = { toma = "Toma el tranvía a %s", abordo = "En el tranvía a %s", aqui = "¡El tranvía ya está en el andén! Sale en %s" },
	portal = { toma = "Cruza el portal a %s" },
	fly = { toma = "Vuela a %s", debajo = "Habla con el maestro de vuelo" },
	-- 1.4.1 (Toxic: «el mensaje del elevador sigue siendo el de Polestar»):
	-- el elevador también va con la voz y la tarjeta de Alfa.
	lift = { toma = "Toma el elevador hacia %s", abordo = "En el elevador hacia %s", aqui = "¡El elevador ya está aquí! Sale en %s" },
}
Arrow.VIAJE = VIAJE
local VIAJE_ALTO = 16 -- la tercera línea («Llegas en…») cabe dentro del marco
local viajeVisto, viajeCuando -- { linea, debajo, llegas, kind } mientras se ve; GetTime() de la última vez

local function mmss(secs)
	secs = math.max(0, math.ceil(secs or 0))
	return ("%d:%02d"):format(floor(secs / 60), secs % 60)
end
-- «1:20» en el último par de minutos (se cuenta al segundo), «~3 min» antes.
local function cuantoFalta(secs, medido)
	if medido and secs <= 120 then return mmss(secs) end
	local m = math.max(1, floor(secs / 60 + 0.5))
	return (medido and "%d min" or "~%d min"):format(m)
end

local function duracionRedonda(secs)
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.Duracion) == "function" then return Nu.Duracion(secs, secs >= 120) end
	return mmss(secs)
end

local function destino(leg)
	-- 1.4.1: el elevador dice «hacia arriba» o «hacia abajo» (como lo verías tú).
	if leg.kind == "lift" then return leg.side == "top" and Tx("abajo") or Tx("arriba") end
	local T = V.Seguimiento()
	local p = leg.to
	local n = p and ((T and T.PlaceName and T.PlaceName(p)) or p.name)
	if type(n) ~= "string" or n == "" then
		-- 1.4.1: el elevador lleva arriba o abajo aunque el punto no tenga nombre.
		if leg.kind == "lift" then return leg.side == "top" and Tx("abajo") or Tx("arriba") end
		return nil
	end
	return n:match("^([^,]+)") or n
end

function Arrow.TextoViaje(leg, secsTotal)
	local v = type(leg) == "table" and VIAJE[leg.kind]
	if not v then return nil end
	local lugar = destino(leg)
	if not lugar then return nil end
	local linea, debajo = Tx(v.toma):format(lugar), v.debajo and Tx(v.debajo) or nil
	local X = V.Horarios()
	local id = type(leg.transport) == "table" and leg.transport.id or leg.transport or leg.lift -- (1.4.1: el elevador)
	if v.abordo and X and id and X.NextDeparture then
		local now = X.Now and X.Now() or 0
		local riding = X.Riding and X.Riding(now)
		if type(riding) == "table" and riding.kind == leg.kind then
			linea = Tx(v.abordo):format(lugar)
		else
			local llega, sale = X.NextArrival(leg.kind, id, now, leg.side)
			local espera, _, medido = X.NextDeparture(leg.kind, id, now, leg.side)
			if llega and llega <= 0 and sale then
				linea = Tx(v.aqui):format(mmss(sale))
			elseif llega and medido then
				linea = linea .. "  \194\183  " .. Tx("sale en %s"):format(cuantoFalta(espera or llega, true))
			elseif espera then
				linea = linea .. "  \194\183  " .. Tx("sale en %s"):format(cuantoFalta(espera, false))
			end
			-- El siguiente (el horario real, cuando alguien de la manada lo midió).
			if medido and espera then
				local sig = X.NextDeparture(leg.kind, id, now + espera + 5, leg.side)
				if sig then debajo = Tx("Si lo pierdes, el siguiente sale en %s"):format(duracionRedonda(espera + 5 + sig)) end
			elseif espera then
				debajo = Tx("Hora aproximada: aún nadie lo ha medido")
			end
		end
	end
	local llegas = secsTotal and Tx("Llegas en %s"):format(duracionRedonda(secsTotal)) or nil
	return linea, debajo, llegas
end

---------------------------------------------------------------------------
-- Alfa 1.3.9: la tarjeta del viaje (pedido de Toxic: «no me gusta en lo
-- absoluto, es igual al de Polestar»). En lugar de tres líneas sueltas sobre
-- el mundo, una tarjeta de Alfa en el lugar de la flecha, como la placa de
-- llegada: el panel del Kit con su corte y su franja (del color de tu bando
-- con la temática de la 1.3.9, Kit/Bando.lua), un medallón con el transporte
-- dibujado a la manera de Alfa (tools/bandos.py: viaje-barco, -zepelin,
-- -tranvia, -portal, -grifo), el título claro («Barco a Trinquete») y la
-- salida como protagonista: una cuenta grande («2:48») con su barra que se
-- llena; sin horario medido, «~3 min», «Sale cada ~6 min», una barra que
-- espera (un brillo que va y viene) y «Mide el horario: espéralo aquí una
-- vez». Abajo, la ruta en tres puntos (Tú, el muelle, el destino) con el de
-- ahora resaltado y cuánto falta para llegar.
-- Estados (tarjeta.estado):
--   "camino"    caminando al muelle (la flecha apunta; la tarjeta va debajo
--               y dice la distancia: «Ve al muelle · 120 m»)
--   "muelle"    esperando en el muelle (la cuenta de la salida)
--   "abordo"    a bordo («A bordo», llegas en 0:40 con su barra de viaje)
--   "llegando"  los últimos segundos («¡Tierra a la vista!»)
-- Nada del texto del motor se ve a la vez (sinTextoViejo).
--   Arrow.Tarjeta() -> { estado, kind, titulo, sobre, cuenta, nota, ruta, barra, espera } | nil
---------------------------------------------------------------------------
local NUCLEO_MEDIA = "Interface\\AddOns\\Alfa_Nucleo\\Media\\"
local TARJETA = {
	boat = { icono = "viaje-barco", titulo = "Barco a %s", ir = "Ve al muelle", espera = "Esperando en el muelle",
		aqui = "¡El barco ya está aquí!", lugar = "el muelle", corto = "Al muelle", llegando = "¡Tierra a la vista!" },
	zeppelin = { icono = "viaje-zepelin", titulo = "Zepelín a %s", ir = "Ve a la torre", espera = "Esperando en la torre",
		aqui = "¡El zepelín ya está aquí!", lugar = "la torre", corto = "A la torre", llegando = "¡Tierra a la vista!" },
	tram = { icono = "viaje-tranvia", titulo = "Tranvía a %s", ir = "Ve al andén", espera = "Esperando en el andén",
		aqui = "¡El tranvía ya está aquí!", lugar = "el andén", corto = "Al andén", llegando = "¡Llegando al andén!" },
	portal = { icono = "viaje-portal", titulo = "Portal a %s", ir = "Ve al portal", espera = "Cruza el portal",
		lugar = "el portal", corto = "Al portal" },
	fly = { icono = "viaje-grifo", titulo = "Vuelo a %s", ir = "Ve con el maestro de vuelo", espera = "Habla con el maestro de vuelo",
		lugar = "el maestro de vuelo", corto = "Maestro de vuelo" },
	lift = { icono = "viaje-elevador", titulo = "Elevador hacia %s", ir = "Ve al elevador", espera = "Esperando el elevador",
		aqui = "¡El elevador ya está aquí!", lugar = "el elevador", corto = "Al elevador", llegando = "¡Ya casi llegas!" },
}
Arrow.TARJETA = TARJETA
local TJ_ANCHO, TJ_PAD, TJ_MEDALLA = 300, 10, 46 -- (1.5.1: se queda en 10: la tarjeta compacta está medida para 57-59 de alto)
local TJ_COLUMNA = TJ_ANCHO - TJ_PAD * 3 - TJ_MEDALLA
local LLEGANDO = 20 -- segundos antes de llegar: «¡Tierra a la vista!»
local tarjeta       -- el marco (se arma la primera vez)
local tarjetaVista  -- { ... } lo que dice mientras se ve

local function colorTarjeta(K)
	local B = K.Bando and K.Bando()
	if B then return B.color[1], B.color[2], B.color[3], B.metal end
	local r, g, b = Arrow.RGB("arrow")
	return r, g, b, nil
end

-- La barra que espera (sin horario): un brillo que va y viene; la tarjeta
-- entra subiendo y el medallón respira. Nada se crea aquí.
local function animarTarjeta(self, dt)
	dt = tonumber(dt) or 0
	local t = (self.alfaT or 0) + dt
	self.alfaT = t
	local quieta = self.alfaQuieta
	local entra = quieta and QUIETA_ENTRA or ENTRA_PLACA
	local e = t < entra and t / entra or 1
	e = e * e * (3 - 2 * e)
	self:SetAlpha(e)
	if not self.alfaAnclada then
		self:ClearAllPoints()
		local abajo = self.alfaAbajo
		local y = (quieta or e >= 1) and 0 or -(1 - e) * 10
		Arrow.PL.anclar(self, abajo, y)
		if quieta or e >= 1 then self.alfaAnclada = true end
	end
	if quieta then return end
	-- 1.4.0 (69): el aro y el halo quietos (Toxic: «el aro parpadea»).
	self.Halo:SetAlpha(0.35)
	if self.alfaEspera and self.Brillo:IsShown() then
		local ancho = self.alfaPista or TJ_COLUMNA
		local p = (t * 0.45) % 1
		p = p < 0.5 and p * 2 or 2 - p * 2 -- va y viene
		p = p * p * (3 - 2 * p)
		self.Brillo:ClearAllPoints()
		self.Brillo:SetPoint("LEFT", self.Pista, "LEFT", p * (ancho - 40), 0)
	end
end

local function armarTarjeta(K)
	if tarjeta then return tarjeta end
	local f = CreateFrame("Frame", "AlfaNavViaje", marco)
	f:SetSize(TJ_ANCHO, 110)
	Arrow.PL.anclar(f, false, 0)
	f:EnableMouse(false)
	f:Hide()
	f.caja = K.Caja(f, { corte = K.CORTE.tarjeta, rol = "panel", alfaFondo = (K.OPACIDAD and K.OPACIDAD.tarjeta) or 0.92 }) -- (1.5.1: el token del Kit)
	f.Franja = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Franja:SetColorTexture(1, 1, 1, 1)
	f.Franja:SetWidth(3)
	f.Franja:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -K.CORTE.tarjeta - 4)
	f.Franja:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, K.CORTE.tarjeta + 4)
	-- El adorno del bando arriba (madera y hierro, o piedra y plata).
	f.Adorno = f:CreateTexture(nil, "ARTWORK", nil, 2)
	f.Adorno:SetHeight(4)
	f.Adorno:SetPoint("TOPLEFT", f, "TOPLEFT", K.CORTE.tarjeta + 2, 0)
	f.Adorno:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, 0)
	f.Adorno:Hide()
	-- El medallón con el transporte.
	f.Medalla = CreateFrame("Frame", nil, f)
	f.Medalla:SetSize(TJ_MEDALLA, TJ_MEDALLA)
	f.Medalla:SetPoint("TOPLEFT", f, "TOPLEFT", TJ_PAD + 2, -TJ_PAD)
	f.Halo = f.Medalla:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.Halo:SetTexture(RUTA_NAV .. "glow")
	f.Halo:SetBlendMode("ADD")
	f.Halo:SetSize(TJ_MEDALLA * 1.7, TJ_MEDALLA * 1.7)
	f.Halo:SetPoint("CENTER")
	f.Fondo = f.Medalla:CreateTexture(nil, "BACKGROUND", nil, 2)
	f.Fondo:SetTexture(RUTA_UI .. "circle")
	f.Fondo:SetAllPoints()
	f.Aro = f.Medalla:CreateTexture(nil, "ARTWORK")
	f.Aro:SetTexture(RUTA_NAV .. "ring")
	f.Aro:SetAllPoints()
	f.Icono = f.Medalla:CreateTexture(nil, "ARTWORK", nil, 2)
	f.Icono:SetSize(TJ_MEDALLA * 0.62, TJ_MEDALLA * 0.62)
	f.Icono:SetPoint("CENTER")
	-- La columna: el estado, el título y, a la derecha, la cuenta grande.
	f.Sobre = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Sobre:SetJustifyH("LEFT")
	f.Titulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Titulo:SetJustifyH("LEFT")
	f.Titulo:SetWordWrap(true)
	f.Titulo:SetMaxLines(2)
	f.Cuenta = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Cuenta:SetJustifyH("RIGHT")
	f.CuentaSobre = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.CuentaSobre:SetJustifyH("RIGHT")
	-- La barra: se llena con la cuenta; sin horario, un brillo que espera.
	f.Pista = f:CreateTexture(nil, "ARTWORK")
	f.Pista:SetHeight(4)
	f.Relleno = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Relleno:SetPoint("TOPLEFT", f.Pista, "TOPLEFT", 0, 0)
	f.Relleno:SetPoint("BOTTOMLEFT", f.Pista, "BOTTOMLEFT", 0, 0)
	f.Brillo = f:CreateTexture(nil, "ARTWORK", nil, 2)
	f.Brillo:SetSize(40, 4)
	f.Brillo:SetColorTexture(1, 1, 1, 1)
	f.Brillo:Hide()
	f.Nota = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Nota:SetJustifyH("LEFT")
	f.Nota:SetWordWrap(true)
	f.Nota:SetMaxLines(3)
	-- La ruta: tres puntos en una línea y sus nombres debajo.
	f.RutaLinea = f:CreateTexture(nil, "ARTWORK")
	f.RutaLinea:SetHeight(2)
	f.RutaHecha = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.RutaHecha:SetHeight(2)
	f.Puntos = {}
	for i = 1, 3 do
		local p = f:CreateTexture(nil, "ARTWORK", nil, 3)
		p:SetTexture(RUTA_UI .. "circle")
		p:SetSize(8, 8)
		f.Puntos[i] = p
	end
	f.Ruta = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.Ruta:SetJustifyH("LEFT")
	f.Ruta:SetWordWrap(true)
	f.Ruta:SetMaxLines(2)
	f:SetScript("OnUpdate", animarTarjeta)
	tarjeta = f
	Arrow.tarjeta = f
	return f
end

-- El texto viejo (el del motor: la línea dorada, la de abajo y «Llegas en»)
-- y el disco no se ven con la tarjeta; el disco solo mientras caminas.
local function sinTextoViejo(conDisco)
	txtDist:Hide()
	txtMeta:Hide()
	txtEta:Hide()
	icoTramo:Hide()
	resplandor:Hide()
	icoPiso:SetShown(conDisco and pisoVisto ~= nil or false)
	if not conDisco then
		-- Sin disco a la vista (en el muelle o a bordo): el texto de antes en
		-- blanco, por si alguien lo lee (y nada atrapa el ratón).
		txtDist:SetText("")
		ponerMeta("")
	end
end

local function quitarTarjeta()
	if tarjeta and tarjeta:IsShown() then
		-- 1.4.0: si vuelve enseguida al mismo viaje, sale sin volver a entrar
		-- (Toxic: «no deja de parpadear» esperando el barco).
		tarjeta.alfaQuitada = GetTime()
		tarjeta:Hide()
		if Arrow.PL.aparte() then marco:EnableMouse(true) end -- 1.4.0 (78)
		txtDist:Show()
		txtMeta:Show()
		if marco.SetClampRectInsets then marco:SetClampRectInsets(0, 0, 0, 0) end
	elseif tarjetaVista ~= nil then
		-- 1.4.1: la tarjeta ya estaba cerrada (a bordo): la distancia y la meta
		-- vuelven igual (antes la flecha seguía sin «120 m» tras bajar del barco)
		-- y la flecha vuelve a tomar el ratón.
		txtDist:Show()
		txtMeta:Show()
		disco:Show()
		if not Arrow.PL.aparte() then marco:EnableMouse(true) end
	end
	tarjetaVista = nil
end
Arrow.QuitarTarjeta = quitarTarjeta

-- Lo que dice la tarjeta para un tramo de viaje y un estado.
-- -> { estado, kind, titulo, sobre, cuenta, cuentaSobre, nota, ruta, paso, frac, espera, urge }
-- Alfa 1.4.3 (37): tu velocidad de verdad, en yardas por segundo: la de ahora
-- si te mueves (montado, nadando, caminando), si no la de correr (con montura,
-- la suya). En combate y en mazmorras GetUnitSpeed llega secreta: entonces 7
-- (correr), sin compararla nunca (Rastreador.lua:1007 de la 1.3.9).
-- 1.4.9 (C50): la de N.Viaje (Viaje/Velocidad.lua), una sola para todo Alfa:
-- en secreto, la aprendida para tu estado (montado, nadando, en forma de viaje).
function Arrow.Velocidad() return V.VelocidadAhora() end

function Arrow.DatosTarjeta(leg, estado, secsTotal, yardas)
	local v = type(leg) == "table" and TARJETA[leg.kind]
	if not v then return nil end
	local lugar = destino(leg)
	if not lugar then return nil end
	local d = { estado = estado, kind = leg.kind, titulo = Tx(v.titulo):format(lugar) }
	local X = V.Horarios()
	local id = type(leg.transport) == "table" and leg.transport.id or leg.transport or leg.lift -- (1.4.1: el elevador)
	local now = X and X.Now and X.Now() or 0
	-- A bordo: el motor sabe cuándo llega.
	if (estado == "muelle" or estado == "abordo") and X and X.Riding then
		local riding = X.Riding(now)
		if type(riding) == "table" and riding.kind == leg.kind then
			estado = (tonumber(riding.arriveIn) or 99) <= LLEGANDO and "llegando" or "abordo"
			d.estado = estado
			d.llegaEn = tonumber(riding.arriveIn)
		end
	end
	if estado == "camino" then
		d.sobre = Tx(v.ir)
		if yardas then d.distancia = V.Distancia(floor(yardas + 0.5)) end
		-- Alfa 1.4.3 (37): y en cuánto llegas al muelle a tu paso de verdad
		-- (montado, corriendo o caminando; la velocidad secreta no se compara).
		if yardas and yardas > 0 then
			local vel = Arrow.Velocidad()
			d.alMuelle = V.Segundos and V.Segundos(yardas, { velocidad = vel }) or yardas / vel -- (1.5.5: la cuenta de todo Alfa)
			if d.alMuelle >= 1 then d.eta = "~" .. duracionRedonda(d.alMuelle) end
		end
		d.paso = 1
	elseif estado == "abordo" or estado == "llegando" then
		d.sobre = estado == "llegando" and Tx(v.llegando or "¡Tierra a la vista!") or Tx("A bordo")
		d.paso = 3
		local ride
		if X and X.NextDeparture and id then
			local _, r2 = X.NextDeparture(leg.kind, id, now, leg.side)
			ride = r2
		end
		local falta = d.llegaEn
		if falta then
			d.cuenta, d.cuentaSobre = mmss(falta), Tx("llegas en")
			local total = tonumber(ride) or tonumber(leg.seconds) or 0
			if total > 0 then d.frac = math.max(0, math.min(1, 1 - falta / total)) end
			d.urge = falta <= 10
		end
	else
		d.sobre = Tx(v.espera)
		d.paso = 2
	end
	-- La salida (barco, zepelín, tranvía): la cuenta real o la espera de siempre.
	if (estado == "camino" or estado == "muelle") and X and id and X.NextDeparture and v.aqui then
		local llega, sale = X.NextArrival(leg.kind, id, now, leg.side)
		local espera, _, medido = X.NextDeparture(leg.kind, id, now, leg.side)
		if llega and llega <= 0 and sale then
			if estado == "muelle" then d.sobre = Tx(v.aqui) end
			d.cuenta, d.cuentaSobre = mmss(sale), Tx("zarpa en")
			d.frac = 1
			d.urge = sale <= 10
		elseif medido and (espera or llega) then
			local s = espera or llega
			d.cuenta, d.cuentaSobre = mmss(s), Tx("sale en")
			d.urge = s <= 10
			local sig = espera and X.NextDeparture(leg.kind, id, now + espera + 5, leg.side)
			if sig then d.nota = Tx("Si lo pierdes, el siguiente sale en %s"):format(duracionRedonda(espera + 5 + sig)) end
			d.medido = true
			d.restante = s
			-- 1.4.0 (37): el horario lo midió un lobo de tu hermandad (Alfa_Mundo/Horarios.lua).
			-- (1.4.9: también V.HorarioDeLaManada y AlfaMundo.HorarioDeLaManada)
			local Mu = rawget(_G, "AlfaMundo")
			local hm = V.HorarioDeLaManada or (type(Mu) == "table" and Mu.HorarioDeLaManada)
			local de = type(hm) == "function" and hm(id) or nil
			if type(de) == "string" and de ~= "" then
				d.deLaManada = de
				d.nota = (d.nota and (d.nota .. "\n") or "") .. Tx("Horario medido por %s, de La Jauría"):format(de)
			end
		elseif espera then
			d.cuenta, d.cuentaSobre = ("~%d min"):format(math.max(1, floor(espera / 60 + 0.5))), Tx("sale en")
			d.espera = true -- sin horario: la barra espera
			local cada = math.max(1, floor(espera * 2 / 60 + 0.5))
			d.nota = Tx("Sale cada ~%d min"):format(cada) .. "\n" .. Tx("Mide el horario: espéralo aquí una vez")
		end
	elseif leg.kind == "fly" and estado ~= "abordo" then
		local s = tonumber(leg.seconds)
		if s and s > 0 then d.cuenta, d.cuentaSobre = duracionRedonda(s), Tx("de vuelo") end
		if estado == "camino" then d.nota = Tx("Habla con el maestro de vuelo") end
	elseif leg.kind == "portal" and estado == "camino" then
		d.nota = Tx("Lo cruzas y llegas al momento")
	end
	-- 1.5.4: una nave de varias paradas que para antes en otro muelle (Menethil > Costasur >
	-- Auberdine): dilo, que nadie se baje antes de tiempo.
	local paradas = type(leg.paradas) == "table" and leg.paradas[1] and leg.paradas or nil
	if (paradas or (tonumber(leg.paraEnMedio) or 0) > 0) and estado ~= "llegando" then
		local dice = paradas and Tx("Para antes en %s: quédate a bordo"):format(table.concat(paradas, ", "))
			or Tx("Para antes en otro muelle: quédate a bordo")
		d.nota = (d.nota and (d.nota .. "\n") or "") .. dice
		if estado == "abordo" and paradas then d.sobre = Tx("No te bajes en %s"):format(paradas[1]) end
	end
	-- La ruta: Tú, el muelle (o la torre...) y el destino.
	local T = V.Seguimiento()
	local muelle = leg.from and T and T.PlaceName and T.PlaceName(leg.from)
	muelle = AlfaBase.Texto(muelle) or Tx(v.lugar) -- (1.7.8: el secreto primero)
	muelle = muelle:match("^([^,]+)") or muelle
	d.puntos = { Tx("Tú"), muelle, lugar }
	if muelle ~= Tx(v.lugar) then d.muelle = muelle end -- (1.5.10: cuál muelle, torre o maestro de vuelo)
	-- A bordo la cuenta ya dice cuándo llegas: «llegas en» solo si después hay más camino.
	if secsTotal and not (d.llegaEn and secsTotal < d.llegaEn + 60) then d.llegas = Tx("llegas en %s"):format(duracionRedonda(secsTotal)) end
	return d
end

---------------------------------------------------------------------------
-- Alfa 1.4.0 (69): la tarjeta compacta (nav.viajeCompacto, de fábrica). Toxic:
-- «ocupa mucho, no se entiende el ícono, no se cierra y se queda al llegar».
-- Dos renglones junto al dibujo del transporte (grifo o murciélago según tu
-- bando, barco, zepelín, tranvía, portal):
--   «Vuelo a Forjaz                  1:31»
--   «Ve con el maestro de vuelo · 1066 yd»
-- Lo demás (la nota, la ruta, cuándo llegas) en el cuadro al pasar el ratón.
-- Se cierra con su X o con clic derecho (hasta el siguiente destino); a bordo
-- se queda TJ_A_BORDO segundos y se va sola, y al llegar ya no vuelve. Fuera
-- de combate toma el ratón; en combate no (no atrapa clics).
--   Arrow.Tarjeta().compacta / .cerrada
---------------------------------------------------------------------------
local TJ_COMPACTA = 272
local TJ_A_BORDO = 6
local pintarCompacta
Arrow.cerradas = {} -- tramo (kind|título) -> true: lo cerraste
do
local MEDALLA_C = 30

local function claveDe(d) return tostring(d.kind) .. "|" .. tostring(d.titulo) end

local function iconoDe(d)
	if d.kind == "fly" then
		local f = UnitFactionGroup and UnitFactionGroup("player")
		if not (issecretvalue and issecretvalue(f)) and f == "Horde" then return "viaje-murcielago" end
	end
	return TARJETA[d.kind].icono
end
Arrow.IconoViaje = iconoDe

local function detalle(f)
	local d = tarjetaVista
	if not d or enCombate() then return end
	GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
	GameTooltip:SetText(d.titulo, Arrow.RGB("text"))
	local r, g, b = Arrow.RGB("textDim")
	if d.sobre then GameTooltip:AddLine(d.sobre .. (d.distancia and ("  \194\183  " .. d.distancia) or "") .. (d.eta and ("  \194\183  " .. d.eta) or ""), r, g, b, true) end
	if d.cuenta then
		local cr, cg, cb = Arrow.RGB("arrowText")
		GameTooltip:AddLine((d.cuentaSobre and (d.cuentaSobre .. " ") or "") .. d.cuenta, cr, cg, cb)
	end
	if d.nota then GameTooltip:AddLine(d.nota, r, g, b, true) end
	if d.puntos then GameTooltip:AddLine(table.concat(d.puntos, "  \226\128\186  "), r, g, b, true) end
	if d.llegas then GameTooltip:AddLine(d.llegas:sub(1, 1):upper() .. d.llegas:sub(2), r, g, b) end
	GameTooltip:AddLine(" ")
	local mr, mg, mb = Arrow.RGB("textMuted")
	GameTooltip:AddLine(Tx("Clic derecho o la X: cerrarla"), mr, mg, mb)
	GameTooltip:Show()
end

local function cerrar(f)
	local d = tarjetaVista
	if d then Arrow.cerradas[claveDe(d)] = true end
	if GameTooltip:GetOwner() == f then GameTooltip:Hide() end
	f:Hide()
	f.alfaCerrada = true
end

local function armarCompacta(K, f)
	if f.Cerrar then return end
	f.Cerrar = K.BotonIcono(f, "ic-cerrar", function() cerrar(f) Arrow.Usar("tarjetaCerrar") end, { tam = 18, icono = 9, ayuda = Tx("Cerrar") })
	f.Cerrar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
	f:SetScript("OnEnter", detalle)
	f:SetScript("OnLeave", function(self) if GameTooltip:GetOwner() == self then GameTooltip:Hide() end end)
	f:SetScript("OnMouseUp", function(self, boton)
		if boton == "RightButton" and not enCombate() then cerrar(self) Arrow.Usar("tarjetaCerrar") end
	end)
end

-- -> true si se encargó (pintada, cerrada o ida sola); false: la flecha de siempre.
function pintarCompacta(K, f, d, abajo)
	local clave = claveDe(d)
	-- A bordo: unos segundos y se va; al llegar ya no vuelve.
	if d.estado == "abordo" or d.estado == "llegando" then
		f.alfaBordo = f.alfaBordo or {}
		local t = GetTime and GetTime() or 0
		f.alfaBordo[clave] = f.alfaBordo[clave] or t
		if t - f.alfaBordo[clave] > TJ_A_BORDO or (d.llegaEn and d.llegaEn <= 1) then Arrow.cerradas[clave] = true end
	end
	if Arrow.cerradas[clave] then
		if f:IsShown() then
			f:Hide()
			if GameTooltip:GetOwner() == f then GameTooltip:Hide() end
		end
		f.alfaCerrada = true
		tarjetaVista = d
		-- Caminando al muelle, la flecha de siempre; en el muelle o a bordo, nada.
		if abajo then return false end
		sinTextoViejo(false)
		return true
	end
	f.alfaCerrada = false
	armarCompacta(K, f)
	local r, g, b, metal = colorTarjeta(K)
	local nuevo = not f:IsShown() or f.alfaAbajo ~= abajo or f.alfaModo ~= "compacta"
	if nuevo then
		f.alfaT, f.alfaAnclada = 0, false
		-- 1.4.0: el mismo viaje que se acaba de quitar vuelve sin entrar otra vez.
		if f.alfaViaje == tostring(d.kind) .. "|" .. tostring(d.titulo) and GetTime() - (f.alfaQuitada or -99) < 2 then f.alfaT = 99 end
		f.alfaViaje = tostring(d.kind) .. "|" .. tostring(d.titulo)
		f:ClearAllPoints()
		Arrow.PL.anclar(f, abajo, 0)
	end
	f.alfaModo, f.alfaFirma = "compacta", nil
	f.alfaAbajo = abajo
	f.alfaQuieta = AlfaBase.Ajuste("ui.reduceMotion") and true or false
	f.alfaEspera, f.alfaUrge = false, false
	-- Lo que no va en la compacta.
	for _, x in ipairs({ f.Pista, f.Relleno, f.Brillo, f.Nota, f.RutaLinea, f.RutaHecha, f.Ruta, f.CuentaSobre, f.Adorno }) do x:Hide() end
	for _, p in ipairs(f.Puntos) do p:Hide() end
	f.Medalla:SetSize(MEDALLA_C, MEDALLA_C)
	f.Medalla:ClearAllPoints()
	f.Medalla:SetPoint("LEFT", f, "LEFT", TJ_PAD + 2, 0)
	f.Halo:SetSize(MEDALLA_C * 1.6, MEDALLA_C * 1.6)
	f.Icono:SetSize(MEDALLA_C * 0.72, MEDALLA_C * 0.72)
	f.Icono:SetTexture(NUCLEO_MEDIA .. iconoDe(d))
	f.Icono:SetVertexColor(r, g, b, 1)
	f.Aro:SetVertexColor(r, g, b, 0.9)
	f.Halo:SetVertexColor(r, g, b, 0.35) -- (1.7.0: en su color; un SetAlpha de antes lo borraba y brillaba de más)
	f.Fondo:SetVertexColor(K.ConAlfa("hundido", 0.95))
	f.Franja:SetVertexColor(r, g, b, 1)
	f.Cuenta:SetAlpha(1)
	local x = TJ_PAD * 2 + 2 + MEDALLA_C
	local derecha = 4 + 18 + 6 -- la X
	-- Renglón 1: el título entero (el destino es lo que importa).
	local ancho = TJ_COMPACTA - x - derecha
	letra(K, f.Titulo, "cuerpo")
	f.Titulo:SetTextColor(K.Color("texto"))
	f.Titulo:SetWidth(ancho)
	f.Titulo:SetWordWrap(false)
	f.Titulo:SetMaxLines(1)
	-- 1.5.1: antes de cortarlo con «…», una letra un escalón más chica si así cabe entero
	-- (K.Encajar); la sombra de la flecha vuelve encima.
	local cupo = false
	if type(K.Encajar) == "function" then
		f.Titulo:SetText(d.titulo)
		local ok, _, si = pcall(K.Encajar, f.Titulo, ancho, { "cuerpo", "etiqueta", "pequeno" })
		cupo = ok and si or false
		local sr, sg, sb = Arrow.RGB("shade")
		f.Titulo:SetShadowColor(sr, sg, sb, 0.9)
		f.Titulo:SetShadowOffset(1, -1)
	end
	if not cupo then
		f.Titulo:SetWidth(ancho)
		f.Titulo:SetText(Arrow.AcortarA and Arrow.AcortarA(f.Titulo, d.titulo, ancho) or d.titulo)
	end
	f.Titulo:ClearAllPoints()
	f.Titulo:SetPoint("TOPLEFT", f, "TOPLEFT", x, -TJ_PAD)
	local y = TJ_PAD + altoTexto(K, f.Titulo, 14)
	-- Renglón 2: la cuenta (en el color del viaje) y qué hacer, o de quién es el horario.
	local anchoCuenta = 0
	-- Caminando al muelle, lo que importa es a cuánto está (la cuenta, en el cuadro).
	local cuenta = d.estado ~= "camino" and d.cuenta or nil
	if cuenta then
		letra(K, f.Cuenta, "cuerpo")
		f.Cuenta:SetJustifyH("LEFT")
		f.Cuenta:SetWidth(0)
		if metal then f.Cuenta:SetTextColor(metal[1], metal[2], metal[3], 1) else f.Cuenta:SetTextColor(Arrow.RGB("arrowText")) end
		f.Cuenta:SetText(cuenta)
		f.Cuenta:ClearAllPoints()
		f.Cuenta:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 3))
		anchoCuenta = math.ceil(tonumber(f.Cuenta:GetStringWidth()) or 0) + 8
		f.Cuenta:Show()
	else
		f.Cuenta:Hide()
	end
	local dos = d.sobre or ""
	-- Corto y completo: «Maestro de vuelo · 1066 yd», no «Habla con el…».
	local v = TARJETA[d.kind]
	if v and v.corto and (dos == Tx(v.ir) or (d.kind == "fly" and dos == Tx(v.espera))) then dos = Tx(v.corto) end
	local anchoDos = TJ_COMPACTA - x - TJ_PAD - anchoCuenta
	letra(K, f.Sobre, "pequeno")
	-- 1.5.10: caminando, a CUÁL («320 yd · Al muelle: Puerto Menethil»), si cabe; Toxic: «que diga claro a dónde ir»
	if d.estado == "camino" and d.muelle and Arrow.AcortarA then
		local pre = d.distancia and (d.distancia .. "  \194\183  ") or ""
		for _, t in ipairs({ dos .. ": " .. d.muelle, d.muelle }) do
			if Arrow.AcortarA(f.Sobre, pre .. t, anchoDos) == pre .. t then dos = t break end
		end
	end
	if d.distancia and d.estado == "camino" then dos = d.distancia .. "  \194\183  " .. dos
	elseif d.distancia then dos = dos .. "  \194\183  " .. d.distancia end
	if d.deLaManada and d.estado ~= "camino" then dos = Tx("Horario medido por %s, de La Jauría"):format(d.deLaManada) end
	f.Sobre:SetTextColor(K.Color("textoSuave"))
	f.Sobre:SetWidth(anchoDos)
	f.Sobre:SetWordWrap(false)
	-- Alfa 1.4.3 (37): y cuánto tardas al muelle a tu paso, solo si cabe entero
	-- (el renglón corto y completo manda: «1066 yd · Maestro de vuelo»).
	if d.eta and d.estado == "camino" and dos ~= "" and Arrow.AcortarA then
		local conEta = dos .. "  \194\183  " .. d.eta
		if Arrow.AcortarA(f.Sobre, conEta, anchoDos) == conEta then dos = conEta end
	end
	f.Sobre:SetText(Arrow.AcortarA and Arrow.AcortarA(f.Sobre, dos, anchoDos) or dos)
	f.Sobre:ClearAllPoints()
	if cuenta then
		f.Sobre:SetPoint("LEFT", f.Cuenta, "RIGHT", 8, 0)
	else
		f.Sobre:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 3))
	end
	f.Sobre:SetShown(dos ~= "")
	if dos ~= "" or cuenta then
		y = y + 3 + math.max(cuenta and altoTexto(K, f.Cuenta, 14) or 0, dos ~= "" and altoTexto(K, f.Sobre, 12) or 0)
	end
	y = math.max(y, MEDALLA_C) + TJ_PAD
	f:SetSize(TJ_COMPACTA, y)
	local libre = not enCombate()
	f:EnableMouse(libre)
	f.Cerrar:SetShown(libre)
	f:Show()
	Arrow.PL.medir(f) -- 1.4.0 (78)
	sinTextoViejo(abajo)
	local sobra = math.max(0, (TJ_COMPACTA - ANCHO) / 2)
	if marco.SetClampRectInsets then marco:SetClampRectInsets(-sobra, sobra, 0, abajo and -(y + 6 - ALTO_TEXTO) or 0) end
	tarjetaVista = d
	return true
end
end

-- 1.5.9: lo que toca hacer ahora en un viaje (vuelo, barco, zepelín, tranvía, portal, elevador), con las palabras de
-- la tarjeta, para quien lo diga en otro lado (el rastreador). Sin viaje, o ya en la última caminata: nil.
--   { haz = «Ve con el maestro de vuelo» | «Habla con el maestro de vuelo», toma = «Vuelo a Costasur», kind,
--     caminando = true mientras vas hacia él (la distancia y el tiempo: V.UltimaMuestra) }
function V.TramoAhora()
	local T = V.Seguimiento()
	if not (V.DestinoActual() and T.Active()) then return nil end
	local leg = T.CurrentLeg()
	local camina = leg.kind == "walk"
	if camina then leg = T.NextLeg() end
	local v = leg and TARJETA[leg.kind]
	if not v then return nil end
	local lugar = destino(leg)
	return { haz = Tx(camina and v.ir or v.espera), toma = lugar and Tx(v.titulo):format(lugar) or leg.label, kind = leg.kind,
		caminando = camina or nil }
end

-- Pinta la tarjeta. -> true si se pudo (sin el Kit, false: el texto de antes).
local function pintarTarjeta(d, abajo)
	local K = kit()
	if not (K and d) then return false end
	local f = armarTarjeta(K)
	if AlfaBase.Ajuste("nav.viajeCompacto") ~= false then return pintarCompacta(K, f, d, abajo) end
	-- (la grande: lo que la compacta escondió vuelve)
	if f.alfaModo ~= "grande" then
		f.alfaModo, f.alfaFirma, f.alfaCerrada = "grande", nil, false
		f.Medalla:SetSize(TJ_MEDALLA, TJ_MEDALLA)
		f.Medalla:ClearAllPoints()
		f.Medalla:SetPoint("TOPLEFT", f, "TOPLEFT", TJ_PAD + 2, -TJ_PAD)
		f.Halo:SetSize(TJ_MEDALLA * 1.7, TJ_MEDALLA * 1.7)
		f.Icono:SetSize(TJ_MEDALLA * 0.62, TJ_MEDALLA * 0.62)
		f.Titulo:SetWordWrap(true)
		f.Titulo:SetMaxLines(2)
		f.Sobre:SetWordWrap(true)
		f.Sobre:Show()
		for _, x in ipairs({ f.RutaLinea, f.Ruta }) do x:Show() end
		for _, p in ipairs(f.Puntos) do p:Show() end
		if f.Cerrar then f.Cerrar:Hide() end
		f.Cuenta:SetJustifyH("RIGHT")
		f:EnableMouse(false)
	end
	local r, g, b, metal = colorTarjeta(K)
	local B = K.Bando and K.Bando()
	local firma = table.concat({ d.estado, d.kind, d.titulo, d.sobre or "", d.distancia or "", d.eta or "", d.cuenta or "", d.nota or "",
		tostring(d.frac or ""), d.llegas or "", tostring(abajo) }, "|")
	local nuevo = not f:IsShown() or f.alfaAbajo ~= abajo
	if nuevo then
		f.alfaT, f.alfaAnclada = 0, false
		-- 1.4.0: el mismo viaje que se acaba de quitar vuelve sin entrar otra vez.
		if f.alfaViaje == tostring(d.kind) .. "|" .. tostring(d.titulo) and GetTime() - (f.alfaQuitada or -99) < 2 then f.alfaT = 99 end
		f.alfaViaje = tostring(d.kind) .. "|" .. tostring(d.titulo)
		f:ClearAllPoints()
		Arrow.PL.anclar(f, abajo, 0)
	end
	f.alfaAbajo = abajo
	f.alfaQuieta = AlfaBase.Ajuste("ui.reduceMotion") and true or false
	f.alfaEspera = d.espera and true or false
	f.alfaUrge = d.urge and true or false
	if not d.urge then f.Cuenta:SetAlpha(1) end
	if firma == f.alfaFirma and not nuevo then
		f:Show()
		sinTextoViejo(abajo)
		return true
	end
	f.alfaFirma = firma
	f.Franja:SetVertexColor(r, g, b, 1)
	f.Aro:SetVertexColor(r, g, b, 0.9)
	f.Halo:SetVertexColor(r, g, b, 1)
	f.Icono:SetTexture(NUCLEO_MEDIA .. Arrow.IconoViaje(d))
	f.Icono:SetVertexColor(r, g, b, 1)
	f.Fondo:SetVertexColor(K.ConAlfa("hundido", 0.95))
	if B and B.adorno then
		f.Adorno:SetTexture(B.adorno)
		f.Adorno:SetVertexColor(1, 1, 1, 1)
		f.Adorno:Show()
	else
		f.Adorno:Hide()
	end
	local x = TJ_PAD * 2 + 2 + TJ_MEDALLA
	local y = TJ_PAD
	-- La cuenta grande a la derecha.
	local anchoCuenta = 0
	if d.cuenta then
		letra(K, f.CuentaSobre, "mayus")
		f.CuentaSobre:SetTextColor(K.Color("textoSuave"))
		f.CuentaSobre:SetText(K.Mayus(d.cuentaSobre or ""))
		letra(K, f.Cuenta, "cifra")
		if metal then f.Cuenta:SetTextColor(metal[1], metal[2], metal[3], 1) else f.Cuenta:SetTextColor(Arrow.RGB("arrowText")) end
		f.Cuenta:SetText(d.cuenta)
		f.CuentaSobre:ClearAllPoints()
		f.CuentaSobre:SetPoint("TOPRIGHT", f, "TOPRIGHT", -TJ_PAD - 2, -y - 1)
		f.Cuenta:ClearAllPoints()
		f.Cuenta:SetPoint("TOPRIGHT", f.CuentaSobre, "BOTTOMRIGHT", 0, -2)
		anchoCuenta = math.ceil(math.max(f.Cuenta:GetStringWidth() or 0, f.CuentaSobre:GetStringWidth() or 0)) + 10
		f.Cuenta:Show()
		f.CuentaSobre:Show()
	else
		f.Cuenta:Hide()
		f.CuentaSobre:Hide()
	end
	local ancho = TJ_COLUMNA - anchoCuenta
	letra(K, f.Sobre, "mayus")
	f.Sobre:SetTextColor(r, g, b, 1)
	f.Sobre:SetWidth(ancho)
	f.Sobre:SetText(K.Mayus(d.sobre or "") .. (d.distancia and ("  \194\183  " .. d.distancia) or "") .. (d.eta and ("  \194\183  " .. d.eta) or ""))
	f.Sobre:ClearAllPoints()
	f.Sobre:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y - 1)
	y = y + 1 + altoTexto(K, f.Sobre, 10)
	letra(K, f.Titulo, "subtitulo")
	f.Titulo:SetTextColor(K.Color("texto"))
	f.Titulo:SetWidth(ancho)
	f.Titulo:SetText(d.titulo)
	f.Titulo:ClearAllPoints()
	f.Titulo:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 3))
	y = y + 3 + altoTexto(K, f.Titulo, 16)
	if d.cuenta then
		local altoC = TJ_PAD + 1 + altoTexto(K, f.CuentaSobre, 10) + 2 + altoTexto(K, f.Cuenta, 24)
		y = math.max(y, altoC)
	end
	-- La barra.
	local conBarra = d.frac ~= nil or d.espera or d.medido
	f.Pista:ClearAllPoints()
	if conBarra then
		f.Pista:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 7))
		f.Pista:SetWidth(TJ_COLUMNA)
		f.alfaPista = TJ_COLUMNA
		f.Pista:SetColorTexture(K.ConAlfa("hundido", 0.95))
		f.Pista:Show()
		local frac = d.frac
		if d.medido and d.restante then
			-- La primera cuenta que vio es la barra entera: se llena al acercarse la salida.
			if not f.alfaRef or f.alfaRefTramo ~= d.titulo or d.restante > f.alfaRef then
				f.alfaRef, f.alfaRefTramo = math.max(d.restante, 1), d.titulo
			end
			frac = 1 - d.restante / f.alfaRef
		end
		f.Relleno:SetColorTexture(r, g, b, 1)
		f.Relleno:SetWidth(math.max(1, TJ_COLUMNA * (frac or 0)))
		f.Relleno:SetShown((frac or 0) > 0)
		f.Brillo:SetVertexColor(r, g, b, 0.85)
		f.Brillo:SetShown(d.espera and true or false)
		if d.espera then
			f.Brillo:ClearAllPoints()
			f.Brillo:SetPoint("LEFT", f.Pista, "LEFT", 0, 0)
		end
		y = y + 7 + 4
	else
		f.Pista:Hide()
		f.Relleno:Hide()
		f.Brillo:Hide()
	end
	-- La nota.
	if d.nota then
		letra(K, f.Nota, "pequeno")
		f.Nota:SetTextColor(K.Color("textoSuave"))
		f.Nota:SetWidth(TJ_COLUMNA)
		f.Nota:SetText(d.nota)
		f.Nota:ClearAllPoints()
		f.Nota:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 6))
		f.Nota:Show()
		y = y + 6 + altoTexto(K, f.Nota, 12)
	else
		f.Nota:Hide()
	end
	-- La ruta: los tres puntos y sus nombres, el de ahora en el color del viaje.
	y = y + 10
	local x0, x1 = x + 4, x + TJ_COLUMNA - 4
	f.RutaLinea:ClearAllPoints()
	f.RutaLinea:SetPoint("LEFT", f, "TOPLEFT", x0, -(y + 4))
	f.RutaLinea:SetWidth(x1 - x0)
	f.RutaLinea:SetColorTexture(K.ConAlfa("lineaFuerte", 1))
	local paso = d.paso or 1
	local hecho = (paso - 1) / 2
	f.RutaHecha:ClearAllPoints()
	f.RutaHecha:SetPoint("LEFT", f, "TOPLEFT", x0, -(y + 4))
	f.RutaHecha:SetWidth(math.max(1, (x1 - x0) * hecho))
	f.RutaHecha:SetColorTexture(r, g, b, 1)
	f.RutaHecha:SetShown(hecho > 0)
	for i, p in ipairs(f.Puntos) do
		local px = x0 + (x1 - x0) * (i - 1) / 2
		local actual = i == paso
		local tam = actual and 10 or 7
		p:SetSize(tam, tam)
		p:ClearAllPoints()
		p:SetPoint("CENTER", f, "TOPLEFT", px, -(y + 4))
		if i <= paso then p:SetVertexColor(r, g, b, 1) else p:SetVertexColor(K.Color("textoTenue")) end
	end
	y = y + 10
	local partes = {}
	local cr, cg, cb = r, g, b
	if metal then cr, cg, cb = metal[1], metal[2], metal[3] end
	local hex = ("|cff%02x%02x%02x"):format(floor(cr * 255 + 0.5), floor(cg * 255 + 0.5), floor(cb * 255 + 0.5))
	for i, n in ipairs(d.puntos or {}) do
		partes[i] = i == paso and (hex .. n .. "|r") or n
	end
	local ruta = table.concat(partes, "  \226\128\186  ")
	letra(K, f.Ruta, "pequeno")
	f.Ruta:SetTextColor(K.Color("textoSuave"))
	f.Ruta:SetWidth(TJ_COLUMNA)
	if d.llegas then
		-- En la misma línea si cabe; si no, en la suya (nunca partida a la mitad).
		f.Ruta:SetText(ruta)
		local libre = TJ_COLUMNA - (tonumber(f.Ruta:GetStringWidth()) or 0)
		f.Ruta:SetText(d.llegas)
		local pide = (tonumber(f.Ruta:GetStringWidth()) or 0) + 16
		if libre >= pide then
			ruta = ruta .. "  \194\183  " .. d.llegas
		else
			ruta = ruta .. "\n" .. d.llegas:sub(1, 1):upper() .. d.llegas:sub(2)
		end
	end
	f.Ruta:SetText(ruta)
	f.Ruta:ClearAllPoints()
	f.Ruta:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + 2))
	y = y + 2 + altoTexto(K, f.Ruta, 12)
	y = math.max(y, TJ_PAD + TJ_MEDALLA) + TJ_PAD
	f:SetHeight(y)
	f:SetWidth(TJ_ANCHO)
	if f.alfaQuieta then f.Halo:SetAlpha(0.4) end
	f:Show()
	Arrow.PL.medir(f) -- 1.4.0 (78)
	sinTextoViejo(abajo)
	local sobra = math.max(0, (TJ_ANCHO - ANCHO) / 2)
	if marco.SetClampRectInsets then marco:SetClampRectInsets(-sobra, sobra, 0, abajo and -(y + 6 - ALTO_TEXTO) or 0) end
	tarjetaVista = d
	return true
end

function Arrow.Tarjeta()
	if tarjeta and tarjeta.alfaCerrada and tarjetaVista then return { cerrada = true, estado = tarjetaVista.estado, kind = tarjetaVista.kind } end
	if not (tarjeta and tarjeta:IsShown() and tarjetaVista) then return nil end
	local d = tarjetaVista
	return { estado = d.estado, kind = d.kind, titulo = d.titulo, sobre = tarjeta.Sobre:GetText(), cuenta = d.cuenta,
		nota = d.nota, ruta = tarjeta.Ruta:GetText(), barra = tarjeta.Pista:IsShown() or nil, espera = d.espera or nil,
		abajo = tarjeta.alfaAbajo or nil, paso = d.paso, compacta = tarjeta.alfaModo == "compacta" or nil,
		icono = tarjeta.Icono:GetTexture(), cerrar = tarjeta.Cerrar ~= nil and tarjeta.Cerrar:IsShown() or nil,
		viejo = txtDist:IsShown() or txtMeta:IsShown() or txtEta:IsShown() or icoTramo:IsShown() or nil }
end

-- 1.5.5 (NAV4, NAV12): lo que la flecha (o su tarjeta) acaba de pintar: la distancia y el
-- tiempo (false: no enseña tiempo). Hoy y la ficha del mapa lo leen con V.UltimaMuestra.
local function ensenar(yd, segundos)
	if V.FlechaEnsena then V.FlechaEnsena(yd, segundos) end
end

-- Caminando a un muelle (el tramo que sigue es un viaje): la tarjeta va
-- debajo de la flecha. -> true si la pintó.
-- (1.5.5: con `medido`, como el tiempo de la flecha: por el camino no se le suma el rodeo)
local function pintarCamino(T, dist, medido)
	local siguiente = T and T.NextLeg and T.NextLeg()
	if not (type(siguiente) == "table" and TARJETA[siguiente.kind]) then return false end
	local t = GetTime()
	if tarjetaVista and tarjetaVista.estado == "camino" and viajeCuando and t - viajeCuando < 0.25 then
		sinTextoViejo(true)
		return true
	end
	viajeCuando = t
	local okR, secs = false, nil
	if conTiempo and T.Remaining then okR, secs = pcall(T.Remaining, dist, medido) end
	secs = okR and tonumber(secs) or nil
	local d = Arrow.DatosTarjeta(siguiente, "camino", secs, dist)
	local pintada = pintarTarjeta(d, true)
	if pintada then ensenar(dist, conTiempo and (secs and floor(secs + 0.5) or false) or nil) end
	return pintada
end

-- Pinta el viaje en la flecha (solo lo que cambió). -> true si era un viaje.
local function pintarViaje(leg, secsTotal)
	-- Cuatro veces por segundo basta (la flecha mira el mundo 20 veces).
	local t = GetTime()
	if viajeVisto and viajeCuando and t - viajeCuando < 0.25 and viajeVisto.leg == leg then
		if tarjetaVista then sinTextoViejo(false) end
		return true
	end
	viajeCuando = t
	local linea, debajo, llegas = Arrow.TextoViaje(leg, secsTotal)
	-- 1.3.9: la tarjeta de Alfa; el texto de antes solo sin el Kit.
	if linea and pintarTarjeta(Arrow.DatosTarjeta(leg, "muelle", secsTotal), false) then
		viajeVisto = { linea = linea, debajo = debajo, llegas = llegas, kind = leg.kind, leg = leg }
		if floor(marco:GetWidth() + 0.5) ~= ANCHO or floor(marco:GetHeight() + 0.5) ~= DISCO + ALTO_TEXTO then
			marco:SetSize(ANCHO, DISCO + ALTO_TEXTO)
		end
		disco:Show()
		verFlecha(false)
		-- Solo el área de la tarjeta (arriba) toma el ratón para moverla.
		marco:SetHitRectInsets((ANCHO - DISCO) / 2, (ANCHO - DISCO) / 2, 0, ALTO_TEXTO)
		-- 1.4.0 (78): con la tarjeta aparte, el lugar vacío de la flecha no toma el ratón.
		if Arrow.PL.aparte() then marco:EnableMouse(false) end
		-- 1.4.1: la tarjeta cerrada (a bordo, su X o clic derecho) deja vacío el
		-- lugar de la flecha: ni disco ni ratón (era un cuadro invisible que se
		-- tragaba el clic y el giro de la cámara todo el viaje).
		if tarjeta and tarjeta.alfaCerrada then
			disco:Hide()
			marco:EnableMouse(false)
		end
		return true
	end
	if not linea then
		-- Alfa 1.3.8 (revisión): el tramo dejó de ser viaje sin cambiar de modo:
		-- la flecha vuelve a su tamaño de siempre.
		if viajeVisto and (floor(marco:GetWidth() + 0.5) ~= ANCHO or floor(marco:GetHeight() + 0.5) ~= DISCO + ALTO_TEXTO) then
			marco:SetSize(ANCHO, DISCO + ALTO_TEXTO)
			tomarRaton(true) -- (en «instruction» el disco está a la vista)
		end
		if viajeVisto or tarjetaVista then
			quitarTarjeta()
			tomarRaton(true)
		end
		viajeVisto = nil
		return false
	end
	local v = viajeVisto
	if not (v and v.linea == linea) then txtDist:SetText(linea) end
	if not (v and v.debajo == debajo) then ponerMeta(debajo or "") end
	if llegas then
		if not (v and v.llegas == llegas) then txtEta:SetText(llegas) end
		txtEta:Show()
	else
		txtEta:Hide()
	end
	viajeVisto = { linea = linea, debajo = debajo, llegas = llegas, kind = leg.kind, leg = leg }
	-- El marco crece con lo que dice (nada de textos que se salgan de su caja);
	-- solo el disco sigue tomando el ratón.
	local w = ANCHO
	for _, fs in ipairs({ txtDist, txtMeta, txtEta }) do
		local sw = fs:IsShown() and fs.GetStringWidth and fs:GetStringWidth() or 0
		if type(sw) == "number" and sw + 12 > w then w = sw + 12 end
	end
	w = math.ceil(w)
	local h = DISCO + ALTO_TEXTO + VIAJE_ALTO
	if w ~= floor(marco:GetWidth() + 0.5) or h ~= floor(marco:GetHeight() + 0.5) then
		marco:SetSize(w, h)
		local side = (w - DISCO) / 2
		marco:SetHitRectInsets(side, side, 0, h - DISCO)
	end
	return true
end
function Arrow.Viaje() return modo == "instruction" and viajeVisto or nil end

-- Para el banco y para quien quiera saber qué dice la llegada.
function Arrow.Llegada()
	if not (llegadaVista and llegada and llegada:IsShown()) then return nil end
	local b = llegada.Siguiente
	return {
		sobre = llegada.Sobre:GetText(), accion = llegada.Accion:IsShown() and llegada.Accion:GetText() or nil,
		avance = llegada.Avance:IsShown() and llegada.Avance:GetText() or nil,
		barra = llegada.Pista:IsShown() or (llegada.Huellas ~= nil and llegada.Huellas:IsShown()) or nil,
		huellas = llegada.Huellas ~= nil and llegada.Huellas:IsShown() or nil,
		lobo = llegada.Lobo:GetTexture(), aroViejo = aro:IsShown() or huella:IsShown() or aroPiel:IsShown() or nil,
		siguiente = b ~= nil and b:IsShown() or nil, clicable = b ~= nil and b:IsShown() and b:IsMouseEnabled() or nil,
		seVa = llegada.alfaQueda ~= math.huge or nil,
		nota = llegada.Nota ~= nil and llegada.Nota:IsShown() and llegada.Nota:GetText() or nil, -- 1.3.3
		piedra = piedraVista or nil, -- 1.3.1: se desvanece sola (sin avance que contar)
	}
end

-- 1.3.7: el marco de la placa mientras se ve (para que el anuncio de zona,
-- Kit/Anuncio.lua, salga en orden: espera o va debajo de ella, nunca encima).
function Arrow.PlacaMarco()
	if llegadaVista and llegada and llegada:IsShown() and not llegada.alfaOculta then return llegada end
	return nil
end

-- El marco vuelve a su medida de siempre (un viaje lo agranda).
local function medidaDeSiempre()
	if floor(marco:GetWidth() + 0.5) ~= ANCHO or floor(marco:GetHeight() + 0.5) ~= DISCO + ALTO_TEXTO then
		marco:SetSize(ANCHO, DISCO + ALTO_TEXTO)
	end
end

-- Lo que dice cada modo al entrar en él (después de poner las piezas).
local PINTA = {}
function PINTA.arrived(m)
	enLlegada = 0
	local r, g, b = Arrow.RGB("arrowNear")
	aro:SetVertexColor(r, g, b, 1)
	resplandor:SetVertexColor(r, g, b, 0.5)
	aroPiel:SetVertexColor(r, g, b, 1)
	palomita:SetVertexColor(r, g, b, 1)
	huella:SetVertexColor(r, g, b, 1)
	-- (1.5.1: el velo del Kit, no un café fijo: sigue al estilo de Alfa)
	velo:SetVertexColor(Arrow.ColorVelo())
	huella:SetSize(DISCO * 0.5, DISCO * 0.5)
	huella:SetAlpha(1)
	-- Alfa 1.3.7c: quien quiera festejar la llegada (Lya da un brinco).
	if m == "arrived" and AlfaBase.Emitir then AlfaBase.Emitir("ALFA_LLEGADA", V.DestinoActual()) end
	-- Alfa 1.2.9: la placa de llegada; sin el Kit, los renglones.
	if pintarLlegada(m) then return end
	txtDist:SetTextColor(Arrow.RGB("arrowNearText"))
	-- Un área nunca se cumple parado en un punto: se busca y se sigue (clic en la flecha).
	txtDist:SetText(m == "search" and Tx("Busca por aquí") or Tx("Llegaste"))
	if m ~= "search" then return end
	colorEta()
	txtEta:SetText(Tx("Haz clic en la flecha para ir al siguiente lugar"))
	txtEta:Show()
end
PINTA.search = PINTA.arrived
function PINTA.far()
	local r, g, b = Arrow.RGB("place")
	txtDist:SetTextColor(r, g, b, 1)
	txtDist:SetText(V.ZonaDestino() or Tx("Zona desconocida"))
	colorEta()
	txtEta:SetText(Tx("En otro continente"))
	txtEta:Show()
end
function PINTA.nopos()
	-- Nada a qué apuntar ni qué medir: la meta (del destino o del tramo) se queda.
	txtDist:SetTextColor(Arrow.RGB("textDim"))
	txtDist:SetText(Tx("Aquí no hay posición"))
end
function PINTA.instruction()
	-- Hacer algo aquí: «Vuela a Villadorada», «Toma el zepelín a Entrañas».
	local T = V.Seguimiento()
	local leg = T and T.CurrentLeg and T.CurrentLeg()
	-- Alfa 1.3.3: el tramo de la piedra va en su placa.
	if leg and leg.kind == "hearth" and pintarPiedra(leg) then return end
	quitarLlegada()
	icoTramo:SetTexture(RUTA_UI .. (leg and ICONO_TRAMO[leg.kind] or "icon-goto"))
	local r, g, b = Arrow.RGB("arrow")
	icoTramo:SetVertexColor(r, g, b, 1)
	resplandor:SetVertexColor(r, g, b, 0.45)
	txtDist:SetTextColor(Arrow.RGB("arrowText"))
	txtDist:SetText(T and T.CurrentLabel() or "")
	local destino = V.DestinoActual()
	ponerMeta(destino and destino.label or "")
	colorEta()
end
function PINTA.travel()
	txtDist:SetTextColor(Arrow.RGB("text"))
	colorEta()
	local T = V.Seguimiento()
	if T and T.Active() then ponerMeta(textoRuta(T)) end
end

-- 1.5.0 (Viaje/Puentes.lua): mientras otra flecha guía (nav.useTomTomArrow),
-- caminando derecho al destino la de Alfa se aparta: ni disco, ni dardo, ni renglones, ni
-- ratón. La tarjeta del viaje y la placa de llegada siguen. Arrow.Apartada(conRuta) la
-- pone Puentes.lua; Arrow.EstaApartada() dice si ahora está apartada.
local apartadaVista = false
local function apartar(si)
	if si == apartadaVista then
		if si then disco:Hide() verFlecha(false) marco:EnableMouse(false) end
		return
	end
	apartadaVista = si
	local a = si and 0 or 1
	txtDist:SetAlpha(a) txtMeta:SetAlpha(a) txtEta:SetAlpha(a) txtCuenta:SetAlpha(a)
	if si then
		disco:Hide()
		verFlecha(false)
		marco:EnableMouse(false)
	else
		marco:EnableMouse(not Arrow.PL.aparte())
	end
end
function Arrow.EstaApartada() return apartadaVista end

local function ponerModo(m)
	if m == modo then return end
	if apartadaVista then apartar(false) end
	modo = m
	viajeVisto, viajeCuando = nil, nil -- Alfa 1.3.8: el viaje se vuelve a pintar entero
	quitarTarjeta() -- Alfa 1.3.9: la tarjeta del viaje vuelve a salir si sigue
	medidaDeSiempre()
	local camino, llega, haz = m == "travel", m == "arrived" or m == "search", m == "instruction"
	if not (llega or haz) then quitarLlegada() end
	local conDisco = camino or llega or haz
	disco:SetShown(conDisco)
	tomarRaton(conDisco)
	verFlecha(camino)
	local dePiel = llegadaPiel(llega)
	aro:SetShown(llega and not dePiel)
	huella:SetShown(llega and PIEL.conHuella[estilo] == true)
	resplandor:SetShown((llega and not dePiel) or haz)
	icoTramo:SetShown(haz)
	ydVistas, etaVista = nil, nil
	distAntes, cierre = nil, 0
	txtEta:Hide()
	local pinta = PINTA[m] or PINTA.travel
	pinta(m)
end

local cercaVisto -- las pieles: si el dardo ya tiene el color de llegada

-- Tiñe la flecha (todas sus piezas, del estilo que sea).
local function tenir(r, g, b)
	tr, tg, tb = r, g, b
	P.cuerpo:SetVertexColor(r, g, b, 1)
	P.brillo:SetVertexColor(r, g, b, 0.45)
	P.hoja:SetVertexColor(r, g, b, 1)
	P.lobo:SetVertexColor(r, g, b, 1)
	P.dardoLya:SetVertexColor(r, g, b, 1)
	-- El contorno del lobo, la sombra del tema casi opaca: se lee sobre nieve o pasto.
	local sr, sg, sb = Arrow.RGB("shade")
	P.loboBorde:SetVertexColor(sr, sg, sb, 0.82)
	if not esPiel() then return end
	-- El dardo de Hearth lejos es su oro de fábrica (salvo tu propio color);
	-- de cerca, y el del Halo siempre, va teñido.
	local propio = type(AlfaBase.Ajuste("nav.arrowColor")) == "table"
	local oro = estilo == "hearth" and not cercaVisto and not propio
	P.dardo:SetTexture(RUTA_UI .. (oro and "dart-gold" or "dart"))
	if oro then P.dardo:SetVertexColor(1, 1, 1, 1) else P.dardo:SetVertexColor(r, g, b, 1) end
	local e = PIEL.borde[estilo == "halo" and (cercaVisto and "haloNear" or "halo") or "hearth"]
	P.dardoBorde:SetVertexColor(e[1], e[2], e[3], 1)
end

-- El color por distancia: el de lejos, y en CERCA_YD hacia el de llegada (suave).
-- Alfa 1.4.5 (16): casi siempre es el mismo (lejos la mezcla es 0): solo se
-- vuelve a teñir si cambió (Arrow.tinte; el tema, los ajustes, el estilo y el
-- modo lo olvidan con Arrow.OlvidarTinte).
Arrow.tinte = {}
function Arrow.OlvidarTinte() Arrow.tinte.visto, Arrow.tinte.cerca = nil, nil end
local function colorPorDistancia(dist, radio)
	local ti = Arrow.tinte
	if esPiel() then
		-- Los dardos: el de lejos, y el de llegada a 40 m.
		local cerca = dist <= PIEL.cercaYd
		if ti.visto == "piel" and ti.cerca == cerca then return end
		cercaVisto = cerca
		tenir(Arrow.RGB(cerca and "arrowNear" or "arrow"))
		ti.visto, ti.cerca = "piel", cerca
		return
	end
	local x = (dist - radio) / CERCA_YD
	x = x < 0 and 0 or x > 1 and 1 or x
	local t = (1 - x) * (1 - x) * (1 + 2 * x) -- 3t² - 2t³ con t = 1 - x
	if ti.visto == "mezcla" and ti.cerca == t then return end
	local ar, ag, ab = Arrow.RGB("arrow")
	local cr, cg, cb = Arrow.RGB("arrowNear")
	tenir(ar + (cr - ar) * t, ag + (cg - ag) * t, ab + (cb - ab) * t)
	ti.visto, ti.cerca = "mezcla", t
end

-- Otro estilo: cambia las piezas en su lugar, con el mismo giro y el mismo color.
local function cambiarEstilo(nuevo)
	if nuevo == estilo then return end
	estilo = nuevo
	Arrow.OlvidarTinte()
	hojaVista = -1
	verFlecha(modo == "travel")
	girar(giroVisto)
	tenir(tr, tg, tb)
end

-- Se ve si hay flecha y destino, salvo con Alfa escondido (sin «Conservar la
-- flecha») o con la guía cerrada si nav.hideArrowWithGuide (nunca de camino a
-- tu cuerpo: V.Retenido).
local function debeVerse()
	local B = AlfaBase
	if not B.Ajuste("nav.arrow") or V.DestinoActual() == nil then return false end
	if B.Oculto() and not B.OcultoConFlecha() then return false end
	if B.Ajuste("nav.hideArrowWithGuide") and not V.Retenido() and B.GuiaAbierta and not B.GuiaAbierta() then return false end
	return true
end

-- Alfa 1.3.7: los tiempos como en todo Alfa (N.Duracion: «1 h 13 min»); 1.3.9
-- (74): al segundo en los últimos dos minutos, redondo antes.
local function durar(s)
	local Nu = rawget(_G, "AlfaNucleo")
	if type(Nu) == "table" and type(Nu.Duracion) == "function" then return Nu.Duracion(s, s >= 120) end
	return ("%d:%02d"):format(floor(s / 60), s % 60)
end

-- 2.0.0: «5 a 8 min» cuando tus viajes varían (V.RangoViaje: la dispersión de Cumple.lua); si no, el tiempo de siempre.
-- Solo en una caminata sola: en una ruta con barco o vuelo, esa parte no depende de tu paso.
function Arrow.Durar(s, estado)
	local a, b
	if V.RangoViaje then a, b = V.RangoViaje(s, estado) end
	if a then return Tx("%d a %d min"):format(a, b) end
	return durar(s)
end

local function verSegundos(s)
	s = floor(s + 0.5)
	if s ~= etaVista then
		etaVista = s
		txtEta:SetText(Tx("%s en total"):format(durar(s)))
	end
	txtEta:Show()
end

-- Un aviso nuevo de la caminata, si la ruta lo trae (V.Seguimiento().TakeWarning).
-- 1.5.1: con «Avisar los rodeos» (nav.detourCaption) el aviso se queda bajo su tramo
-- toda la caminata (y se va con él); apagado, unos segundos al empezar, como siempre.
local function tomarAviso(T)
	local av = T.TakeWarning and T.TakeWarning()
	local siempre = AlfaBase.Ajuste("nav.detourCaption") == true
	if av then
		aviso, avisoHasta = av, GetTime() + (siempre and math.huge or AVISO_SEG)
	elseif siempre and aviso then
		aviso = nil
	end
	return av
end
Arrow.TomarAviso = tomarAviso -- (1.5.5: para el banco)
function Arrow.Aviso() return aviso, avisoHasta end -- (para el banco)

-- La meta sigue a la ruta: lo que pide el tramo de ahora con ruta; si no, la
-- del destino. Una caminata que entra a pueblos de la otra facción lo dice
-- una vez, al empezar, AVISO_SEG segundos: bajo el tramo, o bajo la meta del
-- destino si la caminata es toda la ruta.
local function alDiaMeta(T, conRuta)
	local tramo = not conRuta and T ~= nil and T.CurrentLeg and T.CurrentLeg()
	local sola = tramo and tramo.kind == "walk" or false
	if aviso and (not (conRuta or sola) or GetTime() >= avisoHasta) then
		aviso, rutaVista = nil, -2
	end
	if conRuta then
		if T.version == rutaVista then return end
		rutaVista = T.version
		tomarAviso(T)
		-- 1.4.0: en el muelle (o con el maestro de vuelo) la ruta sube su versión
		-- cada segundo por la cuenta de la salida: el mismo tramo se repinta en
		-- su lugar (sin volver a armar el modo, que hacía parpadear la tarjeta);
		-- solo otro tramo (o la piedra) arma el modo otra vez.
		local leg = modo == "instruction" and T.CurrentLeg and T.CurrentLeg()
		if leg and leg.kind ~= "hearth" and Arrow.PL.tramo == Arrow.PL.claveTramo(leg) then
			viajeVisto, viajeCuando = nil, nil
			txtDist:SetText(T.CurrentLabel and T.CurrentLabel() or "")
			local destino = V.DestinoActual()
			ponerMeta(destino and destino.label or "")
			return
		end
		ponerMeta(textoRuta(T))
		if modo == "instruction" then modo = nil end
		return
	end
	if sola and T.version ~= caminataVista then
		caminataVista = T.version
		if tomarAviso(T) then rutaVista = -2 end
	end
	if rutaVista == -1 then return end
	rutaVista = -1
	local destino = V.DestinoActual()
	local texto = conAvisoDestino(destino and destino.label or "")
	if aviso then texto = texto ~= "" and (texto .. "\n" .. aviso) or aviso end
	ponerMeta(texto)
end

-- El tiempo de camino sin ruta: con la velocidad con que te acercas; parado
-- (o yendo a otro lado), Alfa 1.3.7c: un estimado en línea recta a tu paso
-- (1.4.9, C50: V.Velocidad, a pie o montado; 1.5.5, NAV11: con V.Segundos, la cuenta de
-- todo Alfa: la recta, sin un camino medido, × 1,25 como la ficha del mapa, el rastreador
-- y la flecha con tramos; antes aquí × 1). -> los segundos que enseña, o false si no enseña tiempo.
local OP_SEG = {} -- (las opciones de V.Segundos, la misma tabla en cada muestra: sin basura)
local function tiempoSinRuta(dist, dt, medido)
	-- Solo las muestras con tiempo mueven el punto de referencia: una a destiempo
	-- (muestra(0)) acortaría la distancia sin acortar el tiempo.
	if dt > 0 then
		cierre = Arrow.NuevaVelocidad(cierre, distAntes, dist, dt) -- 1.4.7 (C49)
		distAntes = dist
	end
	if cierre > 1.5 then
		OP_SEG.velocidad, OP_SEG.estado, OP_SEG.recta = cierre, nil, nil
		local s = floor(V.Segundos(dist, OP_SEG) + 0.5)
		if s ~= etaVista then
			etaVista = s
			txtEta:SetText(Arrow.Durar(s))
		end
		txtEta:Show()
		return s
	end
	if dist < Arrow.ESTIMA_DESDE then
		etaVista = nil
		txtEta:Hide()
		return false
	end
	local m = IsMounted and IsMounted() -- (se mira si es secreto antes de compararlo)
	local montado = not (issecretvalue and issecretvalue(m)) and m == true
	OP_SEG.velocidad, OP_SEG.estado, OP_SEG.recta = nil, montado and "montado" or nil, not medido
	-- (1.5.8, integración: mientras busca su camino, la caminata del plan y no la recta × 1,25)
	local fr = not medido and V.FactorRecta and V.FactorRecta() or nil
	if fr then OP_SEG.recta = nil end
	local s = V.Segundos(fr and dist * fr or dist, OP_SEG)
	if not s then s = dist * (medido and 1 or (V.RODEO or 1.25)) / (montado and Arrow.PASO_MONTADO or Arrow.PASO_A_PIE) end
	s = floor(s + 0.5)
	local clave = (montado and 1e7 or 0) + s
	if clave ~= etaVista then
		etaVista = clave
		txtEta:SetText(Tx(montado and "≈ %s montado" or "≈ %s a pie"):format(Arrow.Durar(s, montado and "montado" or "pie")))
	end
	txtEta:Show()
	return s
end

-- 1.5.8 (seguidor): mientras la flecha va derecho buscando su camino a pie (o no lo hay), lo dice
-- en el renglón del tiempo, después del tiempo («≈ 10 min a pie · buscando el camino…»): así se sabe
-- que la recta es de mientras (la línea del mapa va tenue). Lo lee de lo que sigue la flecha
-- (V.CaminoFlecha: la misma verdad que la línea). Solo escribe cuando cambia el tiempo o el aviso.
local AVISO_CAMINO = { buscando = { "buscando el camino…", "Buscando el camino…" },
	sinCamino = { "sin camino a pie", "Sin camino a pie: ve derecho" } }
-- 1.5.10: el camino sigue abajo (V.BajadasDe: 0 al suelo, 1 y 2 al agua, 3 buceando)
local AVISO_BAJA = { [0] = { "déjate caer aquí", "Déjate caer aquí" }, { "salta al agua", "Salta al agua" }, { "salta al agua", "Salta al agua" },
	{ "bucea aquí", "Bucea aquí" }, -- 1.9.1: 3, se entra o se sale por debajo del agua (el Templo Sumergido)
	-- 1.8.0 (cerros y cuevas): antes de la boca de la cueva y de una cuesta empinada (g.avisa, Atorado.lua)
	cueva = { "entra a la cueva", "Entra a la cueva" }, cerro = { "cuesta empinada", "Cuesta empinada" } }
local AVISO_SEP = "  \194\183  "
local aviso158 = { visto = nil, base = nil, puesto = nil } -- el aviso, el texto del tiempo y lo que se escribió
local function avisoCamino(medido)
	local g = V.CaminoFlecha and V.CaminoFlecha() or nil
	local par
	if type(g) == "table" then
		if g.baja then
			par = AVISO_BAJA[g.baja]
		elseif g.avisa then
			par = AVISO_BAJA[g.avisa]
		elseif not medido and g.fuente == "recta" then
			par = AVISO_CAMINO[g.estado]
		end
	end
	local av = aviso158
	if not par then
		-- (se fue el aviso: el tiempo queda solo)
		if av.visto then
			if av.puesto and txtEta:GetText() == av.puesto then
				if av.base then txtEta:SetText(av.base) else txtEta:Hide() end
			end
			av.visto, av.base, av.puesto = nil, nil, nil
		end
		return false
	end
	local ahora = txtEta:IsShown() and txtEta:GetText() or nil
	if ahora ~= nil and ahora == av.puesto and av.visto == par then
		txtEta:Show()
		return true
	end
	-- (el tiempo cambió, o el aviso: tiempo · aviso; sin tiempo, el aviso solo)
	local base
	if ahora == nil then base = nil elseif ahora ~= av.puesto then base = ahora else base = av.base end
	if base == "" then base = nil end
	local texto = base and (base .. AVISO_SEP .. Tx(par[1])) or Tx(par[2])
	txtEta:SetText(texto)
	txtEta:Show()
	av.visto, av.base, av.puesto = par, base, texto
	return true
end
Arrow.AvisoCamino = function() return aviso158.visto and aviso158.puesto or nil end -- (para el banco)

-- Un tramo de viaje (V.Seguimiento da el tramo): la piedra en su placa; un
-- barco, vuelo o portal en su tarjeta (Alfa 1.3.8); si no, el tiempo.
local function muestraTramo(T)
	local leg = T and T.CurrentLeg and T.CurrentLeg()
	-- Alfa 1.3.3: otro tramo con el mismo modo (la piedra y luego un vuelo) se
	-- vuelve a mirar, para que la placa de la piedra no se quede.
	local esPiedra = leg ~= nil and leg.kind == "hearth"
	if modo == "instruction" and esPiedra ~= piedraVista then modo = nil end
	ponerModo("instruction")
	Arrow.PL.tramo = Arrow.PL.claveTramo(leg) -- 1.4.0: el tramo que pinta el modo (alDiaMeta)
	if piedraVista then
		txtEta:Hide()
		return
	end
	local s = conTiempo and T.Remaining(nil)
	if pintarViaje(leg, s or nil) then return end
	if s then verSegundos(s) else txtEta:Hide() end
end

-- Una muestra del mundo. -> false si la flecha se escondió.
local MODOS_QUIETOS = { far = true, arrived = true, search = true, nopos = true }
local function muestraEntera(dt)
	if not debeVerse() then
		marco:Hide()
		return false
	end
	local est, dist, ang, _, _, medido = V.Muestra()
	if V.EstadoOculto(est) then
		marco:Hide()
		return false
	end
	local piso = est == "travel" and V.Piso() or nil
	if piso ~= pisoVisto then
		pisoVisto = piso
		if piso then
			icoPiso:SetTexture(RUTA_UI .. (piso == "up" and "chevron-up" or "chevron-down"))
			icoPiso:SetVertexColor(Arrow.RGB("text"))
		end
		icoPiso:SetShown(piso ~= nil)
	end
	local T = V.Seguimiento()
	local conRuta = T ~= nil and T.Active() or false
	Arrow.Cueva.Revisar()
	alDiaMeta(T, conRuta)
	if MODOS_QUIETOS[est] then
		ponerModo(est)
		return true
	end
	if est == "instruction" then
		muestraTramo(T)
		return true
	end

	ponerModo("travel")
	apartar(Arrow.Apartada ~= nil and Arrow.Apartada(conRuta) == true)
	if ang then
		local o = orientacion()
		local r = o and normal(ang + o) or ang
		-- Primera vez (o se perdió o volvió la orientación): sin suavizar.
		if not conRumbo or enMapa ~= (o ~= nil) then
			enMapa = o ~= nil
			rumbo, conRumbo = r, true
			giroVisto = ang
			girar(giroVisto)
		end
		rumboMeta = r
	end
	local yd = floor(dist + 0.5)
	if yd ~= ydVistas then
		ydVistas = yd
		txtDist:SetText(V.Distancia(yd))
	end
	local destino = V.DestinoActual()
	colorPorDistancia(dist, destino and destino.r or V.RADIO)

	-- Alfa 1.3.9: caminando a un muelle, la tarjeta del viaje bajo la flecha
	-- (con la flecha mínima, no).
	if conRuta and not minimo and pintarCamino(T, dist, medido) then return true end
	if tarjetaVista then quitarTarjeta() end
	-- 1.5.5 (NAV4, NAV12): lo que la flecha pinta lo leen Hoy y la ficha del mapa (V.UltimaMuestra):
	-- la misma distancia y el mismo tiempo, al mismo ritmo.
	if not conTiempo then ensenar(dist, nil) avisoCamino(medido) return true end
	if conRuta then
		-- Lo que falta de toda la ruta: los tramos de adelante y esta caminata
		-- (`medido`: la distancia va por un camino).
		local s = T.Remaining(dist, medido)
		if s then verSegundos(s) else txtEta:Hide() end
		ensenar(dist, s and floor(s + 0.5) or false)
		avisoCamino(medido)
		return true
	end
	ensenar(dist, tiempoSinRuta(dist, dt, medido))
	avisoCamino(medido)
	return true
end

-- Alfa 1.3.9 (72): la flecha mínima: solo la flecha (o lo que hay que hacer:
-- la tarjeta del viaje, la placa de llegada) y la distancia.
local SIN_RENGLONES = { travel = true, far = true, nopos = true }
local function muestra(dt)
	local sigue = muestraEntera(dt)
	if sigue and minimo and SIN_RENGLONES[modo] then
		txtMeta:Hide()
		txtEta:Hide()
		txtCuenta:Hide()
	end
	return sigue
end
function Arrow.Minimo() return minimo end

---------------------------------------------------------------------------
-- Alfa 1.4.0 (2): la flecha nunca queda detrás de una ventana de Alfa. En la
-- captura de Toxic la ventana de Bolsas tapaba media meta. Cuatro veces por
-- segundo (solo mientras la flecha se ve) se mira si lo que dice la flecha
-- se encima con una ventana de Alfa a la vista; si sí, la flecha sube a la
-- capa de arriba de esa ventana y su texto lleva una placa oscura debajo
-- para leerse sobre la ventana. Al quitarse la ventana, vuelve a su capa.
-- Solo el disco toma el ratón (como siempre): el texto encima no atrapa
-- clics de la ventana. Las ventanas de diálogo (capa DIALOG y arriba) mandan:
-- la flecha nunca las tapa.
--   Nav.VentanasDeAlfa[#+1] = marco   otra ventana que la flecha no debe quedar debajo
--   Arrow.Encima() -> nombre de la ventana | nil, capa de la flecha
---------------------------------------------------------------------------
local revisarEn, evitarVentanas = 0, nil
do
local CAPA_NUM = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4 }
local CAPA_DE = { "LOW", "MEDIUM", "HIGH", "DIALOG" } -- [n] = la de arriba de la capa n
local CAPA_PROPIA = "MEDIUM"
local VENTANAS_ALFA = { "AlfaBolsasVentana", "AlfaBolsasBanco", "AlfaGuideFrame", "AlfaWelcome", "AlfaWhatsNew",
	"AlfaRastreador", "AlfaEscritorioMarco", "AlfaMazmorrasResumen", "AlfaCombateMedidor" }
-- 1.4.9: la misma lista también en N.Viaje (V.VentanasDeAlfa).
V.VentanasDeAlfa = V.VentanasDeAlfa or {}
local encima, encimaNombre -- la ventana que la flecha tiene debajo ahora
-- 1.4.0 (revisión): subida encima de una ventana de Alfa, la flecha no toma
-- el ratón: el disco quedaría sobre casillas y botones de esa ventana, y un
-- clic en una bolsa movería la flecha. Al bajar vuelve lo que pidió el resto
-- de la flecha (quiereRaton: el último EnableMouse de este archivo).
local ponerRaton = marco.EnableMouse
local quiereRaton = marco:IsMouseEnabled() and true or false
marco.EnableMouse = function(self, on)
	quiereRaton = on and true or false
	return ponerRaton(self, quiereRaton and encima == nil)
end
local respaldo = marco:CreateTexture(nil, "BACKGROUND", nil, -7)
respaldo:Hide()

-- Un rectángulo en píxeles de pantalla: izq, abajo, der, arriba.
local function caja(r, e)
	if not (r and r.IsVisible and r:IsVisible()) then return nil end
	local ok, l, b, w, h = pcall(r.GetRect, r)
	l, b, w, h = tonumber(l), tonumber(b), tonumber(w), tonumber(h)
	if not (ok and l and b and w and h) or w <= 0 or h <= 0 then return nil end
	return l * e, b * e, (l + w) * e, (b + h) * e
end

-- 1.4.5 (16): cuatro veces por segundo y sin basura: la misma caja, la misma
-- lista de textos y nada de funciones nuevas en cada vistazo.
-- mia: la caja de la flecha; [5..7] = capa, ventana y nombre de la de
-- encima; textos = sus cuatro textos (una sola local: el tope de 200).
local mia = { 0, 0, 0, 0, textos = { txtDist, txtCuenta, txtMeta, txtEta } }
-- Lo que la flecha enseña (el disco, sus textos, la placa o la tarjeta):
-- queda en `mia`. -> true si enseña algo.
local function cajaFlecha()
	local e = tonumber(marco:GetEffectiveScale()) or 1
	local hay = false
	for i = 1, 7 do
		local f
		if i == 1 then f = disco
		elseif i <= 5 then
			f = mia.textos[i - 1]
			if (f:GetText() or "") == "" then f = nil end
		elseif i == 6 then f = llegada
		else f = tarjeta end
		if f and f:IsShown() then
			local l, b, r, t = caja(f, e)
			if l and not hay then
				mia[1], mia[2], mia[3], mia[4] = l, b, r, t
				hay = true
			elseif l then
				if l < mia[1] then mia[1] = l end
				if b < mia[2] then mia[2] = b end
				if r > mia[3] then mia[3] = r end
				if t > mia[4] then mia[4] = t end
			end
		end
	end
	return hay
end

-- La ventana de más arriba que se encima con `mia` (mia[5..7]).
local function mirar(v, n)
	if v == marco or not (v.IsVisible and v:IsVisible()) then return end
	local cv = CAPA_NUM[v.GetFrameStrata and v:GetFrameStrata() or ""]
	if not cv then return end -- DIALOG y arriba: esa ventana manda
	local l, b, r, t = caja(v, tonumber(v:GetEffectiveScale()) or 1)
	if not l or l >= mia[3] or r <= mia[1] or b >= mia[4] or t <= mia[2] then return end
	if cv > mia[5] then mia[5], mia[6], mia[7] = cv, v, n end
end
local function candidatas()
	for i = 1, #VENTANAS_ALFA do
		local n = VENTANAS_ALFA[i]
		local v = rawget(_G, n)
		if type(v) == "table" then mirar(v, n) end
	end
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and rawget(Nu, "Kit")
	local lista = type(K) == "table" and rawget(K, "VENTANAS")
	if type(lista) == "table" then
		for i = 1, #lista do
			local v = lista[i]
			mirar(v, v.alfaNombre or (v.GetName and v:GetName()))
		end
	end
	local otras = V.VentanasDeAlfa
	for i = 1, #otras do
		local v = otras[i]
		mirar(v, v.GetName and v:GetName())
	end
end

-- 1.4.5: la placa oscura solo se vuelve a acomodar si cambió lo que tapa
-- (respaldo.alfaArriba/alfaAbajo/alfaAncho: lo último puesto).
local function pintarRespaldo(on)
	-- La placa y la tarjeta ya traen su panel.
	on = on and not (llegada and llegada:IsShown()) and not (tarjeta and tarjeta:IsShown())
	if not on then respaldo:Hide() respaldo.alfaArriba = nil return end
	local w, arriba, abajo = 0, nil, nil
	for i = 1, #mia.textos do
		local fs = mia.textos[i]
		if fs:IsShown() and (fs:GetText() or "") ~= "" then
			local sw = tonumber(fs:GetStringWidth()) or 0
			if sw > w then w = sw end
			arriba = arriba or fs
			abajo = fs
		end
	end
	if not arriba then respaldo:Hide() respaldo.alfaArriba = nil return end
	local ancho = math.ceil(w) + 20
	if respaldo:IsShown() and respaldo.alfaArriba == arriba and respaldo.alfaAbajo == abajo and respaldo.alfaAncho == ancho then return end
	local r, g, b = Arrow.RGB("shade")
	respaldo:SetColorTexture(r, g, b, 0.78)
	respaldo:ClearAllPoints()
	respaldo:SetPoint("TOP", arriba, "TOP", 0, 5)
	respaldo:SetPoint("BOTTOM", abajo, "BOTTOM", 0, -5)
	respaldo:SetWidth(ancho)
	respaldo:Show()
	respaldo.alfaArriba, respaldo.alfaAbajo, respaldo.alfaAncho = arriba, abajo, ancho
end
Arrow.OlvidarRespaldo = function() respaldo.alfaArriba = nil end

-- Lo que dice la flecha es más ancho (LABEL_WIDTH) y más alto (dos renglones,
-- la cuenta de una misión con tiempo) que su marco: el marco se sujeta a la
-- pantalla contando todo su texto, para que nada quede fuera arriba, abajo ni
-- a los lados. (La placa y la tarjeta ponen lo suyo.)
local function sujetarTexto()
	if not marco.SetClampRectInsets then return end
	if (llegada and llegada:IsShown()) or (tarjeta and tarjeta:IsShown()) then return end
	local lado = math.max(0, (ANCHO_META - ANCHO) / 2)
	local abajo = 0
	local fb = tonumber(marco:GetBottom())
	if fb then
		for i = 1, #mia.textos do
			local fs = mia.textos[i]
			if fs:IsShown() and (fs:GetText() or "") ~= "" then
				local b = tonumber(fs:GetBottom())
				if b and fb - b > abajo then abajo = fb - b end
			end
		end
	end
	marco:SetClampRectInsets(-lado, lado, 0, -math.ceil(abajo))
end
Arrow.SujetarTexto = sujetarTexto

function evitarVentanas()
	sujetarTexto()
	mia[5], mia[6], mia[7] = 0, nil, nil
	if cajaFlecha() then candidatas() end
	local capa, cual, nombre = mia[5], mia[6], mia[7]
	mia[6] = nil -- (no se queda con la ventana)
	local quiero = cual and CAPA_DE[capa] or CAPA_PROPIA
	if (CAPA_NUM[quiero] or 5) < (CAPA_NUM[CAPA_PROPIA] or 3) then quiero = CAPA_PROPIA end
	if marco:GetFrameStrata() ~= quiero then marco:SetFrameStrata(quiero) end
	local antes = encima
	encima, encimaNombre = cual, cual and (nombre or "?") or nil
	if (antes == nil) ~= (cual == nil) then ponerRaton(marco, quiereRaton and cual == nil) end
	pintarRespaldo(cual ~= nil)
end
Arrow.EvitarVentanas = evitarVentanas
function Arrow.Encima() return encimaNombre, marco:GetFrameStrata(), respaldo:IsShown() or nil end
function Arrow.TomaRaton() return marco:IsMouseEnabled() and true or false, quiereRaton end
end
local REVISAR = 0.25

do
-- 1.4.8 (O22): el aro, el halo y la huella de la llegada laten con grupos de
-- animación del juego (los arma la primera llegada), no con SetSize/SetAlpha
-- en cada cuadro. Mismo latido: el aro de 0.94 a 1.06 y el halo de 0.35 a
-- 0.60 cada pi/4 s; la huella, más lenta (pi/2.4 s), de 1 a 1.05 y de 0.8 a 1.
local latido -- { aro, halo, huella } o nil hasta la primera llegada
local latiendo, latidoLobo = false, false
local function grupoLatido(region)
	if not (region and region.CreateAnimationGroup) then return nil end
	local g = region:CreateAnimationGroup()
	if g and g.SetLooping then g:SetLooping("BOUNCE") end
	return g
end
local function latidoEscala(g, desde, hasta, dur)
	local an = g and g.CreateAnimation and g:CreateAnimation("Scale")
	if not an then return end
	if an.SetScaleFrom then
		an:SetScaleFrom(desde, desde)
		an:SetScaleTo(hasta, hasta)
	elseif an.SetFromScale then
		an:SetFromScale(desde, desde)
		an:SetToScale(hasta, hasta)
	end
	if an.SetDuration then an:SetDuration(dur) end
	if an.SetSmoothing then an:SetSmoothing("IN_OUT") end
end
local function latidoAlfa(g, desde, hasta, dur)
	local an = g and g.CreateAnimation and g:CreateAnimation("Alpha")
	if not an then return end
	if an.SetFromAlpha then
		an:SetFromAlpha(desde)
		an:SetToAlpha(hasta)
	end
	if an.SetDuration then an:SetDuration(dur) end
	if an.SetSmoothing then an:SetSmoothing("IN_OUT") end
end
local function armarLatido()
	latido = { aro = grupoLatido(aro), halo = grupoLatido(resplandor), huella = grupoLatido(huella) }
	latidoEscala(latido.aro, 0.94, 1.06, pi / 4)
	latidoAlfa(latido.halo, 0.35, 0.60, pi / 4)
	latidoEscala(latido.huella, 1, 1.05, pi / 2.4)
	latidoAlfa(latido.huella, 0.8, 1, pi / 2.4)
end
local function latir(si, lobo)
	lobo = si and lobo or false
	if si == latiendo and lobo == latidoLobo then return end
	latiendo, latidoLobo = si, lobo
	if si and not latido then armarLatido() end
	if not latido then return end
	for k, g in pairs(latido) do
		local quiere = si and (k ~= "huella" or lobo)
		local va = g.IsPlaying and g:IsPlaying()
		if quiere and not va then
			if g.Play then g:Play() end
		elseif not quiere and va ~= false and g.Stop then
			g:Stop()
		end
	end
end
Arrow.Latido = function() return latiendo, latidoLobo, latido end -- (para el banco)

-- 1.4.8 (O23): la siguiente muestra, según cómo vas (CADA).
local cada = CADA.cerca
local function parado()
	local v = V.LeerRapidez and V.LeerRapidez() -- 1.8.4 (extra 6): la velocidad de este cuadro, leída una vez
	return v == 0
end
local function siguienteCada(ydAntes, rumboAntes)
	if modo ~= "travel" then return CADA.otro end
	if ydVistas ~= nil and ydVistas == ydAntes and abs(normal(rumboMeta - rumboAntes)) < 1e-3 and parado() then
		return CADA.quieto
	end
	if (ydVistas or 0) > CADA.lejosYd then return CADA.lejos end
	return CADA.cerca
end
Arrow.Intervalo = function() return cada end -- (para el banco)

-- El rumbo `desde` hacia `hacia` tras dt segundos: un muelle amortiguado
-- (lo que falta se cierra en 1 - e^(-rigidez·dt)) que nunca gira más de
-- GIRO.tope por segundo. Sin nada que girar, el mismo.
local function acercar(desde, hacia, dt)
	local falta = normal(hacia - desde)
	if falta < 1e-4 and falta > -1e-4 then return desde end
	local paso = falta * (1 - exp(-GIRO.rigidez * dt))
	local tope = GIRO.tope * dt
	if paso > tope then paso = tope elseif paso < -tope then paso = -tope end
	return normal(desde + paso)
end
Arrow.Acercar = acercar
Arrow.GIRO = GIRO

local function alCuadro(_, dt)
	acumulado = acumulado + dt
	if acumulado >= cada then
		local tramo = acumulado
		acumulado = 0
		local ydAntes, rumboAntes = ydVistas, rumboMeta
		if not muestra(tramo) then return end
		cada = siguienteCada(ydAntes, rumboAntes)
	end
	revisarEn = revisarEn - dt
	if revisarEn <= 0 then
		revisarEn = REVISAR
		evitarVentanas()
	end
	local llega = modo == "arrived" or modo == "search"
	if modo == "travel" and conRumbo then
		rumbo = acercar(rumbo, rumboMeta, dt)
		local o = enMapa and orientacion()
		local g = o and normal(rumbo - o) or rumbo
		if abs(normal(g - giroVisto)) > 1e-4 then
			giroVisto = g
			girar(g)
		end
		if latiendo then latir(false) end
		return
	end
	if llega and esPiel() then
		enLlegada = enLlegada + dt
		if enLlegada >= PIEL.palomitaTras and not llegadaVista and not palomita:IsShown() then palomita:Show() end
		if latiendo then latir(false) end
		return
	end
	-- (1.3.1: con la placa de Alfa el aro viejo está escondido: no late)
	latir(llega and not llegadaVista, PIEL.conHuella[estilo] == true)
end
marco:SetScript("OnUpdate", AlfaBase.Medido(alCuadro, "flecha"))

marco:SetScript("OnShow", function()
	acumulado, conRumbo = 0, false
	cada = CADA.cerca -- (1.4.8) la primera muestra, enseguida
	revisarEn = 0 -- (1.4.0) lo primero: ¿hay una ventana de Alfa debajo?
end)
-- (1.4.8) escondida, nada late: al volver, el primer cuadro decide.
marco:HookScript("OnHide", function() latir(false) end)
end

---------------------------------------------------------------------------
-- Alfa 1.4.0 (33): la flecha de cada personaje. Con nav.flechaPorPersonaje
-- (de fábrica, sí) el lugar, el tamaño y si la escondiste se guardan en este
-- personaje (AlfaCharDB.flecha) y se ponen al entrar: tu cazador la tiene
-- arriba y grande, tu sacerdote abajo y escondida. Un personaje que nunca la
-- tocó usa la de la cuenta, como antes. «Restablecer» la flecha también la
-- olvida en el personaje.
---------------------------------------------------------------------------
do
local PROPIOS = { ["nav.arrowPos"] = "pos", ["nav.arrowScale"] = "escala", ["nav.arrow"] = "ver", ["nav.placasPos"] = "placas" }
local poniendo = false
local function flechaPropia(crear)
	if not AlfaBase.Ajuste("nav.flechaPorPersonaje") then return nil end
	local s = AlfaCharDB -- (lo de este personaje: AlfaCharDB.flecha, la ruta de siempre)
	if type(s) ~= "table" then
		if not crear then return nil end
		s = {}
		AlfaCharDB = s
	end
	if type(s.flecha) ~= "table" then
		if not crear then return nil end
		s.flecha = {}
	end
	return s.flecha
end
local function copia(v)
	if type(v) ~= "table" then return v end
	local o = {}
	for k, x in pairs(v) do o[k] = x end
	return o
end
function Arrow.Propia() return flechaPropia(false) end

-- Al entrar: lo de este personaje manda.
function Arrow.PonerPropia()
	local f = flechaPropia(false)
	if not f then return false end
	poniendo = true
	for ruta, campo in pairs(PROPIOS) do
		local v = f[campo]
		if v ~= nil then
			if v == "nada" then v = nil end
			local ahora = AlfaBase.Ajuste(ruta)
			local igual = ahora == v
			if type(v) == "table" and type(ahora) == "table" then
				igual = v.point == ahora.point and v.relPoint == ahora.relPoint and v.x == ahora.x and v.y == ahora.y
			end
			if not igual then AlfaBase.Intentar("flecha.ponerAjuste", AlfaBase.PonerAjuste, ruta, copia(v)) end
		end
	end
	poniendo = false
	return true
end

AlfaBase.Escuchar("SETTING_CHANGED", function(path, value)
	if poniendo then return end
	local campo = PROPIOS[path]
	if campo then
		local f = flechaPropia(true)
		-- (sin lugar guardado: «nada», para no volver al de la cuenta)
		if f then f[campo] = value == nil and "nada" or copia(value) end
	elseif path == "nav" or path == "" then
		local f = flechaPropia(false)
		if f then for _, c in pairs(PROPIOS) do f[c] = nil end end
	end
end)
if AlfaBase.AlConectar then AlfaBase.AlConectar(function() Arrow.PonerPropia() end) end
end

local function ponerLugar()
	marco:ClearAllPoints()
	local p = AlfaBase.Ajuste("nav.arrowPos")
	if type(p) == "table" and type(p.point) == "string" then
		marco:SetPoint(p.point, UIParent, p.relPoint or p.point, tonumber(p.x) or 0, tonumber(p.y) or 0)
		return
	end
	marco:SetPoint("TOP", UIParent, "TOP", 0, -140)
end

function V.RestablecerFlecha()
	AlfaBase.PonerAjuste("nav.arrowPos", nil)
end

-- Arrastrar la flecha (con ui.lockHud, solo con Mayús: AlfaBase.ArrastreBloqueado)
-- y el clic que no fue arrastre (lleva al siguiente lugar de un área).
-- 1.7.1: en una tabla (Arrow.Raton): el botón seguro que va encima (Comodidades/BlancoFlecha.lua, para que el clic también
-- seleccione) le pasa aquí lo que le hacen con el ratón.
local arrastre = { va = false, hubo = false }
Arrow.Raton = {
	OnMouseDown = function() arrastre.hubo = false end,
	OnDragStart = function()
		arrastre.hubo = true
		if AlfaBase.ArrastreBloqueado() then return end
		arrastre.va = true
		marco:StartMoving()
	end,
	OnDragStop = function()
		if not arrastre.va then return end
		arrastre.va = false
		marco:StopMovingOrSizing()
		local punto, _, relativo, x, y = marco:GetPoint(1)
		if punto then AlfaBase.PonerAjuste("nav.arrowPos", { point = punto, relPoint = relativo, x = x, y = y }) end
		Arrow.Usar("mover")
	end,
	OnMouseUp = function(_, boton)
		if boton == "LeftButton" and not arrastre.hubo and irOtroLugar() then Arrow.Usar("clic") end
	end,
	OnLeave = function()
		lavado:Hide()
		GameTooltip:Hide()
	end,
}
function Arrow.Raton.OnEnter()
	local self, B = marco, AlfaBase
	lavado:SetShown(not B.ArrastreBloqueado())
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:SetText(Tx("Flecha de Alfa"))
	GameTooltip:AddLine(B.Ajuste("ui.lockHud") and Tx("Mayús+arrastrar para moverla.") or Tx("Arrastra para moverla."), Arrow.RGB("text"))
	if hayOtroLugar() then GameTooltip:AddLine(Arrow.AlMasCerca() and Tx("Clic: va a lo más cercano. Otro clic, a lo que sigue.")
		or Tx("Haz clic para ir al siguiente lugar."), Arrow.RGB("text")) end
	-- 1.4.0 (2): la meta entera, si en la flecha va acortada.
	if Meta.entera ~= "" and Meta.entera ~= Meta.mostrada and txtMeta:IsShown() then
		GameTooltip:AddLine(" ")
		local r, g, b = Arrow.RGB("text")
		GameTooltip:AddLine(Meta.entera, r, g, b, true)
	end
	GameTooltip:Show()
end
for script, fn in pairs(Arrow.Raton) do marco:SetScript(script, fn) end

local function acotar(v, bajo, alto, fabrica)
	v = tonumber(v) or fabrica
	if v < bajo then return bajo end
	if v > alto then return alto end
	return v
end

function Arrow:OnSettings()
	local B = AlfaBase
	Arrow.OlvidarTinte() -- 1.4.5: nav.arrowColor (tu color de flecha)
	marco:SetScale(acotar(B.Ajuste("nav.arrowScale"), 0.5, 2, 1))
	marco:SetAlpha(acotar(B.Ajuste("nav.arrowAlpha"), 0.1, 1, 1))
	ydVistas = nil -- nav.distanceUnit: la distancia otra vez en la siguiente muestra
	conTiempo = B.Ajuste("nav.arrowEta") and true or false
	if not conTiempo and modo == "travel" then txtEta:Hide() end
	-- Alfa 1.3.9: la flecha mínima.
	local eraMinimo = minimo
	minimo = B.Ajuste("nav.arrowMinimo") and true or false
	if eraMinimo ~= minimo then
		rutaVista, modo = -2, nil
		if not minimo then txtMeta:Show() end
	end
	cambiarEstilo(Arrow.StyleFor(B.Ajuste("nav.arrowStyle")))
	ponerLugar()
	-- 1.4.0 (78): el ancla de las placas, en la escala de la flecha.
	Arrow.PL.ancla:SetScale(marco:GetScale() or 1)
	Arrow.PL.poner()
	self:Refresh()
end

-- El estilo que quiere decir un ajuste: «skin» (o nada) toma el de la piel del Kit.
local ESTILOS = { flat = true, halo = true, hearth = true, lobo = true, dardo = true }
function Arrow.StyleFor(v)
	if v == nil or v == "skin" then
		local K = nucleoKit()
		local piel = K and type(K.ClavePiel) == "function" and K.ClavePiel() or "alfa"
		return PIEL.estilo[piel] or "3d"
	end
	return ESTILOS[v] and v or "3d"
end

-- La cuenta de una misión con tiempo (txtCuenta, Arrow.TextoTiempo) entre la
-- distancia y la meta; con ella la meta baja un renglón. Se mira en el repaso
-- de cada segundo y al cambiar de destino: nada por cuadro.
local cuentaVista -- lo que dice la cuenta, o nil
-- 1.7.9 (28): con el recuadro cerrado, el mismo renglón dice lo que falta de la meta («Pantera joven 7/10», «Lista:
-- entrégala»). Lo da quien sabe de metas (Alfa_Rutas/MotorFlecha.lua) con Arrow.PonerCuenta(fn() -> texto | nil);
-- la cuenta de una misión con tiempo manda. Un renglón: se acorta al ancho de la meta.
local cuentaMeta
function Arrow.PonerCuenta(fn) cuentaMeta = type(fn) == "function" and fn or nil end
local function textoCuentaMeta()
	if not cuentaMeta then return nil end
	local ok, t = pcall(cuentaMeta)
	if not (ok and AlfaBase.Texto(t)) or t == "" then return nil end
	return acortarCon(txtCuenta, t, ANCHO_META)
end
Arrow.TextoCuenta = function() return cuentaVista end -- (para el banco: lo que dice ese renglón)
local function alDiaCuenta()
	local texto = Arrow.TextoTiempo() or textoCuentaMeta()
	if texto == cuentaVista then return end
	local habia = cuentaVista ~= nil
	cuentaVista = texto
	if texto then txtCuenta:SetText(texto) end
	if habia == (texto ~= nil) then return end
	txtCuenta:SetShown(texto ~= nil and not (minimo and modo == "travel"))
	txtMeta:ClearAllPoints()
	txtMeta:SetPoint("TOP", texto and txtCuenta or txtDist, "BOTTOM", 0, -5)
end
Arrow.SyncTimer = alDiaCuenta
AlfaBase.Escuchar("QUEST_TIMER", alDiaCuenta)

-- La letra y los colores de cada renglón según el estilo: las pieles con la
-- distancia más grande y la meta en el color de los PNJ.
-- 1.5.1: roles de la escala del Kit (K.TIPO), no tamaños sueltos: crecen con «Letra
-- más grande» y con el tamaño de letra de Apariencia, con su contorno para leerse
-- sobre el mundo.
local LETRAS = {
	piel = { dist = "titulo", meta = "etiqueta", eta = "pequeno", cuenta = "pequeno", colorMeta = "npc" },
	otro = { dist = "subtitulo", meta = "etiqueta", eta = "etiqueta", cuenta = "etiqueta", colorMeta = "text" },
}
function Arrow:OnTheme()
	Arrow.OlvidarTinte() -- 1.4.5: otros colores del tema
	if Arrow.OlvidarRespaldo then Arrow.OlvidarRespaldo() end
	cambiarEstilo(Arrow.StyleFor(AlfaBase.Ajuste("nav.arrowStyle")))
	local l = esPiel() and LETRAS.piel or LETRAS.otro
	local hud = Arrow.LetraHud
	hud(txtDist, l.dist)
	hud(txtMeta, l.meta)
	hud(txtEta, l.eta)
	txtMeta:SetTextColor(Arrow.RGB(l.colorMeta))
	colorEta()
	hud(txtCuenta, l.cuenta)
	-- 1.4.0 (2): otra letra, otro ancho: la meta se vuelve a acomodar.
	local entera = Meta.entera
	Meta.entera = false
	ponerMeta(entera)
	-- La cuenta, con los colores del tema: desde cero.
	cuentaVista = nil
	txtCuenta:Hide()
	txtMeta:ClearAllPoints()
	txtMeta:SetPoint("TOP", txtDist, "BOTTOM", 0, -5)
	alDiaCuenta()
	lavado:SetColorTexture(lavadoMover())
	local m = modo
	modo = nil
	if m then ponerModo(m) end
	-- Con «skin» la flecha cambia con el estilo de Alfa: de camino, a la vista otra vez.
	if modo == "travel" then verFlecha(true) end
end

function Arrow:OnTarget(destino)
	ponerMeta(destino and destino.label or "")
	modo, conRumbo, rutaVista, caminataVista, aviso = nil, false, -1, -1, nil
	-- 1.4.0 (69): otro destino, las tarjetas cerradas vuelven a salir.
	for k in pairs(Arrow.cerradas) do Arrow.cerradas[k] = nil end
	if tarjeta then tarjeta.alfaBordo = nil end
	-- 1.3.1: sin destino, la llegada se olvida (la siguiente sale entera).
	if not destino and llegada then llegada.alfaFirma = nil end
	alDiaCuenta()
	self:Refresh()
end
-- El destino es de N.Viaje y avisa WAYPOINT_CHANGED (también el que avisa la
-- guía: N.Viaje lo toma antes). El mismo destino avisado por otro no rearma nada.
AlfaBase.Escuchar("WAYPOINT_CHANGED", function(p)
	local t = V.DestinoActual()
	if t == Arrow.ultimoDestino and p ~= t then return end
	Arrow.ultimoDestino = t
	Arrow:OnTarget(t)
end)

-- A la vista o no, desde fuera del cuadro (otro destino, eventos, el repaso).
function Arrow:Refresh()
	if marco:IsShown() then
		muestra(0)
		return
	end
	if not debeVerse() or V.EstadoOculto((V.Muestra())) then return end
	marco:Show()
	muestra(0)
end

-- La llegada al día (1.2.9): el avance cambia mientras estás ahí («4 de 6»
-- -> «5 de 6») y el botón «Siguiente lugar» toma el ratón solo fuera de combate.
-- 1.3.1: si la placa ya se fue, solo vuelve cuando lo que dice cambió.
local function llegadaAlDia()
	if llegadaVista and (modo == "arrived" or modo == "search") and marco:IsShown() then pintarLlegada(modo) end
	-- 1.3.3: la placa de la piedra, al día (la recarga, lo que falta, otra ruta).
	if piedraVista and modo == "instruction" and marco:IsShown() then
		local T = V.Seguimiento()
		local leg = T and T.CurrentLeg and T.CurrentLeg()
		if leg and leg.kind == "hearth" then pintarPiedra(leg) end
	end
end
Arrow.LlegadaAlDia = llegadaAlDia
-- 1.7.2 (44): el avance de la guía propia. Desde la 1.5.0 esto oía a un mensaje que ya nadie mandaba: si lo que
-- juntabas no daba experiencia, «4 de 6» se quedaba en 4.
AlfaBase.Escuchar("ALFA_GUIA_AVANCE", function() llegadaAlDia() end)
AlfaBase.Escuchar("ALFA_VIAJE_RUTA", function() llegadaAlDia() end) -- 1.4.9: la ruta de Alfa (Viaje/Seguir.lua)

-- 1.6.2 (cuevas, pedido de Toxic: «que me avise»): con un camino nuevo, la meta se vuelve a escribir si
-- cambió lo de la cueva, y la primera vez que un destino resulta estar bajo tierra lo dice un aviso, con lo
-- que falta hasta la entrada (una vez por destino: no en cada camino que se rehace).
Arrow.Cueva.avisada = setmetatable({}, { __mode = "k" })
function Arrow.Cueva.AlCamino()
	local e = Arrow.Cueva.Estado()
	if e == Arrow.Cueva.vista then return end
	Arrow.Cueva.vista = e
	rutaVista = -2
	local t = V.DestinoActual()
	if e ~= "fuera" or not t or Arrow.Cueva.avisada[t] then return end
	Arrow.Cueva.avisada[t] = true
	local g = V.CaminoFlecha and V.CaminoFlecha()
	local cv = g and g.pts and V.CuevaDe(g.pts)
	local K = nucleoKit()
	if not (cv and K and type(K.Aviso) == "function") then return end
	local yd = math.floor((cv.yardas or 0) / 10 + 0.5) * 10
	local texto = yd >= 20 and Tx("Lo que buscas está dentro de una cueva. No vayas por arriba del cerro: la flecha te lleva a la entrada, a unas %d yd."):format(yd)
		or Tx("Lo que buscas está dentro de una cueva. La entrada está aquí cerca: sigue la flecha.")
	pcall(K.Aviso, { id = "viaje.cueva", titulo = Tx("Es en una cueva"), texto = texto, icono = "ic-mapa", prioridad = 2, caduca = 30 })
end
Arrow.AlCaminoCueva = Arrow.Cueva.AlCamino
AlfaBase.Escuchar("ALFA_VIAJE_CAMINO", function() Arrow.Cueva.AlCamino() end)
-- 1.3.1: la bandera de la pelea (ver `pelea`, arriba de la placa).
AlfaBase.Evento("PLAYER_REGEN_DISABLED", function() pelea = true llegadaAlDia() end)
AlfaBase.Evento("PLAYER_REGEN_ENABLED", function() pelea = false llegadaAlDia() end)
AlfaBase.Evento("PLAYER_XP_UPDATE", llegadaAlDia)
-- 1.4.7 (C49): tras una pantalla de carga o al bajar del grifo, la velocidad
-- de cierre empieza de nuevo (la de antes era de otro lugar).
do
	local function cierreDeNuevo() distAntes, cierre = nil, 0 end
	AlfaBase.Evento("PLAYER_ENTERING_WORLD", cierreDeNuevo)
	AlfaBase.Evento("PLAYER_CONTROL_GAINED", cierreDeNuevo)
end
function Arrow.VelocidadCierre() return cierre, distAntes end -- (para el banco)
Arrow.EnPelea = enCombate -- (para el banco)

-- Para el banco y para quien pregunte.
function Arrow.GetMode() return marco:IsShown() and modo or nil end
function Arrow.GetAngle() return giroVisto end
function Arrow.GetStyle() return estilo end
-- El cuadro de la hoja en pantalla con el estilo 3D (nil con los demás).
function Arrow.GetFrame()
	if estilo ~= "3d" or hojaVista < 0 then return nil end
	return hojaVista
end

---------------------------------------------------------------------------
-- Alfa 1.4.0 (2, pista de Bolsas): Forever no vuelve a medir un texto hasta
-- que su texto cambia. Tras reiniciar los gráficos, cambiar la resolución, la
-- escala o el tamaño de UIParent (Dos pantallas) la meta, la distancia y la
-- tarjeta se quedaban con la medida vieja (encimadas o cortadas). En esos
-- casos (y 0,1 s después) cada texto de la flecha recibe otra vez su letra
-- (otro tamaño y luego el suyo) y su texto, y la meta se vuelve a acomodar.
---------------------------------------------------------------------------
do
local function remedir(fs)
	if not (fs and fs.GetFont and fs.GetText) then return end
	local f, s, fl = fs:GetFont()
	if f and s then
		pcall(fs.SetFont, fs, f, s + 1, fl or "")
		pcall(fs.SetFont, fs, f, s, fl or "")
	end
	local t = fs:GetText()
	if t ~= nil and not (issecretvalue and issecretvalue(t)) then
		fs:SetText("")
		fs:SetText(t)
	end
end

local function textosDe(marco, lista)
	if not marco then return end
	for _, r in ipairs({ marco:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "FontString" then lista[#lista + 1] = r end
	end
	for _, h in ipairs({ marco:GetChildren() }) do textosDe(h, lista) end
end

function Arrow.Remedir()
	local lista = {}
	textosDe(marco, lista)
	for _, fs in ipairs(lista) do remedir(fs) end
	-- La meta se acomoda con la medida nueva; la tarjeta se vuelve a pintar entera.
	local e = Meta.entera
	Meta.entera = false
	ponerMeta(e or "")
	if tarjeta then tarjeta.alfaFirma = nil end
	viajeCuando = nil
	revisarEn = 0
	if marco:IsShown() then AlfaBase.Intentar("flecha.muestra", muestra, 0) end
end

local function remedirLuego()
	Arrow.Remedir()
	if AlfaBase.Despues then AlfaBase.Despues(0.1, function() Arrow.Remedir() end) end
end
for _, ev in ipairs({ "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "GX_RESTARTED" }) do
	AlfaBase.Evento(ev, remedirLuego)
end
if UIParent and UIParent.HookScript then UIParent:HookScript("OnSizeChanged", remedirLuego) end
-- Dos pantallas (Alfa_Bienvenida/Escritorio*.lua) avisa al mover el mundo y al volver.
AlfaBase.Escuchar("ALFA_ESCRITORIO", function() remedirLuego() end)
end
---------------------------------------------------------------------------
-- 1.5.0: lo que antes le daba el motor a la flecha, propio.
--   Arrow.LetraHud(fs, rol, tam)  la letra del Kit para leerse sobre el mundo:
--                                 con contorno y la sombra del tema
--   Arrow.TextoTiempo() -> texto | nil   la cuenta de una misión con tiempo
--   Arrow.Cablear()               quién le avisa a la flecha qué cambió
---------------------------------------------------------------------------
do
local HUD_PESO = { number = "semibold", body = "medium", small = "medium" }
-- (los nombres de antes, por si alguien los usa: su rol del Kit y su tamaño de antes)
local HUD_ROL = { number = { "subtitulo", 16 }, body = { "etiqueta", 12 }, small = { "pequeno", 11 } }
local function kitDe()
	local N = rawget(_G, "AlfaNucleo")
	local K = type(N) == "table" and N.Kit or nil
	return type(K) == "table" and K or nil
end

-- 1.5.1: Arrow.LetraHud(fs, rol) con un rol del Kit (K.TIPO: su peso y su tamaño con
-- K.Tamano, que sigue a «Letra más grande»); sin el Kit, el tamaño de su rol.
function Arrow.LetraHud(fs, rol, tam)
	local K = kitDe()
	local viejo = HUD_ROL[rol]
	if viejo then rol, tam = viejo[1], tam or viejo[2] end
	local spec = K and K.TIPO and K.TIPO[rol]
	local cara
	if spec and type(K.Cara) == "function" and type(K.Tamano) == "function" then
		cara, tam = K.Cara(spec[1]), K.Tamano(rol)
	else
		cara = STANDARD_TEXT_FONT
		tam = tonumber(tam) or (spec and spec[2]) or 12
	end
	local ok, si = pcall(fs.SetFont, fs, cara, tam, "OUTLINE")
	if not (ok and si) then fs:SetFont(STANDARD_TEXT_FONT, tam, "OUTLINE") end
	local r, g, b = Arrow.RGB("shade")
	fs:SetShadowColor(r, g, b, 0.8)
	fs:SetShadowOffset(1, -1)
end

-- Segundos que le quedan a una misión con tiempo (nil si no corre o no se sabe).
local function quedaMision(q)
	local QL = rawget(_G, "C_QuestLog")
	local f = QL and QL.GetTimeAllowed
	if type(f) ~= "function" or not q then return nil end
	local ok, total, pasado = pcall(f, q)
	local Pn = V._p.Numero
	total, pasado = ok and Pn(total) or nil, ok and Pn(pasado) or nil
	if not (total and pasado) or total <= 0 then return nil end
	local queda = total - pasado
	return queda > 0 and queda or nil
end

-- La que termina primero de todas las que corren (GetQuestTimers: los segundos de cada una).
local function laPrimera()
	local f = rawget(_G, "GetQuestTimers")
	if type(f) ~= "function" then return nil end
	local res = { pcall(f) }
	if not res[1] then return nil end
	local mejor
	for i = 2, #res do
		local s = V._p.Numero(res[i])
		if s and s > 0 and (not mejor or s < mejor) then mejor = s end
	end
	return mejor
end

local ARENA = "|TInterface\\AddOns\\" .. ADDON .. "\\Media\\UI\\hourglass:12:12|t"
function Arrow.TextoTiempo()
	local t = V.DestinoActual()
	local s = quedaMision(t and t.quest) or laPrimera()
	if not s then return nil end
	local K = kitDe()
	local token = s < 60 and "danger" or s < 300 and "warning" or "text"
	local r, g, b = 1, 1, 1
	if K and type(K.Color) == "function" then r, g, b = K.Color(token) end
	s = floor(s + 0.5)
	local reloj = ("%d:%02d"):format(floor(s / 60), s % 60)
	return ("%s |cff%02x%02x%02x%s|r"):format(ARENA, floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5),
		Tx("Te quedan %s"):format(reloj))
end

function Arrow.Cablear()
	local B = AlfaBase
	-- Una vez por segundo mientras hay destino (escondida no hay OnUpdate: así vuelve al bajar del grifo).
	if V.AlRepaso then V.AlRepaso(function() Arrow:Refresh() Arrow.SyncTimer() end) end
	B.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "" or ruta == "nav" or (type(ruta) == "string" and ruta:sub(1, 4) == "nav.") then
			Arrow:OnSettings()
		elseif ruta == "ui.shown" or ruta == "ui" then
			Arrow:Refresh()
		end
	end)
	B.Escuchar("GUIDE_SHOWN", function() Arrow:Refresh() end)
	B.Escuchar("ALFA_HIDDEN", function() Arrow:Refresh() end)
	local function situacion() Arrow:Refresh() end
	for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
		"PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do
		B.Evento(ev, situacion)
	end
	-- El aspecto: al cargar y con cada cambio del Kit (carga después del motor).
	local function tema() Arrow:OnTheme() end
	B.AlCargar(function() tema() Arrow:OnSettings() end)
	-- 1.5.1: la letra de la flecha sigue a «Letra más grande» y al tamaño de letra
	local LETRA = { ["nucleo.letra"] = true, ["nucleo.letraGrande"] = true, ["ui.textSize"] = true, ["ui.font"] = true }
	B.Escuchar("SETTING_CHANGED", function(ruta) if LETRA[ruta] then tema() end end)
	B.AlConectar(function()
		local K = kitDe()
		if K and type(K.AlCambiarEstilo) == "function" then K.AlCambiarEstilo(tema) end
		tema()
		local t = V.DestinoActual()
		Arrow.ultimoDestino = t
		Arrow:OnTarget(t)
	end)
end
end


Arrow.Cablear()

