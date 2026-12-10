-- Alfa - Comercio: qué vender, en el momento (1.7.0, E7). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes, para saber qué hacer con lo que llevas al hablar con un comerciante había que abrir
-- Alfa e ir a «Vender y subastar». Ahora, al abrir un comerciante o la subasta, UNA tarjeta con
-- lo que llevas repartido:
--   * Al comerciante: lo que se puede vender sin perder nada (Bolsas, AlfaBolsas.ParaVender: ni
--     mejoras, ni lo protegido, ni lo de misiones o de tu guía) y sin lo gris (eso lo vende la
--     venta sola de Comodidades o lo ofrece «Vender y reparar», Grises.lua);
--   * A la subasta: lo que deja más ahí, ya sin la comisión (la cuenta única: M.AnalizarBolsas);
--   * Guárdalo para tus oficios: lo que vale más desencantado o convertido en una receta.
-- Con el comerciante, «Vender lo del comerciante» (la venta única: AlfaComodidades.Vender, con tu
-- clic; nada se vende solo). En la subasta no hay botón de venta: para publicar está el panel
-- «Precio sugerido» (Vender.lua).
-- Una sola voz: pasa por N.AlLibre como «importante» (sale dentro de los 2 s de abrir, antes de que
-- la plática con el PNJ la detenga), nunca en combate, una vez por visita. Ajuste comercio.alVender.
-- No repite lo que ya sale al abrir: Reponer y Reventa hablan de comprar; lo gris, Grises.lua o la
-- venta sola; y si la tarjeta ofrece vender, el aviso de bolsas llenas no lo repite (la voz
-- «bolsasLlenas» de AlfaNucleo.dichosSesion, como Bolsas/Sugerencias.lua).
--
--   Av.Reparto() -> { total, comerciante = { n, valor, nombres, ids }, subasta = { n, valor, nombres }, oficio = { n, valor, nombres } }
--   Av.Tarjeta(donde) -> datos del aviso | nil       donde = "comerciante" | "subasta"
--   Av.Mostrar(donde) -> aviso | nil                 lo que se hace al abrir (lo llama N.AlLibre)
--   Av.Vender() -> true si empezó                    «Vender lo del comerciante»
--   Av.Visita() -> { n = visita, tarjetas = cuántas salieron en ella }   (el KPI: ≤ 1 por visita)

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pairs, pcall, rawget, tonumber, format, floor, min = type, ipairs, pairs, pcall, rawget, tonumber, string.format, math.floor, math.min

local Av = {}
M.AlVender = Av

Av.ESPERA = 1.1 -- s tras abrir: después de lo de comprar (Reponer 0,5; Reventa 0,8) y de lo gris (1)
Av.CADUCA = 20  -- s: si no pudo salir en este rato, ya no
Av.NOMBRES = 3

local visita = { n = 0, tarjetas = 0, donde = nil, dicha = false }
local abierto = { comerciante = false, subasta = false }

