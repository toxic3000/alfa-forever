-- Alfa - Comercio: la receta que buscas, en la subasta o con un comerciante (1.4.3, plan 55). toxic3000 / La Jauría. GPL-3.0.
--
-- Hay recetas que se buscan por semanas (un patrón raro, una receta de
-- existencias limitadas). Las anotas una vez («/alfa comercio receta
-- <enlace o nombre>», o desde la página) y Alfa avisa:
--   * en la subasta, cuando aparece en tus búsquedas o en el escaneo de Alfa:
--     «¡La receta que buscas está en la subasta! Patrón: capa roja a 1o 20p»;
--   * con un comerciante que la vende: «Este comerciante vende la receta que
--     buscas» con su precio y cuántas le quedan.
-- Un aviso por receta en cada visita. Cuando la tienes en tus bolsas, sale
-- sola de la lista. Nunca compra: la compra es tuya.
-- Por personaje: N.DatosPersonaje("comercio").recetasBuscadas = { [itemID] = cuándo }
-- Ajuste comercio.recetasAviso (sí).
--
--   Rb.Poner(id) / Rb.Quitar(id) / Rb.Lista() -> { { id, nombre, t } }
--   Rb.EnComerciante() -> hallazgos      Rb.Comando(arg)

local _, M = ...
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local L = M.L

local type, pairs, ipairs, pcall, tonumber, floor, format, min = type, pairs, ipairs, pcall, tonumber, math.floor, string.format, math.min

local Rb = {}
M.RecetasBuscadas = Rb

local MAX = 40
local avisadas = {}  -- [id] = true en esta visita (subasta o comerciante)
local pendientes = {}

local function activo() return M.Ajuste("recetasAviso") ~= false end
local function num(v) return N.LeerNumero(v) end -- 1.4.3: nunca tonumber(N.Leer(v)): con un secreto daba tonumber(nil)

local function datos()
	local d = N.DatosPersonaje(M.ID)
	d.recetasBuscadas = type(d.recetasBuscadas) == "table" and d.recetasBuscadas or {}
	return d.recetasBuscadas
end

local function nombre(id)
	if M.NombreObjeto then return M.NombreObjeto(id) end
	return "#" .. tostring(id)
end

function Rb.Buscada(id) return type(id) == "number" and datos()[id] ~= nil end

function Rb.Poner(id)
	id = tonumber(id)
	if not id then return false end
	local d = datos()
	if not d[id] then
		local n = 0
		for _ in pairs(d) do n = n + 1 end
		if n >= MAX then
			N.Imprimir(format(L["Ya buscas %d recetas: quita alguna primero."], MAX))
			return false
		end
	end
	d[id] = M.Ahora()
	M.Cambio()
	return true
end

function Rb.Quitar(id)
	id = tonumber(id)
	if not id or not datos()[id] then return false end
	datos()[id] = nil
	M.Cambio()
	return true
end

