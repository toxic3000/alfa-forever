-- Alfa - Comercio: la portada de «Mis oficios», tres preguntas (1.7.0, E6). toxic3000 / La Jauría. GPL-3.0.
--
-- Antes, para saber qué hacer con lo que llevas había que ir de «Mis oficios» a «Vender y
-- subastar» y bajar a «Lo que llevas» (unos 3 pasos), y para ver ofertas había que mirar en
-- tres lugares. Ahora la página abre con tres tarjetas, cada una con su cifra y su botón:
--   ¿Qué vendo?        «Lo que traes vale 12 o»       (M.AlVender.Reparto: la cuenta única)
--   ¿Qué compro?       «3 ofertas para ti»             (M.Comprar: gangas, comerciantes y tu lista)
--   ¿Dónde hago oro?   «Unas 5 de oro por hora» · «Panteras, a 6 min.» (AlfaRuta.Hacer.Oro, con los
--                      precios de tu reino) con «Llévame» y «Una vuelta de oro» (30 o 60 min)
-- Lo demás de la página (tus oficios, los otros) baja un escalón. Los clics se cuentan solos
-- (N.Uso: cada botón del Kit).
--
--   Pu.Vendo() / Pu.Compro() / Pu.Oro() -> datos de K.Tarjeta
--   Pu.Tarjetas() -> { vendo, compro, oro }
--   Pu.MenuVuelta(dueno)   el menú «30 min / 60 min» de la vuelta de oro

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pcall, rawget, format, floor, max = type, ipairs, pcall, rawget, string.format, math.floor, math.max

local Pu = {}
M.Puerta = Pu

local LINEAS = 4

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	N.Error(a)
	return nil
end

-- La primera letra en mayúscula (latinas y, en ruso, las cirílicas: dos bytes en UTF-8).
local function mayuscula(t)
	local a, b = t:byte(1, 2)
	if a and a >= 97 and a <= 122 then return t:sub(1, 1):upper() .. t:sub(2) end
	if a == 208 and b and b >= 176 and b <= 191 then return "\208" .. string.char(b - 32) .. t:sub(3) end
	if a == 209 and b and b >= 128 and b <= 143 then return "\208" .. string.char(b + 32) .. t:sub(3) end
	return t
end
Pu.Mayuscula = mayuscula

local function hacer()
	local R = rawget(_G, "AlfaRuta")
	local H = type(R) == "table" and R.Hacer
	return type(H) == "table" and H or nil
end

