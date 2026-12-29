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
--   Av.Callar(donde, ids) -> true si la tarjeta de ahora sería eco de la última
--
-- 1.7.7 (mejora 7): una vez por rato, no una por visita. Toxic iba y venía al pueblo y la tarjeta salió 5 veces en
-- 45 min (y preguntó «¿Callo estos?»). Vuelve a salir si pasaron Av.CALMA s (20 min) desde la última, si traes algo
-- nuevo (un objeto que no estaba en ella: comerciante, subasta u oficio) o si cambias de comerciante a subasta. El
-- valor no cuenta (un precio de la subasta que cambia no es algo que juntaste). Callada, «Vender lo del comerciante»
-- sigue a un clic en «Lo que me perdí» mientras la ventana está abierta (sirve = "comercio.alVender").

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
Av.CALMA = 20 * 60 -- s: antes de esto, lo mismo en el mismo lugar no vuelve a salir

local visita = { n = 0, tarjetas = 0, donde = nil, dicha = false }
local ultima = nil -- la última tarjeta que salió: { t, donde, ids = { [id] = true } }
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

-- 1.9.8: lo que nunca se ofrece vender (tu marca de guardar, el candado, lo que pide tu guía): ni en la tarjeta ni en la
-- lista de la visita. Es la misma regla que usa Bolsas en su sugerencia.
function M.NoVender(id, link)
	local C, B = rawget(_G, "AlfaComodidades"), rawget(_G, "AlfaBolsas")
	if C and llamar(C.ProtegidoPor, id, "mision") then return true end
	return B and llamar(B.Candado, id, link) and true or false
end

-- 1.9.8: lo que traes que deja más en la subasta -> cuántos, cuánto (Alfa_Rutas/Ciudad.lua, en una tarea: `ceder`)
AlfaComercio.ParaSubasta = function(ceder)
	local n, valor = 0, 0
	for _, g in ipairs((M.AnalizarBolsas(ceder))) do
		if g.cat == "subastar" and not g.c.junta and not M.NoVender(g.id, g.link) then n, valor = n + 1, valor + g.total end
	end
	return n, valor
end

