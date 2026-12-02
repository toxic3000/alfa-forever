-- Alfa - Rutas: «Comprar lo que falta» en las guías de oficios de Alfa
-- (1.4.0, plan 31; toxic3000 / La Jauría). GPL-3.0.
--
-- En el paso «Tus materiales para 225–300» de una guía de oficio, el
-- rastreador sugiere (con su X, Rs.Sugerencia) comprar en la subasta lo que
-- te falta del tramo y no vende ningún comerciante: un clic lo pone en tu
-- lista de compras de Comercio (AlfaComercio.Lista.AgregarCompras), donde ves
-- cuánto cuesta, y con la subasta abierta Comercio te avisa cuando algo de
-- tu lista sale barato (Buscados.lua). Alfa nunca compra: la compra es tuya.
--   Oc.Faltan(id, indice) -> linea, { { id, n, faltan, precio } }, costo, completo, hasta | nil
--   Oc.Aviso(v, live) -> sugerencia del rastreador | nil ; Oc.Comprar(id, indice) -> ok

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K

local type, ipairs, format, max = type, ipairs, string.format, math.max

local Oc = {}
M.OficiosComprar = Oc

local function Of() return M.OficiosGuia end

function Oc.Faltan(id, indice)
	local Ofi = Of()
	local g = Ofi and Ofi.comprar and Ofi.comprar[id]
	local c = g and g.pasos[indice]
	if not c then return nil end
	local out, costo, completo = {}, 0, true
	for _, x in ipairs(c.lista) do
		local otros = Ofi.Otros(x.id)
		local faltan = max(0, x.n - Ofi.Aqui(x.id) - otros)
		if faltan > 0 then
			local p = Ofi.Precio(x.id)
			out[#out + 1] = { id = x.id, n = x.n, faltan = faltan, precio = p }
			if p then costo = costo + p * faltan else completo = false end
		end
	end
	if #out == 0 then return nil end
	return g.linea, out, costo, completo, c.hasta
end

function Oc.Comprar(id, indice)
	local linea, lista, _, _, hasta = Oc.Faltan(id, indice)
	local C = rawget(_G, "AlfaComercio")
	local Li = type(C) == "table" and C.Lista
	if not (linea and type(Li) == "table" and type(Li.AgregarCompras) == "function") then return false end
	local ok, bien = pcall(Li.AgregarCompras, linea, lista, hasta)
	if ok and bien then
		K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito", pedido = true,
			texto = N.Plural(#lista, L["Puse %d material en tu lista de compras. Con la subasta abierta te aviso si sale barato."],
				L["Puse %d materiales en tu lista de compras. Con la subasta abierta te aviso si salen baratos."]),
			donde = L["Comercio > Tu lista de compras"] })
		return true
	end
	return false
end

-- 1.5.5 (PL14): en la guía de Desuello, «Subir Desuello» de Recolección (su API
-- pública: AlfaRecoleccion.SubirDesuello / PuedesDesuello) elige las criaturas que te
-- dan puntos, de tu facción y cerca de ti, y la flecha te lleva por sus cotos.
-- -> sugerencia del rastreador | nil
Oc.DESUELLO = 393
function Oc.AvisoDesuello(g, i)
	local Ofi = Of()
	if not (g and Ofi and Ofi.LineaDe(g.id) == Oc.DESUELLO) then return nil end
	local paso = g.pasos and g.pasos[i]
	local subir = false
	for _, o in ipairs(type(paso) == "table" and paso.objetivos or {}) do
		if o.tipo == "oficio" and tonumber(o.oficio) == Oc.DESUELLO then subir = true end
	end
	local AR = rawget(_G, "AlfaRecoleccion")
	if not (subir and type(AR) == "table" and type(AR.SubirDesuello) == "function") then return nil end
	if type(AR.PuedesDesuello) == "function" then
		local ok, puede = pcall(AR.PuedesDesuello)
		if ok and puede == false then return nil end
	end
	return { tono = "acento", icono = "ic-recoleccion", clave = "oficios.desuello." .. g.id .. "." .. i, titulo = L["Subir Desuello"],
		texto = L["La flecha te lleva por los cotos con las bestias que te dan puntos, de tu facción y cerca de ti."],
		uno = { L["Llévame"], function() pcall(AR.SubirDesuello) end, L["Llévame"] } }
end

-- 1.5.5 (H3, PL21): en la guía de Cocina, el paso que pide un pez que tu Pesca aún no
-- alcanza (OficiosCrear lo anota al armarla: Of.pidePesca) ofrece la guía de Pesca de Alfa.
-- -> sugerencia del rastreador | nil
Oc.PESCA = 356
function Oc.AvisoPesca(g, i)
	local Ofi = Of()
	local p = g and Ofi and Ofi.pidePesca and Ofi.pidePesca[g.id]
	p = p and p[i]
	if not (p and Ofi.Tiene and Ofi.Tiene(Oc.PESCA)) or Ofi.LineaDe(g.id) == Oc.PESCA then return nil end
	local mi = (Ofi.Habilidad(Oc.PESCA)) or 0
	if mi >= (p.pide or 1) then return nil end
	local nombre = M.NombreObjeto and M.NombreObjeto(p.item)
	if type(nombre) ~= "string" or nombre == "" then nombre = L["Este pez"] end
	local texto = mi > 0 and format(L["%s pide Pesca %d y tienes %d: la guía de Pesca te dice en qué agua subirla."], nombre, p.pide, mi)
		or format(L["%s pide Pesca %d y aún no la tienes: la guía de Pesca te dice dónde aprenderla y subirla."], nombre, p.pide)
	return { tono = "acento", icono = "ic-pesca", clave = "oficios.pesca." .. g.id .. "." .. i, titulo = L["Abrir la guía de Pesca"], texto = texto,
		uno = { L["Abrir la guía de Pesca"], function() Ofi.Abrir(Oc.PESCA) end, L["Abrir"] } }
end

function Oc.Aviso(v, live)
	if not (v and live and v.index == live) then return nil end
	local g = M.Guia.Actual()
	if not (g and Of() and Of().LineaDe(g.id)) then return nil end
	local id, i = g.id, v.index
	local desuello = Oc.AvisoDesuello(g, i)
	if desuello then return desuello end
	local pesca = Oc.AvisoPesca(g, i)
	if pesca then return pesca end
	local linea, lista, costo, completo = Oc.Faltan(id, i)
	if not linea then return nil end
	local texto = N.Plural(#lista, L["%d material de este tramo no lo vende ningún comerciante: búscalo en la subasta."],
		L["%d materiales de este tramo no los vende ningún comerciante: búscalos en la subasta."])
	if costo > 0 then
		texto = texto .. " " .. format(completo and L["Comprar lo que falta cuesta unos %s."] or L["Comprar lo que falta cuesta más de %s (faltan precios)."],
			N.DineroTexto(costo, true))
	end
	return { tono = "acento", icono = "ic-oro", clave = "oficios.comprar." .. id .. "." .. i, titulo = L["Comprar lo que falta"], texto = texto,
		uno = { L["Comprar lo que falta"], function() Oc.Comprar(id, i) end, L["A mi lista"] } }
end