function Pu.Vendo()
	local r = M.AlVender and llamar(M.AlVender.Reparto)
	local d = { sobre = L["¿Qué vendo?"], tono = "oro", lineas = LINEAS, uso = "puerta.vendo",
		accion = { texto = L["Ver qué vender"], icono = "ic-comercio", alClic = function() N.Abrir(M.ID) end } }
	if type(r) ~= "table" or (r.total <= 0 and r.comerciante.n == 0) then
		d.tono = "neutro"
		d.titulo = L["Nada que vender ahora"]
		d.texto = L["Cuando lleves algo que valga, aquí te digo dónde venderlo."]
		return d
	end
	d.titulo = format(L["Lo que traes vale %s"], M.Dinero(max(r.total, r.comerciante.valor)))
	local partes = {}
	if r.comerciante.n > 0 then partes[#partes + 1] = format(L["Al comerciante: %s."], M.Dinero(r.comerciante.valor)) end
	if r.subasta.n > 0 then partes[#partes + 1] = format(L["A la subasta: %s."], M.Dinero(r.subasta.valor)) end
	if r.oficio.n > 0 then partes[#partes + 1] = format(L["Guarda %d para tus oficios."], r.oficio.n) end
	d.texto = #partes > 0 and table.concat(partes, " ") or L["Todo lo que llevas se queda contigo."]
	return d
end

function Pu.Compro()
	local Co = M.Comprar
	local l = Co and llamar(Co.Lista) or {}
	local n = Co and Co.Cuantas(l) or 0
	local d = { sobre = L["¿Qué compro?"], tono = "exito", lineas = LINEAS, uso = "puerta.compro",
		accion = { texto = L["Ver ofertas"], icono = "ic-buscar", alClic = function() N.Abrir(M.ID) end } }
	if n == 0 then
		d.tono = "neutro"
		d.titulo = L["Nada que comprar ahora"]
		d.texto = #l > 0 and l[1].texto or L["Aquí salen las gangas de la subasta, lo barato de un comerciante y lo que te falta de tu lista."]
		return d
	end
	d.titulo = N.Plural(n, L["%d oferta para ti"], L["%d ofertas para ti"])
	local e
	for _, x in ipairs(l) do if x.decision == "comprar" then e = x break end end
	d.texto = e and (tostring(e.titulo) .. ": " .. tostring(e.texto or "")) or nil
	return d
end

function Pu.MenuVuelta(dueno)
	local H = hacer()
	if not (H and H.Rato) then return end
	local ops = {}
	for _, m in ipairs(H.RATOS or { 30, 60 }) do
		ops[#ops + 1] = { valor = m, texto = format(L["Un rato de %d min"], m), icono = "ic-reloj" }
	end
	K.Menu(dueno, ops, nil, function(m)
		local ok, por = H.Rato(m)
		if ok == false and por then N.Imprimir(por) end
	end, 200)
end

function Pu.Oro()
	local H = hacer()
	local d = { sobre = L["¿Dónde hago oro?"], tono = "oro", lineas = LINEAS, uso = "puerta.oro" }
	if not H then return nil end
	local o = llamar(H.Oro)
	if type(o) ~= "table" then
		local m = H.Mirada and H.Mirada()
		d.tono = "neutro"
		if type(m) == "table" and m.desde and not m.oro then
			d.titulo = L["Aquí no veo dónde cazar a tu nivel"]
			d.texto = L["Muévete a una zona de tu nivel y vuelvo a buscar."]
		else
			d.titulo = L["Buscando dónde hacer oro…"]
			d.texto = L["Mido los caminos desde donde estás."]
		end
		return d
	end
	-- («unas 5 de oro por hora»: la cifra, arriba; el lugar, abajo)
	d.titulo = mayuscula(o.cifra or "")
	d.texto = format(L["%s, a %d min."], o.titulo or "", o.minutos or 1) .. (o.top and (" " .. o.top) or "")
	d.accion = type(o.ir) == "function" and { texto = L["Llévame"], icono = "ic-seguir", alClic = function() K.Llamar(o.ir) end } or nil
	if H.Rato then d.secundaria = { texto = L["Una vuelta de oro"], alClic = function(b) Pu.MenuVuelta(b) end } end
	return d
end

-- 1.8.3 (41): UNA línea con el número de hoy: «Hoy tus oficios te dejarían ~4 de oro», con el botón de la mejor manera.
-- Sale de la cuenta única (AlfaComercio.Valor): lo que puedes fabricar con lo que ya tienes (la ganancia de
-- M.Fabricar) y lo que traes para vender (AlVender.Reparto). Un promedio, así que dice «~»; sin nada, no sale.
--   Pu.Numero() -> { total, fabricar, vender, mejor = "fabricar" | "vender" } | nil
function Pu.Numero()
	local fab, vend = 0, 0
	if M.Fabricar then
		local lista = M.Fabricar({ soloMias = true })
		for _, x in ipairs(type(lista) == "table" and lista or {}) do fab = fab + (x.total or 0) end
	end
	local r = M.AlVender and llamar(M.AlVender.Reparto)
	if type(r) == "table" and r.total then vend = max(r.total, (r.comerciante and r.comerciante.valor) or 0) end
	if fab <= 0 and vend <= 0 then return nil end
	return { total = fab + vend, fabricar = fab, vender = vend, mejor = fab >= vend and "fabricar" or "vender" }
end

function Pu.TarjetaNumero()
	local n = Pu.Numero()
	if not n then return nil end
	local d = { tono = "oro", lineas = 2, uso = "puerta.numero", titulo = format(L["Hoy tus oficios te dejarían ~%s"], M.Dinero(n.total)) }
	if n.mejor == "fabricar" then
		d.texto = L["Lo que más: fabricar con lo que ya tienes."]
		d.accion = { texto = L["Fabricar y ganar"], icono = "ic-oficios", alClic = function() if M.VentanaOficios then M.VentanaOficios.Abrir() end end }
	else
		d.texto = L["Lo que más: vender lo que traes."]
		d.accion = { texto = L["Ver qué vender"], icono = "ic-comercio", alClic = function() N.Abrir(M.ID) end }
	end
	return d
end

function Pu.Tarjetas()
	local out = {}
	for _, f in ipairs({ Pu.Vendo, Pu.Compro, Pu.Oro }) do
		N.Respiro() -- (1.9.1: las tres juntas, 20 ms la primera vez)
		local d = llamar(f)
		if type(d) == "table" then out[#out + 1] = d end
	end
	return out
end
