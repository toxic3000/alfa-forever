-- Alfa - Viaje: lo que Alfa aprende del juego al viajar (1.4.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que las bases de los servidores no saben y el juego sí:
--   * los maestros de vuelo que conoce este personaje: al abrir el mapa de
--     vuelo (TAXIMAP_OPENED, C_TaxiMap.GetAllTaxiNodes: los «actual» y
--     «alcanzable») y el mapa del mundo (C_TaxiMap.GetTaxiNodesForMap); uno que
--     las bases no traen (de Forever) se anota con su lugar y su nombre, y las
--     escalas de cada ruta que enseña el mapa (TaxiGetNodeSlot) dan sus vuelos;
--   * cuánto dura cada vuelo: al despegar (TakeTaxiNode) y al aterrizar cerca
--     del destino (PLAYER_CONTROL_GAINED; 1.5.8: mirando otra vez hasta que el
--     juego deja de decir «en el grifo», y con el FLIGHT_ENDED del cronómetro);
--     sobrevive a un /reload en el aire. Una sola cuenta: el cronómetro de
--     Comodidades (VueloReloj.lua) anota aquí también (V.Anotar, una vez por vuelo);
--   * cuándo sale cada barco y cuánto tarda: la última vez que estuviste parado
--     en su muelle antes de irte con él es su salida, y lo que tardaste en
--     llegar al otro muelle, su viaje (con eso la espera ya no es la mitad del
--     período sino lo que falta para la próxima salida);
--   * a dónde te lleva la piedra de hogar: al usarla (UNIT_SPELLCAST_SUCCEEDED)
--     o, al cambiar de posada, la posada más cerca de donde estás;
--   * los saltos que solo tiene Forever (un barco nuevo): una pantalla de carga
--     que te deja lejos, sin piedra, vuelo, portal ni transporte conocido;
--     vistos dos veces, entran a la red como «aprendido» (1.5.3: a un mapa al que
--     la red no llega, como lo próximo de Forever, basta una vez);
--   * 1.5.5: si un barco que Forever reemplazó con una ronda (el directo de Menethil a
--     Auberdine) sigue corriendo: cruzar de una parada a otra sin la de en medio y en
--     menos tiempo que la ronda lo vuelve a la red (se anota como cualquier barco y se
--     comparte igual); parar en la de en medio confirma la ronda (d.rondas);
--   * 1.5.5: de qué facción es una nave de las dos: usarla la confirma para la tuya; esperar
--     en su parada más de dos vueltas sin que te lleve, dos veces, la cierra para tu facción;
--   * 1.5.5: los vuelos con guion (sin maestro de vuelo: el juego te sube a un grifo, como el
--     del pico de la isla, TaxiPath 12018): de dónde despegaste a dónde aterrizaste, como un salto;
-- Una sola vez, lo que el motor ya sabía (vuelos conocidos y la posada) pasa a
-- lo propio, para no empezar peor que hoy (se va con el motor en la 1.5.0).
-- Guardado: AlfaDB.alfaViaje (de la cuenta: vuelos medidos, barcos, nodos y
-- saltos) y AlfaCharDB.alfaViaje (del personaje: conocidos, piedra, vuelo en curso).
--
--   V.Aprendido() -> copia de lo aprendido (para compartir con la manada)
--   V.Anotar(tipo, datos, deOtro) -> bool   tipo "vuelo" { a, b, segundos } | "barco" { id, lado, salida, viaje }

local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, pairs, ipairs, tonumber, rawget, pcall = type, pairs, ipairs, tonumber, rawget, pcall
local floor, huge = math.floor, math.huge
local TOPE_SALTOS = 30

local CERCA_NODO = 150      -- yardas: aterrizaste en el destino
local EN_MUELLE = 60        -- yardas: estás en el muelle (o en la cubierta)
local CERCA_MUELLE = 300    -- yardas: estás cerca de un muelle (se mira más seguido)
local LLEGA_MUELLE = 200    -- yardas: llegaste al otro muelle
local SALTO = 1000          -- yardas: una pantalla de carga que te deja así de lejos es un salto
local VUELO_MIN, VUELO_MAX = 10, 1800
local TOPE_MEDIDAS = 5      -- lo medido es el promedio de las últimas (pesa más lo nuevo)
local VUELO_RECTO = 1.38    -- un vuelo aprendido del mapa: la línea recta x1,38 (la mediana de la red)
local RONDA_PARTE = 0.75    -- 1.5.5: un cruce así de más corto que la ronda es otro barco (el directo)
local NIEGA_VECES = 2       -- 1.5.5: esperas sin que la nave te lleve para cerrarla a tu facción
local GUION_MIN = 300       -- 1.5.5: yardas: un vuelo con guion más corto no es un viaje

local function cuenta()
	if type(AlfaDB) ~= "table" then return nil end
	local d = AlfaDB.alfaViaje
	if type(d) ~= "table" then d = {} AlfaDB.alfaViaje = d end
	for _, k in ipairs({ "vuelos", "barcos", "nodos", "enlaces", "saltos", "rondas", "facciones" }) do
		if type(d[k]) ~= "table" then d[k] = {} end
	end
	return d
end

local function personaje()
	if type(AlfaCharDB) ~= "table" then return nil end
	local d = AlfaCharDB.alfaViaje
	if type(d) ~= "table" then d = {} AlfaCharDB.alfaViaje = d end
	if type(d.conocidos) ~= "table" then d.conocidos = {} end
	return d
end
P.Cuenta, P.Personaje = cuenta, personaje

local function cambio()
	P.version = (P.version or 0) + 1
	P.medidosArmados = nil
	P.Olvidar()
end

---------------------------------------------------------------------------
-- Lo que lee Ruta.lua
---------------------------------------------------------------------------
local vacio = {}
function P.Conocidos()
	local d = personaje()
	return d and d.conocidos or vacio
end

-- medidos[a][b] = segundos
function P.Medidos()
	if P.medidosArmados then return P.medidosArmados end
	local d = cuenta()
	local out = {}
	for k, v in pairs(d and d.vuelos or vacio) do
		local a, b = k:match("^(%d+):(%d+)$")
		local s = type(v) == "table" and tonumber(v.s)
		if a and s then
			a, b = tonumber(a), tonumber(b)
			out[a] = out[a] or {}
			out[a][b] = s
		end
	end
	P.medidosArmados = out
	return out
end

-- 1.5.0: el reino donde se midió una salida (las vueltas dependen de cuándo
-- arrancó cada servidor: lo medido en otro reino no vale aquí).
local function reino()
	local f = rawget(_G, "GetRealmName")
	local ok, r = false, nil
	if type(f) == "function" then ok, r = pcall(f) end
	if ok and type(r) == "string" and r ~= "" and not (issecretvalue and issecretvalue(r)) then return r end
	return "?"
end
P.Reino = reino

-- La espera y el viaje de un transporte desde un lado, llegando ahí `despues` segundos desde ahora.
-- 1.7.0: del tranvía no se aprende ni se usa nada medido: su puerta no es el andén (es otro mapa), así
-- que lo que se medía era cuándo cruzabas la puerta y tu espera adentro, no la salida del tren.
function P.Espera(t, lado, despues)
	if t and t.tipo == "tranvia" then return nil, nil end
	local d = cuenta()
	local b = d and t and d.barcos[t.id] and d.barcos[t.id][lado]
	-- 1.5.4: en una ronda (Menethil > Costasur > Auberdine) la salida de un muelle es la
	-- misma para todos sus pares: se anota en el que sale de ahí (su lado a).
	local st, sl = P.SalidaDe(t, lado)
	local bs = st ~= t and d and d.barcos[st.id] and d.barcos[st.id][sl]
	if type(bs) == "table" and bs.salida then
		b = type(b) == "table" and b or {}
		b = { salida = bs.salida, reino = bs.reino, viaje = b.viaje }
	end
	if type(b) ~= "table" then return nil, nil end
	local viaje = tonumber(b.viaje)
	local salida, periodo = tonumber(b.salida), t.periodo
	if b.reino and b.reino ~= reino() then salida = nil end
	local espera
	if salida and periodo and periodo > 0 then
		local llego = P.Servidor() + (despues or 0)
		espera = (salida - llego) % periodo
	end
	return espera, viaje
end

-- La posada de tu piedra: { c, wx, wy, nombre } | nil
function P.SitioPiedra()
	local d = personaje()
	local Cl = P.Cl()
	local nombre = Cl and Cl.Hogar and Cl.Hogar()
	local s = d and d.piedra
	if type(s) == "table" and s.c and s.wx and s.wy and (nombre == nil or s.nombre == nil or s.nombre == nombre) then
		return s
	end
	return nil
end

function V.Posada()
	local s = P.SitioPiedra()
	if not s then return nil end
	return { c = s.c, wx = s.wx, wy = s.wy, nombre = s.nombre, name = s.nombre }
end

function V.NodosConocidos()
	local out = {}
	for id in pairs(P.Conocidos()) do out[id] = true end
	return out
end

-- Los maestros de vuelo del continente c que puedes aprender todavía (los de tu facción y clase).
function V.NodosPorAprender(c, out)
	out = out or {}
	local n = 0
	-- 1.5.0 (carga contra la 1.4.6): mirar los vuelos que faltan no carga Alfa_Viajes (eso
	-- pasa cuando hace falta una ruta); sin el paquete, ninguno todavía (ALFA_VIAJES_LISTOS avisa).
	local red = V.Listo and V.Listo() and P.Red() or nil
	local conocidos, faccion = P.Conocidos(), P.Faccion()
	for _, nd in ipairs(red and red.lista or vacio) do
		if nd.c == c and not conocidos[nd.id] and (nd.faccion == 3 or faccion == 0 or nd.faccion == faccion) and not nd.clase then
			n = n + 1
			out[n] = V.Nodo(nd.id) or nd
		end
	end
	for i = n + 1, #out do out[i] = nil end
	return out
end

-- Lo aprendido de la cuenta, encima de la red del paquete.
function P.MezclarAprendido(red)
	local d = cuenta()
	if not d then return end
	for id, n in pairs(d.nodos) do
		id = tonumber(id)
		if id and type(n) == "table" and n.c and n.wx and n.wy then
			local nd = red.nodos[id]
			if not nd then
				nd = { id = id, c = n.c, wx = n.wx, wy = n.wy, faccion = n.f or 3, aprendido = true }
				nd.faction = nd.faccion
				red.nodos[id] = nd
				red.lista[#red.lista + 1] = nd
			end
			nd.nombre = nd.nombre or n.nombre
		end
	end
	for k, y in pairs(d.enlaces) do
		local a, b = k:match("^(%d+):(%d+)$")
		a, b, y = tonumber(a), tonumber(b), tonumber(y)
		if a and b and y and not (red.vuelos[a] and red.vuelos[a][b]) then
			red.vuelos[a] = red.vuelos[a] or {}
			red.vuelos[a][b] = y
		end
	end
	-- 1.5.3: los mapas a los que la red ya llega (continentes, la Isla Zephras, mazmorras...).
	-- Un salto a (o desde) un mapa que nadie une, lo nuevo de Forever, sirve visto una vez: sin él
	-- no habría ninguna ruta. Entre mapas ya unidos sigue pidiendo dos (un invocador, una
	-- pantalla rara no se vuelven ruta por una vez).
	local unidos = {}
	for _, n in ipairs(red.lista) do unidos[n.c] = true end
	for _, t in ipairs(red.transportes) do unidos[t.a.c], unidos[t.b.c] = true, true end
	for _, t in ipairs(red.portales) do unidos[t.a.c], unidos[t.b.c] = true, true end
	-- 1.5.4: un salto que ya hace un transporte de los datos (el barco de Ventormenta a
	-- Auberdine, que antes se aprendía al jugar) no se suma otra vez: lo explica ese barco.
	local function deDatos(s)
		for _, t in ipairs(red.transportes) do
			if t.tipo ~= "aprendido" then
				for _, l in ipairs({ "a", "b" }) do
					local e, o = t[l], t[l == "a" and "b" or "a"]
					if (P.Yardas(s.a.c, s.a.wx, s.a.wy, e.c, e.wx, e.wy) or huge) <= LLEGA_MUELLE
						and (P.Yardas(s.b.c, s.b.wx, s.b.wy, o.c, o.wx, o.wy) or huge) <= LLEGA_MUELLE then return true end
				end
			end
		end
		return false
	end
	-- 1.5.5: el barco que Forever reemplazó con una ronda (tools/viajes.py, REEMPLAZA) vuelve a la red
	-- si se vio correr (Aprende «directo»: se anotó su salida o su viaje, tuyo o de la manada).
	for _, t in ipairs(red.ocultos or {}) do
		local b = d.barcos[t.id]
		if type(b) == "table" and (type(b.a) == "table" or type(b.b) == "table") then
			t.directo = true
			red.transportes[#red.transportes + 1] = t
		end
	end
	-- 1.5.5: la facción aprendida de una nave de las dos (d.facciones[id] = { usa = {}, niega = {} }).
	for _, t in ipairs(red.transportes) do
		local x = d.facciones[t.ronda or t.id]
		if type(x) == "table" and t.faccion == 3 then
			for _, f in ipairs({ 1, 2 }) do
				local usa, niega = type(x.usa) == "table" and x.usa[f], type(x.niega) == "table" and tonumber(x.niega[f]) or 0
				if not usa and niega >= NIEGA_VECES then t.faccion = 3 - f end
			end
		end
	end
	for i, s in ipairs(d.saltos) do
		local basta = type(s) == "table" and type(s.a) == "table" and type(s.b) == "table"
			and s.a.c ~= s.b.c and not (unidos[s.a.c] and unidos[s.b.c]) and 1 or 2
		if type(s) == "table" and (s.visto or 0) >= basta and type(s.a) == "table" and type(s.b) == "table" and not deDatos(s) then
			red.transportes[#red.transportes + 1] = { id = "salto" .. i, tipo = "aprendido", periodo = s.periodo or 240,
				faccion = s.f or 3, a = s.a, b = s.b, viaje = s.viaje, soloIda = true }
		end
	end
end

---------------------------------------------------------------------------
-- Anotar (lo propio y lo que llegue de la manada)
---------------------------------------------------------------------------
local function promedio(viejo, nuevo)
	if type(viejo) ~= "table" or not tonumber(viejo.s) then return { s = nuevo, n = 1 } end
	local n = (viejo.n or 1)
	if n > TOPE_MEDIDAS - 1 then n = TOPE_MEDIDAS - 1 end
	return { s = floor((viejo.s * n + nuevo) / (n + 1) * 10 + 0.5) / 10, n = n + 1 }
end

-- 1.5.8 (planificador): una sola cuenta de vuelos. El aterrizaje lo ven dos: la red de viaje (aquí,
-- PLAYER_CONTROL_GAINED y FLIGHT_ENDED) y el cronómetro de Comodidades (VueloReloj.lua, que también
-- anota aquí); el mismo vuelo visto por los dos en UNO_SOLO segundos cuenta una vez.
local UNO_SOLO = 90
local ultimoVuelo = { k = nil, en = -1e9 }
function V.Anotar(tipo, datos, deOtro)
	local d = cuenta()
	if not (d and type(datos) == "table") then return false end
	if tipo == "vuelo" then
		local a, b, s = tonumber(datos.a), tonumber(datos.b), tonumber(datos.segundos)
		if not (a and b and s) or a == b or s < VUELO_MIN or s > VUELO_MAX then return false end
		local k = a .. ":" .. b
		-- Lo de otro no pisa lo tuyo: solo llena lo que no sabes.
		if deOtro and d.vuelos[k] then return false end
		if not deOtro and not datos.migrado then
			if ultimoVuelo.k == k and P.Ahora() - ultimoVuelo.en < UNO_SOLO then return true end
			ultimoVuelo.k, ultimoVuelo.en = k, P.Ahora()
			local sd = P.Sonda()
			if sd then sd.aprendidos = (tonumber(sd.aprendidos) or 0) + 1 end
		end
		d.vuelos[k] = promedio(d.vuelos[k], s)
		cambio()
		return true
	elseif tipo == "barco" then
		local id, lado = tonumber(datos.id), datos.lado
		if not id or (lado ~= "a" and lado ~= "b") then return false end
		d.barcos[id] = d.barcos[id] or {}
		local b = d.barcos[id][lado] or {}
		-- Lo de otro no pisa lo tuyo de este reino.
		if deOtro and b.salida and not b.deOtro and b.reino == reino() then return false end
		local salida, viaje = tonumber(datos.salida), tonumber(datos.viaje)
		if salida then
			b.salida, b.reino = salida, reino()
			b.visto = tonumber(datos.visto) or P.Servidor()
			b.deOtro = deOtro and true or nil
		end
		if viaje and viaje > 5 and viaje < 900 then
			b.viajeM = promedio(b.viajeM, viaje)
			b.viaje = b.viajeM.s
		end
		d.barcos[id][lado] = b
		cambio()
		-- 1.5.5: el barco oculto (el que Forever reemplazó) que alguien vio correr vuelve a la red
		-- (lo tuyo y lo que llega de la manada: Alfa_Manada/Viajes.lua y Alfa_Mundo/Horarios.lua).
		local r = P.redArmada and P.Red()
		for _, t in ipairs(r and r.ocultos or {}) do
			if t.id == id and not t.directo then P.RedCambio() break end
		end
		-- (Alfa_Mundo/Horarios.lua: lo que mediste tú se comparte con la hermandad)
		if salida and B.Emitir then B.Emitir("NAV_TRANSIT", { [id] = true }, not deOtro) end
		return true
	end
	return false
end

function V.Aprendido()
	local d = cuenta()
	local out = { vuelos = {}, barcos = {} }
	if not d then return out end
	for k, v in pairs(d.vuelos) do out.vuelos[k] = v.s end
	for id, lados in pairs(d.barcos) do
		out.barcos[id] = {}
		for lado, b in pairs(lados) do
			out.barcos[id][lado] = { salida = b.salida, viaje = b.viaje, visto = b.visto, reino = b.reino, propio = not b.deOtro }
		end

	end
	return out
end

---------------------------------------------------------------------------
-- Vuelos conocidos y nodos nuevos (el mapa de vuelo)
---------------------------------------------------------------------------
-- Enum.FlightPathState (Current 0, Reachable 1, Unreachable 2), solo si son números.
local function estado(nombre, siNo)
	local E = rawget(_G, "Enum")
	local S = type(E) == "table" and E.FlightPathState
	local v = type(S) == "table" and S[nombre]
	return type(v) == "number" and v or siNo
end
local function estadoConocido(s)
	return s == estado("Current", 0) or s == estado("Reachable", 1)
end

local function xy(pos)
	if type(pos) ~= "table" then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	return P.Numero(x), P.Numero(y)
end

-- slot del mapa de vuelo -> nodeID (de la última vez que se abrió)
local deSlot, nodoActual = {}, nil

local function leerMapaDeVuelo()
	local C = rawget(_G, "C_TaxiMap")
	local mapa = rawget(_G, "GetTaxiMapID")
	if not (C and C.GetAllTaxiNodes and type(mapa) == "function") then return end
	local okM, id = pcall(mapa)
	id = okM and P.Numero(id) or nil
	if not id then return end
	local ok, lista = pcall(C.GetAllTaxiNodes, id)
	if not ok or type(lista) ~= "table" then return end
	local d, dc = personaje(), cuenta()
	if not (d and dc) then return end
	local red = P.Red()
	local Cl = P.Cl()
	local nuevo, nuevosNodos = false, false
	deSlot, nodoActual = {}, nil
	local actual = estado("Current", 0)
	for _, info in ipairs(lista) do
		local nid = type(info) == "table" and P.Numero(info.nodeID)
		if nid then
			local slot = P.Numero(info.slotIndex)
			if slot then deSlot[slot] = nid end
			if info.state == actual then nodoActual = nid end
			if estadoConocido(info.state) then
				if not d.conocidos[nid] then d.conocidos[nid] = true nuevo = true end
				if red and not red.nodos[nid] and not dc.nodos[nid] and Cl and Cl.MapaAMundo then
					local x, y = xy(info.position)
					local c, wx, wy
					if x and y then c, wx, wy = Cl.MapaAMundo(id, x * 100, y * 100) end
					if c then
						local nombre = info.name
						if nombre ~= nil and issecretvalue and issecretvalue(nombre) then nombre = nil end
						dc.nodos[nid] = { c = c, wx = floor(wx * 10 + 0.5) / 10, wy = floor(wy * 10 + 0.5) / 10,
							f = P.Faccion() ~= 0 and P.Faccion() or 3, nombre = type(nombre) == "string" and nombre or nil }
						nuevosNodos = true
					end
				end
			end
			local nd = red and red.nodos[nid]
			if nd and type(info.name) == "string" and not (issecretvalue and issecretvalue(info.name)) then nd.nombre = info.name end
		end
	end
	-- Las escalas de cada ruta: vuelos directos que la red no trae (Forever).
	local rutas, escala = rawget(_G, "GetNumRoutes"), rawget(_G, "TaxiGetNodeSlot")
	if red and type(rutas) == "function" and type(escala) == "function" then
		for slot in pairs(deSlot) do
			local okR, n = pcall(rutas, slot)
			n = okR and P.Numero(n) or 0
			for hop = 1, n do
				local okA, sa = pcall(escala, slot, hop, true)
				local okB, sb = pcall(escala, slot, hop, false)
				local a2, b2 = okA and deSlot[P.Numero(sa) or -1], okB and deSlot[P.Numero(sb) or -1]
				if a2 and b2 and a2 ~= b2 and not (red.vuelos[a2] and red.vuelos[a2][b2]) then
					local na, nb = red.nodos[a2], red.nodos[b2]
					local y = na and nb and P.Yardas(na.c, na.wx, na.wy, nb.c, nb.wx, nb.wy)
					if y then
						dc.enlaces[a2 .. ":" .. b2] = floor(y * VUELO_RECTO + 0.5)
						nuevosNodos = true
					end
				end
			end
		end
	end
	if nuevosNodos then P.RedCambio() end
	if nuevo or nuevosNodos then cambio() end
end
P.LeerMapaDeVuelo = leerMapaDeVuelo

-- Los conocidos que enseña el mapa del mundo (sin maestro de vuelo abierto), una vez por sesión.
local mundoLeido = false
function P.LeerMundo()
	if mundoLeido then return end
	local C = rawget(_G, "C_TaxiMap")
	local red = P.Red()
	local d = personaje()
	if not (C and C.GetTaxiNodesForMap and red and d) or P.EnCombate() then return end
	mundoLeido = true
	local vistos, hallados, algunoSinConocer = {}, {}, false
	for _, nd in ipairs(red.lista) do
		local n = V.Nodo(nd.id)
		local mapa = n and n.map
		if mapa and not vistos[mapa] then
			vistos[mapa] = true
			local ok, lista = pcall(C.GetTaxiNodesForMap, mapa)
			if ok and type(lista) == "table" then
				for _, info in ipairs(lista) do
					local id = type(info) == "table" and P.Numero(info.nodeID)
					if id and info.isUndiscovered == true then algunoSinConocer = true
					elseif id and info.isUndiscovered == false and red.nodos[id] then hallados[#hallados + 1] = id end
				end
			end
		end
	end
	-- Un cliente que no marca ninguno como «sin conocer» no dice la verdad: todos tienen alguno.
	if not algunoSinConocer then return end
	local nuevo = false
	for _, id in ipairs(hallados) do
		if not d.conocidos[id] then d.conocidos[id] = true nuevo = true end
	end
	if nuevo then cambio() end
end

-- Una sola vez: lo que el motor ya sabía (para no empezar peor que hoy).
function P.HeredarDelMotor()
	local d = personaje()
	if not d or d.delMotor then return end
	-- 1.5.0: sin preguntarle al motor. Los vuelos que ya conocías están en lo
	-- guardado de este personaje (AlfaCharDB.flags.taxi, la ruta de siempre):
	-- se leen tal cual; la posada se aprende la próxima vez que uses la piedra.
	d.delMotor = true
	local s = type(AlfaCharDB) == "table" and AlfaCharDB.flags
	local k = type(s) == "table" and s.taxi
	if type(k) == "table" then
		for id, si in pairs(k) do
			if si and tonumber(id) then d.conocidos[tonumber(id)] = true end
		end
	end
	cambio()
end

---------------------------------------------------------------------------
-- Vuelos medidos
---------------------------------------------------------------------------
local function alTomar(slot)
	local d = personaje()
	slot = P.Numero(slot)
	if not (d and slot) then return end
	local b = deSlot[slot]
	if not (b and nodoActual) or b == nodoActual then return end
	d.enVuelo = { a = nodoActual, b = b, pedido = P.Servidor() }
end

local guion = nil -- 1.5.5: { a = donde despegaste } un vuelo sin maestro de vuelo (con guion)
local function alPerderControl()
	local d = personaje()
	local v = d and d.enVuelo
	if P.MuelleVuelo then P.MuelleVuelo() end -- (un vuelo de por medio: no fue el barco)
	if type(v) == "table" and not v.t0 and v.pedido and P.Servidor() - v.pedido < 15 then
		v.t0 = P.Servidor()
		return
	end
	-- 1.5.5: sin haber pedido un vuelo: si a los 2 s vas en grifo, es un vuelo con guion.
	local c, wx, wy = P.Mundo(nil)
	if not c then return end
	local a = { c = c, wx = wx, wy = wy, en = P.Servidor() }
	local function mirar()
		local Cl = P.Cl()
		if Cl and Cl.EnVuelo and Cl.EnVuelo() then guion = { a = a } end
	end
	if B.Despues then B.Despues(2, mirar) else mirar() end
end
P.AlPerderControl = alPerderControl

-- Aterrizaste de un vuelo con guion: de dónde a dónde, como un salto (solo de ida).
local function alAterrizarGuion()
	local g = guion
	if not g then return end
	local Cl = P.Cl()
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return end
	guion = nil
	local c, wx, wy = P.Mundo(nil)
	if not c then return end
	local b = { c = c, wx = wx, wy = wy, en = P.Servidor() }
	local y = P.Yardas(g.a.c, g.a.wx, g.a.wy, c, wx, wy)
	if y and y >= GUION_MIN and P.AnotarSalto then P.AnotarSalto(g.a, b, true) end
end
P.AlAterrizarGuion = alAterrizarGuion

-- 1.5.8 (planificador): Alfa nunca aprendía un vuelo en el juego (AlfaDB.alfaViaje.vuelos vacío
-- mientras el cronómetro midió 51; enVuelo sin cerrar en el WTF de Toxic). Al llegar
-- PLAYER_CONTROL_GAINED, UnitOnTaxi aún dice que vas en el grifo, y esto se iba sin volver a
-- mirar. Ahora vuelve a mirar cada REINTENTO s hasta REINTENTOS veces (15 s), y también al
-- FLIGHT_ENDED del cronómetro (Alfa_Comodidades/VueloReloj.lua, que mira 5 veces por segundo).
local REINTENTO, REINTENTOS = 0.5, 30
local cadena = 0 -- (una sola espera a la vez: un evento nuevo empieza otra y la vieja se calla)
local alAterrizar
alAterrizar = function(intento, miCadena, bajo)
	if intento == nil then
		cadena = cadena + 1
		miCadena = cadena
		bajo = P.Servidor() -- (el momento del evento: ahí bajaste, aunque el juego tarde en decirlo)
	elseif miCadena ~= cadena then
		return
	end
	local Cl = P.Cl()
	local arriba = Cl and Cl.EnVuelo and Cl.EnVuelo()
	local d = personaje()
	local v = d and d.enVuelo
	if arriba and (guion or (type(v) == "table" and v.t0)) then
		intento = (intento or 0) + 1
		if intento <= REINTENTOS and B.Despues then
			B.Despues(REINTENTO, function() alAterrizar(intento, miCadena, bajo) end)
		end
		return
	end
	alAterrizarGuion()
	if type(v) ~= "table" or not v.t0 then return end
	d.enVuelo = nil
	local s = (bajo or P.Servidor()) - v.t0
	local red = P.Red()
	local nb = red and red.nodos[v.b]
	local c, wx, wy = P.Mundo(nil)
	local cerca = nb and c and P.Yardas(c, wx, wy, nb.c, nb.wx, nb.wy)
	if cerca and cerca <= CERCA_NODO then V.Anotar("vuelo", { a = v.a, b = v.b, segundos = s }) end
end
P.AlTomar, P.AlAterrizar = alTomar, function() return alAterrizar() end

-- 1.5.8: la sonda del aterrizaje (para /alfa viaje y /alfa confirmar, solo leer): en cada
-- PLAYER_CONTROL_GAINED con un vuelo en curso, si el juego aún decía «en el grifo» en ese instante,
-- a los 0,5 s y a los 2 s; y cuántos vuelos anotó Alfa. AlfaDB.alfaViaje.sonda (de la cuenta).
function P.Sonda()
	local d = cuenta()
	if not d then return nil end
	if type(d.sonda) ~= "table" then d.sonda = {} end
	return d.sonda
end

local function enElGrifo()
	local f = rawget(_G, "UnitOnTaxi")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, "player")
	if not ok or (v ~= nil and issecretvalue and issecretvalue(v)) then return nil end
	return v and true or false
end

local function sondaAterrizar()
	local d = personaje()
	local v = d and d.enVuelo
	if type(v) ~= "table" or not v.t0 then return end
	local sd = P.Sonda()
	if not sd then return end
	sd.aterrizajes = (tonumber(sd.aterrizajes) or 0) + 1
	if enElGrifo() then sd.alEvento = (tonumber(sd.alEvento) or 0) + 1 end
	if B.Despues then
		B.Despues(0.5, function() if enElGrifo() then sd.medio = (tonumber(sd.medio) or 0) + 1 end end)
		B.Despues(2, function() if enElGrifo() then sd.dos = (tonumber(sd.dos) or 0) + 1 end end)
	end
end

-- Al entrar: un vuelo en curso que ya no está en el aire (saliste del juego volando, o pediste
-- el vuelo y nunca despegaste) no se puede medir: se cierra. Uno en el aire (un /reload volando) sigue.
function P.CerrarVueloViejo()
	local d = personaje()
	local v = d and d.enVuelo
	if type(v) ~= "table" then return false end
	local Cl = P.Cl()
	if Cl and Cl.EnVuelo and Cl.EnVuelo() and v.t0 and P.Servidor() - v.t0 <= VUELO_MAX then return false end
	d.enVuelo = nil
	local sd = P.Sonda()
	if sd then sd.cerrados = (tonumber(sd.cerrados) or 0) + 1 end
	return true
end

---------------------------------------------------------------------------
-- La piedra de hogar
---------------------------------------------------------------------------
local PIEDRA_HECHIZO = 8690
local function anotarPiedra()
	local d = personaje()
	local c, wx, wy = P.Mundo(nil)
	if not (d and c) then return end
	local Cl = P.Cl()
	d.piedra = { c = c, wx = floor(wx + 0.5), wy = floor(wy + 0.5), nombre = Cl and Cl.Hogar and Cl.Hogar() or nil }
	cambio()
end

-- Cambiaste de posada: la posada más cerca de donde estás (si estás en una).
function P.RevisarPosada()
	local d = personaje()
	local Cl = P.Cl()
	local nombre = Cl and Cl.Hogar and Cl.Hogar()
	if not (d and nombre) then return end
	local s = d.piedra
	if type(s) == "table" and s.nombre == nombre then return end
	if type(s) == "table" and s.nombre == nil then s.nombre = nombre return end
	local red = P.Red()
	local c, wx, wy = P.Mundo(nil)
	if not (red and c) then return end
	local mejor, md = nil, huge
	for _, p in ipairs(red.posadas) do
		local y = P.Yardas(c, wx, wy, p.c, p.wx, p.wy)
		if y and y < md then mejor, md = p, y end
	end
	if mejor and md <= 200 then
		d.piedra = { c = mejor.c, wx = mejor.wx, wy = mejor.wy, nombre = nombre }
	else
		d.piedra = nil
	end
	cambio()
end

---------------------------------------------------------------------------
-- Barcos (salidas y viajes medidos) y saltos de Forever
--
-- Una muestra de dónde estás cada 2 s cerca de un muelle o llegando de un
-- salto, si no cada 10 s (una lectura de posición; nada en combate ni en una
-- instancia). «Parado»: dos muestras seguidas a menos de 3 yd.
--   * Parado en el muelle de un barco conocido y luego parado en su otro muelle:
--     la última vez parado en el primero es su salida; la diferencia, su viaje.
--   * Una pantalla de carga que te deja lejos: el salto va de donde estuviste
--     parado antes (el muelle donde esperaste) a donde te paras después (el
--     muelle donde te bajaste). Si nada conocido lo explica (un barco, un
--     portal, un hechizo de viaje, la piedra), se anota; visto dos veces entra
--     a la red como «aprendido» (solo de ida).
---------------------------------------------------------------------------
local muelle = nil        -- { t = transporte, lado, en } la última vez parado en un muelle conocido
local ultima, parada = nil, nil -- la última muestra y la última vez parado: { c, wx, wy, en }
local antesDeCargar = nil -- { en, piedra, a = parada }
local llegando = nil      -- { a = parada de antes, desde, salida }
local usoPiedra = -1e9
local QUIETO = 3          -- yardas entre dos muestras: parado
local PARADA_VALE = 600   -- s: la parada de antes de un salto sirve hasta este tiempo antes
local LLEGADA_TOPE = 180  -- s: sin pararte al llegar, el salto termina donde estés a este tiempo
local EXPLICA = 120       -- yardas: un muelle, portal o hechizo conocido así de cerca explica el salto
function P.MuelleVuelo() if muelle then muelle.vuelo = true end end
-- (para el banco: el muelle donde esperas ahora | ponerlo)
function P.Muelle(m) if m ~= nil then muelle = m or nil end return muelle end

-- 1.5.4: el más cercano (antes, el primero de la lista: en Auberdine hay tres muelles a
-- menos de 300 yd y el de llegada podía salir otro). En una ronda, el lado b de un par es
-- el lado a del que sigue (la misma parada): cuenta como ese, donde sale la nave.
local function muelleCerca(c, wx, wy, radio)
	local red = P.Red()
	if not red then return nil end
	local mt, ml, my
	for _, t in ipairs(red.transportes) do
		if t.tipo ~= "aprendido" then
			for _, lado in ipairs({ "a", "b" }) do
				if not (lado == "b" and t.sigue) then
					local e = t[lado]
					local y = P.Yardas(c, wx, wy, e.c, e.wx, e.wy)
					if y and y <= radio and (not my or y < my) then mt, ml, my = t, lado, y end
				end
			end
		end
	end
	return mt, ml, my
end

local function otro(lado) return lado == "a" and "b" or "a" end

local function explicado(red, p)
	if muelleCerca(p.c, p.wx, p.wy, EXPLICA) then return true end
	for _, t in ipairs(red.portales) do
		for _, e in ipairs({ t.a, t.b }) do
			local y = P.Yardas(p.c, p.wx, p.wy, e.c, e.wx, e.wy)
			if y and y <= EXPLICA then return true end
		end
	end
	for _, h in ipairs(red.hechizos) do
		local y = P.Yardas(p.c, p.wx, p.wy, h.c, h.wx, h.wy)
		if y and y <= EXPLICA then return true end
	end
	return false
end

local function redondo(p) return { c = p.c, wx = floor(p.wx + 0.5), wy = floor(p.wy + 0.5) } end

-- El salto de a (parado antes) a b (parado después).
local anotarSalto
local function terminarSalto(l, b)
	local a = l.a
	if not (a and b) then return end
	local red, d = P.Red(), cuenta()
	if not (red and d) then return end
	local y = P.Yardas(a.c, a.wx, a.wy, b.c, b.wx, b.wy)
	if y and y < SALTO then return end
	if explicado(red, a) or explicado(red, b) then return end
	anotarSalto(a, b)
end

-- (1.5.5: también lo usan los vuelos con guion; guion = true en lo que se anota)
anotarSalto = function(a, b, guion)
	local d = cuenta()
	if not d then return end
	local viaje = b.en - a.en
	if viaje < 20 or viaje > 900 then viaje = nil end
	for _, s in ipairs(d.saltos) do
		if type(s) == "table" and type(s.a) == "table" and type(s.b) == "table"
			and (P.Yardas(s.a.c, s.a.wx, s.a.wy, a.c, a.wx, a.wy) or huge) < LLEGA_MUELLE
			and (P.Yardas(s.b.c, s.b.wx, s.b.wy, b.c, b.wx, b.wy) or huge) < LLEGA_MUELLE then
			s.visto = (s.visto or 1) + 1
			if viaje then s.viaje = floor(((s.viaje or viaje) + viaje) / 2 + 0.5) end
			P.RedCambio()
			cambio()
			return
		end
	end
	if #d.saltos >= TOPE_SALTOS then table.remove(d.saltos, 1) end
	d.saltos[#d.saltos + 1] = { a = redondo(a), b = redondo(b), visto = 1, viaje = viaje or 90,
		f = P.Faccion() ~= 0 and P.Faccion() or 3, guion = guion or nil }
	-- 1.5.3: a un mapa que nadie une ya sirve visto una vez (P.MezclarAprendido)
	if a.c ~= b.c then
		P.RedCambio()
		cambio()
	end
end
P.AnotarSalto = anotarSalto

---------------------------------------------------------------------------
-- 1.5.5: la ronda y el directo; la facción de una nave de las dos
---------------------------------------------------------------------------
local function cercaDe(p, q, r)
	return p and q and (P.Yardas(p.c, p.wx, p.wy, q.c, q.wx, q.wy) or huge) <= (r or LLEGA_MUELLE)
end

-- Una nave se usó (llegaste con ella): sirve para tu facción.
local function usada(t)
	local d, f = cuenta(), P.Faccion()
	if not (d and t and (f == 1 or f == 2)) then return end
	local k = t.ronda or t.id
	local x = type(d.facciones[k]) == "table" and d.facciones[k] or {}
	d.facciones[k] = x
	x.usa = type(x.usa) == "table" and x.usa or {}
	if not x.usa[f] then
		x.usa[f] = true
		-- (solo si una espera la había cerrado a tu facción: si no, nada cambia en la red)
		if type(x.niega) == "table" and x.niega[f] then P.RedCambio() end
	end
end
P.Usada = usada

-- Esperaste en su parada más de dos vueltas y no te llevó.
function P.Negada(t)
	local d, f = cuenta(), P.Faccion()
	if not (d and t and (f == 1 or f == 2)) then return end
	local k = t.ronda or t.id
	local x = type(d.facciones[k]) == "table" and d.facciones[k] or {}
	d.facciones[k] = x
	x.niega = type(x.niega) == "table" and x.niega or {}
	x.niega[f] = (tonumber(x.niega[f]) or 0) + 1
	P.RedCambio()
	cambio()
end

local function confirmarRonda(t)
	local d = cuenta()
	if not (d and t and t.ronda) then return end
	local x = type(d.rondas[t.ronda]) == "table" and d.rondas[t.ronda] or {}
	x.visto, x.en = (tonumber(x.visto) or 0) + 1, P.Servidor()
	d.rondas[t.ronda] = x
end
P.ConfirmarRonda = confirmarRonda

-- Saliste del muelle m ({ t, lado, en }) y te paraste aquí, en una parada a la que la ronda llega
-- dando la vuelta (o el barco que te subió era el directo): ¿fue el directo o la ronda?
--   * hay un barco oculto (el que Forever reemplazó) de tu muelle a este y tardaste menos que la
--     ronda x RONDA_PARTE: es el directo (se anota su salida y su viaje: vuelve a la red);
--   * si no, la ronda dando la vuelta: su viaje medido y la ronda confirmada.
-- -> true si lo anotó (el muelle ya se usó)
function P.LlegadaRonda(m, c, wx, wy, ahora)
	local red = P.Red()
	if not (red and m and m.t) then return false end
	local s = m.t[m.lado]
	local aqui = { c = c, wx = wx, wy = wy }
	local e = ahora - m.en
	if e < 20 or e > 900 or m.vuelo then return false end
	-- (llegar a la parada que sigue en la ronda es lo de siempre: lo anota quien llama)
	if m.t.ronda and not m.t.oculto and cercaDe(m.t[otro(m.lado)], aqui) then return false end
	local r, rl, o, ol
	for _, t in ipairs(red.transportes) do
		if t.ronda and not t.oculto then
			for _, l in ipairs({ "a", "b" }) do
				if cercaDe(t[l], s) and cercaDe(t[otro(l)], aqui) then r, rl = t, l end
			end
		end
	end
	for _, t in ipairs(red.ocultos or {}) do
		for _, l in ipairs({ "a", "b" }) do
			if cercaDe(t[l], s) and cercaDe(t[otro(l)], aqui) then o, ol = t, l end
		end
	end
	if not (r or o) then return false end
	local porRonda = r and P.ViajeDe(r, rl)
	if o and (not porRonda or e < porRonda * RONDA_PARTE) then
		V.Anotar("barco", { id = o.id, lado = ol, salida = m.en, viaje = e })
		usada(o)
		return true
	end
	if r then
		local st, sl = P.SalidaDe(r, rl)
		V.Anotar("barco", { id = r.id, lado = rl, viaje = e })
		if st then V.Anotar("barco", { id = st.id, lado = sl, salida = m.en }) end
		confirmarRonda(r)
		usada(r)
		return true
	end
	return false
end

function P.Muestra()
	if not V.Listo() or P.EnCombate() then return end
	local Cl = P.Cl()
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then ultima = nil return end
	local c, wx, wy = P.Mundo(nil)
	if not c then return end
	if P.AnotarVelocidad then P.AnotarVelocidad() end -- 1.4.9 (C50): tu velocidad en este estado
	local ahora = P.Servidor()
	local quieto = ultima and (P.Yardas(ultima.c, ultima.wx, ultima.wy, c, wx, wy) or huge) < QUIETO
	ultima = { c = c, wx = wx, wy = wy, en = ahora }
	if quieto then
		parada = ultima
		if llegando then
			local l = llegando
			llegando = nil
			terminarSalto(l, parada)
		end
	elseif llegando and ahora - llegando.desde > LLEGADA_TOPE then
		local l = llegando
		llegando = nil
		terminarSalto(l, ultima)
	end
	local t, lado, y = muelleCerca(c, wx, wy, CERCA_MUELLE)
	P.cercaDeMuelle = t ~= nil or llegando ~= nil
	if not (t and quieto) then return end
	-- Parado en el otro muelle del barco que tomaste: su salida y su viaje. (1.5.4: se mira
	-- el otro muelle de ESE barco, no el más cercano: en una ronda o en un puerto con dos
	-- muelles, el más cercano puede ser otro.)
	local llegaA = muelle and muelle.t[otro(muelle.lado)]
	local yl = llegaA and P.Yardas(c, wx, wy, llegaA.c, llegaA.wx, llegaA.wy)
	-- 1.5.5: a una parada de la ronda que no es la que sigue (o en el barco directo): ¿directo o ronda?
	if muelle and P.LlegadaRonda(muelle, c, wx, wy, ahora) then
		muelle = nil
	elseif yl and yl <= LLEGA_MUELLE then
		local viaje = ahora - muelle.en
		if viaje > 5 and viaje < 900 and muelle.t.tipo ~= "tranvia" then
			V.Anotar("barco", { id = muelle.t.id, lado = muelle.lado, salida = muelle.en, viaje = viaje })
			confirmarRonda(muelle.t) -- (1.5.5: paró en la de en medio: la ronda es de verdad)
			usada(muelle.t)
		end
		muelle = nil
	end
	-- Parado en un muelle: la última vez es la salida, si te vas con el barco.
	if y <= EN_MUELLE then
		-- 1.5.5: desde cuándo esperas en esta parada (más de dos vueltas sin que te lleve: P.Negada)
		local desde = (muelle and muelle.t == t and muelle.lado == lado and muelle.desde) or ahora
		local negado = muelle and muelle.t == t and muelle.negado
		muelle = { t = t, lado = lado, en = ahora, desde = desde, negado = negado }
		if not negado and t.faccion == 3 and (t.periodo or 0) > 0 and ahora - desde > 2 * t.periodo + 60 then
			muelle.negado = true
			P.Negada(t)
		end
		-- 1.4.9 (E): y su nombre, como lo dice el juego (la tarjeta del viaje lo usa).
		if P.AnotarNombre then P.AnotarNombre(P.ClaveMuelle(t.id, lado), rawget(_G, "GetSubZoneText")) end
	end
end

---------------------------------------------------------------------------
-- 1.4.9 (E): los nombres de los muelles, como los dice el juego en tu idioma
-- (GetSubZoneText parado en el muelle: «Puerto de Menethil»). Las bases no
-- traen textos; sin esto la tarjeta del viaje pide el nombre al motor (el
-- puente) o dice la zona del destino. AlfaDB.alfaViaje.nombres[idioma][clave].
---------------------------------------------------------------------------
function P.ClaveMuelle(id, lado) return "t:" .. tostring(id) .. ":" .. tostring(lado) end
-- 1.5.4: la clave de un muelle de un transporte (en una ronda, el lado b es el a del que sigue).
function P.ClaveDe(t, lado)
	local st, sl = P.SalidaDe(t, lado)
	return P.ClaveMuelle(st and st.id or (type(t) == "table" and t.id), sl)
end

local function nombres(crear)
	local d = cuenta()
	if not d then return nil end
	local loc = (GetLocale and GetLocale()) or "?"
	if type(d.nombres) ~= "table" then
		if not crear then return nil end
		d.nombres = {}
	end
	local t = d.nombres[loc]
	if type(t) ~= "table" then
		if not crear then return nil end
		t = {}
		d.nombres[loc] = t
	end
	return t
end

function P.AnotarNombre(clave, fn)
	if type(fn) ~= "function" then return false end
	local ok, n = pcall(fn)
	if not ok or type(n) ~= "string" or n == "" or (issecretvalue and issecretvalue(n)) then return false end
	local t = nombres(true)
	if not t or t[clave] == n then return false end
	t[clave] = n
	return true
end

function P.NombreAprendido(clave)
	local t = nombres(false)
	local n = t and t[clave]
	return type(n) == "string" and n ~= "" and n or nil
end

local function alSalirDelMundo()
	local Cl = P.Cl()
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then antesDeCargar = nil return end
	local ahora = P.Servidor()
	antesDeCargar = { en = ahora, piedra = P.Ahora() - usoPiedra < 30,
		a = parada and ahora - parada.en <= PARADA_VALE and parada or nil }
end

local function alEntrarAlMundo()
	local a = antesDeCargar
	antesDeCargar = nil
	ultima = nil
	P.RevisarPosada()
	if not (a and a.a) or a.piedra or P.Servidor() - a.en > 120 then return end
	local Cl = P.Cl()
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return end
	llegando = { a = a.a, desde = P.Servidor(), salida = a.en }
	P.cercaDeMuelle = true
	P.Muestra()
end
P.AlSalirDelMundo, P.AlEntrarAlMundo = alSalirDelMundo, alEntrarAlMundo

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local reloj = nil
local function arrancarMuestras()
	if reloj then return end
	-- Cada 2 s cerca de un muelle; si no, cada 10 s (una lectura de posición).
	local cuenta10 = 0
	local function muestra()
		cuenta10 = cuenta10 + 1
		if P.cercaDeMuelle or muelle or cuenta10 >= 5 then
			cuenta10 = 0
			P.Muestra()
		end
	end
	-- 1.5.0: en el reloj de Alfa (una tarea con clave, se ve en /alfa rendimiento),
	-- nunca un C_Timer.NewTicker suelto. Sin el núcleo (banco del motor solo), el repetidor.
	local Nu = rawget(_G, "AlfaNucleo")
	if Nu and Nu.Cada then
		reloj = Nu.Cada("viaje.muestras", 2, muestra)
	elseif B.Repetidor and C_Timer and C_Timer.NewTicker then
		reloj = B.Repetidor(2, muestra)
	end
end
P.ArrancarMuestras = arrancarMuestras

-- La red se armó (el paquete cargó): las muestras y, fuera de combate, el mapa del mundo.
function P.AlArmar()
	arrancarMuestras()
	if B.Despues then B.Despues(2, function() P.LeerMundo() end) end
end

function P.AlUsarHechizo(_, unidad, _, hechizo)
	if unidad ~= "player" then return end
	hechizo = P.Numero(hechizo)
	if hechizo == PIEDRA_HECHIZO then
		usoPiedra = P.Ahora()
		if B.Despues then B.Despues(12, anotarPiedra) end
	end
end

B.AlCargar(function()
	cuenta()
	personaje()
	B.Evento("TAXIMAP_OPENED", function() leerMapaDeVuelo() end)
	B.Evento("PLAYER_CONTROL_LOST", function() alPerderControl() end)
	B.Evento("PLAYER_CONTROL_GAINED", function()
		sondaAterrizar()
		alAterrizar()
	end)
	-- 1.5.8: el cronómetro de vuelo (VueloReloj.lua) sabe el momento justo en que bajaste
	if B.Escuchar then B.Escuchar("FLIGHT_ENDED", function() alAterrizar() end) end
	B.Evento("PLAYER_LEAVING_WORLD", function() alSalirDelMundo() end)
	B.Evento("PLAYER_ENTERING_WORLD", function()
		if B.Despues then B.Despues(1, alEntrarAlMundo) else alEntrarAlMundo() end
	end)
	B.Evento("UNIT_SPELLCAST_SUCCEEDED", P.AlUsarHechizo)
	local h = rawget(_G, "hooksecurefunc")
	if type(h) == "function" and type(rawget(_G, "TakeTaxiNode")) == "function" then
		h("TakeTaxiNode", function(slot) B.LlamarProtegido(alTomar, slot) end)
	end
end)

-- Al entrar: lo del motor (una vez), y el mundo y las muestras cuando el paquete esté.
B.AlConectar(function()
	if B.Despues then
		B.Despues(5, function()
			P.HeredarDelMotor()
			P.CerrarVueloViejo() -- (1.5.8)
			if V.Listo() then
				P.LeerMundo()
				arrancarMuestras()
			end
		end)
	end
end)
