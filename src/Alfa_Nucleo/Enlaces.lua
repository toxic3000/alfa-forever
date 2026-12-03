-- Alfa - Núcleo: leer los enlaces del juego, los de siempre y los de Forever (1.5.7).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Un enlace de objeto en el chat («Recibes botín: [Hacha]») llega de dos formas:
--   |cff1eff00|Hitem:5191::::::::20:1491|h[Hacha]|h|r     el color en hexadecimal (el de siempre)
--   |cnIQ2:|Hitem:5191::::::::20:1491|h[Hacha]|h|r        Forever: el color por su nombre (IQ<n>: la calidad)
-- Cada módulo que buscaba «|c%x+|Hitem:» a mano no veía los de Forever (la tarjeta del final de
-- una mazmorra contaba 1 de 15 objetos; el botín del grupo guardaba grises). Aquí hay un solo lector:
--   N.Enlace(texto[, tipo]) -> link, id, calidad | nil    el primero de ese tipo (de fábrica "item"),
--                                                           entero: del color al |r
--   N.IdDeEnlace(texto[, tipo]) -> id, link, calidad | nil
--   N.CalidadDeEnlace(link) -> 0..8 | nil                  de IQ<n>, del color o de C_Item
--   N.EnlacesDe(texto[, tipo]) -> { { link, id, calidad }, ... }
--   N.CambiarEnlaces(texto, fn(link, id)[, tipo]) -> texto  (como gsub: lo que fn devuelva, o el enlace)
-- Un texto secreto no se lee (da nil o lo deja igual). Nada se le pregunta al servidor: la calidad
-- de C_Item solo si el juego ya la tiene.

local ADDON, N = ...

local type, tonumber, pcall, find, sub, match, lower = type, tonumber, pcall, string.find, string.sub, string.match, string.lower

-- La calidad por el color hexadecimal (sin el alfa).
local POR_COLOR = { ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5, e6cc80 = 6, ["00ccff"] = 7 }
N.CALIDAD_POR_COLOR = POR_COLOR

local function secreto(v)
	if v == nil then return false end
	if N.Secreto then return N.Secreto(v) and true or false end
	return false
end

-- -> inicio, fin, id, datos (el texto entre «|Hitem:» y «|h») | nil
local function buscar(texto, tipo, desde)
	local s, e, datos = find(texto, "|H" .. tipo .. ":([^|]*)|h", desde or 1)
	if not s then return nil end
	-- El texto que se ve y su «|h» de cierre; luego el «|r» si lo trae.
	local _, e2 = find(texto, "^.-|h", e + 1)
	local fin = e2 or e
	if sub(texto, fin + 1, fin + 2) == "|r" then fin = fin + 2 end
	-- El color justo antes: «|cAARRGGBB» o «|cn<nombre>:».
	local antes = sub(texto, 1, s - 1)
	local ini = match(antes, "()|c%x%x%x%x%x%x%x%x$") or match(antes, "()|cn[%w_]+:$") or s
	return ini, fin, tonumber(match(datos, "^(%-?%d+)")), datos
end

local function calidadDeC_Item(id)
	local CI = rawget(_G, "C_Item")
	if not (id and type(CI) == "table" and type(CI.GetItemQualityByID) == "function") then return nil end
	local ok, q = pcall(CI.GetItemQualityByID, id)
	if not ok or secreto(q) then return nil end
	return tonumber(q)
end

function N.CalidadDeEnlace(link)
	if type(link) ~= "string" or secreto(link) then return nil end
	local iq = match(link, "|cnIQ(%d+):")
	if iq then return tonumber(iq) end
	local hex = match(link, "|c%x%x(%x%x%x%x%x%x)")
	if hex and POR_COLOR[lower(hex)] then return POR_COLOR[lower(hex)] end
	return calidadDeC_Item(tonumber(match(link, "|Hitem:(%-?%d+)")))
end

function N.Enlace(texto, tipo)
	if type(texto) ~= "string" or secreto(texto) then return nil end
	tipo = type(tipo) == "string" and tipo or "item"
	local ini, fin, id = buscar(texto, tipo, 1)
	if not ini then return nil end
	local link = sub(texto, ini, fin)
	return link, id, tipo == "item" and N.CalidadDeEnlace(link) or nil
end

function N.IdDeEnlace(texto, tipo)
	local link, id, q = N.Enlace(texto, tipo)
	if not link then return nil end
	return id, link, q
end

function N.EnlacesDe(texto, tipo)
	local out = {}
	if type(texto) ~= "string" or secreto(texto) then return out end
	tipo = type(tipo) == "string" and tipo or "item"
	local p = 1
	for _ = 1, 50 do
		local ini, fin, id = buscar(texto, tipo, p)
		if not ini then break end
		local link = sub(texto, ini, fin)
		out[#out + 1] = { link = link, id = id, calidad = tipo == "item" and N.CalidadDeEnlace(link) or nil }
		p = fin + 1
	end
	return out
end

function N.CambiarEnlaces(texto, fn, tipo)
	if type(texto) ~= "string" or secreto(texto) or type(fn) ~= "function" then return texto end
	tipo = type(tipo) == "string" and tipo or "item"
	local partes, p = {}, 1
	for _ = 1, 50 do
		local ini, fin, id = buscar(texto, tipo, p)
		if not ini then break end
		local link = sub(texto, ini, fin)
		partes[#partes + 1] = sub(texto, p, ini - 1)
		local ok, r = pcall(fn, link, id)
		partes[#partes + 1] = (ok and type(r) == "string") and r or link
		p = fin + 1
	end
	partes[#partes + 1] = sub(texto, p)
	return table.concat(partes)
end
