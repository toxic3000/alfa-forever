-- Alfa - Viaje: Senderos, el mapa a pie de Alfa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.5.0 la flecha caminaba por la red de bots de CMaNGOS (Caminos.lua:
-- unos 600 puntos por continente; entre ellos, en línea recta). Desde aquí
-- camina por el mapa a pie propio de Alfa (src/Alfa_Senderos_Este y
-- src/Alfa_Senderos_Kalimdor, uno por continente: se carga el de donde estás; lo arma
-- tools/senderos.py desde el terreno del juego instalado): celdas de 8,33 yd
-- que saben con qué vecinas se unen, armadas de columnas de 1 yd con el
-- terreno, el agua, los edificios y los objetos con los que choca tu personaje.
-- Así la flecha rodea montañas y riscos, cruza por el puente y entra por la
-- puerta, y no te mete al mar ni a la lava.
--
-- La búsqueda (A* sobre las celdas, con un poco de prisa: W) corre en pedazos
-- de pocos ms por cuadro, nunca más de TOPE nodos; lo encontrado se alisa en
-- líneas rectas donde el suelo está abierto. Sin el paquete, en otro mapa o
-- si no hay camino, quien pregunta usa lo de antes (la red de CMaNGOS).
--
--   V.Sendero(c, x1, y1, x2, y2, out) -> puntos, yardas | nil, motivo
--      motivo: "buscando" (vuelve a preguntar: ya va), "sinDatos", "sinCamino", "combate", "lejos"
--   V.SenderosListos(c) -> bool         V.SenderosMedidas() -> { ... } (para /alfa viaje y el banco)
--   AlfaSenderos.Agregar(mapa, { [clave] = texto })   (lo llaman los archivos del paquete)

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, next, tonumber, pcall, rawget, floor, abs, sqrt, max, min =
	type, pairs, ipairs, next, tonumber, pcall, rawget, math.floor, math.abs, math.sqrt, math.max, math.min
local coroutine = coroutine
local tostring = tostring
local huge = math.huge
local byte, char, sub, rep, concat = string.byte, string.char, string.sub, string.rep, table.concat
local unpack = unpack or table.unpack

local Se = {}
P.Senderos = Se

Se.ADDONS = { [0] = "Alfa_Senderos_Este", [1] = "Alfa_Senderos_Kalimdor" }
Se.VERSION = 4
local T = 1600 / 3          -- yardas por pedazo
local CEL = T / 64          -- yardas por celda (8,333)
local DIAG = CEL * 1.41421356
local W = 1.2               -- prisa: la estimación es W * yardas (el camino cuesta 0,8 por yarda). Con 1,2 revisa
                            -- ~3 veces menos celdas que con 0,95 y las rutas salen igual (senderos_revisar --comparar)
local TOPE = 120000         -- nodos por búsqueda
local ENTRANDO, TOPE_ENTRANDO = 30, 2500 -- s tras entrar; nodos: al entrar, un camino muy largo espera (Alfa entra en silencio)
local MS = 3                -- ms por cuadro (1 en combate)
local POR_CUADRO = 400      -- nodos por cuadro como mucho (~3 ms) (también si el reloj del juego no avanza)
local CAPAS = 8
local COSTO = { [0] = 1.0, [1] = 1.3, [2] = 3.0, [3] = 0.8 } -- suelo, agua baja, a nado, camino (se prefiere)
local ATRAS = { [4] = 0, [5] = 1, [6] = 2, [7] = 3 }     -- O, N, NO, NE: los dice la vecina (E, S, SE, SO)
local DR = { [0] = 0, 1, 1, 1, 0, -1, -1, -1 }
local DC = { [0] = 1, 0, 1, -1, -1, 0, -1, 1 }
local MAX_PEDAZOS = 64      -- pedazos abiertos a la vez (luego se olvidan todos)

---------------------------------------------------------------------------
-- El paquete
---------------------------------------------------------------------------
local crudo = {}            -- [mapa] = { { [clave] = texto }, ... } (las tablas de los archivos, sin copiar)
local abiertos, nAbiertos = {}, 0  -- [mapa * 4096 + clave] = pedazo leído | false
local intentado = {}       -- [mapa] = true: ya se pidió su paquete
Se.medidas = { buscadas = 0, halladas = 0, nodos = 0, ms = 0, pedazos = 0 }

