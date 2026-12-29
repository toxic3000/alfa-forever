-- Alfa - Comercio: «¿Qué compro?», una sola lista (1.7.0, E9). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes, para ver lo que te convenía comprar había que mirar en tres lugares: las gangas de
-- la subasta (Gangas.lua, en la barra de la subasta), lo que un comerciante vende barato
-- (Reventa.lua, un aviso que se iba) y lo que te falta de tu lista (Buscados.lua, en «Tu
-- lista de compras»). Ahora es una sola lista, en «Vender y subastar» y en la portada de
-- «Mis oficios» (Puerta.lua):
--   * las gangas de esta sesión (lo que cuesta mucho menos de lo que suele valer);
--   * lo que un comerciante vende barato (lo de las últimas 2 horas, con quién);
--   * lo que te falta de tu lista, con «comprar o juntar»: lo que tardas en juntarlo tú
--     (AlfaRuta.Juntar: Maneras.lua, el viaje y el trabajo) contra lo que cuesta en la
--     subasta (M.CostoDeN: la escalera de precios), con TU oro por hora medido
--     (AlfaComercio.OroPorHora; sin medir todavía, el cálculo de «Hacer oro» y se dice).
--     «Juntarlo te toma 25 min; en la subasta cuesta 1 o: cómpralo.»
--   * 1.9.8: con la subasta o un comerciante de bolsas abierto, tu siguiente bolsa, lo primero de la lista y con lo que
--     cuesta por cada casilla que ganas (Alfa_Bolsas/Siguiente.lua, Sg.Oferta).
-- Nada se compra solo: cada renglón dice qué y dónde; la compra es tuya.
--
--   Co.Lista() -> { { fuente = "ganga"|"reventa"|"buscado"|"bolsa", id, cuantos, titulo, texto, gana, decision }, ... }
--       (lo que más te deja primero; gana en cobre)
--   Co.ComprarOJuntar(id, n) -> { costo, completo, seg, porHora, medido, decision = "comprar"|"juntar"|"vende"|nil, texto }
--   Co.AnotarComerciante(quien, lista)   (Reventa.lua, al hablar con un comerciante)
--   Co.Cuantas() -> cuántas ofertas hay ahora (para la portada)

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, ipairs, pairs, pcall, rawget, tonumber, floor, max, min, format =
	type, ipairs, pairs, pcall, rawget, tonumber, math.floor, math.max, math.min, string.format

local Co = {}
M.Comprar = Co

Co.VIGENTE = 2 * 3600 -- s: lo que un comerciante vende barato se recuerda este rato (la sesión)
Co.TOPE = 12          -- renglones como mucho
Co.DURA = 300         -- s: lo calculado de «comprar o juntar» vale este rato
Co.MEDIR = 6          -- a cuántos de tu lista se les mide el viaje (los que más cuestan); los demás, solo su precio
local ofertas = {}    -- quien -> { t, nombre, lista }
local cache = {}      -- "id:n" -> { t, r }

local function ahora() return GetTime and GetTime() or 0 end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

function Co.AnotarComerciante(quien, lista)
	if type(lista) ~= "table" then return end
	quien = tostring(quien or "?")
	if #lista == 0 then
		ofertas[quien] = nil
		return
	end
	local nombre = N.Leer(llamar(rawget(_G, "UnitName"), "npc"))
	ofertas[quien] = { t = ahora(), nombre = type(nombre) == "string" and nombre or nil, lista = lista }
	if M.Cambio then M.Cambio() end
end

-- Tu oro por hora: el medido (OroHora.lua) o, sin medir, el cálculo de «Hacer oro». -> cobre, medido | nil
local function oroPorHora()
	local m = M.OroHora and llamar(M.OroHora.Datos)
	if type(m) == "table" and (tonumber(m.porHora) or 0) > 0 then return m.porHora, true end
	local AR = rawget(_G, "AlfaRuta")
	local H = type(AR) == "table" and AR.Hacer
	local o = type(H) == "table" and llamar(H.Oro) or nil
	if type(o) == "table" and (tonumber(o.porHora) or 0) > 0 then return o.porHora, false end
	return nil
end
Co.OroPorHora = oroPorHora

local function enMinutos(seg) return N.Duracion(max(1, floor(seg / 60 + 0.5)) * 60, true) end

