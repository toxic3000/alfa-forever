-- Alfa - Comercio: lo de tu lista, barato en la subasta (1.4.0, plan 46; toxic3000 / La Jauría). GPL-3.0.
--
-- Con la subasta abierta, cuando aparece (en tus búsquedas o en el escaneo de
-- Alfa) un material que te falta de tu lista de compras a un buen precio, un
-- aviso: «Mena de torio a 45p c/u (suele valer 70p) · te faltan 12». Buen
-- precio: por lo menos un 15 % bajo lo que suele valer (el historial de días
-- anteriores, Gangas.lua) o, sin historial, bajo el último precio conocido.
-- Un aviso por objeto en cada visita a la subasta; los que llegan juntos (un
-- escaneo) van en uno solo. Alfa nunca compra: la compra es tuya.
-- Ajuste comercio.buscadosAviso (de fábrica, sí).
-- 1.9.8: también lo que compras siempre: con SIEMPRE_COMPRAS compras tuyas en 30 días (Semana.lua) y precios de
-- SIEMPRE_DIAS días de los últimos 14, el mismo aviso dice lo que sueles pagar cuando hoy está un 15 % más barato; o más
-- caro, y eso solo si lo buscaste tú (un escaneo no lo dice). Lo que tienes puesto para vender no cuenta: ahí no compras.
--   M.LoDeSiempre(id) -> { u = lo que sueles pagar c/u, compras } | nil
--   M.Buscados() -> { [itemID] = faltan } (lo que te falta de tu lista)
--   M.RevisarBuscado(id, precio, antes, fuente) -> hallazgo | nil      fuente 2: tu búsqueda

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, pairs, ipairs, floor, min, format = type, pairs, ipairs, math.floor, math.min, string.format

M.BUSCADO_BARATO = 0.15
M.SIEMPRE_COMPRAS, M.SIEMPRE_DIAS = 3, 5

local buscados      -- itemID -> faltan (se rehace al abrir la subasta o al cambiar la lista)
local avisados = {} -- itemID -> true en esta visita a la subasta
local pendientes = {}
local siempre       -- itemID -> { u, compras } (se rehace al abrir la subasta)

local function activo() return M.Ajuste("buscadosAviso") ~= false end

function M.Buscados()
	if buscados then return buscados end
	buscados = {}
	local Li = M.Lista
	if Li and Li.Materiales then
		local ok, mats = pcall(Li.Materiales)
		for _, x in ipairs(ok and type(mats) == "table" and mats or {}) do
			if (x.faltan or 0) > 0 then buscados[x.id] = x.faltan end
		end
	end
	return buscados
end
function M.OlvidarBuscados() buscados, siempre = nil, nil end

-- Una compra grande llega en varias cosas de la misma carta y pudo anotarse dos veces: con la misma cantidad y el mismo
-- precio en menos de cinco minutos, es una.
local MISMA = 300
function M.LoDeSiempre(id)
	if not siempre then
		siempre = {}
		local de = {}
		for _, m in ipairs(M.Semana(30).lista) do
			if m.k == "c" and m.id and (m.c or 0) > 0 then
				local e = de[m.id] or { c = 0, q = 0, compras = 0 }
				de[m.id] = e
				local a = e.ultima
				if not (a and a.q == m.q and a.c == m.c and math.abs((a.t or 0) - (m.t or 0)) < MISMA) then
					e.c, e.q, e.compras = e.c + m.c, e.q + (m.q or 1), e.compras + 1
				end
				e.ultima = m
			end
		end
		for i, e in pairs(de) do
			if e.compras >= M.SIEMPRE_COMPRAS and e.q > 0 then siempre[i] = { u = floor(e.c / e.q + 0.5), compras = e.compras } end
		end
	end
	local s = siempre[id]
	return s and M.DiasVistos(id) >= M.SIEMPRE_DIAS and s or nil
end