AlfaSenderos = AlfaSenderos or {}
function AlfaSenderos.Agregar(mapa, t)
	if type(mapa) ~= "number" or type(t) ~= "table" then return end
	local m = crudo[mapa]
	if not m then m = {} crudo[mapa] = m end
	m[#m + 1] = t -- (sin copiar: cargar el paquete no deja basura)
end

-- Al entrar al juego (o cambiar de mapa con pantalla de carga) se esperan unos
-- segundos antes de cargar el paquete: entrar no pesa más que sin Senderos (mientras,
-- la flecha usa la red de antes y pregunta de nuevo).
local ESPERA_ENTRAR = 8 -- s
local entro = -1000
local precargar
if B.Evento then
	B.Evento("PLAYER_ENTERING_WORLD", function()
		entro = P.Ahora()
		-- (el paquete del continente donde estás se carga solo a los pocos segundos, a su
		-- tiempo: la flecha no paga su carga en el cuadro en que pide un camino)
		if B.Despues then B.Despues(ESPERA_ENTRAR, function() precargar() end) end
	end)
end

-- El paquete del continente (nunca en combate ni al entrar; una vez por sesión).
function Se.Cargar(mapa)
	if crudo[mapa] then return true end
	local addon = Se.ADDONS[mapa]
	if not addon or intentado[mapa] or P.EnCombate() then return false end
	if P.Ahora() - entro < ESPERA_ENTRAR and not P.sincrono and not Se.precargando then return false end
	intentado[mapa] = true
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then return false end
	local t0 = P.Reloj()
	pcall(f, addon)
	Se.medidas.cargar = (Se.medidas.cargar or 0) + (P.Reloj() - t0)
	return crudo[mapa] ~= nil
end

precargar = function()
	if P.EnCombate() then
		if B.Despues then B.Despues(5, function() precargar() end) end
		return
	end
	local c = P.Mundo(nil)
	if c and Se.ADDONS[c] and not crudo[c] then
		Se.precargando = true
		Se.Cargar(c)
		Se.precargando = nil
	end
end

function V.SenderosListos(c)
	return crudo[c] ~= nil
end

-- ¿El paquete de ese mapa todavía puede llegar? (al entrar se espera: quien siguió la
-- red de antes mientras tanto vuelve a preguntar)
function V.SenderosPendiente(c)
	-- (o un camino muy largo que al entrar se dejó para después: se vuelve a pedir)
	return (Se.ADDONS[c] ~= nil and crudo[c] == nil and not intentado[c]) or Se.despues == true
end

-- base64 en orden: cada llamada da el byte que sigue (de 4 en 4 letras, sin armar una
-- tabla con todos: leer un pedazo no deja basura de su tamaño). nil al final.
local B64 = {}
do
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do B64[byte(abc, i)] = i - 1 end
end
local function lectorDe(s)
	local pos, v, r = 1, 0, 3
	return function()
		if r == 3 then
			local a, b, c, d = byte(s, pos, pos + 3)
			if not a then return nil end
			pos = pos + 4
			v = B64[a] * 262144 + (B64[b] or 0) * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
			r = 1
			return floor(v / 65536)
		end
		r = r + 1
		if r == 2 then return floor(v / 256) % 256 end
		return v % 256
	end
end

local FILA_, PARTES_ = {}, {}
local function leer(mapa, clave)
	local id = mapa * 4096 + clave
	local p = abiertos[id]
	if p ~= nil then return p or nil end
	local m = crudo[mapa]
	local s
	if m then
		for k = 1, #m do
			s = m[k][clave]
			if s then break end
		end
	end
	if not s then abiertos[id] = false return nil end
	if nAbiertos >= MAX_PEDAZOS then
		for k in pairs(abiertos) do abiertos[k] = nil end
		nAbiertos = 0
	end
	local b = lectorDe(s)
	local function varint()
		local v, f = 0, 1
		while true do
			local x = b()
			v = v + (x % 128) * f
			if x < 128 then return v end
			f = f * 128
		end
	end
	if b() ~= Se.VERSION then abiertos[id] = false return nil end
	-- (los 4096 bytes de la capa 0 en una tabla que se reusa y luego en bloques de 200: pocos
	-- textos de paso, no uno por tramo repetido)
	local fila, celdas = FILA_, 0
	while celdas < 4096 do
		local largo = varint()
		local v = b()
		for q = celdas + 1, celdas + largo do fila[q] = v end
		celdas = celdas + largo
	end
	local partes = PARTES_
	local np = 0
	for q = 1, 4096, 200 do
		np = np + 1
		partes[np] = char(unpack(fila, q, min(4096, q + 199)))
	end
	for q = #partes, np + 1, -1 do partes[q] = nil end
	p = { l0 = concat(partes) }
	-- los registros de las celdas con varios pisos o lados entre capas. Cada nodo, un número
	-- (nada de tablas por nodo: un pedazo leído ocupa poco):
	--   p.x[k] = banderas (8 bits) + 256 * objeto + 512 * (z + 32768 | 0 sin altura)
	--   p.l[k] = sus lados: cuántos (4 bits) + 16 * (6 bits por lado: dirección + 8 * capa vecina);
	--            con más de 8 lados, una lista de (dirección * CAPAS + capa)
	local nr = varint()
	if nr > 0 then
		local x, l = {}, {}
		local cel = -1
		local function lados(k)
			local cuantos = b()
			if cuantos == 0 then return end
			local bits, nbits = 0, 0
			local lst = cuantos > 8 and {} or nil
			local v, f = cuantos, 16
			for q = 1, cuantos do
				if nbits < 6 then
					bits = bits + b() * 2 ^ nbits
					nbits = nbits + 8
				end
				local e = bits % 64
				bits = floor(bits / 64)
				nbits = nbits - 6
				if lst then
					lst[q] = (e % 8) * CAPAS + floor(e / 8)
				else
					v = v + e * f
					f = f * 64
				end
			end
			l[k] = lst or v
		end
		for _ = 1, nr do
			cel = cel + varint()
			local cab = b()
			local extra = cab % 8
			local base = cel * CAPAS
			local obj0 = floor(cab / 8) % 2
			local z0
			if floor(cab / 32) % 2 == 1 then
				z0 = b() + b() * 256 - 32768
			end
			if z0 or obj0 == 1 then x[base] = 256 * obj0 + 512 * (z0 and (z0 + 32768) or 0) end
			if floor(cab / 16) % 2 == 1 then lados(base) end
			for k = 1, extra do
				local fl = b()
				local dz = b() - 128
				x[base + k] = fl + 256 * (floor(fl / 16) % 2) + 512 * (z0 and (z0 + dz + 32768) or 0)
				lados(base + k)
			end
		end
		p.x, p.l = x, l
	end
	abiertos[id] = p
	nAbiertos = nAbiertos + 1
	Se.medidas.pedazos = Se.medidas.pedazos + 1
	return p
end

-- La celda global (R, C) de un punto del mundo, y el centro de una celda.
local function celda(x, y) return floor(2048 - x / CEL), floor(2048 - y / CEL) end
local function centro(R, C) return (2048 - R - 0.5) * CEL, (2048 - C - 0.5) * CEL end
Se.Celda, Se.Centro = celda, centro

local function pedazoDe(mapa, R, C)
	if R < 0 or C < 0 or R > 4095 or C > 4095 then return nil end
	return leer(mapa, floor(R / 64) * 64 + floor(C / 64)), (R % 64) * 64 + (C % 64)
end

-- El byte de capa 0 de una celda (0: no hay nodo).
local function cero(mapa, R, C)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return 0 end
	return byte(p.l0, cel + 1)
end

-- Banderas de un nodo (capa > 0) | nil
local function bandera(mapa, R, C, capa)
	if capa == 0 then
		local b = cero(mapa, R, C)
		return b % 2 == 1 and b or nil
	end
	local p, cel = pedazoDe(mapa, R, C)
	local v = p and p.x and p.x[cel * CAPAS + capa]
	return v and v % 256 or nil
end

local function bit(v, k) return floor(v / 2 ^ k) % 2 == 1 end

-- Los nodos de una celda: { capa, ... }
local function capasDe(mapa, R, C, out)
	local n = 0
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return 0 end
	if byte(p.l0, cel + 1) % 2 == 1 then n = n + 1 out[n] = 0 end
	if p.x then
		for k = 1, CAPAS - 1 do
			if p.x[cel * CAPAS + k] then n = n + 1 out[n] = k end
		end
	end
	return n
end

-- Los vecinos de un nodo: fn(R2, C2, capa2, dir)
local function vecinos(mapa, R, C, capa, fn)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return end
	if capa == 0 then
		local b = byte(p.l0, cel + 1)
		for d = 0, 3 do
			if bit(b, 4 + d) then fn(R + DR[d], C + DC[d], 0, d) end
		end
		for d = 4, 7 do
			local R2, C2 = R + DR[d], C + DC[d]
			local b2 = cero(mapa, R2, C2)
			if b2 > 0 and bit(b2, 4 + ATRAS[d]) then fn(R2, C2, 0, d) end
		end
	end
	local lst = p.l and p.l[cel * CAPAS + capa]
	if not lst then return end
	if type(lst) == "number" then
		local n = lst % 16
		lst = floor(lst / 16)
		for _ = 1, n do
			local e = lst % 64
			lst = floor(lst / 64)
			local d = e % 8
			fn(R + DR[d], C + DC[d], floor(e / 8), d)
		end
	else
		for k = 1, #lst do
			local v = lst[k]
			local d = floor(v / CAPAS)
			fn(R + DR[d], C + DC[d], v % CAPAS, d)
		end
	end
end
Se.Vecinos = vecinos

local function costoDe(fl) return COSTO[floor(fl / 4) % 4] end

---------------------------------------------------------------------------
-- La búsqueda (A*, en pedazos)
---------------------------------------------------------------------------
local function idDe(R, C, capa) return (R * 4096 + C) * CAPAS + capa end
local function deId(id)
	local capa = id % CAPAS
	local rc = (id - capa) / CAPAS
	return floor(rc / 4096), rc % 4096, capa
end

-- montículo
local function empujar(h, f, id)
	local n = h.n + 1
	h.n = n
	local hf, hv = h.f, h.v
	while n > 1 do
		local pa = floor(n / 2)
		if hf[pa] <= f then break end
		hf[n], hv[n] = hf[pa], hv[pa]
		n = pa
	end
	hf[n], hv[n] = f, id
end
local function sacar(h)
	local n = h.n
	if n == 0 then return nil end
	local hf, hv = h.f, h.v
	local f0, v0 = hf[1], hv[1]
	local f, v = hf[n], hv[n]
	hf[n], hv[n] = nil, nil
	n = n - 1
	h.n = n
	if n > 0 then
		local i = 1
		while true do
			local l = i * 2
			if l > n then break end
			local r = l + 1
			if r <= n and hf[r] < hf[l] then l = r end
			if hf[l] >= f then break end
			hf[i], hv[i] = hf[l], hv[l]
			i = l
		end
		hf[i], hv[i] = f, v
	end
	return v0, f0
end

local function octil(R, C, R2, C2)
	local a, b = abs(R - R2), abs(C - C2)
	if a > b then a, b = b, a end
	return a * DIAG + (b - a) * CEL
end

-- La altura de un nodo y si es piso de edificio u objeto (solo en celdas con más de uno).
local function alturaDe(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not (p and p.x) then return nil, nil end
	local k = cel * CAPAS + capa
	local v = p.x[k]
	if not v then return nil, nil end
	local zz = floor(v / 512)
	return zz > 0 and (zz - 32768) or nil, floor(v / 256) % 2 == 1
end
Se.AlturaDe = alturaDe

local PISO = 8 -- yardas: así de cerca de la altura pedida es el mismo piso

-- Los nodos cerca de un punto (la celda y, si no hay, anillos hasta `radio` celdas).
-- Con varios pisos: el de la altura `z` (si se sabe); si no, adentro o afuera
-- (`adentro`: true / false / nil). -> lista de { R, C, capa, yardas }
local function cercanos(mapa, x, y, radio, z, adentro)
	local R0, C0 = celda(x, y)
	local out, capas = {}, {}
	for d = 0, radio do
		for dr = -d, d do
			for dc = -d, d do
				if max(abs(dr), abs(dc)) == d then
					local R, C = R0 + dr, C0 + dc
					local n = capasDe(mapa, R, C, capas)
					for k = 1, n do
						local cx, cy = centro(R, C)
						out[#out + 1] = { R, C, capas[k], sqrt((cx - x) ^ 2 + (cy - y) ^ 2) }
					end
				end
			end
		end
		if #out > 0 then break end
	end
	if #out < 2 or (z == nil and adentro == nil) then return out end
	-- escoger el piso
	local quedan, mejor, md = {}, nil, huge
	for _, n in ipairs(out) do
		local nz, no = alturaDe(mapa, n[1], n[2], n[3])
		if nz == nil then
			quedan[#quedan + 1] = n
		elseif z then
			local d = abs(nz - z)
			if d <= PISO then quedan[#quedan + 1] = n end
			if d < md then mejor, md = n, d end
		elseif no == adentro then
			quedan[#quedan + 1] = n
		end
	end
	if #quedan == 0 then
		if mejor then quedan[1] = mejor else return out end
	end
	return quedan
end

local busqueda -- la que corre ahora: { mapa, x1, y1, x2, y2, co, hecha, puntos, yardas, motivo }
-- Lo que no tuvo camino: la misma llegada desde cerca no se vuelve a buscar en un rato
-- (un destino en otra parte cerrada del mapa, Dalaran tras su cúpula: una búsqueda larga basta).
local fallos = {}            -- [clave de llegada] = { en, R1, C1, motivo }
local FALLO_SEG, FALLO_CELDAS = 30, 12

-- Las tablas de la búsqueda, las mismas cada vez (se vacían al empezar): la flecha pide
-- caminos seguido y no deja basura. Tras una búsqueda muy grande se sueltan (no se queda
-- la memoria de 100 000 nodos).
local G_, DE_, H_, CADENA_, METAS_ = {}, {}, { n = 0, f = {}, v = {} }, {}, {}
local GRANDE = 20000
local function vaciar(t) for k in pairs(t) do t[k] = nil end end
local function soltar()
	G_, DE_, H_, CADENA_ = {}, {}, { n = 0, f = {}, v = {} }, {}
end

-- (lo de la búsqueda de ahora, para relajar sin crear una función por búsqueda)
local bMapa, bGR, bGC, uR, uC, uCapa, uG, uCosto, uId
local function relajar(R2, C2, capa2, d)
	local fl = bandera(bMapa, R2, C2, capa2)
	if not fl then return end
	local id2 = idDe(R2, C2, capa2)
	local paso = (d == 2 or d == 3 or d == 6 or d == 7) and DIAG or CEL
	local nc = uG + paso * (uCosto + costoDe(fl)) * 0.5
	local viejo = G_[id2]
	if not viejo or nc < viejo - 1e-6 then
		G_[id2] = nc
		DE_[id2] = uId
		empujar(H_, nc + W * octil(R2, C2, bGR, bGC), id2)
	end
end

-- -> lista de ids de celdas (de la salida a la llegada), nil, vistos | nil, motivo, vistos
local function buscar(b)
	local mapa = b.mapa
	local ini = cercanos(mapa, b.x1, b.y1, 4, b.z1, b.adentro)
	local fin = cercanos(mapa, b.x2, b.y2, 6, b.z2)
	if #ini == 0 or #fin == 0 then return nil, "sinDatos" end
	vaciar(G_) vaciar(DE_) vaciar(METAS_)
	local h = H_
	vaciar(h.f) vaciar(h.v) h.n = 0
	local GR, GC = celda(b.x2, b.y2)
	for _, n in ipairs(fin) do METAS_[idDe(n[1], n[2], n[3])] = true end
	for _, n in ipairs(ini) do
		local id = idDe(n[1], n[2], n[3])
		G_[id] = n[4]
		empujar(h, n[4] + W * octil(n[1], n[2], GR, GC), id)
	end
	local vistos, desde = 0, 0
	local t0 = P.Reloj()
	local hallado
	while true do
		-- (otra búsqueda tomó las tablas mientras esta esperaba su turno: se deja)
		if busqueda ~= b then return nil, "dejada", vistos end
		local u, f = sacar(h)
		if not u then return nil, "sinCamino", vistos end
		local R, C, capa = deId(u)
		local gu = G_[u]
		if f <= gu + W * octil(R, C, GR, GC) + 1e-6 then
			vistos = vistos + 1
			if METAS_[u] then hallado = u break end
			if vistos > b.tope then return nil, b.tope < TOPE and "despues" or "lejos", vistos end
			bMapa, bGR, bGC = mapa, GR, GC
			uR, uC, uCapa, uG, uId = R, C, capa, gu, u
			uCosto = costoDe(bandera(mapa, R, C, capa) or 0)
			vecinos(mapa, R, C, capa, relajar)
			-- (un pedazo por cuadro: MS ms, o POR_CUADRO nodos aunque el reloj no avance)
			if vistos % 50 == 0 and (P.Reloj() - t0 > (P.EnCombate() and 1 or MS) or vistos - desde >= POR_CUADRO) then
				Se.medidas.ms = Se.medidas.ms + (P.Reloj() - t0)
				coroutine.yield()
				t0 = P.Reloj()
				desde = vistos
			end
		end
	end
	Se.medidas.ms = Se.medidas.ms + (P.Reloj() - t0)
	-- la cadena de celdas, de la salida a la llegada
	local cadena = CADENA_
	vaciar(cadena)
	local id = hallado
	local n = 0
	while id do
		n = n + 1
		cadena[n] = id
		id = DE_[id]
	end
	for i = 1, floor(n / 2) do cadena[i], cadena[n + 1 - i] = cadena[n + 1 - i], cadena[i] end
	return cadena, nil, vistos
end

---------------------------------------------------------------------------
-- Alisar: líneas rectas por suelo abierto
---------------------------------------------------------------------------
-- ¿Se va derecho de la celda a a la b? Todas las celdas que cruza la línea,
-- abiertas (capa 0) y unidas paso a paso.
local function derecho(mapa, R1, C1, R2, C2)
	local R, C = R1, C1
	local dR, dC = R2 - R1, C2 - C1
	local sR, sC = dR > 0 and 1 or -1, dC > 0 and 1 or -1
	local aR, aC = abs(dR), abs(dC)
	local b = cero(mapa, R, C)
	if not bit(b, 1) then return false end
	local enCamino, total = (floor(b / 4) % 4 == 3) and 1 or 0, 1
	-- recorrido por pasos rectos (supercover sencillo)
	local i, j = 0, 0
	while i < aR or j < aC do
		local dir
		-- ¿qué lado cruza antes la línea? (con el centro de la celda)
		if (0.5 + i) * aC < (0.5 + j) * aR then
			i = i + 1
			dir = sR > 0 and 1 or 5
			R = R + sR
		else
			j = j + 1
			dir = sC > 0 and 0 or 4
			C = C + sC
		end
		local b2 = cero(mapa, R, C)
		if not bit(b2, 1) then return false end
		-- unidas: el lado lo dice quien mira al E o al S
		if dir < 4 then
			if not bit(b, 4 + dir) then return false end
		elseif not bit(b2, 4 + ATRAS[dir]) then
			return false
		end
		b = b2
		total = total + 1
		if floor(b2 / 4) % 4 == 3 then enCamino = enCamino + 1 end
	end
	return true, enCamino / total
end
Se.Derecho = derecho

local LARGO_MAX = 60 -- celdas (500 yd): un tramo recto no se alarga más

local function alisar(mapa, celdas, out)
	-- (una recta no deja el camino que seguía la búsqueda: si el tramo iba por camino,
	-- la recta también, casi toda) -> out = { índices de celdas que quedan }
	out[1] = 1
	local no = 1
	local n = #celdas
	local function esCamino(k)
		local R, C, capa = deId(celdas[k])
		local fl = bandera(mapa, R, C, capa) or 0
		return floor(fl / 4) % 4 == 3 and 1 or 0
	end
	local a = 1
	while a < n do
		local mejor = a + 1
		local Ra, Ca, ka = deId(celdas[a])
		if ka == 0 then
			local suma = esCamino(a) + esCamino(a + 1)
			for k = a + 2, min(n, a + LARGO_MAX) do
				local R, C, capa = deId(celdas[k])
				if capa ~= 0 then break end
				suma = suma + esCamino(k)
				local ok, frac = derecho(mapa, Ra, Ca, R, C)
				if ok and frac >= suma / (k - a + 1) - 0.25 then mejor = k else break end
			end
		end
		no = no + 1
		out[no] = mejor
		a = mejor
	end
	for k = #out, no + 1, -1 do out[k] = nil end
	return out
end

---------------------------------------------------------------------------
-- Lo que se pregunta
---------------------------------------------------------------------------
local IDX_ = {}
local function terminar(b, celdas, motivo, vistos)
	b.hecha = true
	b.fin = P.Ahora()
	b.motivo = motivo
	Se.medidas.nodos = Se.medidas.nodos + (vistos or 0)
	if (vistos or 0) > GRANDE then soltar() end
	if motivo == "despues" then Se.despues = true elseif motivo ~= "dejada" then Se.despues = nil end
	if not celdas then
		if b.llave and motivo ~= "error" and motivo ~= "dejada" then
			if next(fallos) and Se.medidas.fallos and Se.medidas.fallos % 50 == 0 then fallos = {} end
			fallos[b.llave] = { en = P.Ahora(), R1 = b.R1, C1 = b.C1, motivo = motivo }
			Se.medidas.fallos = (Se.medidas.fallos or 0) + 1
		end
		return
	end
	local mR, mC, mCapa = deId(celdas[#celdas])
	b.meta = { mR, mC, mCapa }
	local idx = alisar(b.mapa, celdas, IDX_)
	local pts = { b.x1, b.y1 }
	for k = 2, #idx - 1 do
		local R, C = deId(celdas[idx[k]])
		local x, y = centro(R, C)
		pts[#pts + 1] = x
		pts[#pts + 1] = y
	end
	pts[#pts + 1] = b.x2
	pts[#pts + 1] = b.y2
	local yd = 0
	for k = 1, #pts - 3, 2 do
		yd = yd + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2)
	end
	b.puntos, b.yardas = pts, yd
	Se.medidas.halladas = Se.medidas.halladas + 1
end

local function paso(b)
	if busqueda ~= b or b.hecha then return end
	local ok, err = coroutine.resume(b.co)
	if not ok then
		terminar(b, nil, "error")
		if B.Error then B.Error(err) end
	elseif coroutine.status(b.co) == "dead" then
		-- (terminar ya lo llamó la corutina)
	else
		if B.Despues and not P.sincrono then B.Despues(0, function() paso(b) end) else paso(b) end
		return
	end
	if b.hecha and b.alTerminar then pcall(b.alTerminar, b) end
end

local function copiar(pts, out)
	if not out then
		out = {}
	else
		for k = #out, 1, -1 do out[k] = nil end
	end
	for k = 1, #pts do out[k] = pts[k] end
	return out
end

-- ¿Estás bajo techo? (sin tu altura, para escoger el piso de salida) -> true | false | nil
function Se.Adentro()
	local f = rawget(_G, "IsIndoors")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f)
	if not ok then return nil end
	return v and true or false
end

-- Misma pregunta = misma celda de salida y de llegada (y el mismo mapa y piso).
local function igual(b, mapa, x1, y1, x2, y2, z2)
	if not b or b.mapa ~= mapa or b.z2 ~= z2 then return false end
	local R1, C1 = celda(x1, y1)
	local R2, C2 = celda(x2, y2)
	return b.R1 == R1 and b.C1 == C1 and b.R2 == R2 and b.C2 == C2
end

-- -> puntos, yardas | nil, motivo
function V.Sendero(mapa, x1, y1, x2, y2, out, alTerminar, z2)
	mapa, x1, y1, x2, y2, z2 = tonumber(mapa), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2), tonumber(z2)
	if not (mapa and x1 and y1 and x2 and y2) then return nil, "punto" end
	local recien = false
	if not crudo[mapa] then
		recien = true
		if not Se.Cargar(mapa) then
			if P.EnCombate() then return nil, "combate" end
			return nil, intentado[mapa] and "sinDatos" or "esperando"
		end
	end
	local R1, C1 = celda(x1, y1)
	local R2, C2 = celda(x2, y2)
	local llave = mapa .. ":" .. R2 .. ":" .. C2 .. ":" .. tostring(z2)
	local f = fallos[llave]
	if f and P.Ahora() - f.en < FALLO_SEG and max(abs(f.R1 - R1), abs(f.C1 - C1)) <= FALLO_CELDAS then
		return nil, f.motivo
	end
	local viejo = busqueda
	if igual(viejo, mapa, x1, y1, x2, y2, z2) and not (viejo.hecha and not viejo.puntos and P.Ahora() - (viejo.fin or 0) >= FALLO_SEG) then
		local b = viejo
		if not b.hecha then return nil, "buscando" end
		-- (lo que no tuvo camino se repite un rato; luego se vuelve a buscar)
		if not b.puntos then return nil, b.motivo end
		-- (la misma llegada: se reusa, desde donde estás)
		local pts = copiar(b.puntos, out)
		pts[1], pts[2] = x1, y1
		return pts, b.yardas
	end
	local b = { llave = llave, tope = (P.Ahora() - entro < ENTRANDO) and TOPE_ENTRANDO or TOPE, mapa = mapa, x1 = x1, y1 = y1, x2 = x2, y2 = y2, R1 = R1, C1 = C1, R2 = R2, C2 = C2, alTerminar = alTerminar,
		z1 = V.Altura and V.Altura() or nil, z2 = z2, adentro = Se.Adentro() }
	b.co = coroutine.create(function()
		local celdas, motivo, vistos = buscar(b)
		terminar(b, celdas, motivo, vistos)
	end)
	busqueda = b
	Se.medidas.buscadas = Se.medidas.buscadas + 1
	Se.medidas.ultima = b -- (para /alfa viaje y el banco: de dónde a dónde fue la última)
	-- (con el paquete recién cargado en esta llamada, la búsqueda empieza en el cuadro siguiente)
	if recien and B.Despues and not P.sincrono then
		B.Despues(0, function() paso(b) end)
		return nil, "buscando"
	end
	paso(b)
	if b.hecha then
		if not b.puntos then return nil, b.motivo end
		return copiar(b.puntos, out), b.yardas
	end
	return nil, "buscando"
end

function V.SenderosMedidas() return Se.medidas end

-- El nodo de llegada de la última búsqueda (para /alfa viaje y el banco): R, C, capa, altura | nil
function V.SenderoMeta()
	local b = busqueda
	local m = b and b.meta
	if not m then return nil end
	return m[1], m[2], m[3], (alturaDe(b.mapa, m[1], m[2], m[3]))
end

-- El banco: olvida lo leído y lo cargado.
function Se.Olvidar()
	crudo, abiertos, nAbiertos, intentado, busqueda, fallos = {}, {}, 0, {}, nil, {}
end

---------------------------------------------------------------------------
-- V.Camino (lo que piden la flecha y el dibujo de la ruta): primero los
-- Senderos; mientras buscan, «preparando» (se vuelve a preguntar); sin ellos
-- o sin camino por ellos, la red de antes.
---------------------------------------------------------------------------
local CERQUITA = 6 -- yardas: más cerca que esto, derecho
local caminoRed = V.Camino

-- Al terminar una búsqueda, la flecha pregunta de nuevo sin esperar sus 2 s.
local function alTerminar()
	local S = P.S
	if S and not S.camino then S.caminoEn = nil end
end

function V.Camino(c, x1, y1, x2, y2, out, z2)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	local recto = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
	if recto > CERQUITA then
		local pts, info = V.Sendero(c, x1, y1, x2, y2, out, alTerminar, z2)
		if pts then
			Se.fuente = "senderos"
			return pts, info
		end
		if info == "buscando" then return nil, "preparando" end
	end
	Se.fuente = "red"
	if caminoRed then return caminoRed(c, x1, y1, x2, y2, out) end
	return nil, "sinDatos"
end

-- ¿De dónde salió el último camino? "senderos" | "red" | nil (para /alfa viaje y el banco)
function V.FuenteCamino() return Se.fuente end