local function encendido() return M.Ajuste("alVender") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local function sumar(t, id, nombre, cantidad, valor)
	t.n = t.n + 1
	t.valor = t.valor + (valor or 0)
	t.ids[id] = true
	if #t.nombres < Av.NOMBRES then
		t.nombres[#t.nombres + 1] = (cantidad or 1) > 1 and format("%s \195\151%d", nombre or "?", cantidad) or (nombre or "?")
	end
end

function Av.Reparto()
	local datos, tot = M.AnalizarBolsas()
	local function nuevo() return { n = 0, valor = 0, nombres = {}, ids = {} } end
	local r = { total = tot and tot.consejo or 0, comerciante = nuevo(), subasta = nuevo(), oficio = nuevo() }
	local B = rawget(_G, "AlfaBolsas")
	local seguro = B and llamar(B.ParaVender, true)
	if type(seguro) == "table" then
		for _, g in ipairs(seguro) do
			if not g.chatarra and (g.valor or 0) > 0 then sumar(r.comerciante, g.id, g.nombre, g.cantidad, g.valor) end
		end
	end
	for _, g in ipairs(datos or {}) do
		local nombre = g.c and g.c.info and g.c.info.nombre
		if g.cat == "subastar" then
			sumar(r.subasta, g.id, nombre, g.cantidad, g.total)
		elseif g.cat == "transformar" then
			sumar(r.oficio, g.id, nombre, g.cantidad, g.total)
		elseif g.cat == "vender" and type(seguro) ~= "table" and (g.c.info.calidad or 1) > 0 then
			-- (sin Bolsas: lo que el consejo manda al comerciante)
			sumar(r.comerciante, g.id, nombre, g.cantidad, g.total)
		end
	end
	return r
end

local function lista(t)
	local s = table.concat(t.nombres, ", ")
	if t.n > #t.nombres then s = format(L["%s y %d más"], s, t.n - #t.nombres) end
	return s
end

function Av.Tarjeta(donde, r)
	r = r or Av.Reparto()
	local co, su, of = r.comerciante, r.subasta, r.oficio
	if co.n == 0 and su.n == 0 then return nil end -- (lo de tus oficios solo, no merece una tarjeta)
	local partes = {}
	if co.n > 0 then partes[#partes + 1] = format(L["Al comerciante: %s (%s)."], lista(co), M.Dinero(co.valor)) end
	if su.n > 0 then partes[#partes + 1] = format(L["A la subasta: %s (%s)."], lista(su), M.Dinero(su.valor)) end
	if of.n > 0 then partes[#partes + 1] = format(L["Guárdalo para tus oficios: %s."], lista(of)) end
	local d = { id = "comercio.alVender", icono = "ic-comercio", tono = "oro", duracion = 16, prioridad = "importante",
		titulo = format(L["Lo que llevas vale %s"], M.Dinero(r.total)), texto = table.concat(partes, " "),
		donde = donde == "subasta" and L["La casa de subastas"] or L["La ventana del comerciante"] }
	if donde == "comerciante" and co.n > 0 then
		d.accion = { texto = format(L["Vender lo del comerciante (%s)"], M.Dinero(co.valor)), alClic = function() Av.Vender() end }
	end
	d.acciones = { { texto = L["Ver qué vender"], alClic = function() N.Abrir(M.ID) end } }
	return d
end

-- Las casillas de lo que va al comerciante (nunca lo gris: eso es de la venta sola).
local function casillas(ids)
	local C = rawget(_G, "C_Container")
	local out = {}
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return out end
	for bolsa = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
		local n = N.LeerNumero(llamar(C.GetContainerNumSlots, bolsa)) or 0
		for ranura = 1, n do
			local info = llamar(C.GetContainerItemInfo, bolsa, ranura)
			local id = type(info) == "table" and N.LeerNumero(info.itemID)
			if id and ids[id] and (N.LeerNumero(info.quality) or 1) > 0 then out[#out + 1] = { bolsa, ranura, id } end
		end
	end
	return out
end

function Av.Vender()
	local C = rawget(_G, "AlfaComodidades")
	if not (C and type(C.Vender) == "function") or not abierto.comerciante or enCombate() then return false end
	if C.Vendiendo and C.Vendiendo() then
		N.Imprimir(L["Todavía estoy vendiendo: en un momento."])
		return false
	end
	local l = casillas(Av.Reparto().comerciante.ids)
	if #l == 0 then return false end
	return C.Vender(l, { motivo = "comercio" }) and true or false
end

function Av.Mostrar(donde)
	if not encendido() or enCombate() or visita.dicha or not abierto[donde] then return nil end
	if not (K and K.Aviso) then return nil end
	local d = Av.Tarjeta(donde)
	if not d then return nil end
	visita.dicha = true
	visita.tarjetas = visita.tarjetas + 1
	-- (una sola voz: si ofrece vender, el aviso de bolsas llenas no lo repite en un rato)
	if d.accion then
		local t = rawget(N, "dichosSesion")
		if type(t) ~= "table" then t = {} rawset(N, "dichosSesion", t) end
		t.bolsasLlenas = GetTime and GetTime() or 0
	end
	K.Aviso(d)
	return d
end

local function alAbrir(donde)
	visita = { n = visita.n + 1, tarjetas = 0, donde = donde, dicha = false }
	abierto[donde] = true
	if not encendido() then return end
	N.Una("comercio.alVender", Av.ESPERA, function()
		if not abierto[donde] or enCombate() then return end
		N.AlLibre("comercio.alVender", function() Av.Mostrar(donde) end, "importante", { caduca = Av.CADUCA })
	end)
end

N.Evento("MERCHANT_SHOW", function() alAbrir("comerciante") end)
N.Evento("MERCHANT_CLOSED", function() abierto.comerciante = false end)
N.Evento("AUCTION_HOUSE_SHOW", function() alAbrir("subasta") end)
N.Evento("AUCTION_HOUSE_CLOSED", function() abierto.subasta = false end)

function Av.Visita() return { n = visita.n, tarjetas = visita.tarjetas, donde = visita.donde } end
function Av.Abierto(donde) return abierto[donde] and true or false end
