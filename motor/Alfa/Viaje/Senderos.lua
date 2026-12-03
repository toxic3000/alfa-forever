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
-- 1.5.2: cada pedazo sabe a qué zona unida pertenece cada nodo (formato v5): si tu salida
-- y tu llegada están en zonas que no se tocan (partes cerradas de Roca Negra, la Masacre por
-- fuera, rincones de Forjaz), la respuesta es «sinCamino» al instante, sin buscar.
--
-- La búsqueda (A* sobre las celdas, con un poco de prisa: W) corre en pedazos
-- de pocos ms por cuadro, nunca más de TOPE nodos; lo encontrado se alisa en
-- líneas rectas donde el suelo está abierto. Sin el paquete, en otro mapa o
-- si no hay camino, quien pregunta usa lo de antes (la red de CMaNGOS).
--
-- 1.5.7 (H1): cada continente va en franjas de filas de pedazos, un paquete a pedido por
-- franja (SenderosPartes.lua, lo escribe tools/senderos.py): se carga primero la franja
-- donde estás y las demás solo cuando una búsqueda llega a ellas, cada una sola en su
-- cuadro y nunca en combate (antes el continente entero en un cuadro: 24-31 ms y 5 MB).
-- (H3) El tiempo por cuadro es el de todo Alfa (N.Tarea, Alfa_Nucleo/Reloj.lua): la
-- búsqueda toma lo que queda del cuadro, hasta MS ms (1 ms como mínimo).
--
--   V.Sendero(c, x1, y1, x2, y2, out) -> puntos, yardas | nil, motivo
--      motivo: "buscando" (vuelve a preguntar: ya va), "sinDatos", "sinCamino", "combate", "lejos"
--   V.SenderosListos(c) -> bool         V.SenderosMedidas() -> { ... } (para /alfa viaje y el banco)
--   AlfaSenderos.Agregar(mapa, { [clave] = texto }, franja, franjas)   (lo llaman los archivos del paquete)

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

-- (1.5.2: Isla Zephras, mapa 2991 de Skyborne, con su propio paquete chico)
-- (1.5.7: la primera franja de cada mapa; las demás, en AlfaSenderos.PARTES)
Se.ADDONS = { [0] = "Alfa_Senderos_Este", [1] = "Alfa_Senderos_Kalimdor", [2991] = "Alfa_Senderos_Zephras" }
Se.VERSION = 5              -- 1.5.2: + las zonas unidas de cada nodo (también se lee la 4, sin ellas)
local VERSIONES = { [4] = true, [5] = true }
local T = 1600 / 3          -- yardas por pedazo
local CEL = T / 64          -- yardas por celda (8,333)
local DIAG = CEL * 1.41421356
local W = 1.2               -- prisa: la estimación es W * yardas (el camino cuesta 0,8 por yarda). Con 1,2 revisa
                            -- ~3 veces menos celdas que con 0,95 y las rutas salen igual (senderos_revisar --comparar)
local W_LARGA = 1.0         -- 1.5.5: en una caminata larga (LARGA yd o más) la prisa mete la búsqueda en cada
                            -- hondonada camino a la meta: con 1,0 revisa ~la mitad de celdas y halla más caminos
local TOPE = 120000         -- nodos por búsqueda
local ENTRANDO, TOPE_ENTRANDO = 30, 2500 -- s tras entrar; nodos: al entrar, un camino muy largo espera (Alfa entra en silencio)
local MS = 3                -- ms por cuadro (1 en combate), si el cuadro de Alfa los tiene (N.Tarea)
local MS_MIN = 1            -- 1.5.7 (H3): lo menos por cuadro aunque otros ya lo hayan gastado
local CALMA = 0.5           -- 1.5.7 (H1): s tras cargar una franja con pedazos de MS_MIN: el juego recoge lo que
                            -- dejó la carga (~2 MB) poco a poco y no en los primeros pedazos de la búsqueda
local POR_CUADRO = 400      -- nodos por cuadro como mucho (~3 ms) (también si el reloj del juego no avanza)
local CAPAS = 8
local COSTO = { [0] = 1.0, [1] = 1.3, [2] = 3.0, [3] = 0.8 } -- suelo, agua baja, a nado, camino (se prefiere)
local ATRAS = { [4] = 0, [5] = 1, [6] = 2, [7] = 3 }     -- O, N, NO, NE: los dice la vecina (E, S, SE, SO)
local DR = { [0] = 0, 1, 1, 1, 0, -1, -1, -1 }
local DC = { [0] = 1, 0, 1, -1, -1, 0, -1, 1 }
local MAX_PEDAZOS = 64      -- pedazos abiertos a la vez (1.5.1: luego se olvida la mitad menos usada)

---------------------------------------------------------------------------
-- El paquete (1.5.7: en franjas)
---------------------------------------------------------------------------
local crudo = {}            -- [mapa] = { { [clave] = texto }, ... } (las tablas de los archivos, sin copiar)
local abiertos, nAbiertos = {}, 0  -- [mapa * 4096 + clave] = pedazo leído | false
local intentado = {}       -- [mapa] = true: ya se pidió alguna franja de su paquete
local listas = {}          -- [mapa] = { [franja] = true, todas = true (un paquete de antes, de una pieza), de = n }
local pedidas = {}         -- [mapa] = { [franja] = true }: ya se pidió (una vez por sesión)
Se.medidas = { buscadas = 0, halladas = 0, nodos = 0, ms = 0, pedazos = 0, franjas = 0 }

-- Las franjas de un mapa: { { paquete, fila desde, fila hasta }, ... } (SenderosPartes.lua). Sin el
-- índice, un solo paquete con todo el mapa (Se.ADDONS: así se cargaba hasta la 1.5.6).
local unaSola = {}
local function partesDe(mapa)
	local S = rawget(_G, "AlfaSenderos")
	local t = type(S) == "table" and type(S.PARTES) == "table" and S.PARTES[mapa]
	if type(t) == "table" and t[1] then return t end
	local a = Se.ADDONS[mapa]
	if not a then return nil end
	local u = unaSola[mapa]
	if not u then u = { { a, 0, 63 } } unaSola[mapa] = u end
	return u
end
Se.Partes = partesDe

