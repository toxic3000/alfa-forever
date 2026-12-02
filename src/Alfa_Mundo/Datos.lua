-- Alfa - Mundo: geometría del mapa continuo (toxic3000 / La Jauría). GPL-3.0.
--
-- Todo el mundo se dibuja en "unidades de mundo": el mapa de Azeroth (947)
-- normalizado, 0..1 de izquierda a derecha y de arriba abajo. Cada mapa
-- (continente, zona, ciudad) se coloca con C_Map.GetMapRectOnMap(mapa, 947).
-- Nada aquí escribe en el mapa de Blizzard: solo se leen datos del cliente.
--
--   Geo.Rect(mapa) -> l, r, t, b            su rectángulo en 947 (o nil)
--   Geo.DeMapa(mapa, x, y) -> u, v          x, y en porcentaje (0..100)
--   Geo.AMapa(mapa, u, v) -> x, y           al revés
--   Geo.DeYardas(c, wx, wy) -> u, v         posición del mundo (yardas)
--   Geo.Cadena(u, v) -> continente, zona     lo que hay bajo un punto
--   Geo.Capa(mapa) -> info, archivos         la primera capa de arte del mapa
--   Geo.Continentes(), Geo.Zonas(cont)       los mapas que se dibujan
--   Geo.Niveles(zona) -> min, max            rango de niveles (datos de Alfa, Niveles.lua)
--   Geo.ColorNiveles(lo, hi, nivel), Geo.TextoNiveles(lo, hi), Geo.Faccion(), Geo.Permitido(mascara, f)
--   Geo.Nombre(mapa)

local ADDON, M = ...
local N = AlfaNucleo

local type, pairs, ipairs, pcall, tonumber, min, max = type, pairs, ipairs, pcall, tonumber, math.min, math.max

local Geo = {}
M.Geo = Geo

local MUNDO = 947
Geo.MUNDO = MUNDO
-- Enum.UIMapType (MapConstantsDocumentation): 2 continente, 3 zona.
local CONTINENTE, ZONA = 2, 3
Geo.CONTINENTE, Geo.ZONA = CONTINENTE, ZONA

local function num(v) return type(v) == "number" and v or nil end

-- Un vector para las llamadas de C_Map que lo piden (el cliente solo lee x, y).
local vector
local function vec(x, y)
	if not vector then vector = type(CreateVector2D) == "function" and CreateVector2D(0, 0) or {} end
	if type(vector) == "table" then vector.x, vector.y = x, y end
	return vector
end

local function xy(v)
	if type(v) ~= "table" then return nil end
	if type(v.GetXY) == "function" then return v:GetXY() end
	return v.x, v.y
end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return false end
	return pcall(fn, ...)
end

local function api(nombre)
	local M_ = C_Map
	return type(M_) == "table" and M_[nombre] or nil
end

---------------------------------------------------------------------------
-- Rectángulos en el mapa del mundo
---------------------------------------------------------------------------

local rects = {} -- mapa -> { l, r, t, b } | false

function Geo.Rect(mapa)
	if mapa == MUNDO then return 0, 1, 0, 1 end
	if type(mapa) ~= "number" then return nil end
	if mapa ~= mapa then return nil end -- NaN: no sirve de índice
	local r = rects[mapa]
	if r == nil then
		r = false
		local ok, l, rr, t, b = llamar(api("GetMapRectOnMap"), mapa, MUNDO)
		l, rr, t, b = num(l), num(rr), num(t), num(b)
		if ok and l and rr and t and b and rr > l and b > t then r = { l, rr, t, b } end
		rects[mapa] = r
	end
	if r then return r[1], r[2], r[3], r[4] end
	return nil
end

-- x, y: porcentaje del mapa (0..100), como los da C_Map por cien.
function Geo.DeMapa(mapa, x, y)
	x, y = num(x), num(y)
	if not (x and y) then return nil end
	local l, r, t, b = Geo.Rect(mapa)
	if not l then return nil end
	return l + (r - l) * x / 100, t + (b - t) * y / 100
end

function Geo.AMapa(mapa, u, v)
	local l, r, t, b = Geo.Rect(mapa)
	if not (l and num(u) and num(v)) then return nil end
	return (u - l) / (r - l) * 100, (v - t) / (b - t) * 100
end

---------------------------------------------------------------------------
-- Mapas que se dibujan: continentes del mundo y sus zonas
---------------------------------------------------------------------------

