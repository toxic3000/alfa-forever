-- Alfa - Comercio: el consejo del montón entero (1.9.8). toxic3000 / La Jauría. GPL-3.0.
--
-- M.Consejo compara por unidad: con que la subasta pagara un 10 % más ya mandaba a subastar, aunque por todo lo que
-- llevas fueran dos de plata. Una de cada tres ventas dejó menos de 5 de plata: clics y cartas de sobra. Aquí se mira el
-- montón: si la subasta no deja por lo menos un mínimo más que el comerciante,
--   * y juntando más (hasta una pila) sí lo deja: «Junta N»;
--   * si ni así, al comerciante (o al siguiente mejor uso: desencantar, una receta);
--   * lo que el comerciante no compra y ni en pila llega, se queda «a la subasta»: no hay otro lugar.
-- El mínimo son 5 de plata a nivel 39 y sube o baja con tu nivel: no lleva ajuste.
-- La cuenta única (M.Valor) no cambia: la usan también el oro por hora y las vueltas de oro.
--
--   M.MinimoSubasta(nivel) -> cobre          (sin nivel: el tuyo)
--   M.ConsejoMonton(c, n) -> c | otro consejo { ..., mejor, valor, motivo, poco = cobre de más que dejaría la subasta por
--       todo, junta = cuántos hay que juntar | nil }        c, de M.Consejo; nunca se cambia el que se da
--   M.TextoPoco(c) -> «En la subasta solo dejaría X más» | nil

local _, M = ...
local N = AlfaNucleo
local L = M.L

local pairs, tonumber, floor, ceil, max, format = pairs, tonumber, math.floor, math.ceil, math.max, string.format

M.MINIMO_SUBASTA, M.MINIMO_NIVEL = 500, 39 -- cobre, y el nivel en que vale eso

function M.MinimoSubasta(nivel)
	nivel = tonumber(nivel) or (UnitLevel and N.LeerNumero(UnitLevel("player"))) or 0
	if nivel <= 0 then nivel = M.MINIMO_NIVEL end
	return max(1, floor(M.MINIMO_SUBASTA * nivel / M.MINIMO_NIVEL + 0.5))
end

function M.ConsejoMonton(c, n)
	n = tonumber(n) or 0
	if not c or c.mejor ~= "subastar" or n <= 0 then return c end
	local venta = c.venta or 0
	local deMas = c.valor - venta -- por unidad, ya sin la comisión
	local minimo = M.MinimoSubasta()
	if deMas <= 0 or deMas * n >= minimo then return c end
	local junta = ceil(minimo / deMas)
	if junta > (c.info.pila or 1) then junta = nil end
	if not junta and venta <= 0 then return c end
	local r = {}
	for k, v in pairs(c) do r[k] = v end
	r.poco, r.junta = floor(deMas * n), junta
	if junta then
		r.mejor, r.valor = "guardar", venta
		r.motivo = format(L["Junta %d: con menos, la subasta deja muy poco."], junta)
	else
		r.mejor, r.valor = "vender", venta
		local piso = venta * (1 + M.MARGEN)
		if c.desencantar and not c.desencantar.incompleto and c.desencantar.valor >= piso then r.mejor, r.valor = "desencantar", c.desencantar.valor end
		if c.receta and c.receta.valor >= piso and c.receta.valor > r.valor then r.mejor, r.valor = "receta", c.receta.valor end
	end
	r.ganancia = venta > 0 and (r.valor - venta) / venta or nil
	return r
end

function M.TextoPoco(c)
	if not (c and c.poco and c.mejor == "vender") then return nil end
	return format(L["En la subasta solo dejaría %s más"], M.Dinero(c.poco))
end

AlfaComercio.ConsejoMonton = M.ConsejoMonton