function Co.ComprarOJuntar(id, n)
	n = max(1, floor(tonumber(n) or 1))
	local clave = id .. ":" .. n
	local c = cache[clave]
	if c and ahora() - c.t < Co.DURA then return c.r end
	local r = {}
	r.costo, r.completo = M.CostoDeN(id, n)
	local AR = rawget(_G, "AlfaRuta")
	local seg, clase, w
	if type(AR) == "table" and type(AR.Juntar) == "function" then seg, clase, w = llamar(AR.Juntar, id, n) end
	r.seg, r.clase = tonumber(seg), clase
	r.porHora, r.medido = oroPorHora()
	local costo = r.costo and r.costo > 0 and r.costo or nil
	if clase == "vende" and type(w) == "table" then
		-- Un comerciante lo tiene: su precio (y el viaje) contra la subasta.
		local suyo = (tonumber(w.precio) or 0) * n
		r.decision = "vende"
		r.texto = format(L["Lo vende un comerciante por %s, a %s de aquí."], M.Dinero(suyo), enMinutos(r.seg or 60))
		if costo and costo < suyo then
			r.decision = "comprar"
			r.texto = format(L["En la subasta cuesta %s, menos que con el comerciante (%s): cómpralo ahí."], M.Dinero(costo), M.Dinero(suyo))
		end
	elseif r.seg and costo and r.porHora then
		local tiempo = r.seg / 3600 * r.porHora -- lo que harías en ese rato
		if costo <= tiempo then
			r.decision = "comprar"
			r.texto = format(L["Juntarlo te toma %s; en la subasta cuesta %s: cómpralo."], enMinutos(r.seg), M.Dinero(costo))
		else
			r.decision = "juntar"
			r.texto = format(L["Juntarlo te toma %s y en la subasta cuesta %s: júntalo tú."], enMinutos(r.seg), M.Dinero(costo))
		end
		r.gana = max(0, floor(math.abs(tiempo - costo)))
	elseif costo then
		r.decision = "comprar"
		r.texto = format(L["En la subasta cuesta %s."], M.Dinero(costo))
	elseif r.seg then
		r.decision = "juntar"
		r.texto = format(L["Juntarlo te toma %s. Aún no sé cuánto cuesta en la subasta."], enMinutos(r.seg))
	else
		r.texto = L["Aún no sé cuánto cuesta ni de dónde sale cerca."]
	end
	if costo and not r.completo then r.texto = r.texto .. " " .. L["(faltan precios: puede costar más)"] end
	cache[clave] = { t = ahora(), r = r }
	return r
end

local function nombre(id)
	local Cl = N.Cliente
	local n = Cl and Cl.NombreObjeto and Cl.NombreObjeto(id)
	if not n and Cl and Cl.PedirObjeto then Cl.PedirObjeto(id) end
	return n or format(L["Objeto %d"], id)
end

-- 1.9.8: tu siguiente bolsa, donde estés comprando. En la subasta, con un precio de estos días («unos»); con el
-- comerciante, el suyo. Sin precio no sale.
local abierto -- "subasta" | "comerciante" | nil
local function bolsaAqui()
	local AB = rawget(_G, "AlfaBolsas")
	if not abierto or type(AB) ~= "table" or type(AB.OfertaDeBolsa) ~= "function" then return nil end
	local suyos = abierto == "comerciante" and M.Reventa.Precios() or nil
	return llamar(AB.OfertaDeBolsa, function(id)
		if suyos then return suyos[id] end
		local v = M.Valor(id)
		local s = v and v.subasta
		return s and s.cuenta and not s.viejo and s.bruto or nil
	end)
end
local function filaBolsa()
	local o = bolsaAqui()
	if not o then return nil end
	local por = M.Dinero(floor(o.porCasilla + 0.5))
	local gana = N.Plural(o.gana, L["ganas %d casilla"], L["ganas %d casillas"])
	return { fuente = "bolsa", id = o.item, titulo = nombre(o.item), gana = 0, decision = "comprar", costo = o.costo,
		texto = abierto == "subasta"
			and format(L["Tu siguiente bolsa: %s por unos %s, a unos %s por casilla."], gana, M.Dinero(o.costo), por)
			or format(L["Tu siguiente bolsa: %s por %s, a %s por casilla."], gana, M.Dinero(o.costo), por) }