local function hijos(mapa, tipo)
	local ok, lista = llamar(api("GetMapChildrenInfo"), mapa, tipo)
	if ok and type(lista) == "table" then return lista end
	return {}
end

function Geo.Info(mapa)
	if type(mapa) ~= "number" then return nil end
	local ok, info = llamar(api("GetMapInfo"), mapa)
	if ok and type(info) == "table" and num(info.mapID) then return info end
	return nil
end

-- 1.5.0 (paridad): un nombre de mapa que muestre su número («Zona 2548», «2548») no es
-- un nombre: el jugador nunca ve un id. Si el juego no da uno de verdad, el de la zona en
-- que estás (GetRealZoneText) cuando es ese mapa; si no, ninguno (y el mapa no lo escribe).
local function nombreBueno(n)
	if N.Leer then n = N.Leer(n) end -- (un texto secreto no se lee)
	return type(n) == "string" and n ~= "" and not n:find("%d%d%d") and n or nil
end
function Geo.Nombre(mapa)
	local C = N.Cliente
	local nombre = nombreBueno(C and type(C.NombreMapa) == "function" and C.NombreMapa(mapa))
	if nombre then return nombre end
	local info = Geo.Info(mapa)
	nombre = nombreBueno(info and info.name)
	if nombre then return nombre end
	local ok, donde = llamar(api("GetBestMapForUnit"), "player")
	if N.Leer then donde = N.Leer(donde) end
	if ok and donde == mapa and type(GetRealZoneText) == "function" then
		local bien, n = pcall(GetRealZoneText)
		if bien then return nombreBueno(n) end
	end
	return nil
end

-- Las seis capitales (sus uiMapID del cliente clásico): si el juego no dice si un mapa es
-- ciudad (C_Map.IsCityMap no está), las capitales lo son igual (1.5.0, paridad: sin esto,
-- Ventormenta era un hueco en medio de Elwynn: ni ciudad con su orilla ni zona con arte).
local CAPITALES = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local function esCiudad(mapa)
	local fn = api("IsCityMap")
	if not fn then return CAPITALES[mapa] == true end
	local ok, si = llamar(fn, mapa)
	return ok and si == true
end
Geo.EsCiudad = esCiudad

