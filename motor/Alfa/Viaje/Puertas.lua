-- Alfa - Viaje: las puertas entre pedazos del mapa a pie (1.5.8). toxic3000 / La Jauría. GPL-3.0.
--
-- La búsqueda por niveles (la idea de HPA*: Botea, Müller y Schaeffer, 2004; escrita aquí desde su
-- descripción, con los nombres y los datos de Alfa). El mapa a pie (Senderos) va en pedazos de 64x64
-- celdas (533 yd). Una PUERTA es un nodo del borde de un pedazo por donde se pasa al de al lado: los
-- pasos que cruzan el borde entre dos pedazos se juntan en tramos seguidos (por el mismo piso, unidos
-- paso a paso de los dos lados), partidos cada TRAMO celdas, y el paso de en medio de cada tramo da una
-- puerta a cada lado. Dentro de cada pedazo se sabe lo que cuesta ir de cada puerta a las de su mismo
-- grupo (las partes unidas por dentro del pedazo) sin salir de él, con el costo del juego. Con eso la
-- búsqueda de arriba (Buscador.lua) recorre puertas, no celdas: una caminata de 6 km toca unos miles de
-- puertas en vez de cientos de miles de celdas; la forma de la ruta sale al instante y el camino fino se
-- arma pedazo a pedazo.
--
-- De dónde salen: un paquete a pedido por continente (AlfaSenderos.PUERTAS[mapa], ~1 MB, lo arma
-- tools/senderos_puertas.py: formato en docs/notas-1.5.8/senderos.md §4) que llama
-- AlfaSenderos.AgregarPuertas. Se carga como una franja: en su propio cuadro, nunca en combate ni
-- recién entrado. Sin él (un paquete de antes, el banco) Pu.Armar las saca en Lua de los pedazos con
-- las mismas reglas (lento: para el banco y las herramientas; en el juego solo si Pu.armarSiFalta).
--
--   Pu.De(mapa, clave) -> g | nil   (g.n, g.ids[i], g.idx[id], g.ady[i] = { id, costo, id, costo, ... })
--   Pu.Hay(mapa) -> bool            (¿hay grafo de ese mapa, cargado o por cargar?)
--   Pu.Cargar(mapa) -> bool         Pu.Armar(mapa, clave) -> g      Pu.Texto(g, mapa, clave) -> texto
--   AlfaSenderos.AgregarPuertas(mapa, { [clave] = texto }, version)

local V, B = AlfaViaje, AlfaBase
local P = V._p
local Se = P.Senderos

local type, pairs, ipairs, next, tonumber, rawget, pcall, floor, abs, sqrt, min, max =
	type, pairs, ipairs, next, tonumber, rawget, pcall, math.floor, math.abs, math.sqrt, math.min, math.max
local huge = math.huge
local concat = table.concat

local Pu = {}
P.Puertas = Pu

local CAPAS, DR, DC = Se.CAPAS, Se.DR, Se.DC
local TRAMO = 16      -- celdas: un tramo de borde más largo se parte (una puerta cada 16 celdas como mucho)
local CUARTOS = 4     -- los costos van en cuartos de yarda-costo
local VERSION = 1     -- la del grafo (el byte de cada pedazo y el tercer valor de AgregarPuertas)
local MAX_GRAFOS = 320 -- pedazos de puertas leídos a la vez (luego se olvida la mitad menos usada)
Pu.TRAMO, Pu.VERSION = TRAMO, VERSION

local crudoP = {}   -- [mapa] = { { [clave] = texto }, ... } (las tablas del paquete, sin copiar)
local pedido = {}   -- [mapa] = true: ya se pidió su paquete (una vez por sesión)
local leidos, nLeidos = {}, 0 -- [mapa * 4096 + clave] = g | false
Pu.soloArmados = {} -- [mapa] = true: lo que hay de ese mapa lo armó el banco (Pu.Armar), no el paquete
local uso, tic = {}, 0
Pu.medidas = { leidos = 0, armados = 0, msArmar = 0, olvidos = 0, cargas = 0 }