local seguroListo -- 1.8.4 (momentos, 6): lo de ParaVender, pensado en el cuadro anterior (Av.Preparar)
function Av.Reparto()
	local datos, tot = M.AnalizarBolsas()
	local function nuevo() return { n = 0, valor = 0, nombres = {}, ids = {} } end
	local r = { total = tot and tot.consejo or 0, comerciante = nuevo(), subasta = nuevo(), oficio = nuevo(), junta = nuevo() }
	local B = rawget(_G, "AlfaBolsas")
	local seguro = seguroListo
	seguroListo = nil
	if seguro == nil then seguro = B and llamar(B.ParaVender, true) end
	if type(seguro) == "table" then
		for _, g in ipairs(seguro) do
			if not g.chatarra and (g.valor or 0) > 0 then sumar(r.comerciante, g.id, g.nombre, g.cantidad, g.valor) end
		end
	end
	for _, g in ipairs(datos or {}) do
		local nombre = g.c and g.c.info and g.c.info.nombre
		if (g.cat == "subastar" or g.c.junta) and M.NoVender(g.id, g.link) then
			-- (guardado, con candado o lo pide tu guía)
		elseif g.c.junta then
			sumar(r.junta, g.id, format(L["%s (hasta %d)"], nombre or "?", g.c.junta), 1, 0)
		elseif g.cat == "subastar" then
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
	if r.junta and r.junta.n > 0 then partes[#partes + 1] = format(L["Junta más antes de publicar: %s."], lista(r.junta)) end
	local d = { id = "comercio.alVender", icono = "ic-comercio", tono = "oro", duracion = 16, prioridad = "util", -- (1.9.1, 36: útil, no importante: así se calla si no lo usas)
		titulo = format(L["Lo que llevas vale %s"], M.Dinero(r.total)), texto = table.concat(partes, " "),
		donde = donde == "subasta" and L["La casa de subastas"] or L["La ventana del comerciante"] }
	if donde == "comerciante" and co.n > 0 then
		d.accion = { texto = format(L["Vender lo del comerciante (%s)"], M.Dinero(co.valor)), alClic = function() Av.Vender() end }
	end
	d.acciones = { { texto = L["Ver qué vender"], alClic = function()
		Av.Uso("ver")
		-- 1.9.8: en la subasta, la lista de tu visita (Visita.lua), en el panel que cuelga de su ventana; sin él, la página
		if not (M.Visita and M.Visita.Ver()) then N.Abrir(M.ID) end
	end } }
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

-- 1.8.3 (16): lo que haces con la tarjeta no pasa en la página de Comercio: se anota donde ocurre.
if N.Uso and N.Uso.Declarar then N.Uso.Declarar("comercio", { "tarjeta · vender", "tarjeta · ver", "visita · publicado" }) end
function Av.Uso(que)
	if N.Uso and N.Uso.Fuera then N.Intentar("uso.comercio", N.Uso.Fuera, "comercio", "tarjeta · " .. que) end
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
	Av.Uso("vender")
	return C.Vender(l, { motivo = "comercio" }) and true or false
end

local function ahora() return GetTime and GetTime() or 0 end

-- Los objetos de la tarjeta (comerciante, subasta y oficios).
local function idsDe(r)
	local t = {}
	for _, k in ipairs({ "comerciante", "subasta", "oficio" }) do
		for id in pairs(r[k] and r[k].ids or {}) do t[id] = true end
	end
	return t
end

function Av.Callar(donde, ids)
	local u = ultima
	if not u or u.donde ~= donde or ahora() - u.t >= Av.CALMA then return false end
	for id in pairs(ids or {}) do
		if not u.ids[id] then return false end -- (algo nuevo para vender)
	end
	return true
end
function Av.Olvidar() ultima = nil end

-- Callada: lo que vendería sigue a un clic en «Lo que me perdí», solo mientras la ventana siga abierta.
if N.SirveSi then N.SirveSi("comercio.alVender", function() return abierto.comerciante end) end
local function aUnClic(d)
	if not (d.accion and N.Perdido) then return end
	N.Perdido({ icono = d.icono, titulo = d.titulo, texto = d.texto, accion = d.accion, origen = "comercio.alVender",
		sirve = "comercio.alVender" })
end

-- 1.8.4 (momentos, 6): el reparto son dos cálculos de ~8 y ~20 ms (tus bolsas, y lo que Bolsas ve seguro de vender) y la tarjeta: cada uno en su cuadro.
function Av.Preparar(luego)
	M.AnalizarBolsas()
	local B = rawget(_G, "AlfaBolsas")
	if not (B and B.ParaVender) or not (N.Despues and luego) then return luego and luego() end
	N.Despues(0.05, function()
		seguroListo = llamar(B.ParaVender, true)
		N.Despues(0.05, luego) -- (y la tarjeta, en el siguiente)
	end)
end

function Av.Mostrar(donde)
	if not encendido() or enCombate() or visita.dicha or not abierto[donde] then return nil end
	if not (K and K.Aviso) then return nil end
	local r = Av.Reparto()
	local d = Av.Tarjeta(donde, r)
	if not d then return nil end
	visita.dicha = true
	-- (una sola voz: si ofrece vender, aunque sea callada y a un clic, el aviso de bolsas llenas no lo repite en un rato)
	if d.accion then
		local t = rawget(N, "dichosSesion")
		if type(t) ~= "table" then t = {} rawset(N, "dichosSesion", t) end
		t.bolsasLlenas = GetTime and GetTime() or 0
	end
	local ids = idsDe(r)
	if Av.Callar(donde, ids) then
		visita.callada = true
		aUnClic(d)
		return nil
	end
	ultima = { t = ahora(), donde = donde, ids = ids }
	visita.tarjetas = visita.tarjetas + 1
	K.Aviso(d)
	return d
end

local function alAbrir(donde)
	visita = { n = visita.n + 1, tarjetas = 0, donde = donde, dicha = false }
	abierto[donde] = true
	if not encendido() then return end
	N.Una("comercio.alVender", Av.ESPERA, function()
		if not abierto[donde] or enCombate() then return end
		N.AlLibre("comercio.alVender", function()
			Av.Preparar(function()
				if abierto[donde] and not enCombate() then Av.Mostrar(donde) end
				seguroListo = nil
			end)
		end, "importante", { caduca = Av.CADUCA })
	end)
end

N.Evento("MERCHANT_SHOW", function() alAbrir("comerciante") end)
N.Evento("MERCHANT_CLOSED", function() abierto.comerciante = false end)
N.Evento("AUCTION_HOUSE_SHOW", function() alAbrir("subasta") end)
N.Evento("AUCTION_HOUSE_CLOSED", function() abierto.subasta = false end)

function Av.Visita() return { n = visita.n, tarjetas = visita.tarjetas, donde = visita.donde, callada = visita.callada } end
function Av.Abierto(donde) return abierto[donde] and true or false end