end

function Co.Lista()
	local out = {}
	-- Las gangas de la subasta (esta sesión).
	for _, g in ipairs(M.Gangas and M.Gangas() or {}) do
		out[#out + 1] = { fuente = "ganga", id = g.id, titulo = nombre(g.id), texto = M.TextoGanga(g) or "",
			gana = floor(tonumber(g.ganancia) or 0), decision = "comprar" }
	end
	-- Lo que un comerciante vende barato (las últimas 2 horas).
	local t = ahora()
	for quien, o in pairs(ofertas) do
		if t - o.t > Co.VIGENTE then
			ofertas[quien] = nil
		else
			for _, e in ipairs(o.lista) do
				out[#out + 1] = { fuente = "reventa", id = e.id, cuantos = e.cuantos, titulo = e.nombre or nombre(e.id),
					texto = format(L["%s con %s; en la subasta vale %s."], M.Dinero(e.precio), o.nombre or L["un comerciante"], M.Dinero(e.vale)),
					gana = floor((e.gana or 0) * (e.cuantos or 1)), decision = "comprar" }
			end
		end
	end
	-- Lo que te falta de tu lista: comprar o juntar (lo que más cuesta primero: medir el viaje no es gratis).
	local faltantes = {}
	for id, faltan in pairs(M.Buscados and M.Buscados() or {}) do
		faltantes[#faltantes + 1] = { id = id, n = faltan, costo = tonumber((M.CostoDeN(id, faltan))) or 0 }
	end
	table.sort(faltantes, function(a, b)
		if a.costo ~= b.costo then return a.costo > b.costo end
		return a.id < b.id
	end)
	for i, f in ipairs(faltantes) do
		local id, faltan = f.id, f.n
		local r = i <= Co.MEDIR and Co.ComprarOJuntar(id, faltan)
			or { costo = f.costo, decision = f.costo > 0 and "comprar" or nil, texto = f.costo > 0 and format(L["En la subasta cuesta %s."], M.Dinero(f.costo))
				or L["Aún no sé cuánto cuesta ni de dónde sale cerca."] }
		out[#out + 1] = { fuente = "buscado", id = id, cuantos = faltan, titulo = format(L["%s ×%d"], nombre(id), faltan),
			texto = r.texto, gana = r.decision == "comprar" and (r.gana or 0) or 0, decision = r.decision, costo = r.costo, medido = r.medido }
	end
	out[#out + 1] = filaBolsa()
	table.sort(out, function(a, b)
		if (a.fuente == "bolsa") ~= (b.fuente == "bolsa") then return a.fuente == "bolsa" end -- (solo está mientras puedes comprarla)
		if a.gana ~= b.gana then return a.gana > b.gana end
		if a.fuente ~= b.fuente then return a.fuente < b.fuente end
		return a.id < b.id
	end)
	for i = #out, Co.TOPE + 1, -1 do out[i] = nil end
	return out
end

-- Las que valen la pena (sin contar lo de tu lista que conviene juntar).
function Co.Cuantas(lista)
	local n = 0
	for _, e in ipairs(lista or Co.Lista()) do
		if e.decision == "comprar" then n = n + 1 end
	end
	return n
end

-- (para el banco)
function Co.Olvidar() ofertas, cache = {}, {} end

AlfaComercio = type(AlfaComercio) == "table" and AlfaComercio or {}
AlfaComercio.QueComprar = function() return Co.Lista() end

-- (abrir y cerrar la subasta o al comerciante: la página se pinta de nuevo solo si la bolsa entra o sale)
local habia = false
local function mirar()
	local hay = bolsaAqui() ~= nil
	if hay ~= habia then
		habia = hay
		if M.Cambio then M.Cambio() end
	end
end
for ev, donde in pairs({ AUCTION_HOUSE_SHOW = "subasta", MERCHANT_SHOW = "comerciante", AUCTION_HOUSE_CLOSED = false, MERCHANT_CLOSED = false }) do
	N.Evento(ev, function()
		abierto = donde or nil
		N.Una("comercio.siguienteBolsa", 0.9, mirar) -- (cuando el juego ya dio los precios, como Reventa.lua)
	end)
end
