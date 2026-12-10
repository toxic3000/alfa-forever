-- Alfa - Mundo: el arte del mapa continuo (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo, solo con lo que da el juego y con lo propio de Alfa.
--
-- Un lienzo del tamaño del arte del mapa de Azeroth (947) que se agranda y se
-- mueve para el zoom (SetScale y una esquina). Debajo de todo, el agua de Alfa
-- (Media/Borde/fondo-mar.tga, en la vista y sin escala): de cerca, el mundo y el
-- continente se van (Lz.MoverTapa, solo cuando ya llegó lo que los tapa) y donde
-- nada dibuja se ve el agua. Encima, de abajo arriba:
--   mundo        el arte del mapa del mundo, siempre
--   cont         el de cada continente (entra con el zoom CONT), con su orilla
--                fundida hacia el mundo (Media/Borde/borde-continente.tga)
--   bases        (estilo clásico) el arte base de cada zona recortado a su tierra,
--                solo con «Más detalle» y si Alfa ya tiene la máscara de esa zona
--                (Territorios.lua y Media/Territorios, de tools/territorios.py
--                con lo que Alfa midió en el juego); sin ella, nada: entre zona
--                y zona se ve el continente. Las piezas de exploración usan la
--                misma máscara. Las zonas vecinas de la vista se arman antes.
--   zonas        (estilo clásico) las piezas de exploración de cada zona (entran
--                con DETALLE): las tuyas y, con «Zonas sin descubrir», las que Alfa
--                conoce de tus otros personajes (Exploracion.lua), en otro tono
--   terreno      (estilo «terreno», el de fábrica: mundo.estiloMapa) los mosaicos
--                del minimapa del propio juego, cosidos sin costura: el mismo
--                suelo, tonos y montañas que el minimapa. Donde no hay mosaico (mar
--                abierto) se ve el agua de Alfa
--   ciudades     el mapa de una ciudad cuando llena parte de la vista, con una
--                orilla redonda propia (Media/Borde/borde-ciudad.tga); encima del
--                terreno (los mosaicos no traen el interior de las ciudades)
--
-- Un mapa de una pieza (como la 1.4.6, 1.2.1): con el estilo terreno las bases y
-- las piezas de las zonas no se pintan (cada zona tiene sus tonos y sus orillas, y
-- juntas se veían como pedazos pegados): del continente se pasa directo al
-- terreno. Cada mosaico se mete medio texel bajo su vecino (sin rayas) y difumina
-- los lados que dan a un hueco hacia el agua (Lz.Bordes, máscaras de
-- tools/bordes.py). El terreno entra antes de que el arte del continente se vea
-- estirado (TERRENO_PX, por la densidad de su arte: igual en cualquier pantalla) y
-- el continente se va cuando el terreno ya llegó (la tapa). Con un tope de mosaicos
-- («óptimo en toda PC»): el terreno entra solo si lo de la vista con su margen cabe en
-- TOPE_VISTA; si no, el continente se queda hasta casi su techo de 2 píxeles por texel y
-- ahí (FORZADO) el terreno entra igual, sin margen. Aparece y se va con un fundido.
--
-- El terreno (datos en TerrenoDatos.lua: la tabla de mosaicos de TerrainWorldMap,
-- MIT, con su aviso LICENSE-TerrainWorldMap.txt; ver CREDITOS.md): cada mosaico
-- mapCC_FF mide 533,33 yardas en una rejilla de 64 x 64; su esquina está en
-- Y = (32 - CC) * 533,33 (oeste) y X = (32 - FF) * 533,33 (norte) del mundo. Se
-- coloca en el lienzo por el marco del continente en yardas (N.Cliente.MarcoDeMapa:
-- lo medido con /alfa mapas o C_Map.GetWorldPosFromMapPos de sus esquinas) y su
-- rectángulo en 947 (Geo.Rect). Los de la orilla se recortan al rectángulo del
-- continente con SetTexCoord. Las imágenes son las del cliente (por su fileID):
-- Alfa solo guarda los números. Solo se cargan los que se ven (por la cola de
-- POR_CUADRO, con su fundido) y se sueltan los que quedan lejos. En combate no
-- se arma ni se pide nada del terreno: se espera a salir (lo de la vista se queda).
--
-- La costa (1.5.8, «mira cómo se ve el borde»): el minimapa pinta el mar hondo casi
-- negro, y sobre el agua de Alfa la costa salía con bloques negros en escalones de un
-- mosaico. Con CostaDatos.lua (tools/bordes.py costa, medido en el juego instalado): los
-- mosaicos de puro mar (un 28 %) no se cargan (cuentan como hueco) y cada mosaico con mar
-- lleva su máscara de costa (Media/Costa/<mapa>_<col>_<fila>): la tierra opaca, el agua
-- de la orilla a medias y el mar hondo transparente, sobre el agua de Alfa. Toda máscara
-- de mosaico cubre el mosaico entero, medio texel más allá de cada lado (Lz.RectMascara):
-- el filtro nunca lee la orilla negra de CLAMPTOBLACKADDITIVE dentro del mosaico.
--
-- Nada traba al abrir: una zona arma sus texturas la primera vez que se ve
-- (unas pocas por cuadro) y sus archivos se piden unos cuantos por cuadro; lo
-- que se pidió junto aparece junto, con un fundido, y si un archivo no llega
-- en ESPERA s, aparece lo demás sin él (nunca queda un hueco). Una zona fuera
-- de la vista se guarda en un marco oculto, sin anclas.
--
--   Lz.Crear(vista) -> lienzo | nil      Lz.Colocar(cu, cv, k, vw, vh, z)
--   Lz.Tamano() -> W, H                  Lz.Ahora() -> { k, z, ox, oy, px, x0, x1, y0, y1, vw, vh, at }
--   Lz.Pixeles()  Lz.Listo()  Lz.Pendiente()  Lz.Rehacer()  Lz.Detalle()  Lz.Estilo()
--   Lz.HayTexturas()  Lz.TerrenoRoto()  Lz.ArteDeZonas()  Lz.Densidad(u, v)  Lz.DensidadMin(u0, v0, u1, v1)
--   Lz.RectZona(mapa)  Lz.Zonas()  Lz.Ciudades()  Lz.Cargando() -> en cola, tandas, fundiéndose
--   Lz.Tapa() -> lo que tapa ahora, lo que pide el zoom (0..1)   Lz.Agua() -> 0..1
--   Lz.Terreno() -> { registro de cada continente }   Lz.Bordes(reg, col, fila) -> máscara, n, e, s, o
--   Lz.Costa(reg, k) -> archivo de su máscara de costa | nil   Lz.RectMascara(x0, y0, x1, y1, lado)
--   Lz.Mosaicos() -> cuántos mosaicos cargados   Lz.Recorte(usado, total)  Lz.Rampa(v, r)
--   Lz.Prueba = { Encolar, Cargar, NuevaTanda }

local ADDON, M = ...
local N = AlfaNucleo
local Geo = M.Geo

local type, pairs, ipairs, pcall, next, min, max, ceil, floor, abs = type, pairs, ipairs, pcall, next, math.min, math.max, math.ceil, math.floor, math.abs

local Lz = {}
M.Lienzo = Lz

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
-- (Media/Territorios/<zona>: solo existe cuando tools/territorios.py armó alguna; ver Territorios.lua)
local function territorio(id) return string.format("%sTerritorios\\%d", MEDIA, id) end
Lz.MEDIA_TEXTURAS = MEDIA
local ORILLA_CONTINENTE = MEDIA .. "Borde\\borde-continente"
local ORILLA_CIUDAD = MEDIA .. "Borde\\borde-ciudad"
local MAR = MEDIA .. "Borde\\fondo-mar" -- el agua de Alfa entre zona y zona (tools/bordes.py)
-- Las orillas de un mosaico del terreno junto a un hueco: una máscara por
-- combinación de lados (N = 1, E = 2, S = 4, O = 8), de tools/bordes.py.
local BORDES = MEDIA .. "Borde\\borde-"
local LADO_BORDES = 64          -- texeles de esas máscaras (tools/bordes.py, LADO_TERRENO)
-- (1.5.8) La máscara de costa de un mosaico con mar (CostaDatos.lua, tools/bordes.py costa).
local COSTA = MEDIA .. "Costa\\"

local CONT = { 1.12, 1.6 }      -- zoom en que entra el arte de los continentes
local DETALLE = { 2.4, 3.6 }    -- ... y el de las zonas
local CIUDAD = { 0.08, 0.2 }    -- parte del ancho de la vista que llena una ciudad para mostrarse (1.5.0: antes 0,16-0,36; con la vista en su zona ya se ve: si no, quedaba un hueco donde la ciudad sale del dibujo de su zona)
local MARGEN = 0.12             -- parte de la vista que se arma de más a cada lado
local POR_CUADRO = 40           -- archivos que se piden por cuadro
local ZONAS_POR_CUADRO = 3      -- zonas que se arman por cuadro
local FUNDIDO = 0.25            -- s
local ESPERA = 2                -- s que una tanda espera a su último archivo
local PISO = 6                  -- niveles de marco por capa (la capa y hasta 5 de zona)
local SUBIR_TAPA = 0.4          -- s en que lo de encima tapa al arte del mundo y del continente
local ESTIRADO = { 1.5, 1.9 }   -- píxeles por texel en que se va el arte del mundo y del continente
local MOSAICO_MAR = 256         -- unidades de la vista que mide un mosaico del agua
local VECINAS = 1               -- vistas de más a cada lado cuyas zonas se arman antes
-- El terreno (1.5.0, de vuelta como en la 1.4.6):
local YARDAS = 1600 / 3         -- lado de un mosaico del minimapa (533,33 yardas)
local TEXELES = 256             -- lado de la textura de un mosaico
-- Píxeles por texel del arte del continente en que entra el terreno (antes de que se vea
-- estirado) y en que se va el continente con el terreno (nunca a más de 2 por texel).
local TERRENO_PX = { 1.5, 1.8 }
-- Tope de mosaicos (1.5.0, «óptimo en toda PC»: nunca más que el pico de la 1.4.6). El terreno
-- entra solo si los mosaicos de la vista (con su margen) caben en TOPE_VISTA (ya adentro, se va
-- con más de TOPE_CIERRA: sin parpadeo en la orilla). Si no caben, el continente se queda hasta
-- casi su techo de 2 píxeles por texel y en FORZADO el terreno entra igual, sin margen: nunca se
-- ve arte estirado.
local TOPE_VISTA, TOPE_CIERRA = 400, 440
local FORZADO = { 1.9, 1.97 }
local ESTIRADO_TERRENO = { 1.97, 2.0 }
local FUNDIDO_TERRENO = 0.3     -- s en que el terreno aparece o se va (al entrar o al dejar de caber)
local GUARDAR = 0.35            -- parte de la vista, más allá de lo que se arma, en que un mosaico sigue cargado
local TOPE_MOSAICOS = 440       -- con más cargados, se sueltan todos los que no se ven (1.4.6: 600)
local PRUEBA = 16               -- si fallan los primeros mosaicos, todos, el terreno se apaga solo
local ENCIMA = 0.5              -- texeles que un mosaico se mete bajo su vecino (sin rayas)
-- Tonos (1.5.0): el terreno apenas más oscuro (los pines y nombres se leen encima) y las
-- ciudades, sobre el terreno, un poco más apagadas y frías (el pergamino no choca con el suelo).
local TONO_TERRENO = { 0.86, 0.88, 0.86 }
local TONO_CIUDAD = { 0.86, 0.86, 0.8 }
local CAPAS = { "mundo", "cont", "bases", "zonas", "terreno", "ciudades" }
Lz.NIVELES = (#CAPAS + 2) * PISO -- niveles que ocupa el lienzo (lo de encima va más arriba)

local vista, lienzo, guardadas, motor
local capa = {}
local W, H = 1002, 668
local zonas, ciudades = {}, {}
local continentes = {}          -- continente -> marco | false
local listo = false
local ahora = { k = 1, z = 1, x0 = 0, y0 = 0, x1 = 1, y1 = 1, vw = 1, vh = 1, at = 0 }
local cupo, quedan, vecinas = ZONAS_POR_CUADRO, false, false
local mar                       -- el agua (un marco de la vista, sin escala: no se estira)
-- Cuánto tapa lo de encima (el arte de las zonas con «Más detalle», o el terreno) al
-- arte del mundo y del continente. tapaMeta es lo que pide el zoom; tapaVista lo que se
-- ve: baja en seguida, pero solo sube cuando lo de la vista ya llegó (nunca un hueco
-- oscuro mientras carga).
local tapaVista, tapaMeta, tapaReloj = 0, 0, nil
-- Cuánto se ve el terreno: atMeta lo que pide el zoom (y el tope), atVista lo que se ve (se
-- mueve hacia la meta en FUNDIDO_TERRENO). dentro: el terreno ya entró (para TOPE_CIERRA).
local atVista, atMeta, atReloj, dentro = 0, 0, nil, false
local picoMosaicos = 0          -- (para el banco) el máximo de mosaicos cargados a la vez
local estilo = "terreno"

local function rampa(v, r)
	if v <= r[1] then return 0 end
	if v >= r[2] then return 1 end
	local t = (v - r[1]) / (r[2] - r[1])
	return t * t * (3 - 2 * t)
end
Lz.Rampa = rampa

local function reloj() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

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
-- en el rectángulo x, y, w, h de `padre`; `lista` (opcional) junta sus texturas.
-- -> cuántas piezas
local function arteDe(padre, mapa, x, y, w, h, mk, lista)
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
				if lista then lista[#lista + 1] = t end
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

-- El tono de una ciudad: sobre el terreno, un poco más apagada (TONO_CIUDAD); en el
-- estilo clásico, la de siempre.
local function tonoCiudad(z)
	local c = (estilo == "terreno" and not Lz.ArteDeZonas()) and TONO_CIUDAD or nil
	if z.tono == c then return end
	z.tono = c
	for _, t in ipairs(z.arte or {}) do
		if c then t:SetVertexColor(c[1], c[2], c[3], 1) else t:SetVertexColor(1, 1, 1, 1) end
	end
end

local function armarZona(z)
	z.armada, z.usadas = true, 0
	local info = Geo.Capa(z.id)
	if not info then z.sinArte = true return end
	z.ex, z.ey = z.w / info.layerWidth, z.h / info.layerHeight
	if z.ciudad then
		if not z.conArte then
			z.arte = {}
			arteDe(z.marco, z.id, 0, 0, z.w, z.h, mascara(z.marco, ORILLA_CIUDAD), z.arte)
			z.conArte, z.tono = true, false
		end
		tonoCiudad(z)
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
-- Terreno: los mosaicos del minimapa (estilo «terreno»)
---------------------------------------------------------------------------
local terreno             -- { registro de cada continente } (armarTerreno); nil: aún no
local terrenoMalo = false -- ningún mosaico cargó: la capa queda apagada
local probados, buenos = 0, 0
local activos, nActivos = {}, 0 -- texturas de mosaico con su archivo puesto o pedido
local vuelta = 0          -- sube en cada Colocar: qué mosaicos se vieron
local esperaCombate = false -- algo del terreno de la vista espera a que acabe el combate

local function hayDatosTerreno()
	return type(M.TERRENO) == "table" and next(M.TERRENO) ~= nil and N.Cliente ~= nil and type(N.Cliente.MarcoDeMapa) == "function"
end

local function terrenoActivo() return estilo == "terreno" and not terrenoMalo and hayDatosTerreno() end

local function soltarMosaico(t)
	if activos[t] then
		activos[t] = nil
		nActivos = nActivos - 1
	end
	t.alfaCargado = false
	if fundiendo[t] then
		fundiendo[t] = nil
		nFundiendo = nFundiendo - 1
	end
	t.alfaArchivo, t.alfaLlego = nil, nil
	-- Soltada antes de llegar: su tanda no la espera más.
	if t.alfaTanda then llegada(t, reloj()) end
	t:SetTexture(nil)
	t:Hide()
end

local function soltarTerreno()
	for t in pairs(activos) do soltarMosaico(t) end
end

-- Al llegar el archivo de un mosaico: si el cliente no lo pudo poner (false) o la
-- textura quedó sin fileID, ese mosaico se oculta y abajo queda el agua. Si fallan
-- los primeros PRUEBA, todos, el terreno se apaga sin avisar (se ve el estilo clásico).
local function comprobar(t, ok)
	local reg = t.alfaReg
	if not reg then return end
	local bien = ok ~= false
	if bien and t.GetTextureFileID then
		local si, id = pcall(t.GetTextureFileID, t)
		if si and id == nil then bien = false end
	end
	probados = probados + 1
	if bien then
		buenos = buenos + 1
		return
	end
	reg.malo[t.alfaClave] = true
	soltarMosaico(t)
	if buenos == 0 and probados >= PRUEBA then
		terrenoMalo = true
		soltarTerreno()
		atVista, atMeta, dentro = 0, 0, false
		if capa.terreno then capa.terreno:Hide() end
		if M.Ventana and M.Ventana.Repintar then M.Ventana.Repintar() end
	end
end

-- Cada continente con datos: dónde cae la rejilla de mosaicos en el lienzo.
--   x = ax + bx * col, y = ay + by * fila (la esquina de arriba a la izquierda)
-- (la fórmula de la 1.4.6, con el marco del continente de N.Cliente: top/bottom son la
-- X del mundo (norte) en el borde de arriba y de abajo; left/right, la Y (oeste)).
-- En combate no se arma: -> {} sin recordar (se arma al salir).
local function armarTerreno()
	if terreno then return terreno end
	if not (listo and hayDatosTerreno()) then return {} end
	if enCombate() then
		esperaCombate = true
		return {}
	end
	terreno = {}
	local Cl = N.Cliente
	for cont, lista in pairs(M.TERRENO) do
		local l, r, t, b = Geo.Rect(cont)
		local ok, mc = pcall(Cl.MarcoDeMapa, cont)
		mc = ok and type(mc) == "table" and mc or nil
		local xa, xb, ya, yb = mc and mc.top, mc and mc.bottom, mc and mc.left, mc and mc.right
		if l and type(xa) == "number" and type(xb) == "number" and type(ya) == "number" and type(yb) == "number"
			and xb ~= xa and yb ~= ya and type(lista) == "table" then
			local cx0, cy0, cw, ch = l * W, t * H, (r - l) * W, (b - t) * H
			local info = Geo.Capa(cont)
			local reg = {
				cont = cont,
				bx = -YARDAS / (yb - ya) * cw, ax = cx0 + (32 * YARDAS - ya) / (yb - ya) * cw,
				by = -YARDAS / (xb - xa) * ch, ay = cy0 + (32 * YARDAS - xa) / (xb - xa) * ch,
				x0 = cx0, x1 = cx0 + cw, y0 = cy0, y1 = cy0 + ch,
				-- texeles del arte del continente por unidad del lienzo (el lado más estirado)
				densCont = info and info.layerWidth and info.layerHeight and min(info.layerWidth / cw, info.layerHeight / ch) or nil,
				id = {}, tex = {}, malo = {}, n = 0,
			}
			-- texeles de un mosaico por unidad del lienzo (el lado más estirado)
			reg.dens = TEXELES / max(abs(reg.bx), abs(reg.by))
			for i = 1, #lista - 3, 4 do
				local col, fila, n, id = lista[i], lista[i + 1], lista[i + 2], lista[i + 3]
				for j = 0, n - 1 do reg.id[col * 64 + fila + j] = id + j end
				reg.n = reg.n + n
			end
			-- (1.5.8) La costa: los de puro mar no se cargan (cuentan como hueco: ahí se ve el agua
			-- de Alfa) y los que tienen mar llevan su máscara. Solo si el fileID es el medido.
			-- (CostaDatos.lua viene en texto, en rachas «clave:fileID:n»: al entrar pesa 3 KB)
			reg.costa, reg.mar = {}, 0
			local C = type(M.COSTA) == "table" and M.COSTA[cont] or nil
			if type(C) == "table" then
				-- cada mosaico de las rachas de `texto` cuyo fileID es el medido
				local function rachas(texto, fn)
					for k0, f0, cuantos in string.gmatch(type(texto) == "string" and texto or "", "(%d+):(%d+):(%d+)") do
						k0, f0 = tonumber(k0), tonumber(f0)
						for j = 0, tonumber(cuantos) - 1 do
							if reg.id[k0 + j] ~= nil and reg.id[k0 + j] == f0 + j then fn(k0 + j) end
						end
					end
				end
				rachas(C.mar, function(k)
					reg.id[k] = nil
					reg.mar = reg.mar + 1
				end)
				rachas(C.costa, function(k) reg.costa[k] = true end)
			end
			reg.marco = CreateFrame("Frame", nil, capa.terreno)
			reg.marco:SetPoint("TOPLEFT", lienzo, "TOPLEFT", 0, 0)
			reg.marco:SetSize(1, 1)
			terreno[#terreno + 1] = reg
		end
	end
	table.sort(terreno, function(a, b) return a.cont < b.cont end)
	return terreno
end
function Lz.Terreno() return armarTerreno() end
function Lz.Mosaicos() return nActivos end

-- Si el terreno pinta (o pintará: en combate aún sin armar) el mapa en vez del arte
-- de las zonas.
local function conTerreno()
	if not terrenoActivo() then return false end
	return terreno == nil or #terreno > 0
end

-- Los vecinos de un mosaico en la pantalla: -> hayN, hayE, hayS, hayO. La columna
-- crece hacia la derecha si bx > 0 y la fila hacia abajo si by > 0.
local function hayMosaico(reg, c, f)
	if c < 0 or c > 63 or f < 0 or f > 63 then return false end
	local k = c * 64 + f
	return reg.id[k] ~= nil and not reg.malo[k]
end
local function vecinos(reg, col, fila)
	local dc, df = reg.bx > 0 and 1 or -1, reg.by > 0 and 1 or -1
	return hayMosaico(reg, col, fila - df), hayMosaico(reg, col + dc, fila), hayMosaico(reg, col, fila + df), hayMosaico(reg, col - dc, fila)
end

-- La máscara de un mosaico: los lados que dan a un hueco (N = 1, E = 2, S = 4, O = 8)
-- se difuminan hacia el agua de abajo, así un hueco no deja un cuadro de orillas duras.
-- 0: ninguno. -> máscara, hayN, hayE, hayS, hayO
function Lz.Bordes(reg, col, fila)
	local n, e, s, o = vecinos(reg, col, fila)
	return (n and 0 or 1) + (e and 0 or 2) + (s and 0 or 4) + (o and 0 or 8), n, e, s, o
end

-- (1.5.8) La máscara de costa del mosaico k (su archivo) o nil: los de puro mar ni se cargan.
function Lz.Costa(reg, k)
	if not (reg and reg.costa and reg.costa[k]) then return nil end
	return string.format("%s%d_%d_%d", COSTA, reg.cont, floor(k / 64), k % 64)
end

-- (1.5.8) Dónde va la máscara de un mosaico (x0..y1, su rectángulo entero en el lienzo, aunque
-- la textura se recorte al continente): medio texel de la máscara más allá de cada lado. Las
-- máscaras del terreno van muestreadas de orilla a orilla (el texel i en i / (lado - 1) del
-- mosaico, tools/bordes.py): la orilla del mosaico cae en el centro de su primer y su último
-- texel, y el filtro nunca mezcla dentro del mosaico la orilla negra de CLAMPTOBLACKADDITIVE
-- (antes, una raya a medias donde se tocan dos mosaicos con máscara). -> x, y, ancho, alto
function Lz.RectMascara(x0, y0, x1, y1, lado)
	local hx, hy = (x1 - x0) * 0.5 / (lado - 1), (y1 - y0) * 0.5 / (lado - 1)
	return x0 - hx, y0 - hy, x1 - x0 + 2 * hx, y1 - y0 + 2 * hy
end

-- El mosaico en la vista: su textura se arma la primera vez (recortada al rectángulo
-- del continente) y su archivo se pide por la cola (en combate, nada: espera).
--
-- Sin rayas entre mosaicos: cada lado que da a un vecino se mete ENCIMA texeles bajo
-- él, leyendo el texel de su orilla (CLAMP: la textura no se estira ni se mueve contra
-- los pines). Los lados que dan a un hueco se difuminan (Lz.Bordes).
-- nuevos = false: solo sigue a la vista lo que ya está cargado (el terreno se está yendo).
local function ponerMosaico(reg, k, nuevos)
	local t = reg.tex[k]
	if not nuevos and not (t and t.alfaCargado) then return end
	if not t then
		local col, fila = floor(k / 64), k % 64
		local tx0, ty0 = reg.ax + reg.bx * col, reg.ay + reg.by * fila
		local tx1, ty1 = tx0 + reg.bx, ty0 + reg.by
		if tx1 < tx0 then tx0, tx1 = tx1, tx0 end
		if ty1 < ty0 then ty0, ty1 = ty1, ty0 end
		local ix0, ix1 = max(tx0, reg.x0), min(tx1, reg.x1)
		local iy0, iy1 = max(ty0, reg.y0), min(ty1, reg.y1)
		if ix1 - ix0 < 1e-3 or iy1 - iy0 < 1e-3 then
			reg.malo[k] = true -- fuera del mapa del continente
			return
		end
		local dw, dh = tx1 - tx0, ty1 - ty0
		local mk, n, e, s, o = Lz.Bordes(reg, col, fila)
		local ex, ey = dw / TEXELES * ENCIMA, dh / TEXELES * ENCIMA
		-- Solo los lados enteros (no recortados por el continente) con vecino.
		if o and ix0 == tx0 then ix0 = ix0 - ex end
		if e and ix1 == tx1 then ix1 = ix1 + ex end
		if n and iy0 == ty0 then iy0 = iy0 - ey end
		if s and iy1 == ty1 then iy1 = iy1 + ey end
		t = nueva(reg.marco, 0)
		t:SetTexCoord((ix0 - tx0) / dw, (ix1 - tx0) / dw, (iy0 - ty0) / dh, (iy1 - ty0) / dh)
		t:SetSize(ix1 - ix0, iy1 - iy0)
		t:SetPoint("TOPLEFT", reg.marco, "TOPLEFT", ix0, -iy0)
		t:SetVertexColor(TONO_TERRENO[1], TONO_TERRENO[2], TONO_TERRENO[3], 1)
		-- (1.5.8) Con mar: su máscara de costa (la tierra opaca, el mar hondo transparente y los
		-- lados que dan a un hueco o a puro mar ya fundidos). Si no, la de los lados abiertos.
		local costa = Lz.Costa(reg, k)
		local archivo, lado = costa, M.COSTA_LADO or 32
		if not costa and mk > 0 then archivo, lado = BORDES .. mk, LADO_BORDES end
		if archivo and reg.marco.CreateMaskTexture and t.AddMaskTexture then
			local m = reg.marco:CreateMaskTexture()
			m:SetTexture(archivo, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			-- el mosaico entero, medio texel más allá (lo que se mete bajo un vecino cae ahí)
			local mx, my, mw, mh = Lz.RectMascara(tx0, ty0, tx1, ty1, lado)
			m:SetSize(mw, mh)
			m:SetPoint("TOPLEFT", reg.marco, "TOPLEFT", mx, -my)
			t:AddMaskTexture(m)
			t.alfaMascara = costa and "costa" or mk
		end
		t.alfaReg, t.alfaClave, t.alfaRevisar = reg, k, comprobar
		t.alfaCol, t.alfaFila, t.alfaId = col, fila, reg.id[k]
		t.alfaCx, t.alfaCy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
		reg.tex[k] = t
	end
	t.alfaVisto = vuelta
	if not t.alfaCargado then
		if enCombate() then
			-- (en combate no se pide nada: al salir, la vista se vuelve a colocar)
			esperaCombate = true
			return
		end
		t.alfaCargado = true
		activos[t] = true
		nActivos = nActivos + 1
		t:Show()
		pedir(t, t.alfaId)
	elseif not t:IsShown() then
		t:Show()
	end
end

-- pide: se piden los mosaicos que falten; ve: el terreno se ve (aunque se esté yendo);
-- x0..y1: lo que se arma; g*: hasta dónde se guarda.
local function colocarTerreno(pide, ve, x0, y0, x1, y1, gx0, gy0, gx1, gy1)
	vuelta = vuelta + 1
	if ve then
		for _, reg in ipairs(armarTerreno()) do
			local vx0, vx1 = max(x0, reg.x0), min(x1, reg.x1)
			local vy0, vy1 = max(y0, reg.y0), min(y1, reg.y1)
			if vx1 > vx0 and vy1 > vy0 then
				local c0, c1 = floor((vx0 - reg.ax) / reg.bx), floor((vx1 - reg.ax) / reg.bx)
				local f0, f1 = floor((vy0 - reg.ay) / reg.by), floor((vy1 - reg.ay) / reg.by)
				if c1 < c0 then c0, c1 = c1, c0 end
				if f1 < f0 then f0, f1 = f1, f0 end
				local ids, malo = reg.id, reg.malo
				for col = max(0, c0), min(63, c1) do
					for fila = max(0, f0), min(63, f1) do
						local k = col * 64 + fila
						if ids[k] and not malo[k] then ponerMosaico(reg, k, pide) end
					end
				end
			end
		end
	end
	-- Lo que ya no se ve se oculta; si quedó lejos, o hay demasiados, se suelta.
	local todos = not ve or nActivos > TOPE_MOSAICOS
	for t in pairs(activos) do
		if t.alfaVisto ~= vuelta then
			if todos or t.alfaCx < gx0 or t.alfaCx > gx1 or t.alfaCy < gy0 or t.alfaCy > gy1 then
				soltarMosaico(t)
			elseif t:IsShown() then
				t:Hide()
			end
		end
	end
	if nActivos > picoMosaicos then picoMosaicos = nActivos end
end

-- Cuántos mosaicos pediría el rectángulo x0..y1 del lienzo (se deja de contar pasado `tope`).
local function contarMosaicos(x0, y0, x1, y1, tope)
	local n = 0
	for _, reg in ipairs(terreno or {}) do
		local vx0, vx1 = max(x0, reg.x0), min(x1, reg.x1)
		local vy0, vy1 = max(y0, reg.y0), min(y1, reg.y1)
		if vx1 > vx0 and vy1 > vy0 then
			local c0, c1 = floor((vx0 - reg.ax) / reg.bx), floor((vx1 - reg.ax) / reg.bx)
			local f0, f1 = floor((vy0 - reg.ay) / reg.by), floor((vy1 - reg.ay) / reg.by)
			if c1 < c0 then c0, c1 = c1, c0 end
			if f1 < f0 then f0, f1 = f1, f0 end
			local ids, malo = reg.id, reg.malo
			for col = max(0, c0), min(63, c1) do
				local base = col * 64
				for fila = max(0, f0), min(63, f1) do
					local k = base + fila
					if ids[k] and not malo[k] then
						n = n + 1
						if n > tope then return n end
					end
				end
			end
		end
	end
	return n
end
-- (para el banco) el pico de mosaicos cargados desde la última vez que se preguntó con `reiniciar`
function Lz.PicoMosaicos(reiniciar)
	local p = picoMosaicos
	if reiniciar then picoMosaicos = nActivos end
	return p
end

-- El terreno de la vista espera a que acabe el combate: al salir, se vuelve a colocar.
local function salirDePelea()
	if not esperaCombate then return end
	esperaCombate = false
	if M.Ventana and M.Ventana.Repintar then M.Ventana.Repintar() end
end
N.Evento("PLAYER_REGEN_ENABLED", salirDePelea)
-- 1.6.2 (bug de Toxic: el mapa «deja de funcionar» hasta recargar): sin el fin de la pelea, el terreno
-- esperaba para siempre; y si los primeros mosaicos fallaron (al entrar, cargando el mundo), el terreno
-- quedaba apagado la sesión entera. Tras cada pantalla de carga se vuelve a probar.
if N.Destrabar then
	N.Destrabar("mapa.terreno", function() return esperaCombate end, salirDePelea)
end
N.Evento("LOADING_SCREEN_DISABLED", function()
	if terrenoMalo then terrenoMalo, probados, buenos = false, 0, 0 end
end)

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
	-- texeles de su arte por unidad del lienzo (para no verlo estirado de más); con el
	-- terreno, el lado más estirado de los dos
	local info = Geo.Capa(cont)
	f.alfaDensidad = info and w > 0 and info.layerWidth / w or 1
	f.alfaDensidadMin = (info and info.layerHeight and h > 0) and min(f.alfaDensidad, info.layerHeight / h) or f.alfaDensidad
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
	-- hay arte ni terreno (el mar, lo que nada dibuja) en vez del continente estirado.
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

-- 1.6.2: si el arte no estaba al crear la vista (al entrar, el juego aún no lo daba), se vuelve a intentar al
-- abrir el mapa; antes el mapa de Alfa quedaba vacío hasta recargar. -> el lienzo | nil
function Lz.Reintentar()
	if not vista then return nil end
	if armarTodo() then return lienzo end
	return nil
end

function Lz.Tamano() return W, H end
function Lz.Listo() return listo end
function Lz.Ahora() return ahora end
function Lz.Zonas() return zonas end
function Lz.Ciudades() return ciudades end
function Lz.Pendiente() return quedan or vecinas end

-- Píxeles físicos de la pantalla por unidad de la vista.
-- 1.5.1: una sola lectura por cuadro (los pines, etiquetas y el rastro la piden
-- miles de veces al arrastrar o acercar).
local pxCuadro, pxValor
function Lz.Pixeles()
	local t = GetTime and GetTime() or 0
	if pxCuadro == t and pxValor then return pxValor end
	pxValor = Lz.PixelesAhora()
	pxCuadro = t
	return pxValor
end
function Lz.PixelesAhora()
	local s = vista and vista.GetEffectiveScale and vista:GetEffectiveScale() or 1
	if type(s) ~= "number" or s <= 0 then s = 1 end
	if GetPhysicalScreenSize then
		local ok, _, h = pcall(GetPhysicalScreenSize)
		if ok and type(h) == "number" and h > 0 then return s * h / 768 end
	end
	return s
end

---------------------------------------------------------------------------
-- La tapa: lo de encima (las zonas o el terreno) sobre el arte del mundo y el continente
---------------------------------------------------------------------------
-- Todo lo de la vista ya llegó y apareció (lo que se arma de más, oculto, no cuenta:
-- las vecinas que se cargan antes no retrasan la tapa). Un mosaico que espera al fin
-- del combate tampoco llegó.
local function cargado()
	if quedan or esperaCombate then return false end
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
	-- estirado de más (ahora.limpioMundo, f.alfaLimpio: Colocar): mientras llega lo de
	-- encima, ahí se ve el agua de Alfa, no un pergamino borroso.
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
-- El fundido del terreno hacia atMeta (al entrar, o al dejar de caber en el tope: no
-- desaparece de golpe). Al irse del todo, sus mosaicos se sueltan. -> true si sigue
local function moverTerreno(cuando)
	if atVista == atMeta then return false end
	local dt = max(0, cuando - (atReloj or cuando))
	atReloj = cuando
	local paso = dt / FUNDIDO_TERRENO
	if atVista < atMeta then atVista = min(atMeta, atVista + paso) else atVista = max(atMeta, atVista - paso) end
	if capa.terreno then
		capa.terreno:SetAlpha(atVista)
		capa.terreno:SetShown(atVista > 0.003)
	end
	if atVista <= 0.003 and atMeta <= 0.003 then
		atVista = atMeta
		soltarTerreno()
	end
	return atVista ~= atMeta
end

function Lz.MoverTapa(cuando)
	local sigueTerreno = moverTerreno(cuando)
	local antes = tapaReloj or cuando
	tapaReloj = cuando
	if tapaVista == tapaMeta then return sigueTerreno end
	if tapaMeta < tapaVista then
		tapaVista = tapaMeta
	elseif cargado() then
		tapaVista = min(tapaMeta, tapaVista + max(0, cuando - antes) / SUBIR_TAPA)
	else
		return true -- espera a que llegue lo de la vista
	end
	pintarTapa()
	return tapaVista ~= tapaMeta or sigueTerreno
end
function Lz.Tapa() return tapaVista, tapaMeta end
-- -> lo que se ve del terreno ahora, lo que pide el zoom y el tope (0..1)
function Lz.FundidoTerreno() return atVista, atMeta end
-- -> cuánto se ve el agua de Alfa (0..1), debajo de todo
function Lz.Agua() return mar and mar:IsShown() and mar:GetAlpha() or 0 end

---------------------------------------------------------------------------
-- Colocar la vista
---------------------------------------------------------------------------
local function nivel(z, padre) return padre:GetFrameLevel() + 1 + min(PISO - 2, z.rango or 0) end

local function esconder(z)
	if not z.visible then return end
	z.visible = false
	if z.soloVista then
		z.soloVista = nil
		return
	end
	z.marco:SetParent(guardadas)
	z.marco:ClearAllPoints()
	if z.base then
		z.base:SetParent(guardadas)
		z.base:ClearAllPoints()
	end
end

-- soloVista: la zona cuenta como a la vista (AlfaMundo.ZonasALaVista) sin poner su
-- arte (el estilo terreno: Lz.ArteDeZonas).
local function sacar(z, padre, soloVista)
	if soloVista then
		if z.visible and not z.soloVista then esconder(z) end
		z.visible, z.soloVista = true, true
		return
	end
	if z.soloVista then z.visible, z.soloVista = false, nil end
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

-- El arte de cada zona encima del continente. Cada zona la pintó Blizzard por su
-- lado, con sus tonos y sus orillas: juntas sobre el mapa continuo se veían como
-- pedazos pegados. Con el estilo terreno (y el terreno de verdad disponible) el
-- continente, que es una sola pintura, llega hasta que entra el terreno, que también
-- es continuo. El estilo clásico las sigue mostrando: es el arte pintado de siempre.
local function arteDeZonas() return not conTerreno() end
Lz.ArteDeZonas = arteDeZonas

-- Píxeles por texel del arte del continente más estirado (para el terreno).
local function pxContinente(k, px)
	local d
	for _, reg in ipairs(terreno or {}) do
		if reg.densCont and (not d or reg.densCont < d) then d = reg.densCont end
	end
	if not d then
		for _, f in pairs(continentes) do
			if f and f.alfaDensidadMin and (not d or f.alfaDensidadMin < d) then d = f.alfaDensidadMin end
		end
	end
	return k * px / (d or 2.4)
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
	if ac > 0 then
		for _, cont in ipairs(Geo.Continentes()) do armarContinente(cont) end
	end
	-- El estilo terreno (1.5.0, de vuelta): el terreno entra cuando el arte del
	-- continente estaría a TERRENO_PX píxeles por texel (antes de verse estirado) y tapa
	-- al mundo y al continente cuando ya llegó; las zonas no se pintan.
	if terrenoActivo() then armarTerreno() end
	local conT = conTerreno()
	-- El tope (1.5.0): entra solo si lo de la vista (con su margen) cabe en TOPE_VISTA; si no,
	-- el continente se queda hasta casi su techo y en FORZADO el terreno entra sin margen.
	local at, tx0, ty0, tx1, ty1 = 0, x0, y0, x1, y1
	if conT then
		local pxc = pxContinente(k, px)
		at = rampa(pxc, TERRENO_PX)
		if at > 0.003 and terreno then
			if contarMosaicos(x0, y0, x1, y1, TOPE_CIERRA) > (dentro and TOPE_CIERRA or TOPE_VISTA) then
				at = rampa(pxc, FORZADO)
				if at > 0.003 then
					local hx, hy = vw / (2 * k), vh / (2 * k)
					tx0, tx1, ty0, ty1 = cu * W - hx, cu * W + hx, cv * H - hy, cv * H + hy
				end
			end
		end
	end
	dentro = at > 0.003
	ahora.at = at
	if at ~= atMeta then
		if atVista == atMeta then atReloj = reloj() end
		atMeta = at
		if motor then motor:Show() end
	end
	-- Terreno: encima de las zonas, debajo de las ciudades (antes de la tapa: un mosaico
	-- que en combate no se puede pedir deja ver el continente, aunque se vea estirado)
	capa.terreno:SetAlpha(atVista)
	capa.terreno:SetShown(atVista > 0.003 or at > 0.003)
	local gx, gy = (tx1 - tx0) * GUARDAR, (ty1 - ty0) * GUARDAR
	colocarTerreno(at > 0.003, at > 0.003 or atVista > 0.003, tx0, ty0, tx1, ty1, tx0 - gx, ty0 - gy, tx1 + gx, ty1 + gy)
	-- 1.5.0 (mapa): con «Más detalle», al entrar el arte de las zonas se va el del
	-- continente y el del mundo (de poca resolución: de cerca se veían borrosos, con las
	-- letras gigantes del continente). Donde ninguna zona dibuja queda el agua de Alfa.
	-- La tapa sube solo cuando lo de la vista ya llegó (Lz.MoverTapa): primero se ve el
	-- continente y encima aparecen las zonas (o el terreno); nunca un hueco oscuro.
	if conT then
		tapaMeta = at
	else
		tapaMeta = detalle() and az or 0
	end
	if tapaMeta < tapaVista then tapaVista = tapaMeta end
	-- (en combate, un mosaico que no se pudo pedir deja ver lo pintado debajo, no el agua)
	if conT and esperaCombate then tapaVista = 0 end
	-- 1.5.0 (tercera ronda, paridad): el arte del mundo y el de cada continente se van
	-- cuando se verían a más de ESTIRADO píxeles por texel (de cerca, antes de que llegue lo
	-- de encima, salía un pergamino borroso). Sin «Más detalle» ni terreno no hay nada
	-- que lo cubra: se queda. Con el terreno, el continente se queda hasta que el terreno
	-- ya entró (ESTIRADO_TERRENO, nunca a más de 2 píxeles por texel).
	if conT and esperaCombate then
		-- (en combate, lo que no se pudo pedir no deja un hueco: se queda lo pintado)
		ahora.limpioMundo = 1
		for _, f in pairs(continentes) do if f then f.alfaLimpio = 1 end end
	elseif conT then
		ahora.limpioMundo = 1 - rampa(k * px, ESTIRADO)
		for _, f in pairs(continentes) do
			if f then f.alfaLimpio = 1 - rampa(k * px / (f.alfaDensidadMin or f.alfaDensidad or 1), ESTIRADO_TERRENO) end
		end
	elseif detalle() then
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
	-- Zonas (con el estilo terreno solo cuentan como a la vista: arteDeZonas)
	local azArte = conT and 0 or az
	capa.zonas:SetAlpha(azArte)
	capa.bases:SetAlpha(azArte)
	capa.zonas:SetShown(azArte > 0.003)
	capa.bases:SetShown(azArte > 0.003 and detalle())
	for _, zz in ipairs(zonas) do
		if az > 0.003 and seVe(zz, x0, y0, x1, y1) then sacar(zz, capa.zonas, conT) else esconder(zz) end
	end
	-- 1.5.0 (mapa): las vecinas de lo que se ve se arman antes (con el cupo que sobró):
	-- al mover el mapa, su tierra ya trae su arte y nunca asoma el agua donde hay tierra.
	-- (Con el terreno no hay arte de zona que armar: los mosaicos del margen ya se piden.)
	vecinas = false
	if not conT and z >= DETALLE[1] * 0.85 then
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
	-- Ciudades: cuando llenan parte de la vista
	for _, c in ipairs(ciudades) do
		local a = rampa(c.w * k / max(1, vw), CIUDAD)
		if a > 0.003 and seVe(c, x0, y0, x1, y1) then
			sacar(c, capa.ciudades)
			if c.conArte then tonoCiudad(c) end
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
-- mundo.estiloMapa: "terreno" (como el minimapa, de fábrica) o "clasico" (solo el arte
-- pintado del juego). Se lee al crear el lienzo y al cambiar el ajuste.
function Lz.Estilo()
	local e = N.Ajuste("mundo.estiloMapa")
	estilo = e == "clasico" and "clasico" or "terreno"
	if not terrenoActivo() then
		soltarTerreno()
		atVista, atMeta, dentro = 0, 0, false
		if capa.terreno then capa.terreno:Hide() end
	end
	return estilo
end

-- El terreno no se puede ver en este cliente (sus archivos no cargan, o faltan los datos).
function Lz.TerrenoRoto() return terrenoMalo or not hayDatosTerreno() end

-- El registro del continente si hay terreno en (x, y) del lienzo (dentro de su rectángulo).
local function terrenoEn(x, y)
	for _, reg in ipairs(armarTerreno()) do
		if x >= reg.x0 and x <= reg.x1 and y >= reg.y0 and y <= reg.y1 then return reg end
	end
	return nil
end

-- Texeles por unidad del lienzo de la mejor capa en el punto (u, v del mundo): el
-- terreno donde lo hay (su continente: el agua de alrededor no se estira); si no, el
-- arte de la zona (o ciudad), el del continente o el del mundo. El zoom nunca agranda
-- un texel a más de ~2 píxeles (Ventana.lua).
function Lz.Densidad(u, v)
	if not listo or type(u) ~= "number" or type(v) ~= "number" then return nil end
	if conTerreno() then
		local reg = terrenoEn(u * W, v * H)
		if reg then return reg.dens end
	end
	local cont, zona = Geo.Cadena(u, v)
	-- Sin el arte de las zonas (estilo terreno), el del continente es el mejor.
	if not arteDeZonas() then
		zona = nil
	elseif not zona then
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

-- La densidad más baja (texeles por unidad del lienzo) de lo que se ve en el rectángulo
-- u0..u1, v0..v1 del mundo: con el terreno, la de sus mosaicos; con «Más detalle», la del
-- arte de las zonas (sin arte, no cuentan). Para que el zoom no estire de más a ninguna
-- (Ventana.lua, tope). -> número | nil
function Lz.DensidadMin(u0, v0, u1, v1)
	if not listo then return nil end
	local x0, x1, y0, y1 = u0 * W, u1 * W, v0 * H, v1 * H
	local m
	if conTerreno() then
		for _, reg in ipairs(armarTerreno()) do
			if reg.x0 < x1 and reg.x1 > x0 and reg.y0 < y1 and reg.y1 > y0 and (not m or reg.dens < m) then m = reg.dens end
		end
		return m
	end
	if not detalle() then return nil end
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

-- (1.5.8, bordes) Lo que solo se ve en el juego: la costa limpia y ninguna raya entre mosaicos.
if N.Confirmar and N.Textos then
	local L = N.Textos(M.EN)
	N.Confirmar("mundo", {
		{ id = "costa", area = L["Mapa de Alfa"], titulo = L["La costa del mapa, sin cuadros negros"],
			texto = L["1. Abre el mapa de Alfa sobre Kalimdor y aléjalo hasta ver de Vallefresno a Tanaris.\n2. Acércate a la costa de Feralas y a las islas frente al Marjal Revolcafango.\nFunciona si: la tierra llega al agua de Alfa con una orilla suave, sin bloques negros en escalones ni rayas rectas en el agua; de cerca, sin rayas entre los cuadros del terreno."],
			abrir = function() if M.Ventana and M.Ventana.IrAZona then M.Ventana.IrAZona(1444) end end },
	})
end