local esperas = 0
local function mostrar()
	local lista = pendientes
	if #lista == 0 then return end
	table.sort(lista, function(a, b) return (a.ahorro or 0) > (b.ahorro or 0) end)
	-- 1.7.2: el juego tarda en decir el nombre de lo que nunca viste: se le da hasta 3 s (salía «Objeto 16110 a 1 66 c/u»).
	for i = 1, min(3, #lista) do
		if esperas < 3 and M.NombreSabido and not M.NombreSabido(lista[i].id) then
			esperas = esperas + 1
			N.Una("comercio.buscados", 1, mostrar)
			return
		end
	end
	pendientes, esperas = {}, 0
	local lineas = {}
	for i = 1, min(3, #lista) do
		local h = lista[i]
		local nombre = M.NombreObjeto and M.NombreObjeto(h.id) or ("#" .. h.id)
		if h.siempre then
			lineas[i] = format(h.caro and L["%s está hoy a %s c/u; sueles pagar %s. Si puedes, espera."] or L["%s a %s c/u; sueles pagar %s."],
				nombre, M.Dinero(h.precio), M.Dinero(h.normal))
		else
			lineas[i] = format(h.faltan == 1 and L["%s a %s c/u (suele valer %s) · te falta %d"] or L["%s a %s c/u (suele valer %s) · te faltan %d"], nombre, M.Dinero(h.precio), M.Dinero(h.normal), h.faltan)
		end
	end
	if #lista > 3 then lineas[#lineas + 1] = format(L["y %d más"], #lista - 3) end
	lineas[#lineas + 1] = L["La compra es tuya: Alfa no compra ni puja."]
	local deSiempre, caros = 0, 0
	for _, h in ipairs(lista) do
		if h.siempre then deSiempre = deSiempre + 1 end
		if h.caro then caros = caros + 1 end
	end
	local titulo
	if deSiempre == 0 then
		titulo = #lista == 1 and L["Lo de tu lista, barato en la subasta"] or format(L["%d cosas de tu lista, baratas en la subasta"], #lista)
	elseif caros == #lista then titulo = L["Lo que compras siempre está caro hoy"]
	elseif caros == 0 then titulo = deSiempre == #lista and L["Lo que compras siempre, barato hoy"] or L["Lo que buscas, barato en la subasta"]
	else titulo = L["Precios de hoy de lo que compras"] end
	K.Aviso({ id = "comercio.buscados", icono = "ic-oro", tono = caros == #lista and "aviso" or "exito", duracion = 10,
		titulo = titulo, texto = table.concat(lineas, "\n"),
		donde = deSiempre < #lista and L["Comercio > Tu lista de compras"] or L["La casa de subastas"] })
end

-- antes: el último precio conocido (antes de anotar este).
local function hallazgo(h)
	avisados[h.id] = true
	pendientes[#pendientes + 1] = h
	N.Una("comercio.buscados", 1.5, mostrar)
	return h
end

local function revisarSiempre(id, precio, fuente)
	local s = M.LoDeSiempre(id)
	if not s then return nil end
	local caro = precio >= s.u * (1 + M.BUSCADO_BARATO)
	if not caro and precio > s.u * (1 - M.BUSCADO_BARATO) then return nil end
	if caro and fuente ~= 2 then return nil end
	if M.Vender and M.Vender.ObjetoPuesto() == id then return nil end
	return hallazgo({ id = id, precio = floor(precio), normal = s.u, siempre = true, caro = caro, ahorro = s.u - precio })
end

function M.RevisarBuscado(id, precio, antes, fuente)
	if not (activo() and M.SubastaAbierta and M.SubastaAbierta()) then return nil end
	if type(id) ~= "number" or type(precio) ~= "number" or precio <= 0 or avisados[id] then return nil end
	local faltan = M.Buscados()[id]
	if not faltan then return revisarSiempre(id, precio, fuente) end
	local normal = M.ValorNormal and M.ValorNormal(id) or nil
	normal = normal or antes
	if not (normal and normal > 0 and precio <= normal * (1 - M.BUSCADO_BARATO)) then return revisarSiempre(id, precio, fuente) end
	return hallazgo({ id = id, precio = floor(precio), normal = floor(normal), faltan = faltan, ahorro = floor((normal - precio) * faltan) })
end

-- Cada precio que se anota pasa antes por aquí (después de las gangas).
local anotar = M.Anotar
function M.Anotar(id, precio, cantidad, fuente, fecha, r)
	if type(id) == "number" and type(precio) == "number" and buscados ~= false and activo() then
		local rr = r or M.Reino()
		local e = type(rr.p) == "table" and rr.p[id] or nil
		local antes = M.LeerPrecio(e) -- 1.4.9 (O47): cadena o tabla
		pcall(M.RevisarBuscado, id, floor(precio), antes, fuente)
	end
	return anotar(id, precio, cantidad, fuente, fecha, r)
end

N.Evento("AUCTION_HOUSE_SHOW", function() avisados, buscados, siempre = {}, nil, nil end)
N.Evento("AUCTION_HOUSE_CLOSED", function() buscados = nil end)
N.Escuchar("ALFA_COMERCIO_LISTA", function() buscados = nil end)
N.Evento("BAG_UPDATE_DELAYED", function() buscados = nil end)
