-- Alfa - Rutas: «Hacer oro» (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dónde te conviene cazar para hacer oro, según dónde estás, tu nivel y tu bando. La lista de lugares
-- viene hecha en los datos de Alfa («caza», tools/datos.py, de VMaNGOS y CMaNGOS): grupos de enemigos
-- normales (nada de élites ni de pueblos) y lo que dejan en una hora, vendido a un comerciante. Aquí
-- solo se elige: enemigos de tu nivel (de 6 menos a 2 más), nunca en tierra del otro bando, y el que
-- más te deja en un rato contando ir y volver (N.Viaje: vuelos, barcos y a pie); por eso gana lo que
-- está cerca. Es un cálculo, no una promesa: así se dice.
--
--   Oro.Lista() -> { { c, wx, wy, zona, desde, hasta, porHora, lado, pnj = { id, ... } }, ... }
--   Oro.Mejor(punto, ceder) -> lugar | nil
--       punto = { map, x, y } (de fábrica, donde estás); ceder: el de la tarea (Tareas.lua), porque
--       mide varios viajes. lugar = { map, x, y, c, wx, wy, zona, porHora (cobre), segundos, pnj }
--   Oro.Conocidos(lugar, cuantos) -> "Pantera joven y Tigre joven" (los que el juego ya conoce) | nil
--   Oro.Nombre(lugar, cuantos) -> lo mismo, o "Enemigos de Tierras Altas de Arathi"
--   Oro.Cifra(cobre) -> "unas 4 de oro por hora"

local ADDON, M = ...
local L, N = M.L, M.N
local O = {}
M.Oro = O

local type, ipairs, tonumber, tostring, rawget, pcall = type, ipairs, tonumber, tostring, rawget, pcall
local floor, max, min, format = math.floor, math.max, math.min, string.format

O.ABAJO, O.ARRIBA = 6, 2 -- niveles: de 6 menos que tú a 2 más
local MEDIR = 6 -- a cuántos de los mejores se les mide el viaje de verdad
local RATO = 2700 -- segundos: un rato de caza (45 min)
local MAS_ALTO = 0.12 -- por cada nivel que te saquen, tardas más en cada uno

local function AD() return rawget(_G, "AlfaDatos") end
local function nada() end

---------------------------------------------------------------------------
-- Los lugares
---------------------------------------------------------------------------

local lista
function O.Lista()
	if lista then return lista end
	local D = AD()
	if not (D and D.Recorrer and D.Cargar and D.Cargar()) then return nil end
	local l = {}
	D.Recorrer("caza", function(_, bloque, desde, hasta)
		local f, i = {}, 0
		for campo in (bloque:sub(desde, hasta - 1) .. ";"):gmatch("([^;]*);") do
			i = i + 1
			f[i] = campo
		end
		local e = { c = tonumber(f[1]), wx = tonumber(f[2]), wy = tonumber(f[3]), zona = tonumber(f[4]), desde = tonumber(f[5]),
			hasta = tonumber(f[6]), porHora = tonumber(f[7]), lado = (f[8] == "1" and "A") or (f[8] == "2" and "H") or nil,
			pnj = {} }
		for id in (f[10] or ""):gmatch("%d+") do e.pnj[#e.pnj + 1] = tonumber(id) end
		if e.c and e.wx and e.wy and e.zona and e.desde and e.hasta and e.porHora then l[#l + 1] = e end
	end)
	lista = l
	return l
end

local function miLado()
	local f = UnitFactionGroup and N.Leer(UnitFactionGroup("player"))
	return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

-- ¿Es para ti? Tu nivel, tu bando y nunca en tierra del otro.
function O.Vale(e, nivel, lado)
	if e.desde < nivel - O.ABAJO or e.hasta > nivel + O.ARRIBA then return false end
	if e.lado and lado and e.lado ~= lado then return false end
	local D = AD()
	local dueno = D and D.BandoZona and D.BandoZona(e.zona)
	return not (dueno and lado and dueno ~= lado)
end

-- Cuánto te conviene: lo que deja, menos lo que cuesta ir y volver y lo que te saquen de nivel.
local function valor(e, seg, nivel)
	local arriba = max(0, (e.desde + e.hasta) / 2 - nivel + 1)
	return e.porHora * (1 - MAS_ALTO * arriba) * max(0.02, 1 - 2 * seg / RATO)
end

function O.Mejor(punto, ceder)
	ceder = ceder or nada
	local l = O.Lista()
	punto = punto or M.Aqui()
	local Cl = N.Cliente
	if not (l and punto and Cl and Cl.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cl.MapaAMundo, punto.map, punto.x, punto.y, punto.f)
	if not (ok and c and type(wx) == "number" and type(wy) == "number") then return nil end
	local nivel, lado = M.Indice.Jugador().level, miLado()
	-- Los de tu continente; si ahí no hay ninguno para ti, los del otro (el viaje dice cuál).
	local aqui, lejos = {}, {}
	for _, e in ipairs(l) do
		if O.Vale(e, nivel, lado) then
			if e.c == c then
				local yd = ((e.wx - wx) ^ 2 + (e.wy - wy) ^ 2) ^ 0.5
				local seg = M.SegundosRecta(yd) or 0
				aqui[#aqui + 1] = { e = e, seg = seg, v = valor(e, seg, nivel) }
			else
				lejos[#lejos + 1] = { e = e, seg = RATO, v = valor(e, 0, nivel) }
			end
		end
	end
	local cand = #aqui > 0 and aqui or lejos
	if #cand == 0 then return nil end
	table.sort(cand, function(a, b) return a.v > b.v end)
	local D, V = AD(), N.Viaje
	local mejor
	for i = 1, min(MEDIR, #cand) do
		local x = cand[i]
		local e = x.e
		local map, mx, my = D.EnMapa(e.c, e.wx, e.wy, nil, e.zona)
		if map then
			local seg = x.seg
			if V and type(V.Estimar) == "function" then
				local okE, s = pcall(V.Estimar, punto, { map = map, x = mx, y = my })
				if okE and type(s) == "number" then seg = s end
			end
			local v = valor(e, seg, nivel)
			if not mejor or v > mejor.v then
				mejor = { v = v, map = map, x = mx, y = my, c = e.c, wx = e.wx, wy = e.wy, zona = e.zona, porHora = e.porHora,
					segundos = seg, pnj = e.pnj, desde = e.desde, hasta = e.hasta }
			end
			ceder()
		end
	end
	return mejor
end

---------------------------------------------------------------------------
-- Con palabras
---------------------------------------------------------------------------

-- Los que el juego ya conoce (los demás se le piden).
function O.Conocidos(lugar, cuantos)
	local D = AD()
	local out = {}
	for _, id in ipairs(lugar.pnj or {}) do
		if #out < (cuantos or 2) and D and D.Nombre then
			local ok, n = pcall(D.Nombre, "pnj", id)
			if ok and type(n) == "string" and n ~= "" then out[#out + 1] = n
			elseif D.PedirNombre then pcall(D.PedirNombre, "pnj", id) end
		end
	end
	if #out < 2 then return out[1] end
	return format(L["%s y %s"], out[1], out[2])
end

function O.Nombre(lugar, cuantos) return O.Conocidos(lugar, cuantos) or format(L["Enemigos de %s"], M.Zona(lugar.map)) end

-- Redondo a propósito: es un cálculo.
function O.Cifra(cobre)
	cobre = M.num(cobre, 0)
	if cobre >= 15000 then return format(L["unas %d de oro por hora"], floor(cobre / 10000 + 0.5)) end
	if cobre >= 9500 then return L["cerca de 1 de oro por hora"] end
	return format(L["unas %d de plata por hora"], max(5, floor(cobre / 500 + 0.5) * 5))
end