function Rb.Lista()
	local out = {}
	for id, t in pairs(datos()) do
		if type(id) == "number" then out[#out + 1] = { id = id, nombre = nombre(id), t = t } end
	end
	table.sort(out, function(a, b) return tostring(a.nombre) < tostring(b.nombre) end)
	return out
end

---------------------------------------------------------------------------
-- En la subasta: cada precio que se anota pasa por aquí
---------------------------------------------------------------------------
local function mostrarSubasta()
	local lista = pendientes
	pendientes = {}
	if #lista == 0 or not (K and K.Aviso) then return end
	local lineas = {}
	for i = 1, min(3, #lista) do lineas[i] = format(L["%s a %s"], nombre(lista[i].id), M.Dinero(lista[i].precio)) end
	if #lista > 3 then lineas[#lineas + 1] = format(L["y %d más"], #lista - 3) end
	lineas[#lineas + 1] = L["La compra es tuya: Alfa no compra ni puja."]
	K.Aviso({ id = "comercio.recetaSubasta", icono = "ic-oficios", tono = "exito", duracion = 15, prioridad = "util",
		titulo = #lista == 1 and L["¡La receta que buscas está en la subasta!"] or format(L["¡%d recetas que buscas están en la subasta!"], #lista),
		texto = table.concat(lineas, "\n"), donde = L["Comercio > Recetas que buscas"] })
end

function Rb.RevisarSubasta(id, precio)
	if not (activo() and M.SubastaAbierta and M.SubastaAbierta()) then return nil end
	if type(id) ~= "number" or type(precio) ~= "number" or precio <= 0 or avisadas[id] or not Rb.Buscada(id) then return nil end
	avisadas[id] = true
	local h = { id = id, precio = floor(precio) }
	pendientes[#pendientes + 1] = h
	N.Una("comercio.recetaSubasta", 1.5, mostrarSubasta)
	return h
end

local anotar = M.Anotar
function M.Anotar(id, precio, cantidad, fuente, fecha, r)
	if type(id) == "number" and type(precio) == "number" then pcall(Rb.RevisarSubasta, id, precio) end
	return anotar(id, precio, cantidad, fuente, fecha, r)
end

---------------------------------------------------------------------------
-- Con un comerciante
---------------------------------------------------------------------------
local function venta(i)
	local CM = rawget(_G, "C_MerchantFrame")
	if type(CM) == "table" and type(CM.GetItemInfo) == "function" then
		local ok, info = pcall(CM.GetItemInfo, i)
		if not ok or type(info) ~= "table" then return nil end
		return num(info.price), num(info.numAvailable)
	end
	local f = rawget(_G, "GetMerchantItemInfo")
	if type(f) ~= "function" then return nil end
	local ok, _, _, precio, _, hay = pcall(f, i)
	if not ok then return nil end
	return num(precio), num(hay)
end

function Rb.EnComerciante()
	local out = {}
	if not activo() then return out end
	local cuantos = rawget(_G, "GetMerchantNumItems")
	local okn, vn = false, nil
	if type(cuantos) == "function" then okn, vn = pcall(cuantos) end
	local n = okn and num(vn) or 0
	local idDe = rawget(_G, "GetMerchantItemID")
	if n <= 0 or type(idDe) ~= "function" then return out end
	for i = 1, min(n, 200) do
		local ok, id = pcall(idDe, i)
		id = ok and num(id) or nil
		if id and Rb.Buscada(id) and not avisadas[id] then
			local precio, hay = venta(i)
			avisadas[id] = true
			out[#out + 1] = { i = i, id = id, precio = precio, hay = hay }
		end
	end
	if #out > 0 and K and K.Aviso then
		local lineas = {}
		for k = 1, min(3, #out) do
			local h = out[k]
			local t = nombre(h.id) .. (h.precio and h.precio > 0 and (": " .. M.Dinero(h.precio)) or "")
			if h.hay and h.hay > 0 then t = t .. " · " .. format(L["le quedan %d"], h.hay) end
			lineas[k] = t
		end
		K.Aviso({ id = "comercio.recetaComerciante", icono = "ic-oficios", tono = "exito", duracion = 15, prioridad = "util",
			titulo = L["Este comerciante vende la receta que buscas"], texto = table.concat(lineas, "\n"),
			donde = L["Comercio > Recetas que buscas"] })
	end
	return out
end

A.RegisterEvent("AUCTION_HOUSE_SHOW", function() avisadas = {} end)
A.RegisterEvent("MERCHANT_SHOW", function()
	avisadas = {}
	N.Una("comercio.recetaComerciante", 0.4, function() pcall(Rb.EnComerciante) end)
end)
-- Ya la tienes: sale de la lista.
A.RegisterEvent("BAG_UPDATE_DELAYED", function()
	local d = datos()
	if next(d) == nil or not M.EnBolsas then return end
	for id in pairs(d) do
		if type(id) == "number" and (M.EnBolsas(id) or 0) > 0 then
			d[id] = nil
			N.Imprimir(format(L["Ya tienes %s: la quité de las recetas que buscas."], nombre(id)))
		end
	end
end)

-- /alfa comercio receta [<enlace o nombre> | quitar <...>]
function Rb.Comando(arg)
	arg = type(arg) == "string" and arg or ""
	local quitar = arg:match("^%s*quitar%s+(.+)$") or arg:match("^%s*remove%s+(.+)$")
	local cosa = (quitar or arg):match("^%s*(.-)%s*$")
	if cosa == "" then
		local lista = Rb.Lista()
		if #lista == 0 then
			N.Imprimir(L["Aún no buscas ninguna receta. Uso: /alfa comercio receta <enlace o nombre>"])
		else
			for _, e in ipairs(lista) do N.Imprimir(L["Buscas: "] .. tostring(e.nombre)) end
		end
		return
	end
	local id = tonumber(cosa:match("item:(%d+)") or cosa)
	if not id and M.BuscarPorNombre then id = M.BuscarPorNombre(cosa) end
	if not id then
		N.Imprimir(L["Aún no conozco ese objeto. Pásale el ratón encima y vuelve a intentarlo."])
		return
	end
	if quitar then
		if Rb.Quitar(id) then N.Imprimir(format(L["Ya no busco %s."], nombre(id))) end
		return
	end
	if Rb.Poner(id) then N.Imprimir(format(L["Listo: te aviso cuando %s salga en la subasta o con un comerciante."], nombre(id))) end
end

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.BuscarReceta = function(id) return Rb.Poner(id) end
AlfaComercio.RecetaBuscada = function(id) return Rb.Buscada(tonumber(id)) end