AlfaSenderos = AlfaSenderos or {}
function AlfaSenderos.AgregarPuertas(mapa, t, version)
	if type(mapa) ~= "number" or type(t) ~= "table" then return end
	if version ~= nil and version ~= VERSION then return end
	local m = crudoP[mapa]
	if not m then m = {} crudoP[mapa] = m end
	m[#m + 1] = t
	if not (Pu.armadosTabla and Pu.armadosTabla[mapa] == t) then Pu.soloArmados[mapa] = nil end
end

local function paqueteDe(mapa)
	local S = rawget(_G, "AlfaSenderos")
	local t = type(S) == "table" and type(S.PUERTAS) == "table" and S.PUERTAS[mapa]
	return type(t) == "string" and t or nil
end

-- ¿Hay grafo de ese mapa (ya cargado, por cargar, o el banco que lo arma)?
function Pu.Hay(mapa)
	if crudoP[mapa] ~= nil or Pu.armarSiFalta then return true end
	return paqueteDe(mapa) ~= nil and not pedido[mapa]
end
function Pu.Cargado(mapa) return crudoP[mapa] ~= nil end

-- Carga el paquete del grafo de un mapa (una vez; nunca en combate ni recién entrado). -> true si está
function Pu.Cargar(mapa)
	if crudoP[mapa] then return true end
	local paq = paqueteDe(mapa)
	if not paq or pedido[mapa] then return false end
	if not Se.PuedeCargar() then return false end
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false end
	pedido[mapa] = true
	local Tr = Se.Tarea()
	local t0 = P.Reloj()
	pcall(f, paq) -- trampa: ok (LoadAddOn, del juego)
	local dt = P.Reloj() - t0
	-- 1.6.1: se mide como paquete (N.Tarea.Carga), no como trabajo de fondo que se pasó
	if Tr and Tr.Carga then Tr.Carga(paq, t0) end
	Pu.medidas.cargas = Pu.medidas.cargas + 1
	Pu.medidas.msCargar = (Pu.medidas.msCargar or 0) + dt
	Se.calma = P.Ahora() + 0.5
	return crudoP[mapa] ~= nil
end

-- (dentro de una búsqueda: pide el paquete y espera a que su repartidor lo cargue en el cuadro que
-- sigue) -> true (llegó) | false (no llegará) | nil (todavía no)
local function traerPaquete(mapa)
	if crudoP[mapa] then return true end
	if not paqueteDe(mapa) or pedido[mapa] then return false end
	if P.sincrono then return Pu.Cargar(mapa) end
	local Ri = Se.Ritmo
	local t = Ri.tarea
	if not (Se.EnLaBusqueda() and t) then return nil end
	t.puertas = mapa
	coroutine.yield()
	Ri.t0 = P.Reloj()
	return crudoP[mapa] ~= nil
end

local function textoDe(mapa, clave)
	local m = crudoP[mapa]
	if not m then return nil end
	for k = 1, #m do
		local s = m[k][clave]
		if s then return s end
	end
	return nil
end

-- Lo leído: g = { n, mapa, clave, ids = { id }, idx = { [id] = i }, ady = { [i] = { id, costo, ... } } }
local function nuevo(mapa, clave)
	return { n = 0, mapa = mapa, clave = clave, ids = {}, idx = {}, ady = {} }
end
local function agregarPuerta(g, id)
	local i = g.idx[id]
	if i then return i end
	i = g.n + 1
	g.n = i
	g.ids[i], g.idx[id], g.ady[i] = id, i, {}
	return i
end
local function unir(g, i, id2, costo)
	local a = g.ady[i]
	for k = 1, #a, 2 do
		if a[k] == id2 then
			if costo < a[k + 1] then a[k + 1] = costo end
			return
		end
	end
	a[#a + 1] = id2
	a[#a + 1] = costo
end

-- Leer el texto de un pedazo (docs/notas-1.5.8/senderos.md §4): versión, grupos y, por grupo, sus
-- puertas (nodo en 2 bytes, cruces) y el costo entre cada par. Cede a la mitad si se gastó el
-- presupuesto de la búsqueda (un pedazo de ciudad trae cientos de pares): guarda el lector.
local function pausa(L)
	local Ri = Se.Ritmo
	if Se.EnLaBusqueda() and P.Reloj() - Ri.t0 > Ri.ms then
		local a, b, c, d = L.Guardar()
		Se.Ceder()
		L.Poner(a, b, c, d)
	end
end
local function decodificar(mapa, clave, s)
	local L = Se.Lector
	L.De(s)
	local sig, varint = L.Sig, L.Varint
	local ver = sig()
	if ver ~= VERSION then return false end
	local g = nuevo(mapa, clave)
	local pr, pc = floor(clave / 64), clave % 64
	local ids, ady = g.ids, g.ady
	local nG = varint()
	for _ = 1, nG do
		local k = varint()
		local primera = g.n + 1
		for _ = 1, k do
			local lo, hi = sig(), sig()
			local nodo = lo + hi * 256
			local cel, capa = floor(nodo / CAPAS), nodo % CAPAS
			local R, C = pr * 64 + floor(cel / 64), pc * 64 + cel % 64
			local i = agregarPuerta(g, Se.IdDe(R, C, capa))
			local a = ady[i]
			local m = sig()
			for _ = 1, m do
				local e = sig()
				local d, k2 = e % 8, floor(e / 8)
				a[#a + 1] = Se.IdDe(R + DR[d], C + DC[d], k2)
				a[#a + 1] = varint() / CUARTOS
			end
			if i % 8 == 0 then pausa(L) end
		end
		-- (cada par sale una sola vez: se agrega sin buscar repetidos)
		local ultima = g.n
		for i = primera, ultima - 1 do
			local ai = ady[i]
			for j = i + 1, ultima do
				local c = varint() / CUARTOS
				ai[#ai + 1] = ids[j]
				ai[#ai + 1] = c
				local aj = ady[j]
				aj[#aj + 1] = ids[i]
				aj[#aj + 1] = c
			end
			pausa(L)
		end
	end
	return g
end

-- 1.5.10: los atajos de un pedazo (lo que cuesta ir de una puerta a otra dejándote caer en medio): un solo sentido.
-- AlfaSenderos.AgregarAtajos(mapa, { [clave] = "de:a.costo,a.costo ..." }) (base 36: nodos de la puerta; costo en yardas)
local atajos = {}
function AlfaSenderos.AgregarAtajos(mapa, t)
	if type(mapa) == "number" and type(t) == "table" then atajos[mapa] = t end
end
local function conAtajos(g, mapa, clave)
	local s = g and atajos[mapa] and atajos[mapa][clave]
	if not s then return g end
	local function id(w)
		local v = tonumber(w, 36)
		local capa = v % CAPAS
		local cel = (v - capa) / CAPAS
		return Se.IdDe(floor(clave / 64) * 64 + floor(cel / 64), clave % 64 * 64 + cel % 64, capa)
	end
	for a, resto in s:gmatch("(%w+):(%S+)") do
		local i = g.idx[id(a)]
		if i then
			local l = g.ady[i]
			for b, costo in resto:gmatch("(%w+)%.(%w+)") do
				local ib = id(b)
				if g.idx[ib] then l[#l + 1], l[#l + 2] = ib, tonumber(costo, 36) end
			end
		end
	end
	return g
end

local function olvidarMitad()
	local ids = {}
	for k, v in pairs(leidos) do if v then ids[#ids + 1] = k end end
	table.sort(ids, function(a, b) return (uso[a] or 0) < (uso[b] or 0) end)
	for i = 1, floor(#ids / 2) do
		leidos[ids[i]], uso[ids[i]] = nil, nil
		nLeidos = nLeidos - 1
	end
	Pu.medidas.olvidos = Pu.medidas.olvidos + 1
end

local armar -- abajo
local VACIO = {}
-- Las puertas de un pedazo | nil (sin grafo: se busca plano)
function Pu.De(mapa, clave)
	local id = mapa * 4096 + clave
	local g = leidos[id]
	if g ~= nil then
		tic = tic + 1
		uso[id] = tic
		return g or nil
	end
	local s = textoDe(mapa, clave)
	if not s and not crudoP[mapa] then
		-- (el paquete del grafo todavía no llega: dentro de una búsqueda se pide y se espera)
		local llego = traerPaquete(mapa)
		if llego == nil and not Pu.armarSiFalta then return nil end -- (todavía no: nada se anota)
		if llego then s = textoDe(mapa, clave) end
	end
	if s then
		g = conAtajos(decodificar(mapa, clave, s), mapa, clave)
	elseif crudoP[mapa] and not Pu.armarSiFalta and not Pu.soloArmados[mapa] then
		-- (con el paquete: un pedazo que no sale no tiene puertas)
		g = nuevo(mapa, clave)
	elseif Pu.armarSiFalta then
		g = armar(mapa, clave)
		-- (el banco: lo armado queda como si viniera en el paquete, para las vueltas que siguen)
		if g and Pu.guardarArmado then
			local t = Pu.armadosTabla and Pu.armadosTabla[mapa]
			if not t then
				t = {}
				Pu.armadosTabla = Pu.armadosTabla or {}
				Pu.armadosTabla[mapa] = t
				-- (solo lo armado aquí: un pedazo que falta no es «sin puertas», es «no se armó»)
				if not crudoP[mapa] then Pu.soloArmados[mapa] = true end
				AlfaSenderos.AgregarPuertas(mapa, t, VERSION)
			end
			t[clave] = Pu.Texto(g, mapa, clave)
		end
	else
		g = false
	end
	-- (mientras se leía, otra búsqueda pudo dejarlo)
	if leidos[id] ~= nil then return leidos[id] or nil end
	if nLeidos >= MAX_GRAFOS then olvidarMitad() end
	leidos[id] = g or false
	if g then
		nLeidos = nLeidos + 1
		tic = tic + 1
		uso[id] = tic
		Pu.medidas.leidos = Pu.medidas.leidos + 1
	end
	return g or nil
end

-- La puerta de un nodo (su pedazo y su índice) -> g, i | nil
function Pu.DeNodo(mapa, id)
	local R, C = Se.DeId(id)
	local g = Pu.De(mapa, Se.ClaveDe(R, C))
	if not g then return nil end
	local i = g.idx[id]
	if not i then return nil end
	return g, i
end

function Pu.Leidos() return nLeidos end
function Pu.Soltar()
	leidos, nLeidos, uso = {}, 0, {}
end
Se.AlOlvidar[#Se.AlOlvidar + 1] = function(solo)
	Pu.Soltar()
	if not solo then atajos = {} crudoP, pedido = {}, {} Pu.armadosTabla = nil Pu.soloArmados = {} end
end

---------------------------------------------------------------------------
-- Armar las puertas de un pedazo en Lua (las reglas de tools/senderos_puertas.py)
---------------------------------------------------------------------------
-- ¿Dos nodos se unen por un lado? (de a hacia b)
local function seUnen(mapa, a, b)
	local R, C, k = Se.DeId(a)
	local si = false
	Se.Vecinos(mapa, R, C, k, function(R2, C2, k2) if Se.IdDe(R2, C2, k2) == b then si = true end end)
	return si
end

-- Los lados que cruzan del pedazo `clave` a otro: { { a, b, d, costo, claveB }, ... } (a dentro, b fuera)
local function crucesDe(mapa, clave)
	local pr, pc = floor(clave / 64), clave % 64
	local out = {}
	local capas = {}
	local vistos = {}
	local function celdaBorde(R, C)
		local key = R * 4096 + C
		if vistos[key] then return end
		vistos[key] = true
		local n = Se.CapasDe(mapa, R, C, capas)
		for q = 1, n do
			local k = capas[q]
			local fl = Se.Bandera(mapa, R, C, k)
			if fl then
				local a = Se.IdDe(R, C, k)
				Se.Vecinos(mapa, R, C, k, function(R2, C2, k2, d)
					local cb = Se.ClaveDe(R2, C2)
					if cb ~= clave then
						local fl2 = Se.Bandera(mapa, R2, C2, k2)
						if fl2 then
							local cp = Se.CostoPaso(mapa, R, C, k, R2, C2, k2, d)
							if cp then out[#out + 1] = { a, Se.IdDe(R2, C2, k2), d, cp, cb } end
						end
					end
				end)
			end
		end
	end
	for t = 0, 63 do
		celdaBorde(pr * 64, pc * 64 + t)
		celdaBorde(pr * 64 + 63, pc * 64 + t)
		celdaBorde(pr * 64 + t, pc * 64)
		celdaBorde(pr * 64 + t, pc * 64 + 63)
	end
	return out
end

-- Los tramos de cruces y su puerta (el lado de en medio). Iguales vistos desde los dos pedazos: se
-- ordenan por la punta del pedazo de clave menor («a» canónica), por pareja de capas, a lo largo del
-- borde; un tramo sigue mientras las dos puntas se unen paso a paso con las del lado anterior.
-- -> { { a (de este pedazo), b (del otro), costo }, ... } (las puertas de este pedazo y su cruce)
local function puertasDe(mapa, clave, cruces)
	local grupos = {}
	for _, x in ipairs(cruces) do
		local a, b, cb = x[1], x[2], x[5]
		local ca, cbb = a, b
		if cb < clave then ca, cbb = b, a end -- (canónica: la punta del pedazo de clave menor primero)
		local Ra, Ca, ka = Se.DeId(ca)
		local Rb, Cb, kb = Se.DeId(cbb)
		local claveMenor, claveMayor = min(clave, cb), max(clave, cb)
		local llave = claveMenor * 4096 * 64 + claveMayor * 64 + ka * 8 + kb
		local gr = grupos[llave]
		if not gr then gr = {} grupos[llave] = gr end
		-- (a lo largo del borde: la fila si los pedazos están lado a lado, la columna si uno sobre otro)
		local lado = floor(claveMenor / 64) == floor(claveMayor / 64)
		local pos = lado and (Ra * 4096 + Rb) or (Ca * 4096 + Cb)
		gr[#gr + 1] = { pos, ca, cbb, x[4], ca == a }
	end
	local out = {}
	local llaves = {}
	for k in pairs(grupos) do llaves[#llaves + 1] = k end
	table.sort(llaves)
	for _, llave in ipairs(llaves) do
		local gr = grupos[llave]
		table.sort(gr, function(p, q)
			if p[1] ~= q[1] then return p[1] < q[1] end
			return p[2] < q[2]
		end)
		-- (un lado de una misma celda a varias del otro lado, E/NE/SE, sigue el tramo; el tramo se
		-- parte cada TRAMO celdas distintas del lado canónico)
		local ini, celdas = 1, 1
		local function cerrar(fin)
			local m = floor((ini + fin) / 2)
			local x = gr[m]
			if x[5] then out[#out + 1] = { x[2], x[3], x[4] } else out[#out + 1] = { x[3], x[2], x[4] } end
		end
		for k = 2, #gr + 1 do
			local x, y = gr[k - 1], gr[k]
			local sigue = false
			if y then
				local mismaA, mismaB = y[2] == x[2], y[3] == x[3]
				local unidaA = mismaA or seUnen(mapa, x[2], y[2])
				local unidaB = mismaB or seUnen(mapa, x[3], y[3])
				if unidaA and unidaB then
					if mismaA then
						sigue = true
					elseif celdas < TRAMO then
						sigue = true
						celdas = celdas + 1
					end
				end
			end
			if not sigue then
				cerrar(k - 1)
				ini, celdas = k, 1
			end
		end
	end
	return out
end

-- Arma las puertas de un pedazo (Dijkstra desde cada puerta sin salir del pedazo) -> g | false
-- (g.grupo[i]: el grupo de cada puerta, las partes unidas por dentro del pedazo)
armar = function(mapa, clave)
	local t0 = P.Reloj()
	local p = Se.Leer(mapa, clave)
	if not p then return false end
	local cruces = crucesDe(mapa, clave)
	local g = nuevo(mapa, clave)
	g.grupo = {}
	if #cruces == 0 then return g end
	local ps = puertasDe(mapa, clave, cruces)
	for _, x in ipairs(ps) do
		local i = agregarPuerta(g, x[1])
		unir(g, i, x[2], x[3])
	end
	local zonas = {}
	for i = 1, g.n do
		local R, C, k = Se.DeId(g.ids[i])
		zonas[i] = Se.ZonaDe(mapa, R, C, k) or 0
	end
	-- (los grupos: de cada puerta sin grupo, las que alcanza su Dijkstra dentro del pedazo)
	local ng = 0
	for i = 1, g.n do
		local R, C, k = Se.DeId(g.ids[i])
		if not g.grupo[i] then ng = ng + 1 g.grupo[i] = ng end
		-- (solo las de después en su misma zona unida: a las otras no se llega, y lo de las de antes
		-- ya se sabe: el costo es el mismo en las dos direcciones)
		local faltan = 0
		for j = i + 1, g.n do if zonas[j] == zonas[i] then faltan = faltan + 1 end end
		if faltan > 0 then
			local idx = g.idx
			local o = { mapa = mapa, ini = { { R, C, k, 0 } }, W = 0, dentro = clave }
			o.alCerrar = function(id, gc)
				local j = idx[id]
				if j and j > i then
					unir(g, i, id, floor(gc * CUARTOS + 0.5) / CUARTOS)
					g.grupo[j] = g.grupo[j] or g.grupo[i]
					faltan = faltan - 1
					if faltan <= 0 then return true end
				end
			end
			Se.Buscar(o)
			Se.SoltarBusqueda(o)
		end
	end
	-- (simétrico: lo menor de las dos direcciones)
	for i = 1, g.n do
		local a = g.ady[i]
		for q = 1, #a, 2 do
			local j = g.idx[a[q]]
			if j then unir(g, j, g.ids[i], a[q + 1]) end
		end
	end
	Pu.medidas.armados = Pu.medidas.armados + 1
	Pu.medidas.msArmar = Pu.medidas.msArmar + (P.Reloj() - t0)
	return g
end
Pu.Armar = armar

-- El texto de un pedazo en el formato del paquete (para el banco y las herramientas)
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64(bytes)
	local out = {}
	for k = 1, #bytes, 3 do
		local a, b, c = bytes[k], bytes[k + 1] or 0, bytes[k + 2] or 0
		local v = a * 65536 + b * 256 + c
		local q1, q2, q3, q4 = floor(v / 262144) % 64, floor(v / 4096) % 64, floor(v / 64) % 64, v % 64
		out[#out + 1] = B64:sub(q1 + 1, q1 + 1) .. B64:sub(q2 + 1, q2 + 1)
			.. (bytes[k + 1] and B64:sub(q3 + 1, q3 + 1) or "=") .. (bytes[k + 2] and B64:sub(q4 + 1, q4 + 1) or "=")
	end
	return concat(out)
end
local function pVarint(n, out)
	while true do
		local b = n % 128
		n = floor(n / 128)
		if n > 0 then out[#out + 1] = b + 128 else out[#out + 1] = b return end
	end
end
function Pu.Texto(g, mapa, clave)
	local pr, pc = floor(clave / 64), clave % 64
	-- los grupos (si no vienen: las partes unidas por los lados de dentro)
	local grupo = g.grupo
	if not grupo then
		grupo = {}
		local ng = 0
		for i = 1, g.n do
			if not grupo[i] then
				ng = ng + 1
				local pila = { i }
				grupo[i] = ng
				while #pila > 0 do
					local u = table.remove(pila)
					local a = g.ady[u]
					for q = 1, #a, 2 do
						local j = g.idx[a[q]]
						if j and not grupo[j] then grupo[j] = ng pila[#pila + 1] = j end
					end
				end
			end
		end
	end
	local porGrupo, orden = {}, {}
	for i = 1, g.n do
		local R, C, k = Se.DeId(g.ids[i])
		local gr = grupo[i]
		if not porGrupo[gr] then porGrupo[gr] = {} orden[#orden + 1] = gr end
		local l = porGrupo[gr]
		l[#l + 1] = { ((R - pr * 64) * 64 + (C - pc * 64)) * CAPAS + k, i }
	end
	table.sort(orden)
	local bytes = { VERSION }
	pVarint(#orden, bytes)
	for _, gr in ipairs(orden) do
		local l = porGrupo[gr]
		table.sort(l, function(a, b) return a[1] < b[1] end)
		pVarint(#l, bytes)
		for _, o in ipairs(l) do
			bytes[#bytes + 1] = o[1] % 256
			bytes[#bytes + 1] = floor(o[1] / 256)
			local i = o[2]
			local R, C = Se.DeId(g.ids[i])
			local cr = {}
			local a = g.ady[i]
			for q = 1, #a, 2 do
				local R2, C2, k2 = Se.DeId(a[q])
				if Se.ClaveDe(R2, C2) ~= clave then
					local d
					for dd = 0, 7 do if R + DR[dd] == R2 and C + DC[dd] == C2 then d = dd end end
					if d then cr[#cr + 1] = { d + 8 * k2, floor(a[q + 1] * CUARTOS + 0.5) } end
				end
			end
			bytes[#bytes + 1] = #cr
			for _, c in ipairs(cr) do
				bytes[#bytes + 1] = c[1]
				pVarint(c[2], bytes)
			end
		end
		for x = 1, #l - 1 do
			local a = g.ady[l[x][2]]
			for y = x + 1, #l do
				local idj = g.ids[l[y][2]]
				local c = 0
				for q = 1, #a, 2 do if a[q] == idj then c = floor(a[q + 1] * CUARTOS + 0.5) break end end
				pVarint(c, bytes)
			end
		end
	end
	return base64(bytes)
end
