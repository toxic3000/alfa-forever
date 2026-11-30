-- Alfa - Mundo: el arte del mapa continuo (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo, solo con lo que da el juego y con lo propio de Alfa.
--
-- Un lienzo del tamaño del arte del mapa de Azeroth (947) que se agranda y se
-- mueve para el zoom (SetScale y una esquina). Debajo de todo, el agua de Alfa
-- (Media/Borde/fondo-mar.tga, en la vista y sin escala): con «Más detalle» y de
-- cerca, el mundo y el continente se van (Lz.MoverTapa, solo cuando ya llegó el
-- arte de las zonas a la vista) y donde ninguna zona dibuja se ve el agua.
-- Encima, de abajo arriba:
--   mundo        el arte del mapa del mundo, siempre
--   cont         el de cada continente (entra con el zoom CONT), con su orilla
--                fundida hacia el mundo (Media/Borde/borde-continente.tga)
--   bases        el arte base de cada zona recortado a su tierra, solo con
--                «Más detalle» y si Alfa ya tiene la máscara de esa zona
--                (Territorios.lua y Media/Territorios, de tools/territorios.py
--                con lo que Alfa midió en el juego); sin ella, nada: entre zona
--                y zona se ve el continente. Las piezas de exploración usan la
--                misma máscara. Las zonas vecinas de la vista se arman antes.
--   zonas        las piezas de exploración de cada zona (entran con DETALLE):
--                las tuyas y, con «Zonas sin descubrir», las que Alfa conoce de
--                tus otros personajes (Exploracion.lua), en otro tono
--   ciudades     el mapa de una ciudad cuando llena parte de la vista, con una
--                orilla redonda propia (Media/Borde/borde-ciudad.tga)
-- El terreno por mosaicos del minimapa ya no viene (necesitaba una tabla de otro
-- addon): el estilo «terreno» se ve como el clásico y la página Mundo lo dice.
--
-- Nada traba al abrir: una zona arma sus texturas la primera vez que se ve
-- (unas pocas por cuadro) y sus archivos se piden unos cuantos por cuadro; lo
-- que se pidió junto aparece junto, con un fundido, y si un archivo no llega
-- en ESPERA s, aparece lo demás sin él (nunca queda un hueco). Una zona fuera
-- de la vista se guarda en un marco oculto, sin anclas.
--
--   Lz.Crear(vista) -> lienzo | nil      Lz.Colocar(cu, cv, k, vw, vh, z)
--   Lz.Tamano() -> W, H                  Lz.Ahora() -> { k, z, ox, oy, px, x0, x1, y0, y1, vw, vh }
--   Lz.Pixeles()  Lz.Listo()  Lz.Pendiente()  Lz.Rehacer()  Lz.Detalle()  Lz.Estilo()
--   Lz.HayTexturas()  Lz.TerrenoRoto()  Lz.ArteDeZonas()  Lz.Densidad(u, v)  Lz.RectZona(mapa)
--   Lz.Zonas()  Lz.Ciudades()  Lz.Cargando() -> en cola, tandas, fundiéndose
--   Lz.Tapa() -> lo que tapan las zonas ahora, lo que pide el zoom (0..1)   Lz.Agua() -> 0..1
--   Lz.Recorte(usado, total)  Lz.Rampa(v, r)  Lz.Prueba = { Encolar, Cargar, NuevaTanda }

local ADDON, M = ...
local N = AlfaNucleo
local Geo = M.Geo

local type, pairs, ipairs, pcall, next, min, max, ceil, floor = type, pairs, ipairs, pcall, next, math.min, math.max, math.ceil, math.floor

local Lz = {}
M.Lienzo = Lz

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
-- (Media/Territorios/<zona>: solo existe cuando tools/territorios.py armó alguna; ver Territorios.lua)
local function territorio(id) return string.format("%sTerritorios\\%d", MEDIA, id) end
Lz.MEDIA_TEXTURAS = MEDIA
local ORILLA_CONTINENTE = MEDIA .. "Borde\\borde-continente"
local ORILLA_CIUDAD = MEDIA .. "Borde\\borde-ciudad"
local MAR = MEDIA .. "Borde\\fondo-mar" -- el agua de Alfa entre zona y zona (tools/bordes.py)

local CONT = { 1.12, 1.6 }      -- zoom en que entra el arte de los continentes
local DETALLE = { 2.4, 3.6 }    -- ... y el de las zonas
local CIUDAD = { 0.08, 0.2 }    -- parte del ancho de la vista que llena una ciudad para mostrarse (1.5.0: antes 0,16-0,36; con la vista en su zona ya se ve: si no, quedaba un hueco donde la ciudad sale del dibujo de su zona)
local MARGEN = 0.12             -- parte de la vista que se arma de más a cada lado
local POR_CUADRO = 40           -- archivos que se piden por cuadro
local ZONAS_POR_CUADRO = 3      -- zonas que se arman por cuadro
local FUNDIDO = 0.25            -- s
local ESPERA = 2                -- s que una tanda espera a su último archivo
local PISO = 6                  -- niveles de marco por capa (la capa y hasta 5 de zona)
local SUBIR_TAPA = 0.4          -- s en que el arte de las zonas tapa al del continente
local ESTIRADO = { 1.5, 1.9 }   -- píxeles por texel en que se va el arte del mundo y del continente
local MOSAICO_MAR = 256         -- unidades de la vista que mide un mosaico del agua
local VECINAS = 1               -- vistas de más a cada lado cuyas zonas se arman antes
local CAPAS = { "mundo", "cont", "bases", "zonas", "ciudades" }
Lz.NIVELES = (#CAPAS + 2) * PISO -- niveles que ocupa el lienzo (lo de encima va más arriba)

local vista, lienzo, guardadas, motor
local capa = {}
local W, H = 1002, 668
local zonas, ciudades = {}, {}
local continentes = {}          -- continente -> marco | false
local listo = false
local ahora = { k = 1, z = 1, x0 = 0, y0 = 0, x1 = 1, y1 = 1, vw = 1, vh = 1 }
local cupo, quedan, vecinas = ZONAS_POR_CUADRO, false, false
local mar                       -- el agua (un marco de la vista, sin escala: no se estira)
-- «Más detalle» de cerca: cuánto tapa el arte de las zonas al del mundo y del continente.
-- tapaMeta es lo que pide el zoom; tapaVista lo que se ve: baja en seguida, pero solo sube
-- cuando lo de la vista ya llegó (nunca un hueco oscuro mientras cargan las zonas).
local tapaVista, tapaMeta, tapaReloj = 0, 0, nil
local estilo = "clasico"

local function rampa(v, r)
	if v <= r[1] then return 0 end
	if v >= r[2] then return 1 end
	local t = (v - r[1]) / (r[2] - r[1])
	return t * t * (3 - 2 * t)
end
Lz.Rampa = rampa

local function reloj() return GetTime and GetTime() or 0 end

---------------------------------------------------------------------------
-- La carga: cola de archivos, tandas que aparecen juntas y su fundido
---------------------------------------------------------------------------
local cola, siguiente = {}, 1
local tandaActual = 0
local tandas = {}               -- n -> { faltan, desde, texturas = { ... } }
local fundiendo, nFundiendo = {}, 0

local function fundir(t, desde)
	if not fundiendo[t] then nFundiendo = nFundiendo + 1 end
	fundiendo[t] = desde
end

local function soltar(n, cuando)
	local td = tandas[n]
	if not td then return end
	tandas[n] = nil
	for _, t in ipairs(td.texturas) do
		if t.alfaLlego then
			t.alfaLlego = nil
			fundir(t, cuando)
		end
	end
end

-- Llegó (o se descartó) una textura de su tanda.
local function llegada(t, cuando)
	local n = t.alfaTanda
	if not n then return end
	t.alfaTanda = nil
	local td = tandas[n]
	if not td then
		-- Su tanda ya apareció sin ella: aparece sola.
		if t.alfaLlego then t.alfaLlego = nil fundir(t, cuando) end
		return
	end
	td.faltan = td.faltan - 1
	if td.faltan <= 0 then soltar(n, cuando) end
end

local function pedir(t, archivo)
	if t.alfaArchivo and t.alfaTanda then t.alfaArchivo = archivo return end
	t.alfaArchivo, t.alfaLlego = archivo, nil
	t:SetAlpha(0)
	local td = tandas[tandaActual]
	if not td then
		td = { faltan = 0, desde = reloj(), texturas = {} }
		tandas[tandaActual] = td
	end
	td.faltan = td.faltan + 1
	td.texturas[#td.texturas + 1] = t
	t.alfaTanda = tandaActual
	cola[#cola + 1] = t
	if motor then motor:Show() end
end

local function cargar()
	local cuando, n = reloj(), 0
	while siguiente <= #cola and n < POR_CUADRO do
		local t = cola[siguiente]
		siguiente = siguiente + 1
		local archivo = t.alfaArchivo
		if archivo then
			t.alfaArchivo = nil
			n = n + 1
			-- CLAMP: el filtro nunca lee la orilla contraria (sin rayas finas).
			local ok = t:SetTexture(archivo, "CLAMP", "CLAMP", "TRILINEAR")
			if t.alfaTanda then
				t.alfaLlego = true
				llegada(t, cuando)
			else
				fundir(t, cuando)
			end
			if t.alfaRevisar then t.alfaRevisar(t, ok) end
		end
	end
	if siguiente > #cola then
		for i = #cola, 1, -1 do cola[i] = nil end
		siguiente = 1
	end
	for k, td in pairs(tandas) do
		if cuando - td.desde > ESPERA then soltar(k, cuando) end
	end
	for t, desde in pairs(fundiendo) do
		local f = (cuando - desde) / FUNDIDO
		if f >= 1 then
			t:SetAlpha(1)
			fundiendo[t] = nil
			nFundiendo = nFundiendo - 1
		else
			t:SetAlpha(f * f * (3 - 2 * f))
		end
	end
	local sigue = Lz.MoverTapa and Lz.MoverTapa(cuando)
	if #cola == 0 and nFundiendo == 0 and next(tandas) == nil and not sigue and motor then motor:Hide() end
end

Lz.Prueba = {
	Encolar = function(t, archivo) pedir(t, archivo) end,
	Cargar = function() cargar() end,
	NuevaTanda = function() tandaActual = tandaActual + 1 end,
}

function Lz.Cargando()
	local n = 0
	for _ in pairs(tandas) do n = n + 1 end
	return #cola - siguiente + 1, n, nFundiendo
end

---------------------------------------------------------------------------
-- Texturas del arte
---------------------------------------------------------------------------
local function nueva(padre, sub)
	local t = padre:CreateTexture(nil, "ARTWORK", nil, sub or 0)
	if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
	if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
	return t
end

-- Hasta dónde se lee una textura recortada (`usado` de `total` texeles): medio
-- texel antes de la orilla, para que el filtro no mezcle el relleno de más allá.
function Lz.Recorte(usado, total)
	if not (usado and total and total > 0) or usado >= total then return 1 end
	return max(0, usado - 0.5) / total
end

local function mascara(padre, archivo, ancho, alto, x, y)
	if not (padre.CreateMaskTexture and archivo) then return nil end
	local m = padre:CreateMaskTexture()
	m:SetTexture(archivo, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	if ancho then
		m:SetSize(ancho, alto)
		m:SetPoint("TOPLEFT", padre, "TOPLEFT", x, -y)
	else
		m:SetAllPoints(padre)
	end
	return m
end

-- El arte de un mapa (su primera capa, en piezas de tileWidth x tileHeight)
-- en el rectángulo x, y, w, h de `padre`. -> cuántas piezas
local function arteDe(padre, mapa, x, y, w, h, mk)
	local info, archivos = Geo.Capa(mapa)
	if not info then return 0 end
	local tw, th, lw, lh = info.tileWidth, info.tileHeight, info.layerWidth, info.layerHeight
	local ex, ey = w / lw, h / lh
	local cols, filas = ceil(lw / tw), ceil(lh / th)
	local n = 0
	for j = 0, filas - 1 do
		local alto = (j < filas - 1) and th or (lh - j * th)
		for i = 0, cols - 1 do
			local ancho = (i < cols - 1) and tw or (lw - i * tw)
			local archivo = archivos[j * cols + i + 1]
			if archivo and ancho > 0 and alto > 0 then
				local t = nueva(padre, 0)
				t:SetTexCoord(0, Lz.Recorte(ancho, tw), 0, Lz.Recorte(alto, th))
				t:SetSize(ancho * ex, alto * ey)
				t:SetPoint("TOPLEFT", padre, "TOPLEFT", x + i * tw * ex, -(y + j * th * ey))
				if mk then t:AddMaskTexture(mk) end
				pedir(t, archivo)
				n = n + 1
			end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- Las máscaras de territorio (de Alfa) y «Más detalle»
---------------------------------------------------------------------------
local function conMascara(id)
	local l = M.TERRITORIOS
	if type(l) ~= "table" then return false end
	if not l.porId then
		local s = {}
		for _, v in ipairs(l) do s[v] = true end
		l.porId = s
	end
	return l.porId[id] or false
end

function Lz.HayTexturas()
	local l = M.TERRITORIOS
	return type(l) == "table" and l[1] ~= nil
end

local function detalle() return N.Ajuste("mundo.detalle") ~= false and Lz.HayTexturas() end

---------------------------------------------------------------------------
-- Zonas: su arte base (con máscara) y sus piezas de exploración
---------------------------------------------------------------------------
local function tono()
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "mapUnexplored")
		if ok and type(r) == "number" then return r, g, b end
	end
	return 0.6, 0.66, 0.9
end

-- Una pieza (Exploracion.Mosaicos): reusa las texturas de la zona.
local function ponerPieza(z, archivo, x, y, w, h, derecha, abajo)
	z.usadas = z.usadas + 1
	local t = z.tex[z.usadas]
	if not t then
		t = nueva(z.marco, 0)
		z.tex[z.usadas] = t
	end
	t:SetDrawLayer("ARTWORK", z.arriba and 1 or 0)
	t:SetTexCoord(0, (derecha and derecha < 1) and Lz.Recorte(w, w / derecha) or 1, 0, (abajo and abajo < 1) and Lz.Recorte(h, h / abajo) or 1)
	t:SetSize(w * z.ex, h * z.ey)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", z.marco, "TOPLEFT", x * z.ex, -y * z.ey)
	if z.tinte then t:SetVertexColor(z.tinte[1], z.tinte[2], z.tinte[3], 1) else t:SetVertexColor(1, 1, 1, 1) end
	-- 1.5.0 (mapa): las piezas son rectángulos que traen un trozo de las vecinas; con
	-- «Más detalle» se recortan con la misma máscara de territorio que el arte base.
	-- Sin esto se veían como cajas encimadas sobre las zonas de al lado.
	local mk = z.mkPiezas
	if t.alfaMk ~= mk then
		if t.alfaMk and t.RemoveMaskTexture then t:RemoveMaskTexture(t.alfaMk) end
		if mk then t:AddMaskTexture(mk) end
		t.alfaMk = mk
	end
	t:Show()
	pedir(t, archivo)
end

local function armarZona(z)
	z.armada, z.usadas = true, 0
	local info = Geo.Capa(z.id)
	if not info then z.sinArte = true return end
	z.ex, z.ey = z.w / info.layerWidth, z.h / info.layerHeight
	if z.ciudad then
		if not z.conArte then
			arteDe(z.marco, z.id, 0, 0, z.w, z.h, mascara(z.marco, ORILLA_CIUDAD))
			z.conArte = true
		end
		return
	end
	if detalle() and conMascara(z.id) and not z.base then
		local b = CreateFrame("Frame", nil, guardadas)
		b:SetSize(z.w, z.h)
		z.base = b
		arteDe(b, z.id, 0, 0, z.w, z.h, mascara(b, territorio(z.id)))
	end
	-- La máscara de las piezas de exploración (la misma forma, en su propio marco).
	if detalle() and conMascara(z.id) then
		if not z.mkMarco then z.mkMarco = mascara(z.marco, territorio(z.id)) end
		z.mkPiezas = z.mkMarco
	else
		z.mkPiezas = nil
	end
	local Ex = M.Exploracion
	if not Ex then return end
	local modo = N.Ajuste("maps.reveal")
	local mias = Ex.Mias(z.id) or {}
	local piezas = (modo == "off") and nil or Ex.Todas(z.id)
	local r, g, b = tono()
	local frio = { r, g, b }
	for _, p in ipairs(piezas or {}) do
		z.arriba = p.arriba
		z.tinte = (modo == "tint" and not mias[p.clave]) and frio or nil
		Ex.Mosaicos(info.tileWidth, info.tileHeight, p, ponerPieza, z)
	end
	if not piezas then
		-- Solo lo tuyo (como el juego).
		for _, p in ipairs(Ex.Todas(z.id)) do
			if mias[p.clave] then
				z.arriba, z.tinte = p.arriba, nil
				Ex.Mosaicos(info.tileWidth, info.tileHeight, p, ponerPieza, z)
			end
		end
	end
	z.arriba, z.tinte = nil, nil
	for i = z.usadas + 1, #z.tex do z.tex[i]:Hide() end
end

---------------------------------------------------------------------------
-- Armado
---------------------------------------------------------------------------
local function registro(id, ciudad, cont)
	local l, r, t, b = Geo.Rect(id)
	if not l then return nil end
	local z = { id = id, ciudad = ciudad, cont = cont, l = l * W, t = t * H, w = (r - l) * W, h = (b - t) * H, tex = {}, usadas = 0 }
	z.marco = CreateFrame("Frame", nil, guardadas)
	z.marco:SetSize(z.w, z.h)
	return z
end

-- Dos zonas cuyos rectángulos se tocan nunca comparten nivel de marco (si no,
-- el juego elige cuál va encima y cambia al mover: parpadean las fronteras).
-- Las grandes abajo; empate por id, para que salga igual cada vez.
local function repartirNiveles(lista)
	local orden = {}
	for i, z in ipairs(lista) do orden[i] = z end
	table.sort(orden, function(a, b)
		local sa, sb = a.w * a.h, b.w * b.h
		if sa ~= sb then return sa > sb end
		return a.id < b.id
	end)
	for i, z in ipairs(orden) do
		local ocupados = {}
		for j = 1, i - 1 do
			local o = orden[j]
			if z.l < o.l + o.w and o.l < z.l + z.w and z.t < o.t + o.h and o.t < z.t + z.h then ocupados[o.rango] = true end
		end
		local n = 0
		while ocupados[n] and n < PISO - 2 do n = n + 1 end
		z.rango = n
	end
end

local function armarTodo()
	if listo then return true end
	local info = Geo.Capa(Geo.MUNDO)
	if not info then return false end
	W, H = info.layerWidth, info.layerHeight
	lienzo:SetSize(W, H)
	listo = true
	arteDe(capa.mundo, Geo.MUNDO, 0, 0, W, H)
	for _, cont in ipairs(Geo.Continentes()) do
		for _, zona in ipairs(Geo.Zonas(cont)) do
			local z = registro(zona.id, zona.ciudad, cont)
			if z then
				local lista = zona.ciudad and ciudades or zonas
				lista[#lista + 1] = z
			end
		end
	end
	repartirNiveles(zonas)
	repartirNiveles(ciudades)
	return true
end

local function armarContinente(cont)
	if continentes[cont] ~= nil then return end
	local l, r, t, b = Geo.Rect(cont)
	if not l then continentes[cont] = false return end
	local f = CreateFrame("Frame", nil, capa.cont)
	f:SetPoint("TOPLEFT", lienzo, "TOPLEFT", 0, 0)
	f:SetSize(1, 1)
	continentes[cont] = f
	local x, y, w, h = l * W, t * H, (r - l) * W, (b - t) * H
	-- texeles de su arte por unidad del lienzo (para no verlo estirado de más)
	local info = Geo.Capa(cont)
	f.alfaDensidad = info and w > 0 and info.layerWidth / w or 1
	arteDe(f, cont, x, y, w, h, mascara(f, ORILLA_CONTINENTE, w, h, x, y))
end

function Lz.Crear(padre)
	if vista then return listo and lienzo or nil end
	vista = padre
	if vista.SetClipsChildren then vista:SetClipsChildren(true) end
	lienzo = CreateFrame("Frame", nil, vista)
	lienzo:SetSize(W, H)
	lienzo:SetPoint("TOPLEFT", vista, "TOPLEFT", 0, 0)
	guardadas = CreateFrame("Frame", nil, vista)
	guardadas:Hide()
	local base = lienzo:GetFrameLevel()
	for i, nombre in ipairs(CAPAS) do
		local f = CreateFrame("Frame", nil, lienzo)
		f:SetAllPoints(lienzo)
		f:SetFrameLevel(base + i * PISO)
		capa[nombre] = f
	end
	-- 1.5.0 (mapa): el agua de Alfa, debajo de todas las capas; se ve de cerca donde no
	-- hay arte de zona (el mar, lo que ninguna zona dibuja) en vez del continente estirado.
	mar = CreateFrame("Frame", nil, vista)
	mar:SetAllPoints(vista)
	mar:SetFrameLevel(base)
	mar.t = mar:CreateTexture(nil, "BACKGROUND")
	mar.t:SetAllPoints(mar)
	mar.t:SetTexture(MAR, "REPEAT", "REPEAT")
	mar:SetAlpha(0)
	mar:Hide()
	motor = CreateFrame("Frame", nil, vista)
	motor:Hide()
	motor:SetScript("OnUpdate", N.Protegido and N.Protegido(cargar) or cargar)
	Lz.Estilo()
	if not armarTodo() then return nil end
	return lienzo
end

function Lz.Tamano() return W, H end
function Lz.Listo() return listo end
function Lz.Ahora() return ahora end
function Lz.Zonas() return zonas end
function Lz.Ciudades() return ciudades end
function Lz.Pendiente() return quedan or vecinas end

-- Píxeles físicos de la pantalla por unidad de la vista.
function Lz.Pixeles()
	local s = vista and vista.GetEffectiveScale and vista:GetEffectiveScale() or 1
	if type(s) ~= "number" or s <= 0 then s = 1 end
	if GetPhysicalScreenSize then
		local ok, _, h = pcall(GetPhysicalScreenSize)
		if ok and type(h) == "number" and h > 0 then return s * h / 768 end
	end
	return s
end

---------------------------------------------------------------------------
-- La tapa: el arte de las zonas sobre el del mundo y el continente
---------------------------------------------------------------------------
-- Todo lo de la vista ya llegó y apareció (lo que se arma de más, oculto, no cuenta:
-- las vecinas que se cargan antes no retrasan la tapa).
local function cargado()
	if quedan then return false end
	for i = siguiente, #cola do
		local t = cola[i]
		if t.alfaArchivo and t:IsVisible() then return false end
	end
	for _, td in pairs(tandas) do
		for _, t in ipairs(td.texturas) do
			if (t.alfaTanda or t.alfaLlego) and t:IsVisible() then return false end
		end
	end
	for t in pairs(fundiendo) do
		if t:IsVisible() then return false end
	end
	return true
end

local function pintarTapa()
	local t, ac = tapaVista, ahora.ac or 0
	Lz.tapa = t
	-- (1.5.0, tercera ronda) además, el arte del mundo y de cada continente nunca se ve
	-- estirado de más (ahora.limpioMundo, f.alfaLimpio: Colocar): mientras llega el de las
	-- zonas, ahí se ve el agua de Alfa, no un pergamino borroso.
	local am = (1 - t) * (ahora.limpioMundo or 1)
	capa.mundo:SetAlpha(am)
	capa.mundo:SetShown(am > 0.003)
	capa.cont:SetAlpha(ac * (1 - t))
	local alguno = false
	for _, f in pairs(continentes) do
		if f then
			local a = f.alfaLimpio or 1
			f:SetAlpha(a)
			f:SetShown(a > 0.003)
			if a > 0.003 then alguno = true end
		end
	end
	capa.cont:SetShown(ac > 0.003 and t < 0.997 and alguno)
	if mar then
		mar:SetAlpha(1 - am)
		mar:SetShown(am < 0.997)
	end
end

-- (cada cuadro de la carga) -> true mientras la tapa todavía tiene que moverse
function Lz.MoverTapa(cuando)
	local antes = tapaReloj or cuando
	tapaReloj = cuando
	if tapaVista == tapaMeta then return false end
	if tapaMeta < tapaVista then
		tapaVista = tapaMeta
	elseif cargado() then
		tapaVista = min(tapaMeta, tapaVista + max(0, cuando - antes) / SUBIR_TAPA)
	else
		return true -- espera a que llegue lo de la vista
	end
	pintarTapa()
	return tapaVista ~= tapaMeta
end
function Lz.Tapa() return tapaVista, tapaMeta end
-- -> cuánto se ve el agua de Alfa (0..1), debajo de todo
function Lz.Agua() return mar and mar:IsShown() and mar:GetAlpha() or 0 end

---------------------------------------------------------------------------
-- Colocar la vista
---------------------------------------------------------------------------
local function nivel(z, padre) return padre:GetFrameLevel() + 1 + min(PISO - 2, z.rango or 0) end

local function esconder(z)
	if not z.visible then return end
	z.visible = false
	z.marco:SetParent(guardadas)
	z.marco:ClearAllPoints()
	if z.base then
		z.base:SetParent(guardadas)
		z.base:ClearAllPoints()
	end
end

local function sacar(z, padre)
	if not z.armada then
		if cupo <= 0 then quedan = true return end
		cupo = cupo - 1
		armarZona(z)
	end
	if z.visible then return end
	z.visible = true
	z.marco:SetParent(padre)
	z.marco:SetFrameLevel(nivel(z, padre))
	z.marco:ClearAllPoints()
	z.marco:SetPoint("TOPLEFT", lienzo, "TOPLEFT", z.l, -z.t)
	if z.base then
		z.base:SetParent(capa.bases)
		z.base:SetFrameLevel(nivel(z, capa.bases))
		z.base:ClearAllPoints()
		z.base:SetPoint("TOPLEFT", lienzo, "TOPLEFT", z.l, -z.t)
	end
end

local function seVe(z, x0, y0, x1, y1)
	return z.l < x1 and z.l + z.w > x0 and z.t < y1 and z.t + z.h > y0
end

-- cu, cv: el centro (0..1 del mundo); k: unidades de la vista por unidad del
-- lienzo; vw, vh: el tamaño de la vista; z: el zoom (1 = el mundo cabe).
function Lz.Colocar(cu, cv, k, vw, vh, z)
	if not listo or not (k and k > 0) then return end
	cupo, quedan = ZONAS_POR_CUADRO, false
	tandaActual = tandaActual + 1
	lienzo:SetScale(k)
	lienzo:ClearAllPoints()
	-- La esquina cae en un píxel entero de la pantalla; los pines cuentan desde
	-- ahí (ahora.ox/oy, Marcas): mapa y pines se mueven juntos.
	local px = Lz.Pixeles()
	local ox = floor((vw / 2 - cu * W * k) * px + 0.5) / px
	local oy = floor((vh / 2 - cv * H * k) * px + 0.5) / px
	lienzo:SetPoint("TOPLEFT", vista, "TOPLEFT", ox / k, -(oy / k))
	local mx, my = vw / (2 * k) * (1 + MARGEN * 2), vh / (2 * k) * (1 + MARGEN * 2)
	local x0, x1, y0, y1 = cu * W - mx, cu * W + mx, cv * H - my, cv * H + my
	ahora.ox, ahora.oy, ahora.px, ahora.k, ahora.z, ahora.vw, ahora.vh = ox, oy, px, k, z, vw, vh
	ahora.x0, ahora.x1, ahora.y0, ahora.y1 = x0, x1, y0, y1
	local ac = rampa(z, CONT)
	local az = rampa(z, DETALLE)
	ahora.ac = ac
	-- 1.5.0 (mapa): con «Más detalle», al entrar el arte de las zonas se va el del
	-- continente y el del mundo (de poca resolución: de cerca se veían borrosos, con las
	-- letras gigantes del continente). Donde ninguna zona dibuja queda el agua de Alfa.
	-- La tapa sube solo cuando lo de la vista ya llegó (Lz.MoverTapa): primero se ve el
	-- continente y encima aparecen las zonas; nunca un hueco oscuro.
	if ac > 0 then
		for _, cont in ipairs(Geo.Continentes()) do armarContinente(cont) end
	end
	tapaMeta = detalle() and az or 0
	if tapaMeta < tapaVista then tapaVista = tapaMeta end
	-- 1.5.0 (tercera ronda, paridad): con «Más detalle», el arte del mundo y el de cada
	-- continente se van cuando se verían a más de ESTIRADO píxeles por texel (de cerca,
	-- antes de que llegue el de las zonas, salía un pergamino borroso). Sin «Más detalle»
	-- no hay arte de zona que lo cubra: se queda.
	if detalle() then
		ahora.limpioMundo = 1 - rampa(k * px, ESTIRADO)
		for _, f in pairs(continentes) do
			if f then f.alfaLimpio = 1 - rampa(k * px / (f.alfaDensidad or 1), ESTIRADO) end
		end
	else
		ahora.limpioMundo = 1
		for _, f in pairs(continentes) do if f then f.alfaLimpio = 1 end end
	end
	pintarTapa()
	if tapaMeta > tapaVista and motor then motor:Show() end
	if mar and mar:IsShown() then
		local m = MOSAICO_MAR
		mar.t:SetTexCoord(-ox / m, (vw - ox) / m, -oy / m, (vh - oy) / m)
	end
	capa.zonas:SetAlpha(az)
	capa.bases:SetAlpha(az)
	capa.zonas:SetShown(az > 0.003)
	capa.bases:SetShown(az > 0.003 and detalle())
	for _, zz in ipairs(zonas) do
		if az > 0.003 and seVe(zz, x0, y0, x1, y1) then sacar(zz, capa.zonas) else esconder(zz) end
	end
	-- 1.5.0 (mapa): las vecinas de lo que se ve se arman antes (con el cupo que sobró):
	-- al mover el mapa, su tierra ya trae su arte y nunca asoma el agua donde hay tierra.
	vecinas = false
	if z >= DETALLE[1] * 0.85 then
		local ex, ey = mx * (1 + 2 * VECINAS), my * (1 + 2 * VECINAS)
		local a0, a1, b0, b1 = cu * W - ex, cu * W + ex, cv * H - ey, cv * H + ey
		for _, zz in ipairs(zonas) do
			if not zz.armada and seVe(zz, a0, b0, a1, b1) then
				if cupo <= 0 then vecinas = true break end
				cupo = cupo - 1
				armarZona(zz)
			end
		end
	end
	for _, c in ipairs(ciudades) do
		local a = rampa(c.w * k / max(1, vw), CIUDAD)
		if a > 0.003 and seVe(c, x0, y0, x1, y1) then
			sacar(c, capa.ciudades)
			c.marco:SetAlpha(a)
		else
			esconder(c)
		end
	end
end

-- La exploración o «Zonas sin descubrir» cambió: las zonas se rearman al verse.
function Lz.Rehacer()
	for _, z in ipairs(zonas) do
		esconder(z)
		z.armada = false
		for i = 1, #z.tex do z.tex[i]:Hide() end
	end
end

-- «Más detalle» cambió: las bases se muestran o no.
function Lz.Detalle()
	local si = detalle()
	if capa.bases then capa.bases:SetShown(si and capa.zonas:IsShown()) end
	if si then Lz.Rehacer() end
end

---------------------------------------------------------------------------
-- Estilo y nitidez
---------------------------------------------------------------------------
-- mundo.estiloMapa se sigue leyendo (los ajustes guardados no cambian), pero el
-- terreno por mosaicos ya no viene: siempre se ve el arte pintado del juego.
function Lz.Estilo()
	local e = N.Ajuste("mundo.estiloMapa")
	estilo = e == "clasico" and "clasico" or "terreno"
	return estilo
end
function Lz.TerrenoRoto() return true end
function Lz.ArteDeZonas() return true end

-- Texeles por unidad del lienzo de la mejor capa en el punto (u, v del mundo):
-- el arte de la zona (o ciudad), el del continente o el del mundo. El zoom
-- nunca agranda un texel a más de ~2 píxeles (Ventana.lua).
function Lz.Densidad(u, v)
	if not listo or type(u) ~= "number" or type(v) ~= "number" then return nil end
	local cont, zona = Geo.Cadena(u, v)
	if not zona then
		-- 1.5.0 (mapa): si el juego no dice la zona del punto (el mar junto a la costa, un
		-- mapa que no contesta), la zona más chica cuyo arte lo cubre: sin esto, el zoom
		-- se quedaba en el del continente y de cerca nunca entraba el arte de las zonas.
		local x, y, area = u * W, v * H, nil
		for _, z in ipairs(zonas) do
			if x >= z.l and x <= z.l + z.w and y >= z.t and y <= z.t + z.h and (not area or z.w * z.h < area) then
				zona, area = z.id, z.w * z.h
			end
		end
	end
	for _, mapa in ipairs({ zona or cont or Geo.MUNDO, cont or Geo.MUNDO, Geo.MUNDO }) do
		local info = Geo.Capa(mapa)
		local l, r, t, b = Geo.Rect(mapa)
		if info and l and r > l then
			local d = info.layerWidth / ((r - l) * W)
			if info.layerHeight and b and b > t then d = min(d, info.layerHeight / ((b - t) * H)) end
			return d
		end
	end
	return nil
end

-- La densidad más baja (texeles por unidad del lienzo) del arte de las zonas que se ven
-- en el rectángulo u0..u1, v0..v1 del mundo (con «Más detalle»; sin arte, no cuentan). Para
-- que el zoom no estire de más a ninguna (Ventana.lua, tope). -> número | nil
function Lz.DensidadMin(u0, v0, u1, v1)
	if not listo or not detalle() then return nil end
	local x0, x1, y0, y1 = u0 * W, u1 * W, v0 * H, v1 * H
	local m
	for _, z in ipairs(zonas) do
		if not z.sinArte and z.w > 0 and z.l < x1 and z.l + z.w > x0 and z.t < y1 and z.t + z.h > y0 then
			local info = Geo.Capa(z.id)
			if info and info.layerWidth then
				-- (a lo ancho y a lo alto: la más baja; si el rectángulo no tiene la forma
				-- de su arte, un lado se estira más)
				local d = info.layerWidth / z.w
				if info.layerHeight and z.h > 0 then d = min(d, info.layerHeight / z.h) end
				if not m or d < m then m = d end
			end
		end
	end
	return m
end

-- El rectángulo de una zona (0..1 del mundo), para el zoom.
function Lz.RectZona(mapa)
	for _, lista in ipairs({ zonas, ciudades }) do
		for _, z in ipairs(lista) do if z.id == mapa then return z.l / W, z.t / H, z.w / W, z.h / H end end
	end
	local l, r, t, b = Geo.Rect(mapa)
	if l then return l, t, r - l, b - t end
	return nil
end
