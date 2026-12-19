-- Alfa - Recolección: juntar en el camino (1.8.3, mejora 18). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 18/12: menos de 1 de oro por hora en 7 de 10 días de misiones. Recolección arma su propia ruta, aparte de la
-- guía; pero mientras caminas a tu paso pasas junto a hierbas y vetas que tu oficio ya abre y no las tomas.
-- Aquí, si tienes un oficio de recolección (Minería o Herboristería, leído del juego: sin oficio no sale nada), los
-- puntos que quedan a 1 minuto o menos de tu camino salen como una parada opcional en el recuadro («+1 min: Hierro»);
-- un clic la suma (la flecha va al punto y, al llegar o tras unos minutos, vuelve sola a tu guía). Nada se suma solo.
--
-- Cómo mide lo que «queda en el camino»: tu camino es la recta de donde estás al destino de la flecha. En 5 puntos de
-- esa recta busca el punto de tu oficio más cercano (los mismos puntos del mapa de Recolección: Ll.Cercano) y mide
-- cuánto alarga el camino pasar por él: (de ti a él) + (de él al destino) - (de ti al destino). Esas yardas, a tu
-- velocidad de ahora (Ll.Segundos, la cuenta única de N.Viaje), son los minutos de más. Hasta Ec.MAX segundos.
--
--   Ec.Oferta() -> nil | { clave, icono, texto, si, alSi, alNo, seg, item, nombre }   (lo lee el recuadro: Rastreador.lua)
--   Ec.Sumar(o)    la flecha va al punto           Ec.Soltar()    vuelve a tu guía
--   Ec.Activa() -> la parada de ahora | nil        Ec.Olvidar()   (el banco)

local _, M = ...
local N = AlfaNucleo
local R, Ll = M.R, M.Llevar
local L = N.Textos(M.EN)

local type, ipairs, pairs, floor, max, min, sqrt, format = type, ipairs, pairs, math.floor, math.max, math.min, math.sqrt, string.format

local Ec = {}
M.EnElCamino = Ec

Ec.MAX = 60          -- segundos de camino de más: hasta aquí se ofrece
Ec.MIN_RECTA = 150   -- yardas: más cerca que esto del destino no vale la pena ofrecer nada
Ec.MAX_ALCANCE = 400 -- yardas: un punto más lejos que esto de la recta no se mira
Ec.REVISA = 12       -- segundos entre una cuenta y otra (se queda en memoria)
Ec.LLEGAR = 25       -- yardas: así de cerca del punto, ya llegaste
Ec.CADUCA = 240      -- segundos: sumada y sin llegar, la flecha vuelve a tu guía
Ec.CALLADA = 600     -- segundos: «No» calla ese punto un rato
Ec.TIPOS = { "mineria", "hierbas" }

local function ahora() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local memo = { t = -1e9 }   -- lo último que salió
local callada = {}          -- clave -> hasta cuándo
local activa                -- { clave, nombre, c, wx, wy, desde, token }