-- La franja de una fila de pedazos (clave // 64) | nil (fuera del mapa a pie)
local function franjaDeFila(mapa, fila)
	local ps = partesDe(mapa)
	if not ps then return nil end
	for k = 1, #ps do
		local p = ps[k]
		if fila >= p[2] and fila <= p[3] then return k end
	end
	return nil
end
-- La de un punto del mundo (la fila de su pedazo: ver celda() abajo)
local function franjaDe(mapa, x)
	local R = floor(2048 - (tonumber(x) or 0) / CEL)
	return franjaDeFila(mapa, floor(R / 64))
end
Se.FranjaDe = franjaDe

local function franjaLista(mapa, k)
	local l = listas[mapa]
	return l ~= nil and (l.todas or l[k]) == true
end
Se.FranjaLista = franjaLista

AlfaSenderos = AlfaSenderos or {}
-- (franja, franjas: de qué franja es el archivo y cuántas tiene su mapa; un archivo de antes no dice:
-- entonces el paquete trae el mapa entero)
function AlfaSenderos.Agregar(mapa, t, franja, franjas)
	if type(mapa) ~= "number" or type(t) ~= "table" then return end
	local m = crudo[mapa]
	if not m then m = {} crudo[mapa] = m end
	m[#m + 1] = t -- (sin copiar: cargar el paquete no deja basura)
	local l = listas[mapa]
	if not l then l = {} listas[mapa] = l end
	if type(franja) == "number" then
		l[franja] = true
		if type(franjas) == "number" then l.de = franjas end
	else
		l.todas = true
	end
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
		-- (la franja donde estás se carga sola a los pocos segundos, a su tiempo: la flecha
		-- no paga su carga en el cuadro en que pide un camino)
		if B.Despues then B.Despues(ESPERA_ENTRAR, function() precargar() end) end
	end)
end

-- 1.5.6 (R4): ¿se anima algo de Alfa a la vista? (la intro del lobo, las notas, un anuncio:
-- AlfaBase.HayAnimacion). Cargar el paquete son ~5 MB en un cuadro (19 ms a los 8 s, justo
-- encima de la intro): espera a que no, hasta ESPERA_ANIMACION s (luego carga igual).
local ESPERA_ANIMACION = 60 -- s tras entrar
local function animando()
	return B.HayAnimacion ~= nil and B.HayAnimacion() and P.Ahora() - entro < ESPERA_ANIMACION
end
Se.Animando = animando -- (para el banco)

-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea, Alfa_Nucleo/Reloj.lua;
-- el motor carga antes que el Núcleo: se busca al usarlo). nil sin el Núcleo.
local function tarea()
	local Nu = rawget(_G, "AlfaNucleo")
	local T = type(Nu) == "table" and Nu.Tarea
	return type(T) == "table" and type(T.Abrir) == "function" and T or nil
end
Se.Tarea = tarea

-- ¿Se puede cargar una franja en este cuadro? (nunca en combate, ni recién entrado, ni encima de
-- una animación de Alfa; P.sincrono: las herramientas, sin cuadros)
local function puedeCargar()
	if P.EnCombate() then return false end
	if P.sincrono then return true end
	if P.Ahora() - entro < ESPERA_ENTRAR and not Se.precargando then return false end
	return not animando()
end

-- Una franja del paquete (nunca en combate ni al entrar; cada una, una vez por sesión).
-- k: la franja (de omisión, la de donde estás, o la primera). -> true si ya está
function Se.Cargar(mapa, k)
	local ps = partesDe(mapa)
	if not ps then return false end
	if not k then
		local c, x = P.Mundo(nil)
		k = (c == mapa and franjaDe(mapa, x)) or 1
	end
	if franjaLista(mapa, k) then return true end
	local p = ps[k]
	if not p then return false end
	local pd = pedidas[mapa]
	if pd and pd[k] then return false end
	-- (mientras, la flecha sigue la red de antes y vuelve a preguntar: V.SenderosPendiente)
	if not puedeCargar() then return false end
	local C = rawget(_G, "C_AddOns")
	local f = (C and C.LoadAddOn) or rawget(_G, "LoadAddOn")
	if type(f) ~= "function" then
		-- (las herramientas de tools/ cargan los archivos ellas mismas: si falta una franja, que se note)
		if P.sincrono then
			error("Senderos: falta la franja " .. k .. " del mapa " .. mapa .. " (" .. tostring(p[1])
				.. "): carga todos los Mapa*.lua de sus franjas (tools/senderos.py archivos_lua)", 0)
		end
		return false
	end
	if not pd then pd = {} pedidas[mapa] = pd end
	pd[k] = true
	intentado[mapa] = true
	local Tr = tarea()
	local tt = Tr and Tr.Abrir()
	local t0 = P.Reloj()
	pcall(f, p[1]) -- trampa: ok (LoadAddOn, del juego)
	local dt = P.Reloj() - t0
	if Tr then Tr.Cerrar(tt) end
	local med = Se.medidas
	med.cargar = (med.cargar or 0) + dt
	med.franjas = (med.franjas or 0) + 1
	if dt > (med.peorCarga or 0) then med.peorCarga = dt end
	Se.calma = P.Ahora() + CALMA
	return franjaLista(mapa, k)
end

precargar = function()
	if P.EnCombate() then
		if B.Despues then B.Despues(5, function() precargar() end) end
		return
	end
	-- 1.5.6 (R4): nunca encima de la intro, las notas o un anuncio; se vuelve a ver en 2 s.
	if animando() and not P.sincrono then
		Se.medidas.esperoAnimacion = (Se.medidas.esperoAnimacion or 0) + 1
		if B.Despues then B.Despues(2, function() precargar() end) end
		return
	end
	-- (1.5.7: la franja donde estás, no el continente entero)
	local c, x = P.Mundo(nil)
	local k = c and partesDe(c) and (franjaDe(c, x) or 1)
	if k and not franjaLista(c, k) then
		Se.precargando = true
		Se.Cargar(c, k)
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
	-- (1.5.1: y mientras dura la entrada: lo que se dejó para después vale hasta entonces)
	return (Se.ADDONS[c] ~= nil and crudo[c] == nil and not intentado[c]) or Se.despues == true
		or (Se.ADDONS[c] ~= nil and P.Ahora() - entro < ENTRANDO)
end

-- base64 en orden: cada llamada da el byte que sigue (de 4 en 4 letras, sin armar una
-- tabla con todos: leer un pedazo no deja basura de su tamaño). nil al final.
-- 1.5.7 (H8): un solo lector para todos los pedazos (su estado en estas variables: leer un pedazo
-- no se interrumpe a la mitad), sin funciones nuevas por pedazo.
local B64 = {}
do
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do B64[byte(abc, i)] = i - 1 end
end
local dS, dPos, dV, dR = "", 1, 0, 3
local function lectorDe(s) dS, dPos, dV, dR = s, 1, 0, 3 end
local function sig()
	if dR == 3 then
		local a, b2, c, d = byte(dS, dPos, dPos + 3)
		if not a then return nil end
		dPos = dPos + 4
		dV = B64[a] * 262144 + (B64[b2] or 0) * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
		dR = 1
		return floor(dV / 65536)
	end
	dR = dR + 1
	if dR == 2 then return floor(dV / 256) % 256 end
	return dV % 256
end
local function varint()
	local v, f = 0, 1
	while true do
		local x = sig()
		v = v + (x % 128) * f
		if x < 128 then return v end
		f = f * 128
	end
end
-- Los lados de un nodo (k) a la tabla l.
local function lados(l, k)
	local cuantos = sig()
	if cuantos == 0 then return end
	local bits, nbits = 0, 0
	local lst = cuantos > 8 and {} or nil
	local v, f = cuantos, 16
	for q = 1, cuantos do
		if nbits < 6 then
			bits = bits + sig() * 2 ^ nbits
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

-- 1.5.7 (H8): los 4 096 bytes de una fila en un solo texto, de una vez (antes en 21 textos de 200
-- y luego juntos: dos textos de paso por pedazo). Si el juego no deja pasar 4 096 valores de una
-- (la pila de C), se hace como antes, en bloques de 200.
local FILA_, PARTES_, ORDEN_ = {}, {}, {}
local function texto4096(t) return char(unpack(t, 1, 4096)) end
local deUna = true
local function textoDeFila(fila)
	if deUna then
		local ok, s = pcall(texto4096, fila)
		if ok then return s end
		deUna = false
	end
	local partes, np = PARTES_, 0
	for q = 1, 4096, 200 do
		np = np + 1
		partes[np] = char(unpack(fila, q, min(4096, q + 199)))
	end
	for q = #partes, np + 1, -1 do partes[q] = nil end
	return concat(partes)
