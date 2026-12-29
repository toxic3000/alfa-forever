-- Alfa - Rutas: «Hacer oro» (1.5.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Dónde te conviene cazar para hacer oro, según dónde estás, tu nivel y tu bando. La lista de lugares
-- viene hecha en los datos de Alfa («caza», tools/datos.py, de VMaNGOS y CMaNGOS): grupos de enemigos
-- normales (nada de élites ni de pueblos) y lo que dejan en una hora, vendido a un comerciante. Aquí
-- solo se elige: enemigos de tu nivel (de 6 menos a 2 más), nunca en tierra del otro bando, y el que
-- más te deja en un rato contando ir y volver (N.Viaje: vuelos, barcos y a pie); por eso gana lo que
-- está cerca. Es un cálculo, no una promesa: así se dice.
--
--   Oro.Lista() -> { { c, wx, wy, zona, desde, hasta, porHora, lado, pnj = { id, ... } }, ... }
--   Oro.Mejor(punto, ceder) -> lugar | nil
--       punto = { map, x, y } (de fábrica, donde estás); ceder: el de la tarea (Tareas.lua), porque
--       mide varios viajes. lugar = { map, x, y, c, wx, wy, zona, porHora (cobre), segundos, pnj }
--   Oro.Conocidos(lugar, cuantos) -> "Pantera joven y Tigre joven" (los que el juego ya conoce) | nil
--   Oro.Nombre(lugar, cuantos) -> lo mismo, o "Enemigos de Tierras Altas de Arathi"
--   Oro.Cifra(cobre) -> "unas 4 de oro por hora"
--
-- 1.7.0 (E10): con los precios de TU reino. La cifra de los datos es lo que deja un rato de caza
-- vendiéndolo todo al comerciante (monedas, lo que suelta y lo «de todo el mundo»). Ahora se le suma
-- lo que de verdad vale lo que sueltan sus criaturas (D1: Alfa_Datos_Botin, todo su botín con su %;
-- nunca se carga en combate) con la cuenta única del valor (AlfaComercio.Valor: la subasta si ahí se
-- vende, si no el comerciante), y su piel si desuellas y te alcanza la habilidad. Se dicen las 3 cosas
-- que más dejan. Entre los 3 mejores (los que dejan al menos REPARTIR_CERCA del mejor) se reparte:
-- cada quien tiene el suyo del día, para no mandar a todos al mismo lugar. Nunca élites (AD.Alto),
-- tierra del otro bando ni una zona que te queda alta (AlfaRuta.Riesgo).
--   lugar.porHora = la cifra con tus precios; lugar.base = la de los datos (al comerciante);
--   lugar.top = { { id, porHora, donde }, ... } (hasta 3) ; lugar.piel = cobre por hora de la piel | nil
--   lugar.conPrecios = true si algún precio de tu subasta cuenta ; lugar.opciones = cuántos había para repartir
--   lugar.seguro (1.9.8) = lo mismo, contando la subasta solo con precios de confianza: contra lo que ganas tú (VueltaOro.lua)
--   Oro.Valor(lugar, nivel) -> porHora, top, piel, conPrecios, seguro   (la cuenta, para el banco)
--   Oro.TextoTop(lugar) -> "Lo que más deja: Piel ligera y Colmillo" | nil
--   Oro.Comparar(lugar, medido) -> { calculo, medido, diferencia (fracción), dentro (±30 %) } | nil
--       medido: lo de AlfaComercio.OroPorHora() (el KPI: el cálculo contra lo que ganas cazando)

local ADDON, M = ...
local L, N = M.L, M.N
local O = {}
M.Oro = O

local type, ipairs, tonumber, tostring, rawget, pcall = type, ipairs, tonumber, tostring, rawget, pcall
local floor, max, min, format = math.floor, math.max, math.min, string.format

O.ABAJO, O.ARRIBA = 6, 2 -- niveles: de 6 menos que tú a 2 más
local MEDIR = 6 -- a cuántos de los mejores se les mide el viaje de verdad
local MIRAR = 24 -- cuántos se revisan a lo más para encontrar esos
local RATO = 2700 -- segundos: un rato de caza (45 min)
local MAS_ALTO = 0.12 -- por cada nivel que te saquen, tardas más en cada uno

local function AD() return rawget(_G, "AlfaDatos") end
local function nada() end

---------------------------------------------------------------------------
-- Los lugares
---------------------------------------------------------------------------

local lista
function O.Lista(ceder)
	if lista then return lista end
	local D = AD()
	if not (D and D.Recorrer and D.Cargar and D.Cargar()) then return nil end
	local l, n = {}, 0
	D.Recorrer("caza", function(_, bloque, desde, hasta)
		n = n + 1
		if ceder and n % 20 == 0 then ceder() end
		local f, i = {}, 0
		for campo in (bloque:sub(desde, hasta - 1) .. ";"):gmatch("([^;]*);") do
			i = i + 1
			f[i] = campo
		end
		local e = { c = tonumber(f[1]), wx = tonumber(f[2]), wy = tonumber(f[3]), zona = tonumber(f[4]), desde = tonumber(f[5]),
			hasta = tonumber(f[6]), porHora = tonumber(f[7]), lado = (f[8] == "1" and "A") or (f[8] == "2" and "H") or nil,
			pnj = {} }
		for id in (f[10] or ""):gmatch("%d+") do e.pnj[#e.pnj + 1] = tonumber(id) end
		if e.c and e.wx and e.wy and e.zona and e.desde and e.hasta and e.porHora then l[#l + 1] = e end
	end)
	lista = l
	return l
end

local function miLado()
	local f = UnitFactionGroup and N.Leer(UnitFactionGroup("player"))
	return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

-- ¿Es para ti? Tu nivel, tu bando y nunca en tierra del otro.
function O.Vale(e, nivel, lado)
	if e.desde < nivel - O.ABAJO or e.hasta > nivel + O.ARRIBA then return false end
	if e.lado and lado and e.lado ~= lado then return false end
	local D = AD()
	local dueno = D and D.BandoZona and D.BandoZona(e.zona)
	return not (dueno and lado and dueno ~= lado)
end

-- Cuánto te conviene: lo que deja, menos lo que cuesta ir y volver y lo que te saquen de nivel.
local function valor(e, seg, nivel, porHora)
	local arriba = max(0, (e.desde + e.hasta) / 2 - nivel + 1)
	return (porHora or e.porHora) * (1 - MAS_ALTO * arriba) * max(0.02, 1 - 2 * seg / RATO)
end

---------------------------------------------------------------------------
-- 1.7.0 (E10): con los precios de tu reino
---------------------------------------------------------------------------

O.MUERTES = 80 -- enemigos por hora (45 s cada uno: la cuenta de tools/datos.py)
O.REPARTIR, O.REPARTIR_CERCA = 3, 0.8
O.TOP = 3
local DESUELLO = 393

-- Lo que vale un objeto para ti y lo que paga el comerciante (lo que ya cuenta la cifra de los datos).
-- Un objeto que el juego aún no trae: el precio de comerciante del catálogo de Alfa, si está cargado.
local function precioDe(id)
	local C = rawget(_G, "AlfaComercio")
	local ok, v = false, nil
	if C and type(C.Valor) == "function" then ok, v = pcall(C.Valor, id) end
	v = ok and type(v) == "table" and v or nil
	local venta = v and v.conocido and (tonumber(v.venta) or 0) or nil
	if not venta then
		local D = AD()
		local okO, o = false, nil
		if D and D.ObjetosListos and D.ObjetosListos() and D.Objeto then okO, o = pcall(D.Objeto, id) end
		venta = okO and type(o) == "table" and tonumber(o.venta) or 0
		if v and not v.conocido and N.Cliente and N.Cliente.PedirObjeto then pcall(N.Cliente.PedirObjeto, id) end
	end
	if v and v.donde == "subasta" then return v.neto, venta, "subasta", (v.confianza == "alta" or v.confianza == "media") and v.neto or venta end
	if v and v.conocido then return v.neto, venta, v.donde end
	return venta, venta, venta > 0 and "comerciante" or nil
end

-- La habilidad que pide desollar a una criatura de ese nivel (la regla del juego clásico, como Desuello.lua).
local function pidePiel(nivel)
	nivel = tonumber(nivel) or 1
	if nivel < 10 then return 1 end
	if nivel < 20 then return (nivel - 10) * 10 end
	return nivel * 5
end

local function miPiel()
	local Of = M.OficiosGuia
	if not (Of and type(Of.Habilidad) == "function") then return nil end
	local ok, r = pcall(Of.Habilidad, DESUELLO)
	return ok and tonumber(r) or nil
end

-- -> porHora (con tus precios), top, piel (cobre/hora | nil), conPrecios, seguro
-- 1.7.1 (L1): ceder (opcional) = desde una tarea de fondo, una criatura a la vez
function O.Valor(lugar, nivel, ceder)
	local base = M.num(lugar.base or lugar.porHora, 0)
	local D = AD()
	if not (D and D.SueltaDe and D.BotinListo and D.BotinListo()) then return base, {}, nil, false, base end
	local piel = miPiel()
	local porObjeto, donde = {}, {}
	local extra, pielHora, cuantos, conPrecios, seguro = 0, 0, 0, false, 0
	for _, npc in ipairs(lugar.pnj or {}) do
		if ceder then ceder() end
		local ok, r = pcall(D.SueltaDe, npc)
		if ok and type(r) == "table" then
			cuantos = cuantos + 1
			for _, o in ipairs(r.objetos or {}) do
				if not o.mision then
					local neto, venta, dd, sg = precioDe(o.id)
					local pct = (D.PctBotin and D.PctBotin(o) or o.pct or 0) / 100
					local cuantosCae = ((o.min or 1) + (o.max or 1)) / 2
					local porMuerte = pct * cuantosCae
					extra = extra + porMuerte * max(0, neto - venta)
					seguro = seguro + porMuerte * max(0, (sg or neto) - venta)
					if dd == "subasta" then conPrecios = true end
					porObjeto[o.id] = (porObjeto[o.id] or 0) + porMuerte * neto
					donde[o.id] = dd
				end
			end
			if piel and r.desuello and #r.desuello > 0 then
				local okI, info = pcall(D.Info, npc)
				local nv = okI and type(info) == "table" and (info.nivelMax or info.nivelMin) or lugar.hasta
				if piel >= pidePiel(nv) then
					for _, s in ipairs(r.desuello) do
						local neto, _, dd, sg = precioDe(s.id)
						local porMuerte = (s.pct or 0) / 100
						seguro = seguro + porMuerte * (sg or neto)
						pielHora = pielHora + porMuerte * neto
						if dd == "subasta" then conPrecios = true end
						porObjeto[s.id] = (porObjeto[s.id] or 0) + porMuerte * neto
						donde[s.id] = dd
					end
				end
			end
		end
	end
	if cuantos == 0 then return base, {}, nil, false, base end
	-- (el promedio de sus criaturas, como la cifra de los datos)
	local f = O.MUERTES / cuantos
	local top = {}
	for id, c in pairs(porObjeto) do
		if c > 0 then top[#top + 1] = { id = id, porHora = floor(c * f + 0.5), donde = donde[id] } end
	end
	table.sort(top, function(a, b)
		if a.porHora ~= b.porHora then return a.porHora > b.porHora end
		return a.id < b.id
	end)
	for i = #top, O.TOP + 1, -1 do top[i] = nil end
	local piel_ = pielHora > 0 and floor(pielHora * f + 0.5) or nil
	return floor(base + extra * f + (piel_ or 0) + 0.5), top, piel_, conPrecios, floor(base + seguro * f + 0.5)
end

-- Para repartir: el mismo para ti todo el día, distinto entre jugadores.
local function semilla()
	local n = UnitName and N.Leer(UnitName("player"))
	local s = 0
	if type(n) == "string" then for i = 1, #n do s = (s * 31 + n:byte(i)) % 1000003 end end
	local t = type(time) == "function" and time() or 0
	return s + floor(t / 86400)
end
O.Semilla = semilla

-- De una lista ya ordenada (mejor primero): uno de los REPARTIR que dejan al menos REPARTIR_CERCA del mejor.
function O.Repartir(lista, s)
	if #lista == 0 then return nil, 0 end
	local tope = lista[1].v * O.REPARTIR_CERCA
	local k = 1
	for i = 2, min(O.REPARTIR, #lista) do if lista[i].v >= tope then k = i else break end end
	return lista[(M.num(s, semilla()) % k) + 1], k
end

-- ¿Peligro de ir? Una zona que te queda alta, del otro bando o con élites (Peligro.lua y AD.Alto).
local function peligroso(e, map, mx, my, nivel)
	local D = AD()
	if D and D.Alto then
		for _, id in ipairs(e.pnj) do
			local ok, n = pcall(D.Alto, id, nivel)
			if ok and n then return true end
		end
	end
	if D and D.TierraAjena and D.TierraAjena(e.zona) then return true end
	local f = rawget(_G, "AlfaRuta") and AlfaRuta.Riesgo
	if type(f) == "function" then
		local ok, r = pcall(f, { { mapa = map, x = mx, y = my, npc = e.pnj[1] } }, { nivel = nivel })
		if ok and type(r) == "table" then return true end
	end
	return false
end

function O.Mejor(punto, ceder)
	ceder = ceder or nada
	local l = O.Lista(ceder)
	punto = punto or M.Aqui()
	local Cl = N.Cliente
	if not (l and punto and Cl and Cl.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cl.MapaAMundo, punto.map, punto.x, punto.y, punto.f)
	if not (ok and c and type(wx) == "number" and type(wy) == "number") then return nil end
	ceder() -- (1.7.1, L1: la primera vez, leer los ~300 lugares de caza)
	local nivel, lado = M.Indice.Jugador().level, miLado()
	-- Los de tu continente; si ahí no hay ninguno para ti, los del otro (el viaje dice cuál).
	local aqui, lejos = {}, {}
	for i, e in ipairs(l) do
		if i % 20 == 0 then ceder() end
		if O.Vale(e, nivel, lado) then
			if e.c == c then
				local yd = ((e.wx - wx) ^ 2 + (e.wy - wy) ^ 2) ^ 0.5
				local seg = M.SegundosRecta(yd) or 0
				aqui[#aqui + 1] = { e = e, seg = seg, v = valor(e, seg, nivel) }
			else
				lejos[#lejos + 1] = { e = e, seg = RATO, v = valor(e, 0, nivel) }
			end
		end
	end
	local cand = #aqui > 0 and aqui or lejos
	if #cand == 0 then return nil end
	table.sort(cand, function(a, b) return a.v > b.v end)
	local D, V = AD(), N.Viaje
	-- (el botín de cada criatura: a pedido, nunca en combate; sin él, la cifra de los datos)
	if D and D.BotinListo and not D.BotinListo() and D.CargarBotin and not (InCombatLockdown and InCombatLockdown()) then
		ceder(true) -- (1.7.1, L1: un paquete no se parte: va en su propio cuadro)
		pcall(D.CargarBotin)
		ceder(true)
	end
	local medidos = {}
	local ajuste = M.VueltaOro and M.VueltaOro.Factor() or 1 -- (1.7.2, 43: lo que se promete aprende de tus vueltas)
	-- (se miden los MEDIR mejores sin peligro, buscando hasta MIRAR: antes, si los primeros eran peligrosos, no salía nada)
	for i = 1, min(MIRAR, #cand) do
		if #medidos >= MEDIR then break end
		local x = cand[i]
		local e = x.e
		local map, mx, my = D.EnMapa(e.c, e.wx, e.wy, nil, e.zona)
		if map and not peligroso(e, map, mx, my, nivel) then
			local seg = x.seg
			if V and type(V.Estimar) == "function" then
				ceder()
				local okE, s = pcall(V.Estimar, punto, { map = map, x = mx, y = my })
				if okE and type(s) == "number" then seg = s end
				ceder()
			end
			local lugar = { map = map, x = mx, y = my, c = e.c, wx = e.wx, wy = e.wy, zona = e.zona, base = e.porHora,
				segundos = seg, pnj = e.pnj, desde = e.desde, hasta = e.hasta }
			lugar.porHora, lugar.top, lugar.piel, lugar.conPrecios, lugar.seguro = O.Valor(lugar, nivel, ceder)
			lugar.crudo, lugar.porHora = lugar.porHora, floor(lugar.porHora * ajuste + 0.5)
			lugar.seguro = floor(lugar.seguro * ajuste + 0.5)
			lugar.v = valor(e, seg, nivel, lugar.porHora)
			medidos[#medidos + 1] = lugar
		end
		ceder()
	end
	table.sort(medidos, function(a, b) return a.v > b.v end)
	local elegido, k = O.Repartir(medidos)
	if elegido then elegido.opciones, elegido.lista = k, medidos end
	return elegido
end

-- Con palabras: «Lo que más deja: Piel ligera y Colmillo» (lo que el juego ya nombra).
function O.TextoTop(lugar)
	local nombres = {}
	for _, t in ipairs(lugar and lugar.top or {}) do
		local n = M.NombreConocido and M.NombreConocido(t.id)
		if n then nombres[#nombres + 1] = n end
	end
	if #nombres == 0 then return nil end
	local lista = (#nombres == 1 and nombres[1]) or (#nombres == 2 and format(L["%s y %s"], nombres[1], nombres[2]))
		or format(L["%s, %s y %s"], nombres[1], nombres[2], nombres[3])
	return format(L["Lo que más deja: %s."], lista)
end

-- El KPI (E10): el cálculo contra lo que ganas de verdad cazando (OroHora.lua). ±30 % es «dentro».
O.TOLERANCIA = 0.30
function O.Comparar(lugar, medido)
	local calc = lugar and M.num(lugar.porHora, 0) or 0
	local real = type(medido) == "table" and M.num(medido.porHora, 0) or M.num(medido, 0)
	if calc <= 0 or real <= 0 then return nil end
	local dif = (real - calc) / calc
	return { calculo = calc, medido = real, diferencia = dif, dentro = math.abs(dif) <= O.TOLERANCIA }
end

---------------------------------------------------------------------------
-- Con palabras
---------------------------------------------------------------------------

-- Los que el juego ya conoce (los demás se le piden).
function O.Conocidos(lugar, cuantos)
	local D = AD()
	local out = {}
	for _, id in ipairs(lugar.pnj or {}) do
		if #out < (cuantos or 2) and D and D.Nombre then
			local ok, n = pcall(D.Nombre, "pnj", id)
			if ok and type(n) == "string" and n ~= "" then out[#out + 1] = n
			elseif D.PedirNombre then pcall(D.PedirNombre, "pnj", id) end
		end
	end
	if #out < 2 then return out[1] end
	return format(L["%s y %s"], out[1], out[2])
end

function O.Nombre(lugar, cuantos) return O.Conocidos(lugar, cuantos) or format(L["Enemigos de %s"], M.Zona(lugar.map)) end

-- Redondo a propósito: es un cálculo.
function O.Cifra(cobre)
	cobre = M.num(cobre, 0)
	if cobre >= 15000 then return format(L["unas %d de oro por hora"], floor(cobre / 10000 + 0.5)) end
	if cobre >= 9500 then return L["cerca de 1 de oro por hora"] end
	return format(L["unas %d de plata por hora"], max(5, floor(cobre / 500 + 0.5) * 5))
end
