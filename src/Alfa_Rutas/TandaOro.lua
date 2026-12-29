-- Alfa - Rutas: el oro de tu tanda (1.9.8, punto 7). toxic3000 / La Jauría. GPL-3.0.
--
-- Junta para la montura con las mismas misiones con las que subes. La tanda (Tanda.lua) dice lo que pagan sus misiones y,
-- aparte, lo que sacarías con el comerciante por la recompensa que no usarías. Si la montura es tu plan activo y te falta
-- oro, entre misiones parecidas va primero la que más paga; nunca a cambio de subir más lento.
--
-- Lo que se sabe y lo que no:
--   * lo que paga cada misión sale de los datos de Alfa (M.BD.Mision, money). Una que no lo trae no suma ni se inventa: la
--     frase dice «por lo menos». (I.Oro calcula una cifra para esas: sirve para ordenar, no para decirla.)
--   * la recompensa: solo piezas de equipo y bolsas que ya se juzgaron y no te sirven (Pt.Sirve). Si entre las de elegir una
--     te sirve, es la que tomarías y ninguna se vende; si ninguna, la que más paga el comerciante. Una poción, una receta o
--     algo que no se pudo juzgar no se cuenta.
--
--   To.Paga(q) -> cobre | nil                       lo que paga (q: el registro de M.BD.Mision o el del índice)
--   To.De(partes[, ceder]) -> { paga, sabidas, faltan, vende }        el de la tanda
--   To.Texto(oro) -> texto | nil        To.Corto(oro) -> solo lo que pagan (la tarjeta de «Para ti»: ahí caben tres renglones)
--   To.Junta() -> bool                              la montura es tu plan activo y te falta oro
--   To.Desempatar(lista) -> bool                    pone la que más paga por minuto primero entre las que dan casi la misma
--       experiencia por minuto (To.EMPATE); true si cambió el orden. lista = { { c = candidata, peso, malo, vecina }, ... }
--   To.Elegir(normal, conOro) -> una de las dos     la del oro solo si paga más por hora y da casi la misma experiencia

local ADDON, M = ...
local L, N = M.L, M.N
local I, Pt = M.Indice, M.ParaTi
local To = {}
M.TandaOro = To

local ipairs, type, tonumber, rawget, format, floor, max = ipairs, type, tonumber, rawget, string.format, math.floor, math.max

To.EMPATE = 0.08 -- hasta esto menos de experiencia por minuto es un empate

function To.Paga(q)
	local d = type(q) == "table" and tonumber(q.money) or nil
	return d and d > 0 and d or nil
end

local function venta(id)
	local v = I.Venta(id, false)
	if v > 0 then return v end
	local D = rawget(_G, "AlfaDatos") -- (el juego aún no lo trae: el precio del catálogo)
	local r = D and D.ObjetosListos and D.ObjetosListos() and D.Objeto(id)
	return r and tonumber(r.venta) or 0
end

-- Lo que darían por lo que no usarías de esa misión (cobre).
local function sobra(q)
	local suma, mejor = 0, 0
	for _, id in ipairs(q.rewards or {}) do
		if Pt.Sirve(id) == false then suma = suma + venta(id) end
	end
	for _, id in ipairs(q.choices or {}) do
		if Pt.Sirve(id) ~= false then return suma end
		mejor = max(mejor, venta(id))
	end
	return suma + mejor
end

function To.De(partes, ceder)
	local r = { paga = 0, sabidas = 0, faltan = 0, vende = 0 }
	for _, pm in ipairs(partes) do
		local q = pm.q and M.BD.Mision(pm.q.id)
		local d = To.Paga(q)
		if d then r.paga, r.sabidas = r.paga + d, r.sabidas + 1 else r.faltan = r.faltan + 1 end
		if q then r.vende = r.vende + sobra(q) end
		if ceder then ceder() end
	end
	return r
end

local function unos(c) return N.Dinero(c >= 100 and floor(c / 100 + 0.5) * 100 or c, true) end

function To.Corto(oro)
	if type(oro) ~= "table" or oro.paga <= 0 then return nil end
	return format(oro.faltan > 0 and L["Pagan por lo menos %s."] or L["Pagan unos %s."], unos(oro.paga))
end

function To.Texto(oro)
	if type(oro) ~= "table" then return nil end
	local t = To.Corto(oro)
	if oro.vende >= 100 then
		local v = format(L["Lo que no usarías de sus recompensas vale unos %s con el comerciante."], unos(oro.vende))
		t = t and t .. " " .. v or v
	end
	if t and oro.elegida then t = t .. " " .. L["Entre misiones parecidas escogí las que más pagan, para tu montura."] end
	return t
end

function To.Junta()
	local Pl = M.Planes
	local pl = Pl and Pl.Activo and Pl.Activo()
	if not (pl and pl.plantilla == "montura") then return false end
	local r = Pl.Listo40()
	return r ~= nil and r.falta > 0
end

local function porMinuto(x)
	return (To.Paga(x.c.e) or 0) / max(60, (x.c.seg or 0) + (x.c.esf or 60))
end

function To.Desempatar(lista)
	local cambio, i = false, 1
	while i <= #lista do
		local a, j = lista[i], i
		-- (solo dentro del mismo grupo: donde ya caíste sigue al final, y las de al lado van aparte)
		while lista[j + 1] and lista[j + 1].malo == a.malo and lista[j + 1].vecina == a.vecina and lista[j + 1].peso <= lista[j].peso
			and lista[j + 1].peso >= a.peso * (1 - To.EMPATE) do j = j + 1 end
		-- (por inserción: son pocas y las que pagan igual se quedan como estaban)
		for k = i + 1, j do
			local x, p, n = lista[k], porMinuto(lista[k]), k
			while n > i and porMinuto(lista[n - 1]) < p do lista[n], n = lista[n - 1], n - 1 end
			if n ~= k then lista[n], cambio = x, true end
		end
		i = j + 1
	end
	return cambio
end

function To.Elegir(a, b)
	if not (b and b.pasos and a.seg > 0 and b.seg > 0) then return a end
	local minimo = 1 - To.EMPATE
	if b.xp / b.seg < a.xp / a.seg * minimo or a.tanda.rato and b.xp < a.xp * minimo then return a end
	-- (con un rato dicho cuenta el total: una más corta que paga lo mismo no gana nada)
	if b.pagan.paga / b.seg <= a.pagan.paga / a.seg or a.tanda.rato and b.pagan.paga <= a.pagan.paga then return a end
	b.pagan.elegida = true
	return b
end