local continentes
function Geo.Continentes()
	if continentes then return continentes end
	continentes = {}
	for _, info in ipairs(hijos(MUNDO, CONTINENTE)) do
		local id = type(info) == "table" and num(info.mapID)
		if id and info.mapType == CONTINENTE and Geo.Rect(id) then continentes[#continentes + 1] = id end
	end
	return continentes
end

-- Zonas y ciudades de un continente, en el orden del cliente.
local zonas = {}
function Geo.Zonas(cont)
	local lista = zonas[cont]
	if lista then return lista end
	lista = {}
	for _, info in ipairs(hijos(cont, ZONA)) do
		local id = type(info) == "table" and num(info.mapID)
		if id and info.mapType == ZONA and Geo.Rect(id) then
			lista[#lista + 1] = { id = id, ciudad = esCiudad(id) }
		end
	end
	zonas[cont] = lista
	return lista
end

---------------------------------------------------------------------------
-- Arte de un mapa: su primera capa y sus archivos (como MapCanvasDetailLayer)
---------------------------------------------------------------------------

local capas = {} -- mapa -> { info, archivos } | false

function Geo.Capa(mapa)
	local c = capas[mapa]
	if c == nil then
		c = false
		local ok, lista = llamar(api("GetMapArtLayers"), mapa)
		local info = ok and type(lista) == "table" and lista[1] or nil
		if type(info) == "table" and (num(info.layerWidth) or 0) > 0 and (num(info.layerHeight) or 0) > 0
			and (num(info.tileWidth) or 0) > 0 and (num(info.tileHeight) or 0) > 0 then
			local ok2, archivos = llamar(api("GetMapArtLayerTextures"), mapa, 1)
			if ok2 and type(archivos) == "table" and #archivos > 0 then c = { info, archivos } end
		end
		capas[mapa] = c
	end
	if c then return c[1], c[2] end
	return nil
end

-- Tamaño del arte del mundo (unidades de dibujo del lienzo).
function Geo.TamanoMundo()
	local info = Geo.Capa(MUNDO)
	if info then return info.layerWidth, info.layerHeight end
	return 1002, 668
end

---------------------------------------------------------------------------
-- Yardas del mundo -> mapa continuo (por el mapa del continente)
---------------------------------------------------------------------------

local deInstancia -- id de continente del juego (0, 1, ...) -> su uiMapID

local function instancias()
	if deInstancia then return deInstancia end
	deInstancia = {}
	for _, cont in ipairs(Geo.Continentes()) do
		local ok, c = llamar(api("GetWorldPosFromMapPos"), cont, vec(0.5, 0.5))
		if ok and num(c) then deInstancia[c] = cont end
	end
	return deInstancia
end

-- 1.5.0 (paridad): de yardas al mapa de un continente es una recta en cada eje (x según
-- wy, y según wx). Se mide una vez con el juego (tres puntos: dos para la recta y uno para
-- comprobarla) y luego se calcula sin preguntarle: cada pregunta al juego deja un vector
-- nuevo (~1 KB); las salidas de zona hacían unas 3500 al armarse.
local lineal = {} -- continente -> { a, b, c, d } (x = a * wy + b, y = c * wx + d) | false
local function recta(c, cont, wx, wy)
	local L = lineal[cont]
	if L ~= nil then return L end
	local C = N.Cliente
	local x1, y1 = C.MundoAMapa(c, wx, wy, cont)
	local x2, y2 = C.MundoAMapa(c, wx + 200, wy + 200, cont)
	local x3, y3 = C.MundoAMapa(c, wx - 300, wy + 100, cont)
	L = false
	if num(x1) and num(x2) and num(x3) and num(y1) and num(y2) and num(y3) and x2 ~= x1 and y2 ~= y1 then
		local a, cc = (x2 - x1) / 200, (y2 - y1) / 200
		local bb, d = x1 - a * wy, y1 - cc * wx
		if math.abs(a * (wy + 100) + bb - x3) < 0.01 and math.abs(cc * (wx - 300) + d - y3) < 0.01 then
			L = { a, bb, cc, d }
		end
	end
	lineal[cont] = L
	return L
end

function Geo.DeYardas(c, wx, wy)
	if not (num(c) and num(wx) and num(wy)) then return nil end
	local cont = instancias()[c]
	local C = N.Cliente
	if not (cont and C and type(C.MundoAMapa) == "function") then return nil end
	local L = recta(c, cont, wx, wy)
	if L then return Geo.DeMapa(cont, L[1] * wy + L[2], L[3] * wx + L[4]) end
	local x, y = C.MundoAMapa(c, wx, wy, cont)
	return Geo.DeMapa(cont, x, y)
end

---------------------------------------------------------------------------
-- Qué hay bajo un punto: continente y zona (o ciudad), como lo dice el juego
-- (C_Map.GetMapInfoAtPosition). 1.5.0, regla propia para las ciudades: el
-- continente contesta «la ciudad» en todo su rectángulo, que se come un buen
-- pedazo de la zona de alrededor; aquí una ciudad solo cuenta dentro del óvalo
-- que cabe en la parte central de su rectángulo (RADIO_CIUDAD), y fuera de él
-- manda la zona que la rodea (la que contiene su centro).
---------------------------------------------------------------------------

local RADIO_CIUDAD = 0.45 -- del centro a la orilla del rectángulo = 1
local rodea = {}          -- ciudad -> zona que la rodea | false

local function infoEn(mapa, x, y)
	local ok, info = llamar(api("GetMapInfoAtPosition"), mapa, x, y)
	if ok and type(info) == "table" and num(info.mapID) and info.mapID ~= mapa then return info end
	return nil
end

local function zonaQueRodea(ciudad, cont)
	local z = rodea[ciudad]
	if z ~= nil then return z or nil end
	z = false
	local l, r, t, b = Geo.Rect(ciudad)
	if l then
		local cu, cv = (l + r) / 2, (t + b) / 2
		local mejor
		for _, zona in ipairs(Geo.Zonas(cont)) do
			if not zona.ciudad then
				local zl, zr, zt, zb = Geo.Rect(zona.id)
				-- La más chica que contiene el centro (la más precisa).
				if zl and cu >= zl and cu <= zr and cv >= zt and cv <= zb then
					local area = (zr - zl) * (zb - zt)
					if not mejor or area < mejor then mejor, z = area, zona.id end
				end
			end
		end
	end
	rodea[ciudad] = z
	return z or nil
end

-- ¿El punto (u, v del mundo) cae en el óvalo de la ciudad?
local function enLaCiudad(ciudad, u, v)
	local l, r, t, b = Geo.Rect(ciudad)
	if not l then return true end
	local dx = (u - (l + r) / 2) / ((r - l) / 2)
	local dy = (v - (t + b) / 2) / ((b - t) / 2)
	return dx * dx + dy * dy <= RADIO_CIUDAD * RADIO_CIUDAD
end

-- 1.5.0 (mapa, paridad): si el juego no contesta qué hay en un punto (un mapa que no
-- responde, el banco fiel), la rejilla que Alfa midió con /alfa mapas y viaja en el
-- paquete (RejillaDatos.lua, de tools/territorios.py): qué zona hay en cada casilla de
-- cada continente. -> continente, zona | continente | nil
local filasLeidas = {} -- rejilla -> j -> { fin, zona, fin, zona, ... } (cada fila se lee una vez)
local function enRejilla(g, x, y)
	local lado = g.lado or 400
	local j = min(lado - 1, math.floor(y * lado))
	local porFila = filasLeidas[g]
	if not porFila then porFila = {} filasLeidas[g] = porFila end
	local f = porFila[j]
	if not f then
		f = {}
		local cuenta = 0
		for z, n in string.gmatch(g[j + 1] or "", "(%d+)%*(%d+)") do
			cuenta = cuenta + tonumber(n)
			f[#f + 1] = cuenta
			f[#f + 1] = tonumber(z)
		end
		porFila[j] = f
	end
	local i = min(lado - 1, math.floor(x * lado))
	for k = 1, #f, 2 do
		if i < f[k] then return f[k + 1] end
	end
	return 0
end
local function deRejilla(u, v, cont)
	local R = M.REJILLA
	if type(R) ~= "table" then return nil end
	for c, g in pairs(R) do
		if not cont or cont == c then
			local l, r, t, b = Geo.Rect(c)
			if l and u >= l and u < r and v >= t and v < b then
				local z = enRejilla(g, (u - l) / (r - l), (v - t) / (b - t))
				return c, (num(z) and z > 0) and z or nil
			end
		end
	end
	return nil
end

-- -> continente, zona (o ciudad) | nil
function Geo.Cadena(u, v)
	if not (num(u) and num(v)) then return nil end
	local c = infoEn(MUNDO, u, v)
	local cont, zona
	if c and c.mapType == CONTINENTE then
		cont = c.mapID
	else
		cont, zona = deRejilla(u, v)
		if not cont then return nil end
	end
	local l, r, t, b = Geo.Rect(cont)
	if not l then return cont end
	local z = not zona and infoEn(cont, (u - l) / (r - l), (v - t) / (b - t))
	if z and z.mapType == ZONA then
		zona = z.mapID
	elseif not zona then
		local _, deR = deRejilla(u, v, cont)
		zona = deR
	end
	if not zona then return cont end
	if esCiudad(zona) and not enLaCiudad(zona, u, v) then
		local alrededor = zonaQueRodea(zona, cont)
		if alrededor then return cont, alrededor end
	end
	return cont, zona
end

---------------------------------------------------------------------------
-- Niveles de zona (1.4.9): los de los datos de Alfa (Niveles.lua); mientras se
-- calculan, los del juego (1.5.0: ya sin tabla del motor).
---------------------------------------------------------------------------

function Geo.Niveles(zona)
	local Nv = M.Niveles
	if not Nv then return nil end
	local lo, hi = Nv.De(zona)
	if num(lo) and num(hi) then return lo, hi end
	return nil
end

function Geo.NivelJugador()
	local C = N.Cliente
	local info = C and type(C.Jugador) == "function" and C.Jugador()
	return type(info) == "table" and num(info.level) or nil
end

-- 1.4.9: el color de un rango visto desde tu nivel (los de siempre): rojo muy
-- por debajo, ámbar un poco, dorado dentro, verde un poco por encima y apagado
-- cuando ya no da nada.
function Geo.ColorNiveles(lo, hi, nivel)
	if not (num(lo) and num(hi) and num(nivel)) then return "textDim" end
	if nivel < lo - 2 then return "danger" end
	if nivel < lo then return "warning" end
	if nivel <= hi then return "quest" end
	if nivel <= hi + 5 then return "success" end
	return "textMuted"
end

-- "12–20" con el color para tu nivel.
function Geo.TextoNiveles(lo, hi)
	if not (num(lo) and num(hi)) then return nil end
	local texto = lo == hi and tostring(lo) or (lo .. "–" .. hi)
	return texto, Geo.ColorNiveles(lo, hi, Geo.NivelJugador())
end

-- 1.4.9: tu facción para los datos de viaje: 1 Alianza, 2 Horda, 0 otra; y si
-- una máscara de facción (3 = las dos) te deja usar algo.
function Geo.Faccion()
	local C = N.Cliente
	local info = C and type(C.Jugador) == "function" and C.Jugador()
	local f = type(info) == "table" and info.faction or nil
	return f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

function Geo.Permitido(mascara, faccion)
	return mascara == 3 or (faccion ~= 0 and mascara == faccion)
end

---------------------------------------------------------------------------
-- Dónde estás: el jugador y su grupo, en el mapa continuo
---------------------------------------------------------------------------

-- 1.5.6 (R8): tu posición, una sola vez por cuadro para todo Alfa (N.MiPosicion y
-- N.MiPosicionMundo, Alfa_Nucleo/Posicion.lua: la primera pregunta de cada cuadro va al
-- juego y las demás leen lo guardado, sin tablas nuevas). Sin ellas, el cliente.
--   Geo.MiMapa() -> mapa, x, y (0-100) | nil     Geo.MiMundo() -> c, wx, wy | nil
function Geo.MiMapa()
	if N.MiPosicion then return N.MiPosicion() end
	local C = N.Cliente
	if C and type(C.PosicionEnMapa) == "function" then return C.PosicionEnMapa() end
	return nil
end
function Geo.MiMundo()
	if N.MiPosicionMundo then return N.MiPosicionMundo() end
	local C = N.Cliente
	if C and type(C.PosicionJugador) == "function" then return C.PosicionJugador() end
	return nil
end
M.MiMundo = Geo.MiMundo

-- -> u, v, mapa, x, y (porcentaje) | nil
function Geo.Jugador()
	local C = N.Cliente
	if not (C and type(C.PosicionEnMapa) == "function") then return nil end
	local mapa, x, y = Geo.MiMapa()
	if not (num(mapa) and num(x) and num(y)) then return nil end
	local u, v = Geo.DeMapa(mapa, x, y)
	if not u then
		-- Una cueva o un mapa pequeño fuera de 947: por la zona que lo contiene.
		local zona = type(C.ZonaUnidad) == "function" and C.ZonaUnidad("player")
		if num(zona) and zona ~= mapa and type(C.MapaAMundo) == "function" then
			local c, wx, wy = C.MapaAMundo(mapa, x, y)
			u, v = Geo.DeYardas(c, wx, wy)
		end
	end
	if not u then return nil end
	return u, v, mapa, x, y
end

function Geo.Unidad(unidad)
	local C = N.Cliente
	if not (C and type(C.PosicionUnidad) == "function") then return nil end
	local mapa, x, y = C.PosicionUnidad(unidad)
	if not (num(mapa) and num(x) and num(y)) then return nil end
	return Geo.DeMapa(mapa, x, y)
end

function Geo.Orientacion()
	local C = N.Cliente
	local f = C and type(C.Orientacion) == "function" and C.Orientacion()
	if type(f) ~= "number" or (C.Secreto and C.Secreto(f)) then return nil end
	return f
end

-- Un pin (N.Pines): map/x/y (f = "e" en el marco Era) o c/wx/wy.
function Geo.DePin(p)
	if type(p) ~= "table" then return nil end
	if num(p.c) and num(p.wx) and num(p.wy) then return Geo.DeYardas(p.c, p.wx, p.wy) end
	if not (num(p.map) and num(p.x) and num(p.y)) then return nil end
	if p.f == "e" then
		local C = N.Cliente
		if C and type(C.MapaAMundo) == "function" then
			local c, wx, wy = C.MapaAMundo(p.map, p.x, p.y, "e")
			return Geo.DeYardas(c, wx, wy)
		end
		return nil
	end
	return Geo.DeMapa(p.map, p.x, p.y)
end

-- Encaja un rectángulo de mundo entre 0..1 (para centrar la vista).
function Geo.Encajar(u, v)
	return max(0, min(1, u)), max(0, min(1, v))
end