-- Lo que puedes juntar con tu habilidad ahora: { { clave, item, nombre } } (tu oficio, leído del juego)
local function loQueJuntas()
	local out = {}
	if not (R and R.Habilidad and Ll and Ll.LoQueJuntas) then return out end
	for _, tipo in ipairs(Ec.TIPOS) do
		local hab = tonumber(R.Habilidad(tipo))
		if hab and hab > 0 then
			for _, x in ipairs(Ll.LoQueJuntas(tipo)) do out[#out + 1] = x end
		end
	end
	return out
end
Ec.LoQueJuntas = loQueJuntas

local function dist(ax, ay, bx, by)
	local dx, dy = ax - bx, ay - by
	return sqrt(dx * dx + dy * dy)
end

local function minutos(seg) return max(1, floor(seg / 60 + 0.5)) end

-- Lo que alarga el camino pasar por el punto (yardas) | nil
local function cuantoAlarga(yo, dest, p)
	local a = dist(yo.x, yo.y, p.x, p.y)
	local b = dist(p.x, p.y, dest.x, dest.y)
	return max(0, a + b - dest.recta)
end

-- El punto de tu oficio que menos alarga tu camino. -> { clave, item, nombre, x, y (0-1), mapa, seg } | nil
function Ec.Mejor(yo, dest, claves)
	local b = R.Limites(yo.mapa)
	if not (b and b.c == yo.c) then return nil end
	local mejor
	for _, x in ipairs(claves) do
		for i = 0, 4 do
			local t = i / 4
			local sx, sy = yo.x + (dest.x - yo.x) * t, yo.y + (dest.y - yo.y) * t
			local d, nx, ny = Ll.Cercano({ x.clave }, yo.mapa, yo.c, sx, sy)
			if d and d <= Ec.MAX_ALCANCE then
				local _, px, py = R.AlMundo(b, nx, ny)
				local alarga = cuantoAlarga(yo, dest, { x = px, y = py })
				if not mejor or alarga < mejor.alarga then
					mejor = { clave = x.clave, item = x.item, nombre = x.nombre, x = nx, y = ny, wx = px, wy = py, mapa = yo.mapa, alarga = alarga }
				end
			end
		end
	end
	if not mejor then return nil end
	local estado = Ll.Montado and Ll.Montado() and "montado" or "pie"
	mejor.seg = Ll.Segundos(mejor.alarga, { recta = true, estado = estado })
	return mejor
end

-- Lo que se ve ahora. -> { clave, icono, texto, si, alSi, alNo, seg, item, nombre } | nil
function Ec.Oferta()
	if activa or enCombate() then return nil end
	local V = N.Viaje
	if not (V and V.MundoDestino and R and Ll) then return nil end
	if N.Cliente and N.Cliente.EnInstancia and N.Cliente.EnInstancia() then return nil end
	if N.Cliente and N.Cliente.EnVuelo and N.Cliente.EnVuelo() then return nil end
	local t = ahora()
	if t - memo.t < Ec.REVISA then
		local o = memo.o
		if o and (callada[o.clave] or 0) > t then return nil end
		return o
	end
	memo.t, memo.o = t, nil
	local claves = loQueJuntas()
	if #claves == 0 then return nil end -- (sin oficio de recolección no sale nada)
	local mapa, _, _, c, wx, wy = R.PosicionJugador()
	local dc, dx, dy = V.MundoDestino()
	if not (mapa and c and wx and dc == c and dx and dy) then return nil end
	local recta = dist(wx, wy, dx, dy)
	if recta < Ec.MIN_RECTA then return nil end
	local m = Ec.Mejor({ mapa = mapa, c = c, x = wx, y = wy }, { x = dx, y = dy, recta = recta }, claves)
	if not m or m.seg > Ec.MAX then return nil end
	local mins = minutos(m.seg)
	local o = { clave = "juntar:" .. m.clave, icono = "ic-recoleccion", seg = m.seg, item = m.item, nombre = m.nombre,
		texto = format(L["+%d min: %s"], mins, m.nombre or "?"), si = L["Sumar"], punto = m }
	o.alSi = function() Ec.Sumar(o) end
	o.alNo = function() callada[o.clave] = ahora() + Ec.CALLADA memo.o = nil end
	memo.o = o
	if (callada[o.clave] or 0) > t then return nil end
	return o
end

function Ec.Activa() return activa end

-- La flecha va al punto; sola vuelve a tu guía al llegar o al pasar Ec.CADUCA.
function Ec.Sumar(o)
	local p = o and o.punto
	local V = N.Viaje
	if not (p and V and V.Destino) then return false end
	local c = R.Limites(p.mapa)
	local ok = V.Destino(p.mapa, p.x * 100, p.y * 100, p.nombre or L["Recolección"], { mundo = c and { c = c.c, wx = p.wx, wy = p.wy } or nil })
	if ok == false then return false end
	activa = { clave = o.clave, nombre = p.nombre, c = c and c.c, wx = p.wx, wy = p.wy, desde = ahora(), destino = V.DestinoActual and V.DestinoActual() or nil }
	memo.o = nil
	if N.Uso and N.Uso.Fuera then N.Intentar("uso.juntar", N.Uso.Fuera, "recoleccion", "en el camino") end
	return true
end

function Ec.Soltar()
	if not activa then return end
	local a = activa
	activa = nil
	local V = N.Viaje
	if V and V.SoltarEste and a.destino then V.SoltarEste(a.destino) end
	memo.t = -1e9
end

-- ¿Llegaste (o se acabó el rato, o la flecha ya va a otra cosa)? Cada pocos segundos mientras hay una parada sumada.
function Ec.Revisar()
	if not activa then return end
	local V = N.Viaje
	local c, x, y
	if N.MiPosicionMundo then c, x, y = N.MiPosicionMundo() end
	local llego = c and c == activa.c and x and y and activa.wx and dist(x, y, activa.wx, activa.wy) <= Ec.LLEGAR
	local otra = V and V.DestinoActual and activa.destino and V.DestinoActual() ~= activa.destino
	if llego or otra or ahora() - activa.desde > Ec.CADUCA then
		if otra then activa = nil memo.t = -1e9 else Ec.Soltar() end
	end
end

function Ec.Olvidar()
	activa, memo.o, memo.t = nil, nil, -1e9
	for k in pairs(callada) do callada[k] = nil end
end

if N.Cada then
	N.Cada("recoleccion.enElCamino", 5, function() N.Intentar("recoleccion.enElCamino", Ec.Revisar) end)
end

AlfaRecoleccion = type(rawget(_G, "AlfaRecoleccion")) == "table" and rawget(_G, "AlfaRecoleccion") or {}
AlfaRecoleccion.EnElCamino = function() return Ec.Oferta() end
