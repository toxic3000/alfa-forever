-- Alfa - Comercio: lo que vale un objeto, una sola cuenta (1.7.0, E1). GPL-3.0.
--
-- Antes había cuatro maneras de decir cuánto vale una cosa: el consejo del
-- cuadro (la subasta aunque el precio fuera de hace semanas), el oro por hora
-- (la subasta solo si el precio era de estos días), la pesca y la recolección
-- (la subasta sin quitar la comisión). El mismo objeto salía con dos cifras
-- en dos pantallas. Ahora todos preguntan aquí:
--
--   M.Valor(id, op) -> v | nil          (AlfaComercio.Valor)
--     op.ligado = true    ligado a ti: la subasta no cuenta
--   v = {
--     id, neto        cobre por unidad que te queda al venderlo (lo mejor)
--     donde           "subasta" | "comerciante" | nil (no se sabe ni se vende)
--     venta           lo que paga el comerciante (0 si no lo compra)
--     subasta         { bruto, neto, fecha, dias, cantidad, fuente, viejo, cuenta } | nil
--     dias            días desde el último precio de la subasta | nil
--     seguro          { dias = días con precio de los últimos 14, aLaVenta = cuántas había }
--     confianza       "alta" | "media" | "baja" | nil (sin precio de subasta)
--     conocido        el juego ya sabe del objeto (su precio de comerciante)
--   }
--
-- La regla, una sola:
--   * La subasta se cuenta con la comisión ya quitada (neto).
--   * Un precio de hace más de «diasViejo» (Ajustes de Comercio, 3 de
--     fábrica) sigue contando, pero se dice que es viejo y la confianza baja.
--   * Un precio de hace más de CADUCA días (14, lo que guarda la historia)
--     ya no cuenta: Alfa no te manda a subastar con un precio así.
--   * La subasta gana al comerciante solo si deja por lo menos M.MARGEN más
--     (10 %): por un poco más no vale el viaje ni la espera.
--   * Muchos a la vez: M.ValorDeN(id, n) da un rango (1.9.4).
--   * Lo de una misión no se vende: vale 0 y no hay dónde.
-- Lo que NO dice: qué se vende. La subasta no da ventas; solo cuántas hay a
-- la venta (aLaVenta). Por eso Alfa nunca dice «se vende rápido».

local _, M = ...
local N = AlfaNucleo

local type, tonumber, floor, max = type, tonumber, math.floor, math.max

local DIA = 86400
M.CADUCA = 14 -- días: después de esto, el precio de la subasta ya no cuenta
M.MARGEN = M.MARGEN or 0.10

local function diasDesde(fecha)
	if type(fecha) ~= "number" then return nil end
	return max(0, (M.Ahora() - fecha) / DIA)
end

-- Cuántos de los últimos 14 días tienen precio: los días vistos que guarda
-- el precio (1.7.0, E4) o, en lo guardado antes, su historia (uno por día).
local function diasVistos(id)
	local r = M.Reino()
	local k = M.DiasVistos and M.DiasVistos(id, r) or 0
	local s = type(r.h) == "table" and r.h[id] or nil
	if type(s) ~= "string" or not M.LeerHistoriaEn then return k end
	local n, dias = M.LeerHistoriaEn(s)
	local desde = M.DiaDe(M.Ahora() - 13 * DIA)
	local h = 0
	for i = 1, n do
		if dias[i] >= desde then h = h + 1 end
	end
	return max(k, h)
end

-- La confianza en el precio de la subasta: alta si es de estos días y se ha
-- visto varios días; baja si es viejo o se vio una sola vez.
local function confianza(sub, vistos)
	if not sub then return nil end
	if sub.viejo or vistos <= 1 then return "baja" end
	if vistos >= 3 then return "alta" end
	return "media"
end

function M.Valor(id, op)
	id = tonumber(id)
	if not id then return nil end
	op = op or {}
	local info = M.InfoObjeto and M.InfoObjeto(id)
	local venta = info and tonumber(info.venta) or 0
	local v = { id = id, venta = venta, neto = 0, conocido = info ~= nil, seguro = { dias = 0, aLaVenta = 0 } }
	if info and info.clase == M.CLASE_MISION then return v end
	local ligado = op.ligado
	if ligado == nil and info then ligado = info.ligado == 1 or info.ligado == 4 end
	if not ligado then
		local bruto, fecha, cantidad, fuente = M.PrecioSubasta(id)
		if bruto then
			local dias = diasDesde(fecha)
			local sub = {
				bruto = bruto, neto = M.NetoSubasta(bruto) or 0, fecha = fecha, dias = dias,
				cantidad = tonumber(cantidad) or 0, fuente = fuente, viejo = M.Viejo(fecha),
			}
			sub.cuenta = dias ~= nil and dias <= M.CADUCA
			v.subasta, v.dias = sub, dias
			v.seguro.dias = diasVistos(id)
			v.seguro.aLaVenta = sub.cantidad
			v.confianza = confianza(sub, v.seguro.dias)
		end
	end
	local sub = v.subasta
	if sub and sub.cuenta and sub.neto > 0 and (venta <= 0 or sub.neto >= venta * (1 + M.MARGEN)) then
		v.neto, v.donde = sub.neto, "subasta"
	elseif venta > 0 then
		v.neto, v.donde = venta, "comerciante"
	end
	return v
end

-- Solo la cifra (cobre por unidad, 0 si no se sabe).
function M.ValorNeto(id, op)
	local v = M.Valor(id, op)
	return v and v.neto or 0
end

-- 1.9.8 (5): la cifra que se puede sumar sin adornarla: la subasta solo con confianza media o más; si no, lo que paga el
-- comerciante. Con ella se estima el oro por hora de lo que recoges.
function M.ValorSeguro(id, op)
	local v = M.Valor(id, op)
	if not v then return 0 end
	if v.donde == "subasta" and v.confianza ~= "alta" and v.confianza ~= "media" then return v.venta end
	return v.neto
end

AlfaComercio = type(AlfaComercio) == "table" and AlfaComercio or {}
AlfaComercio.Valor = M.Valor
AlfaComercio.ValorNeto = M.ValorNeto
AlfaComercio.ValorSeguro = M.ValorSeguro

-- 1.9.4 (4): lo que dejarían n juntos, en un rango prudente (cobre por todos). Arriba: todos a lo de M.Valor. Abajo: al más
-- bajo entre el precio de ahora y el de costumbre (M.Normal), y solo tantos como había a la venta: que se vendan más no
-- consta, así que los demás van a lo que paga el comerciante. -> { bajo, alto, donde, dias (del precio) } | nil
function M.ValorDeN(id, n)
	n = tonumber(n) or 0
	local v = n > 0 and M.Valor(id) or nil
	if not v or not v.donde or v.neto <= 0 then return nil end
	if v.donde == "comerciante" then return { bajo = v.neto * n, alto = v.neto * n, donde = "comerciante" } end
	local s = v.subasta
	local normal = M.Normal and M.Normal(v.id)
	local neto = normal and normal < s.bruto and M.NetoSubasta(normal) or s.neto
	neto = max(neto, v.venta)
	local seguros = math.min(n, max(0, s.cantidad))
	return { bajo = floor(seguros * neto + (n - seguros) * v.venta), alto = floor(n * v.neto), donde = "subasta", dias = v.dias }
end
AlfaComercio.ValorDeN = M.ValorDeN