end

-- 1.5.1: los pedazos abiertos se olvidan por uso (la mitad que hace más que no se
-- tocó), no todos de golpe: una búsqueda larga que pasa de 64 pedazos ya no vuelve
-- a leer del texto los que tiene alrededor. El último leído se contesta sin buscarlo.
local uso, tic = {}, 0
local ultimoId, ultimoP = nil, nil
local IDS_ = {}
local function porUso(a, b2) return (uso[a] or 0) < (uso[b2] or 0) end
local function olvidarMitad()
	local ids = IDS_
	for k = #ids, 1, -1 do ids[k] = nil end
	for k, v in pairs(abiertos) do if v then ids[#ids + 1] = k end end
	table.sort(ids, porUso)
	for i = 1, floor(#ids / 2) do
		local k = ids[i]
		abiertos[k], uso[k] = nil, nil
		nAbiertos = nAbiertos - 1
	end
	for k = #ids, 1, -1 do ids[k] = nil end
	ultimoId, ultimoP = nil, nil
	Se.medidas.olvidos = (Se.medidas.olvidos or 0) + 1
end

local cederSiToca -- 1.5.6 (R4): abajo, junto a la búsqueda
local cederAntesDeLeer, traerFranja -- 1.5.7 (H1, H3): abajo, junto a la búsqueda
local function textoDe(mapa, clave)
	local m = crudo[mapa]
	if not m then return nil end
	for k = 1, #m do
		local s = m[k][clave]
		if s then return s end
	end
	return nil
end
-- (las herramientas de tools/, sin cuadros ni LoadAddOn: un paquete en franjas sin su índice
-- y con franjas que faltan no se puede leer bien: que se note, no un camino a medias)
local function franjasIncompletas(mapa)
	local l = listas[mapa]
	if not (P.sincrono and l and l.de and not l.todas) then return end
	local ps = partesDe(mapa)
	if ps and #ps >= l.de then return end
	for k = 1, l.de do
		if not l[k] then
			error("Senderos: el mapa " .. mapa .. " va en " .. l.de .. " franjas y falta la " .. k
				.. ": carga todos los Mapa*.lua de sus franjas (tools/senderos.py archivos_lua)", 0)
		end
	end
end
local function leer(mapa, clave)
	local id = mapa * 4096 + clave
	if id == ultimoId then return ultimoP end
	local p = abiertos[id]
	if p ~= nil then
		tic = tic + 1
		uso[id] = tic
		ultimoId, ultimoP = id, p or nil
		return p or nil
	end
	local s = textoDe(mapa, clave)
	if not s then
		-- 1.5.7 (H1): ¿de una franja que todavía no llega? La búsqueda la pide y la espera (se
		-- carga sola en su cuadro); fuera de una búsqueda, todavía no se sabe: no se anota nada.
		local k = franjaDeFila(mapa, floor(clave / 64))
		if k and not franjaLista(mapa, k) then
			local llego = traerFranja(mapa, k)
			if llego == nil then return nil end
			if llego then s = textoDe(mapa, clave) end
		elseif k then
			franjasIncompletas(mapa)
		end
	end
	if not s then
		if abiertos[id] == nil then abiertos[id] = false end
		return nil
	end
	-- 1.5.7 (H3): leer un pedazo nuevo cuesta; con medio cuadro ya gastado, la búsqueda cede antes
	if cederAntesDeLeer() then
		-- (mientras esperaba, alguien más pudo leerlo)
		p = abiertos[id]
		if p ~= nil then return p or nil end
	end
	if nAbiertos >= MAX_PEDAZOS then olvidarMitad() end
	lectorDe(s)
	local ver = sig()
	if not VERSIONES[ver] then abiertos[id] = false return nil end
	-- (los 4096 bytes de la capa 0 en una tabla que se reusa y luego en un texto)
	local fila, celdas = FILA_, 0
	while celdas < 4096 do
		local largo = varint()
		local v = sig()
		for q = celdas + 1, celdas + largo do fila[q] = v end
		celdas = celdas + largo
	end
	p = { l0 = textoDeFila(fila) }
	-- los registros de las celdas con varios pisos o lados entre capas. Cada nodo, un número
	-- (nada de tablas por nodo: un pedazo leído ocupa poco):
	--   p.x[k] = banderas (8 bits) + 256 * objeto + 512 * (z + 32768 | 0 sin altura)
	--   p.l[k] = sus lados: cuántos (4 bits) + 16 * (6 bits por lado: dirección + 8 * capa vecina);
	--            con más de 8 lados, una lista de (dirección * CAPAS + capa)
	local nOrden = 0 -- (los nodos de más, en el orden de los registros: sus zonas van al final)
	local nr = varint()
	if nr > 0 then
		local x, l = {}, {}
		local cel = -1
		for _ = 1, nr do
			cel = cel + varint()
			local cab = sig()
			local extra = cab % 8
			local base = cel * CAPAS
			local obj0 = floor(cab / 8) % 2
			local z0
			if floor(cab / 32) % 2 == 1 then
				z0 = sig() + sig() * 256 - 32768
			end
			if z0 or obj0 == 1 then x[base] = 256 * obj0 + 512 * (z0 and (z0 + 32768) or 0) end
			if floor(cab / 16) % 2 == 1 then lados(l, base) end
			for k = 1, extra do
				local fl = sig()
				local dz = sig() - 128
				x[base + k] = fl + 256 * (floor(fl / 16) % 2) + 512 * (z0 and (z0 + dz + 32768) or 0)
				lados(l, base + k)
				nOrden = nOrden + 1
				ORDEN_[nOrden] = base + k
			end
		end
		p.x, p.l = x, l
	end
	-- 1.5.2 (v5): la zona unida de cada nodo. Con una sola zona en el pedazo (casi todos),
	-- un número (p.z1); con varias, la lista (p.zs), un texto con la de cada celda de capa 0
	-- (p.zc: índice + 1, 0 sin nodo) y la de los nodos de más (p.zx[k] = índice).
	if ver >= 5 then
		local nz = varint()
		if nz == 1 then
			p.z1 = varint()
		elseif nz > 1 then
			local zs = {}
			for k = 1, nz do zs[k] = varint() end
			p.zs = zs
			-- (la fila de la capa 0 sigue en FILA_: las celdas con nodo, en orden)
			local quedan, v = 0, 0
			for c = 1, 4096 do
				if fila[c] % 2 == 1 then
					if quedan == 0 then
						quedan = varint()
						v = sig() + 1
					end
					quedan = quedan - 1
					fila[c] = v
				else
					fila[c] = 0
				end
			end
			p.zc = textoDeFila(fila)
			if nOrden > 0 then
				local zx = {}
				quedan = 0
				for k = 1, nOrden do
					if quedan == 0 then
						quedan = varint()
						v = sig() + 1
					end
					quedan = quedan - 1
					zx[ORDEN_[k]] = v
				end
				p.zx = zx
			end
		end
	end
	dS = "" -- (el texto del pedazo no se queda en el lector)
	abiertos[id] = p
	nAbiertos = nAbiertos + 1
	tic = tic + 1
	uso[id] = tic
	ultimoId, ultimoP = id, p
	Se.medidas.pedazos = Se.medidas.pedazos + 1
	-- (1.5.6, R4: leer un pedazo cuesta; si la búsqueda ya gastó su parte de este cuadro, cede aquí)
	if cederSiToca then cederSiToca() end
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

-- 1.5.2: la zona unida de un nodo (número de todo el mapa) | nil (paquete v4: no se sabe).
-- Dos nodos de zonas distintas no tienen camino (ni por elevador): no se busca.
local function zonaDe(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return nil end
	if p.z1 then return p.z1 end
	local zs = p.zs
	if not zs then return nil end
	local i
	if capa == 0 then i = byte(p.zc, cel + 1) else i = p.zx and p.zx[cel * CAPAS + capa] end
	return i and i > 0 and zs[i] or nil
end
Se.ZonaDe = zonaDe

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
	-- (1.5.7: los lados de más se toman antes de mirar a las vecinas: leer una vecina puede olvidar
	-- este pedazo; así nunca se mira un pedazo ya olvidado)
	local lst = p.l and p.l[cel * CAPAS + capa]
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

-- 1.5.6 (R4): el presupuesto de MS ms por cuadro (1 en pelea) vale para TODA la búsqueda,
-- no solo para el bucle de nodos: también para empezar (las celdas cercanas a la salida y
-- a la llegada y sus zonas, que abren las piezas del mapa) y para el final (la cadena y
-- alisarla), que corrían sin mirar el reloj (10-12 ms en un cuadro, a los 9 s de entrar).
-- Solo cede la corutina de la búsqueda que corre (nunca otra, ni fuera de ella).
local tPedazo = 0 -- cuándo empezó este pedazo (paso() lo pone antes de cada resume)
-- 1.5.7 (H3): los ms de este pedazo: lo que queda del cuadro de Alfa (N.Tarea), hasta MS (1 en
-- pelea) y nunca menos de MS_MIN (paso() lo pone antes de cada resume).
local presupuesto = MS
local function enLaBusqueda()
	local b = busqueda
	return b ~= nil and b.co ~= nil and coroutine.running() == b.co
end
cederSiToca = function()
	if not enLaBusqueda() then return false end
	local ahora = P.Reloj()
	if ahora - tPedazo <= presupuesto then return false end
	Se.medidas.ms = Se.medidas.ms + (ahora - tPedazo)
	Se.medidas.cedidas = (Se.medidas.cedidas or 0) + 1
	coroutine.yield()
	tPedazo = P.Reloj()
	return true
end
-- 1.5.7 (H3): leer un pedazo nuevo del mapa (base64 de 4 096 celdas y sus registros) cuesta; se
-- leía a mitad del pedazo sin mirar el reloj (8-13 ms con un presupuesto de 3). Con la mitad del
-- presupuesto gastada, la búsqueda cede antes de leerlo. -> true si cedió
cederAntesDeLeer = function()
	if not enLaBusqueda() then return false end
	local ahora = P.Reloj()
	if ahora - tPedazo <= presupuesto * 0.5 then return false end
	Se.medidas.ms = Se.medidas.ms + (ahora - tPedazo)
	Se.medidas.cedidasLeer = (Se.medidas.cedidasLeer or 0) + 1
	coroutine.yield()
	tPedazo = P.Reloj()
	return true
end
-- 1.5.7 (H1): una franja que no ha llegado. La búsqueda la pide y espera: paso() la carga sola en
-- el cuadro que sigue (nunca en combate) y la búsqueda sigue en el otro. Sin cuadros (P.sincrono),
-- de una vez. -> true (llegó) | false (no está: no llegará en esta sesión) | nil (todavía no)
traerFranja = function(mapa, k)
	local pd = pedidas[mapa]
	if pd and pd[k] then return franjaLista(mapa, k) end
	if P.sincrono then
		if Se.Cargar(mapa, k) then return true end
		pd = pedidas[mapa]
		if pd and pd[k] then return false end
		return nil
	end
	if not enLaBusqueda() then return nil end
	local b = busqueda
	b.franja, b.franjaMapa = k, mapa
	Se.medidas.esperas = (Se.medidas.esperas or 0) + 1
	coroutine.yield()
	tPedazo = P.Reloj()
	return franjaLista(mapa, k)
end

-- Lo que no tuvo camino: la misma llegada desde cerca no se vuelve a buscar en un rato
-- (un destino en otra parte cerrada del mapa, Dalaran tras su cúpula: una búsqueda larga basta).
local fallos = {}            -- [clave de llegada] = { en, R1, C1, motivo }
local FALLO_SEG, FALLO_CELDAS = 30, 12
-- 1.5.1: un destino sin camino de verdad (se recorrió todo lo que se une a tu salida:
-- «sinCamino») o demasiado lejos («lejos», el tope de nodos) costó una búsqueda entera
-- de hasta 120 000 nodos; desde cerca no se vuelve a buscar en más rato ni en más yardas
-- (antes: cada ~100 yd y cada 30 s, otra búsqueda entera).
local FALLO_LARGO = { sinCamino = { 180, 36 }, lejos = { 120, 30 } } -- s, celdas

-- 1.5.1: las búsquedas terminadas (las últimas MAX_HECHAS, la más reciente primero):
-- un camino ya hallado a la misma llegada desde cerca se reusa (la flecha y el dibujo de
-- la ruta preguntan lo mismo desde lugares un poco distintos, y antes cada pregunta
-- distinta reiniciaba la búsqueda de la otra).
local hechas, MAX_HECHAS = {}, 6
local CERCA_SALIDA = 8 -- celdas (~66 yd): una salida así de cerca es «la misma pregunta»

-- Las tablas de la búsqueda, las mismas cada vez (se vacían al empezar): la flecha pide
-- caminos seguido y no deja basura. Tras una búsqueda muy grande se sueltan (no se queda
-- la memoria de 100 000 nodos).
local G_, DE_, H_, CADENA_, METAS_ = {}, {}, { n = 0, f = {}, v = {} }, {}, {}
local GRANDE = 20000
local VACIAR_MAX = 1500 -- 1.5.7 (H3): con más nodos que esto en las tablas, se sueltan en vez de vaciarlas
Se.ultimosVistos = 0    -- (los nodos que dejó la última búsqueda en las tablas)
local function vaciar(t) for k in pairs(t) do t[k] = nil end end
local function soltar()
	G_, DE_, H_, CADENA_ = {}, {}, { n = 0, f = {}, v = {} }, {}
end

-- 1.5.1: los pueblos de la otra facción (sus maestros de vuelo en la red de viaje)
-- cuestan más: la flecha los rodea si hay por dónde (si la salida o la llegada está
-- adentro, ese pueblo no cuenta). Bloques de 4 celdas (~33 yd) alrededor de cada uno.
local ENEMIGO_YD, ENEMIGO_EXTRA, BLOQUE = 110, 1.5, 4
local porNodo = {} -- [id del nodo] = { claves de bloque } (una vez por nodo)
local function bloquesDe(n)
	local l = porNodo[n.id]
	if l then return l end
	l = {}
	local R0, C0 = celda(n.wx, n.wy)
	local rad = floor(ENEMIGO_YD / CEL / BLOQUE + 0.5)
	local bR, bC = floor(R0 / BLOQUE), floor(C0 / BLOQUE)
	for dr = -rad, rad do
		for dc = -rad, rad do
			if dr * dr + dc * dc <= rad * rad then l[#l + 1] = (bR + dr) * 1024 + (bC + dc) end
		end
	end
	porNodo[n.id] = l
	return l
end
-- (el conjunto se recuerda: la misma red, mapa, facción y pueblos que no cuentan dan el
-- mismo conjunto, sin armar tablas nuevas en cada búsqueda)
local ultimoEnemigo = { }
local function enemigosPara(b)
	local f = P.Faccion and P.Faccion() or 0
	if f == 0 or not (V.Listo and V.Listo()) then return nil end
	local red = P.Red and P.Red()
	if not (red and red.lista) then return nil end
	local otro = 3 - f
	local lejos2 = (ENEMIGO_YD + 30) ^ 2
	-- primero, qué pueblos no cuentan (la salida o la llegada está adentro): una firma
	local firma, hay = 0, false
	for i, n in ipairs(red.lista) do
		if n.c == b.mapa and n.faccion == otro and n.wx and n.wy then
			hay = true
			if (n.wx - b.x1) ^ 2 + (n.wy - b.y1) ^ 2 <= lejos2 or (n.wx - b.x2) ^ 2 + (n.wy - b.y2) ^ 2 <= lejos2 then
				firma = firma + i * (firma % 7919 + 1)
			end
		end
	end
	if not hay then return nil end
	local u = ultimoEnemigo
	if u.red == red and u.mapa == b.mapa and u.otro == otro and u.firma == firma then return u.set end
	local set = {}
	for _, n in ipairs(red.lista) do
		if n.c == b.mapa and n.faccion == otro and n.wx and n.wy
			and (n.wx - b.x1) ^ 2 + (n.wy - b.y1) ^ 2 > lejos2 and (n.wx - b.x2) ^ 2 + (n.wy - b.y2) ^ 2 > lejos2 then
			for _, k in ipairs(bloquesDe(n)) do set[k] = true end
		end
	end
	u.red, u.mapa, u.otro, u.firma, u.set = red, b.mapa, otro, firma, set
	return set
end
Se.EnemigosPara = enemigosPara

-- 1.5.5: una caminata larga (LARGA yd en línea recta o más) busca primero por un corredor:
-- las celdas a ~200 yd del camino de la red de antes (bloques de BLOQUE_C celdas). Antes el
-- A* llenaba cada hondonada detrás de un cerro o un lago y a las TOPE celdas decía «lejos»
-- (de Lago Bermejo al puerto del este, la mitad de las caminatas de más de 1500 yd): la flecha
-- seguía la red de antes entera. En el corredor la búsqueda es chica y el camino sigue el
-- terreno de verdad; si por ahí no hay (el corredor se cierra), se busca como siempre.
-- La estimación en el corredor es lo que falta por el camino de la red (no la línea recta):
-- la búsqueda sigue el corredor sin llenar sus vueltas.
local LARGA, BLOQUE_C, ANCHO_C = 1200, 8, 3 -- yd; celdas por bloque; bloques a cada lado (~200 yd)
local CORREDOR_ = {} -- [bloque] = yardas que faltan por el camino de la red
local caminoRedB -- (la red de antes, V.Camino de Datos.lua; se pone abajo, donde se guarda)
local function armarCorredor(b)
	if not (caminoRedB and P.caminos) or P.EnCombate() then return false end
	local ok, pts = pcall(caminoRedB, b.mapa, b.x1, b.y1, b.x2, b.y2)
	if not ok or type(pts) ~= "table" or #pts < 4 then return false end
	vaciar(CORREDOR_)
	local paso, lado = CEL * BLOQUE_C / 2, CEL * BLOQUE_C
	local resto = 0
	for k = 1, #pts - 3, 2 do resto = resto + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
	for k = 1, #pts - 3, 2 do
		local x1, y1, x2, y2 = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
		local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		local n = max(1, floor(l / paso))
		for t = 0, n do
			local R, C = celda(x1 + (x2 - x1) * t / n, y1 + (y2 - y1) * t / n)
			local bR, bC = floor(R / BLOQUE_C), floor(C / BLOQUE_C)
			local r0 = resto - l * t / n
			for dr = -ANCHO_C, ANCHO_C do
				for dc = -ANCHO_C, ANCHO_C do
					local key, v = (bR + dr) * 1024 + (bC + dc), r0 + sqrt(dr * dr + dc * dc) * lado
					local viejo = CORREDOR_[key]
					if not viejo or v < viejo then CORREDOR_[key] = v end
				end
			end
		end
		resto = resto - l
	end
	return true
end
Se.Corredor = CORREDOR_ -- (para el banco)

-- (lo de la búsqueda de ahora, para relajar sin crear una función por búsqueda)
local bMapa, bGR, bGC, uR, uC, uCapa, uG, uCosto, uId, bEnemigo, bCorredor
-- La estimación de lo que falta: W * yardas en línea recta, o por el corredor (1.5.5) | nil (fuera)
local wB = W
local function estima(R, C)
	if bCorredor then
		local v = bCorredor[floor(R / BLOQUE_C) * 1024 + floor(C / BLOQUE_C)]
		return v and wB * v
	end
	return wB * octil(R, C, bGR, bGC)
end
local function relajar(R2, C2, capa2, d)
	local h = estima(R2, C2)
	if not h then return end
	local fl = bandera(bMapa, R2, C2, capa2)
	if not fl then return end
	local id2 = idDe(R2, C2, capa2)
	local paso = (d == 2 or d == 3 or d == 6 or d == 7) and DIAG or CEL
	local nc = uG + paso * (uCosto + costoDe(fl)) * 0.5
	if bEnemigo and bEnemigo[floor(R2 / BLOQUE) * 1024 + floor(C2 / BLOQUE)] then nc = nc + paso * ENEMIGO_EXTRA end
	local viejo = G_[id2]
	if not viejo or nc < viejo - 1e-6 then
		G_[id2] = nc
		DE_[id2] = uId
		empujar(H_, nc + h, id2)
	end
end

-- 1.5.2: de los nodos de salida y de llegada, los de las zonas que tienen las dos puntas.
-- -> ini, fin (sin cambiar si alguna zona no se sabe: paquete v4) | nil (ninguna en común)
local ZI_, ZF_ = {}, {}
local function mismaZona(mapa, ini, fin)
	vaciar(ZI_) vaciar(ZF_)
	for _, n in ipairs(ini) do
		local z = zonaDe(mapa, n[1], n[2], n[3])
		if not z then return ini, fin end
		ZI_[z] = true
	end
	local comun = false
	for _, n in ipairs(fin) do
		local z = zonaDe(mapa, n[1], n[2], n[3])
		if not z then return ini, fin end
		ZF_[z] = true
		if ZI_[z] then comun = true end
	end
	if not comun then return nil end
	local i2, f2 = ini, fin
	for k = 1, #ini do
		if not ZF_[zonaDe(mapa, ini[k][1], ini[k][2], ini[k][3])] then
			i2 = {}
			for _, n in ipairs(ini) do if ZF_[zonaDe(mapa, n[1], n[2], n[3])] then i2[#i2 + 1] = n end end
			break
		end
	end
	for k = 1, #fin do
		if not ZI_[zonaDe(mapa, fin[k][1], fin[k][2], fin[k][3])] then
			f2 = {}
			for _, n in ipairs(fin) do if ZI_[zonaDe(mapa, n[1], n[2], n[3])] then f2[#f2 + 1] = n end end
			break
		end
	end
	return i2, f2
end

-- 1.5.5: de unos pisos, los de la altura `z` (a PISO yd o menos) o, si ninguno, el más cercano a
-- ella; los de altura desconocida (celdas de un solo piso) se quedan.
local function cercaEnAltura(mapa, lista, z)
	local dentro, mejor, md = {}, nil, huge
	for _, n in ipairs(lista) do
		local nz = alturaDe(mapa, n[1], n[2], n[3])
		if nz == nil then
			dentro[#dentro + 1] = n
		else
			local d = abs(nz - z)
			if d <= PISO then dentro[#dentro + 1] = n end
			if d < md then mejor, md = n, d end
		end
	end
	if mejor and md > PISO then dentro[#dentro + 1] = mejor end
	return #dentro > 0 and dentro or lista
end

-- -> lista de ids de celdas (de la salida a la llegada), nil, vistos | nil, motivo, vistos
local function buscar(b)
	local mapa = b.mapa
	local ini = cercanos(mapa, b.x1, b.y1, 4, b.z1, b.adentro)
	local fin = cercanos(mapa, b.x2, b.y2, 6, b.z2)
	if #ini == 0 or #fin == 0 then return nil, "sinDatos" end
	-- 1.5.2: ¿la salida y la llegada están en la misma zona unida? Si no, no hay camino: se
	-- dice al instante (antes, una búsqueda de hasta 120 000 celdas que recorría toda la zona
	-- de tu salida: partes de Roca Negra, la Masacre por fuera, rincones de Forjaz). Si sí,
	-- solo cuentan los pisos de salida y llegada de una zona que se une con la otra punta.
	local ini0, fin0 = ini, fin
	ini, fin = mismaZona(mapa, ini, fin)
	-- 1.5.5: sin tu altura, el piso de salida se adivina con «adentro o afuera»; afuera se
	-- quedaba con el terreno, y en una ciudad sobre el terreno (Ventormenta) ese es el suelo
	-- escondido bajo las calles, otra zona: «sin camino» y la flecha seguía la red de antes
	-- (de la puerta de Ventormenta a la Abadía, bajando hasta Villadorada). Lo mismo con una
	-- altura que no calza con ningún piso (entre el suelo escondido y la calle): el más cercano
	-- era el escondido. Si el piso escogido no se une con la llegada, cuentan los otros pisos de
	-- ahí que sí se unen (con tu altura, el más cercano a ella de esos).
	if not ini and (b.z1 ~= nil or b.adentro ~= nil) then
		local todos = cercanos(mapa, b.x1, b.y1, 4)
		if #todos > #ini0 then
			ini, fin = mismaZona(mapa, todos, fin0)
			if ini and b.z1 then ini = cercaEnAltura(mapa, ini, b.z1) end
			if ini then b.otroPiso = true end
		end
	end
	if not ini then
		b.alInstante = true
		Se.medidas.alInstante = (Se.medidas.alInstante or 0) + 1
		return nil, "sinCamino", 0
	end
	-- (1.5.7, H3: los pueblos de la otra facción arman su conjunto la primera vez: en su propio pedazo)
	if cederSiToca() and busqueda ~= b then return nil, "dejada", 0 end
	b.enemigo = enemigosPara(b) -- (1.5.1: solo si hay búsqueda de verdad)
	-- (1.5.6, R4: lo de arriba ya pudo gastar el cuadro; el bucle empieza en el que sigue)
	if cederSiToca() and busqueda ~= b then return nil, "dejada", 0 end
	local GR, GC = celda(b.x2, b.y2)
	local h = H_
	-- (1.5.5: una caminata larga que llega al tope prueba otra vez por el corredor de la red de antes)
	b.corredor = false
	local larga = b.tope >= TOPE and sqrt((b.x2 - b.x1) ^ 2 + (b.y2 - b.y1) ^ 2) >= LARGA
	b.W = larga and W_LARGA or W
	-- 1.5.7 (H3): vaciar las tablas de una búsqueda grande (la de antes, o esta misma al pasar al corredor
	-- con 120 000 nodos vistos) recorría cientos de miles de lugares sin mirar el reloj: 20-25 ms en un
	-- cuadro. Grandes, se sueltan y se empieza con tablas nuevas (el juego recoge las viejas poco a poco).
	local function empezar(grande)
		if grande or Se.ultimosVistos > VACIAR_MAX then
			soltar()
			h = H_
		else
			vaciar(G_) vaciar(DE_)
			vaciar(h.f) vaciar(h.v) h.n = 0
		end
		Se.ultimosVistos = 0
		vaciar(METAS_)
		bGR, bGC, bCorredor, wB = GR, GC, b.corredor and CORREDOR_ or nil, b.W
		for _, n in ipairs(fin) do METAS_[idDe(n[1], n[2], n[3])] = true end
		for _, n in ipairs(ini) do
			local id = idDe(n[1], n[2], n[3])
			G_[id] = n[4]
			empujar(h, n[4] + (estima(n[1], n[2]) or wB * octil(n[1], n[2], GR, GC)), id)
		end
	end
	empezar()
	local vistos, desde, fase = 0, 0, 0
	local hallado
	while true do
		-- (otra búsqueda tomó las tablas mientras esta esperaba su turno: se deja)
		if busqueda ~= b then return nil, "dejada", vistos end
		local u, f = sacar(h)
		-- (por el corredor tampoco: la búsqueda entera ya había llegado al tope)
		if not u and b.corredor then return nil, "lejos", vistos end
		if not u then return nil, "sinCamino", vistos end
		local R, C, capa = deId(u)
		local gu = G_[u]
		bGR, bGC, bCorredor, wB = GR, GC, b.corredor and CORREDOR_ or nil, b.W
		if f <= gu + (estima(R, C) or wB * octil(R, C, GR, GC)) + 1e-6 then
			vistos = vistos + 1
			if METAS_[u] then hallado = u break end
			local otra = false
			if vistos - fase > b.tope then
				-- (1.5.5: una caminata larga: otra vuelta, por el corredor; si no, «lejos»)
				if larga and not b.corredor and fase == 0 and armarCorredor(b) then
					b.corredor, fase, otra = true, vistos, true
					Se.medidas.porCorredor = (Se.medidas.porCorredor or 0) + 1
					-- (1.5.7, H3: armar el corredor ya costó; la vuelta por él empieza en el pedazo que sigue)
					if cederSiToca() and busqueda ~= b then return nil, "dejada", vistos end
					empezar(true)
				else
					return nil, b.tope < TOPE and "despues" or "lejos", vistos
				end
			end
			if not otra then
				bMapa, bEnemigo = mapa, b.enemigo
				uR, uC, uCapa, uG, uId = R, C, capa, gu, u
				uCosto = costoDe(bandera(mapa, R, C, capa) or 0)
				vecinos(mapa, R, C, capa, relajar)
			end
			-- (un pedazo por cuadro: MS ms, o POR_CUADRO nodos aunque el reloj no avance)
			-- (1.5.6: el reloj del pedazo es uno para todo, tPedazo: también lo que cedió al leer una pieza;
			-- y se mira cada 10 nodos, no cada 50: 50 nodos con piezas nuevas ya pasaban de los 3 ms)
			if vistos % 10 == 0 and (P.Reloj() - tPedazo > presupuesto or vistos - desde >= POR_CUADRO) then
				Se.medidas.ms = Se.medidas.ms + (P.Reloj() - tPedazo)
				Se.ultimosVistos = vistos -- (si otra pregunta la deja, la siguiente sabe cuánto hay en las tablas)
				coroutine.yield()
				tPedazo = P.Reloj()
				desde = vistos
			end
		end
	end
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
		-- (1.5.6, R4: alisar un camino largo también respeta el presupuesto del cuadro)
		cederSiToca()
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
-- 1.5.7: la búsqueda queda «hecha» al FINAL (antes al empezar): alisar un camino largo cede el cuadro
-- (1.5.6, R4) y paso() ya no seguía una búsqueda hecha: se quedaba sin puntos, la flecha tomaba la red
-- de antes y a los 2 s volvía a buscar lo mismo (en el banco fiel, 9 de 12 viajes entre pueblos).
local function terminar(b, celdas, motivo, vistos)
	b.fin = P.Ahora()
	b.motivo = motivo
	Se.medidas.nodos = Se.medidas.nodos + (vistos or 0)
	if (vistos or 0) > GRANDE then soltar() Se.ultimosVistos = 0 else Se.ultimosVistos = vistos or 0 end
	if motivo == "despues" then Se.despues = true elseif motivo ~= "dejada" then Se.despues = nil end
	if not celdas then
		if b.llave and motivo ~= "error" and motivo ~= "dejada" then
			if next(fallos) and Se.medidas.fallos and Se.medidas.fallos % 50 == 0 then fallos = {} end
			-- (1.5.2: un «sinCamino» por zonas costó nada: vale lo de siempre, no los 180 s de uno buscado)
			local largo = not b.alInstante and FALLO_LARGO[motivo] or nil
			local seg = largo and largo[1] or FALLO_SEG
			-- (1.5.1: «despues» no es un fallo: vale solo hasta que pasa la entrada y se busca entero)
			if motivo == "despues" then seg = max(0, ENTRANDO - (P.Ahora() - entro)) end
			fallos[b.llave] = { en = P.Ahora(), R1 = b.R1, C1 = b.C1, motivo = motivo, z1 = b.z1, adentro = b.adentro,
				seg = seg, celdas = largo and largo[2] or FALLO_CELDAS }
			Se.medidas.fallos = (Se.medidas.fallos or 0) + 1
		end
		b.hecha = true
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
	b.hecha = true
	Se.medidas.halladas = Se.medidas.halladas + 1
	-- (a las hechas, la más reciente primero; las de más se olvidan)
	for k = #hechas, 1, -1 do if hechas[k] == b then table.remove(hechas, k) end end
	table.insert(hechas, 1, b)
	for k = #hechas, MAX_HECHAS + 1, -1 do hechas[k] = nil end
end

local paso
-- (el pedazo que sigue, en el cuadro que viene: una sola función por búsqueda, no una por cuadro)
local function otroCuadro(b)
	if B.Despues and not P.sincrono then
		local f = b.sigue
		if not f then f = function() paso(b) end b.sigue = f end
		B.Despues(0, f)
	else
		paso(b)
	end
end
-- 1.5.7 (H1): la franja que la búsqueda espera se carga sola en su cuadro (nunca en combate, ni
-- recién entrado, ni encima de una animación). Si el cuadro de Alfa ya va gastado a la mitad
-- (N.Tarea), espera al que sigue (hasta ESPERA_CUADROS veces).
local ESPERA_CUADROS = 10
local function cargarEspera(b)
	if not puedeCargar() then return false end
	local Tr = tarea()
	if Tr and Tr.Queda and Tr.Queda() < (Tr.TOPE or 8) * 0.5 and (b.esperaCuadros or 0) < ESPERA_CUADROS then
		b.esperaCuadros = (b.esperaCuadros or 0) + 1
		return false
	end
	b.esperaCuadros = nil
	local mapa, k = b.franjaMapa, b.franja
	b.franja, b.franjaMapa = nil, nil
	Se.Cargar(mapa, k)
	return true
end

paso = function(b)
	if busqueda ~= b or b.hecha then return end
	if b.franja then
		cargarEspera(b)
		-- (cargada o no, la búsqueda sigue en el cuadro que viene: este ya tuvo su carga)
		otroCuadro(b)
		return
	end
	-- 1.5.7 (H3): el cuadro de trabajo de fondo es uno para todo Alfa (N.Tarea)
	local Tr = tarea()
	local lim = (P.EnCombate() or P.Ahora() < (Se.calma or 0)) and MS_MIN or MS
	if Tr and Tr.Queda then lim = max(MS_MIN, min(lim, Tr.Queda())) end
	presupuesto = lim
	local tt = Tr and Tr.Abrir()
	tPedazo = P.Reloj()
	local ok, err = coroutine.resume(b.co)
	-- (1.5.6, R4: el pedazo más largo, para /alfa viaje y el banco; y lo del último pedazo)
	local gasto = P.Reloj() - tPedazo
	if Tr then Tr.Cerrar(tt) end
	if gasto > (Se.medidas.peorPedazo or 0) then Se.medidas.peorPedazo = gasto end
	if coroutine.status(b.co) == "dead" then Se.medidas.ms = Se.medidas.ms + gasto end
	if not ok then
		terminar(b, nil, "error")
		if B.Error then B.Error(err) end
	elseif coroutine.status(b.co) == "dead" then
		-- (terminar ya lo llamó la corutina)
	else
		otroCuadro(b)
		return
	end
	if b.hecha and b.alTerminar then B.Intentar("senderos.alTerminar", b.alTerminar, b) end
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

-- 1.5.1: misma pregunta = la misma llegada (celda y piso) desde una salida cercana
-- (CERCA_SALIDA celdas). Antes tenía que ser la misma celda de salida: caminando, cada
-- pregunta nueva de la flecha (o del dibujo de la ruta) reiniciaba la búsqueda y una
-- larga nunca terminaba (la flecha apuntaba derecho y se gastaban 3 ms por cuadro).
-- (y desde el mismo piso: con las dos alturas, a PISO yd o menos; sin ellas, los dos
-- adentro o los dos afuera. Desde Entrañas no sirve el camino de las ruinas de arriba.)
local function mismaSalida(b, z1, adentro)
	if b.z1 and z1 then return abs(b.z1 - z1) <= PISO end
	return b.adentro == adentro
end
local HECHA_SEG = 120 -- s: un camino hallado se reusa así de reciente, no más
local function parecida(b, mapa, R1, C1, R2, C2, z2, z1, adentro)
	return b ~= nil and b.mapa == mapa and b.z2 == z2 and b.R2 == R2 and b.C2 == C2
		and max(abs(b.R1 - R1), abs(b.C1 - C1)) <= CERCA_SALIDA and mismaSalida(b, z1, adentro)
end

-- Un camino hallado, desde donde estás: con la misma celda de salida se cambia su
-- primer punto; desde otra (cerca), se va primero a su salida (la flecha lo pasa al
-- ir por él: Seguir.lua avanza por proyección).
local function desde(b, R1, C1, x1, y1, out)
	local pts = copiar(b.puntos, out)
	if b.R1 == R1 and b.C1 == C1 then
		pts[1], pts[2] = x1, y1
		return pts, b.yardas
	end
	table.insert(pts, 1, y1)
	table.insert(pts, 1, x1)
	return pts, b.yardas + sqrt((b.x1 - x1) ^ 2 + (b.y1 - y1) ^ 2)
end

-- ¿Algo ya buscado (o buscándose) responde esta pregunta? -> puntos, yardas | nil, motivo | nil
local function yaSabido(mapa, R1, C1, R2, C2, z2, x1, y1, out, z1, adentro)
	-- (la llave de un fallo lleva la llegada y si se salió de adentro: lo que no tuvo
	-- camino desde una cueva o un edificio no bloquea al salir; y el piso, si se sabe)
	local llave = mapa .. ":" .. R2 .. ":" .. C2 .. ":" .. tostring(z2) .. ":" .. tostring(adentro)
	local f = fallos[llave]
	if f and P.Ahora() - f.en < (f.seg or FALLO_SEG) and max(abs(f.R1 - R1), abs(f.C1 - C1)) <= (f.celdas or FALLO_CELDAS)
		and mismaSalida(f, z1, adentro) then
		return nil, f.motivo
	end
	local b = busqueda
	if b and not b.hecha and parecida(b, mapa, R1, C1, R2, C2, z2, z1, adentro) then return nil, "buscando" end
	local ahora = P.Ahora()
	for k = #hechas, 1, -1 do
		if ahora - (hechas[k].fin or 0) > HECHA_SEG then table.remove(hechas, k) end
	end
	for k = 1, #hechas do
		local h = hechas[k]
		if parecida(h, mapa, R1, C1, R2, C2, z2, z1, adentro) then
			if k > 1 then table.remove(hechas, k) table.insert(hechas, 1, h) end
			return desde(h, R1, C1, x1, y1, out)
		end
	end
	return nil, nil, llave
end

-- -> puntos, yardas | nil, motivo
--   op.leer = true: solo lo que ya se sabe (lo hallado, lo que no tuvo camino, lo que se
--   está buscando); nunca empieza una búsqueda ni carga un paquete (el dibujo de la ruta).
function V.Sendero(mapa, x1, y1, x2, y2, out, alTerminar, z2, op)
	mapa, x1, y1, x2, y2, z2 = tonumber(mapa), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2), tonumber(z2)
	if not (mapa and x1 and y1 and x2 and y2) then return nil, "punto" end
	local leer = type(op) == "table" and op.leer
	local recien = false
	if not crudo[mapa] then
		if leer then return nil, "sinDatos" end
		recien = true
		-- (1.5.7: la franja de la salida; las demás llegan cuando la búsqueda las pide)
		if not Se.Cargar(mapa, franjaDe(mapa, x1) or 1) then
			if P.EnCombate() then return nil, "combate" end
			return nil, intentado[mapa] and "sinDatos" or "esperando"
		end
	end
	local R1, C1 = celda(x1, y1)
	local R2, C2 = celda(x2, y2)
	local z1, adentro = V.Altura and V.Altura() or nil, Se.Adentro()
	local pts, info, llave = yaSabido(mapa, R1, C1, R2, C2, z2, x1, y1, out, z1, adentro)
	-- (sin cuadros de por medio, P.sincrono: la búsqueda que ya corre se termina aquí)
	if info == "buscando" and P.sincrono and busqueda and not busqueda.hecha then
		paso(busqueda)
		pts, info, llave = yaSabido(mapa, R1, C1, R2, C2, z2, x1, y1, out, z1, adentro)
		if not (pts or info) and busqueda and busqueda.hecha and not busqueda.puntos then return nil, busqueda.motivo end
	end
	if pts or info then return pts, info end
	if leer then return nil, "sinCache" end
	local b = { llave = llave, tope = (P.Ahora() - entro < ENTRANDO) and TOPE_ENTRANDO or TOPE, mapa = mapa, x1 = x1, y1 = y1, x2 = x2, y2 = y2, R1 = R1, C1 = C1, R2 = R2, C2 = C2, alTerminar = alTerminar,
		z1 = z1, z2 = z2, adentro = adentro }
	b.co = coroutine.create(function()
		local celdas, motivo, vistos = buscar(b)
		terminar(b, celdas, motivo, vistos)
	end)
	busqueda = b
	Se.medidas.buscadas = Se.medidas.buscadas + 1
	Se.medidas.ultima = b -- (para /alfa viaje y el banco: de dónde a dónde fue la última)
	-- (con el paquete recién cargado en esta llamada, la búsqueda empieza en el cuadro siguiente)
	if recien and B.Despues and not P.sincrono then
		otroCuadro(b)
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
-- (para el banco: lo que no tuvo camino)
function Se.Fallos() return fallos end

-- El nodo de llegada de la última búsqueda (para /alfa viaje y el banco): R, C, capa, altura | nil
function V.SenderoMeta()
	local b = busqueda
	local m = b and b.meta
	if not m then return nil end
	return m[1], m[2], m[3], (alturaDe(b.mapa, m[1], m[2], m[3]))
end

-- El banco: olvida lo leído y lo cargado (1.5.7: con soloBusquedas, lo cargado se queda: las
-- franjas siguen; se olvidan los pedazos leídos y lo buscado).
function Se.Olvidar(soloBusquedas)
	abiertos, nAbiertos, busqueda, fallos = {}, 0, nil, {}
	uso, ultimoId, ultimoP, hechas = {}, nil, nil, {}
	if soloBusquedas then return end
	crudo, intentado = {}, {}
	listas, pedidas = {}, {}
end

---------------------------------------------------------------------------
-- V.Camino (lo que piden la flecha y el dibujo de la ruta): primero los
-- Senderos; mientras buscan, «preparando» (se vuelve a preguntar); sin ellos
-- o sin camino por ellos, la red de antes.
-- 1.5.1: un solo dueño de las búsquedas: la flecha. op.leer (el dibujo de la ruta,
-- V.Trazos) solo lee lo ya hallado y, si no, la red de antes si ya está armada; nunca
-- empieza una búsqueda, ni carga el paquete de otro continente, ni cambia V.FuenteCamino.
---------------------------------------------------------------------------
local CERQUITA = 6 -- yardas: más cerca que esto, derecho
local caminoRed = V.Camino
caminoRedB = caminoRed
Se.RedVieja = caminoRed -- (para el banco)

-- Al terminar una búsqueda, la flecha pregunta de nuevo sin esperar sus 2 s (1.5.1:
-- también si se había salido del camino o seguía la red de antes mientras tanto).
local function alTerminar()
	local S = P.S
	local ca = S and S.camino
	if S and (not ca or ca.fuera or ca.reintento) then S.caminoEn = nil end
end

function V.Camino(c, x1, y1, x2, y2, out, z2, op)
	c, x1, y1, x2, y2 = tonumber(c), tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2)
	if not (c and x1 and y1 and x2 and y2) then return nil, "punto" end
	local leer = type(op) == "table" and op.leer
	local recto = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
	if recto > CERQUITA then
		local pts, info = V.Sendero(c, x1, y1, x2, y2, out, alTerminar, z2, op)
		if pts then
			if not leer then Se.fuente = "senderos" end
			return pts, info
		end
		if info == "buscando" and not leer then return nil, "preparando" end
	end
	if leer then
		if not (caminoRed and P.caminos) then return nil, "sinCache" end
		return caminoRed(c, x1, y1, x2, y2, out)
	end
	Se.fuente = "red"
	if caminoRed then return caminoRed(c, x1, y1, x2, y2, out) end
	return nil, "sinDatos"
end

-- ¿De dónde salió el último camino? "senderos" | "red" | nil (para /alfa viaje y el banco)
function V.FuenteCamino() return Se.fuente end
