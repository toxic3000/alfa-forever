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
-- 1.5.7 (H1): cada continente va en franjas de filas de pedazos, un paquete a pedido por
-- franja (SenderosPartes.lua, lo escribe tools/senderos.py): se carga primero la franja
-- donde estás y las demás solo cuando una búsqueda llega a ellas, cada una sola en su
-- cuadro y nunca en combate (antes el continente entero en un cuadro: 24-31 ms y 5 MB).
--
-- 1.5.8 (buscador, «la navegación, de raíz»): este archivo se queda con el MAPA: leer los
-- pedazos (ahora en partes que ceden: antes hasta 20 ms en un cuadro), vecinos, pisos, zonas,
-- las zonas escondidas (el suelo bajo Ventormenta: nunca salida ni llegada), la búsqueda de
-- celdas con tablas PROPIAS de quien busca (Se.Buscar: varias a la vez, cada una en su
-- corutina, sin pisarse) y el alisado en TODOS los pisos (antes solo en la capa 0: escaleras de
-- celdas en las ciudades). Quién busca, cuándo, por qué puertas y qué se hace al fallar va en
-- Buscador.lua (una búsqueda por destino que nunca se tira); las puertas entre pedazos (la
-- búsqueda por niveles) en Puertas.lua; tu piso, seguido por continuidad, en Piso.lua.
-- Fuera de aquí: el tope de 2 500 nodos al entrar, el «corredor» de la red de los bots y
-- la búsqueda que se tiraba al moverte 66 yd.
--
--   AlfaSenderos.Agregar(mapa, { [clave] = texto }, franja, franjas)   (lo llaman los archivos del paquete)
--   V.SenderosListos(c) -> bool     V.SenderosPendiente(c) -> bool
--   Se.Buscar(o) / Se.Cadena(o, id) / Se.Puntos(...) / Se.Derecho(...)   (para Buscador.lua y Puertas.lua)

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
local W = 1.2               -- prisa de la búsqueda plana: la estimación es W * yardas (el camino cuesta 0,8 por
                            -- yarda). Con 1,2 revisa ~3 veces menos celdas que con 0,95 y las rutas salen igual
local MS = 3                -- ms por cuadro de la flecha (1 en combate): su presupuesto propio (Buscador.lua)
local MS_MIN = 1
local CALMA = 0.5           -- 1.5.7 (H1): s tras cargar una franja con pedazos de MS_MIN
local POR_CUADRO = 400      -- nodos por pedazo SOLO si el reloj fino no avanza (sin debugprofilestop)
local CAPAS = 8
local COSTO = { [0] = 1.0, [1] = 1.3, [2] = 3.0, [3] = 0.8 } -- suelo, agua baja, a nado, camino (se prefiere)
local COSTO_MIN = 0.8
local ATRAS = { [4] = 0, [5] = 1, [6] = 2, [7] = 3 }     -- O, N, NO, NE: los dice la vecina (E, S, SE, SO)
local DR = { [0] = 0, 1, 1, 1, 0, -1, -1, -1 }
local DC = { [0] = 1, 0, 1, -1, -1, 0, -1, 1 }
local MAX_PEDAZOS = 48      -- pedazos abiertos a la vez (1.5.1: luego se olvida la mitad menos usada;
                            -- 1.5.8: 64 → 48: con la búsqueda por niveles se leen muchos menos)
Se.T, Se.CEL, Se.DIAG, Se.CAPAS, Se.COSTO, Se.COSTO_MIN, Se.DR, Se.DC, Se.W = T, CEL, DIAG, CAPAS, COSTO, COSTO_MIN, DR, DC, W

---------------------------------------------------------------------------
-- 1.5.8: el ritmo de la corutina que corre ahora. Buscador.lua lo pone antes de cada
-- resume: Ri.co (la corutina), Ri.t0 (cuándo empezó su pedazo), Ri.ms (sus ms de este
-- cuadro), Ri.tarea (el trabajo: ahí anota la franja que espera). Varias búsquedas pueden
-- estar a medias a la vez (la flecha, el plan): cada una con sus tablas; solo cede la que
-- corre, y nada de lo compartido queda a medias al ceder (el lector guarda su estado).
---------------------------------------------------------------------------
local Ri = { co = nil, t0 = 0, ms = MS, tarea = nil, noCeder = false }
Se.Ritmo = Ri
local function enLaBusqueda()
	local co = Ri.co
	return co ~= nil and not Ri.noCeder and coroutine.running() == co
end
Se.EnLaBusqueda = enLaBusqueda
local function ceder(cual)
	local m = Se.medidas
	m.ms = m.ms + (P.Reloj() - Ri.t0)
	m[cual] = (m[cual] or 0) + 1
	coroutine.yield()
	Ri.t0 = P.Reloj()
end
-- ¿Ya se gastó el pedazo? (sin reloj fino, P.Reloj quieto: cada POR_CUADRO pasos lo dice quien cuenta)
local function gastado() return P.Reloj() - Ri.t0 > Ri.ms end
-- Cede si ya se gastó su parte de este cuadro (solo la corutina que corre). -> true si cedió
local function cederSiToca()
	if not enLaBusqueda() or not gastado() then return false end
	ceder("cedidas")
	return true
end
Se.CederSiToca = cederSiToca
-- Cede sí o sí (un pedazo que cuenta pasos sin reloj fino)
function Se.Ceder()
	if not enLaBusqueda() then return false end
	ceder("cedidas")
	return true
end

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
Se.FranjaDeFila = franjaDeFila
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
-- la flecha va derecho y el buscador espera: 1.5.8, ya nunca la red de antes).
local ESPERA_ENTRAR = 8 -- s
-- 1.5.8 (buscador): tras una pantalla de carga que no es entrar ni /reload (un barco, un portal,
-- una mazmorra) Alfa no arma nada pesado (ni la intro ni la guía): la flecha no espera los 8 s
-- (bajabas del barco y la flecha iba recta, a veces hacia atrás, 8 s), solo a que pase el primer rato.
local ESPERA_PANTALLA = 1.5 -- s
local entro, espera = -1000, ESPERA_ENTRAR
local precargar
if B.Evento then
	B.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		entro = P.Ahora()
		espera = (inicial == false and recarga == false) and ESPERA_PANTALLA or ESPERA_ENTRAR
		-- (la franja donde estás se carga sola a los pocos segundos, a su tiempo: la flecha
		-- no paga su carga en el cuadro en que pide un camino)
		if B.Despues then B.Despues(espera, function() precargar() end) end
	end)
end
function Se.Entro() return entro end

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
	if P.Ahora() - entro < espera and not Se.precargando then return false end
	return not animando()
end
Se.PuedeCargar = puedeCargar

-- 1.8.1 (punto 15): la flecha no espera los 8 s de la entrada: lo suyo (la franja de su salida y su llegada, el grafo
-- de puertas) se carga a los ESPERA_FLECHA s (Buscador.lua, cargarEspera: uno por cuadro), fuera de pelea y nunca
-- encima de una animación de Alfa. En el juego de Toxic (1.8.0) la flecha tardó «7,0 s el peor» en hallar un camino;
-- en el banco, al entrar con una ruta tardaba 7,4 s: 6,5 esperando esto y 0,9 buscando (prueba_181_flecha_entrar).
-- Con la intro del lobo en pantalla sigue esperando a que acabe (1.5.6, R4: nada pesado encima de una animación).
-- La memoria es la misma: esa franja se cargaba igual a los 8 s (precargar).
-- 1.9.1 (10): 3 -> 1,2 s al entrar, y 0,25 tras un barco, un portal o una mazmorra (ahí Alfa no arma nada más). En el juego
-- de Toxic (21/12) la flecha esperó hasta 1,6 s con el destino ya puesto; en el banco, lo mismo: lo pide a 1,4 s de
-- entrar y esperaba a los 3. Sigue siendo una cosa por cuadro, fuera de pelea y nunca encima de una animación.
local ESPERA_FLECHA = 1.2 -- s
local FLECHA_PANTALLA = 0.25 -- s
Se.ESPERA_FLECHA = ESPERA_FLECHA
function Se.PuedeCargarFlecha()
	if P.EnCombate() then return false end
	if P.sincrono then return true end
	if P.Ahora() - entro < (espera == ESPERA_PANTALLA and FLECHA_PANTALLA or ESPERA_FLECHA) then return false end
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
	local t0 = P.Reloj()
	pcall(f, p[1]) -- trampa: ok (LoadAddOn, del juego)
	local dt = P.Reloj() - t0
	-- 1.6.1: gasta el cuadro de fondo, pero se mide como paquete (N.Tarea.Carga), no como trabajo que se pasó
	if Tr and Tr.Carga then Tr.Carga(p[1], t0) end
	local med = Se.medidas
	med.cargar = (med.cargar or 0) + dt
	med.franjas = (med.franjas or 0) + 1
	if dt > (med.peorCarga or 0) then med.peorCarga = dt end
	Se.calma = P.Ahora() + CALMA
	if Se.AlCargar then Se.AlCargar(mapa, k) end
	return franjaLista(mapa, k)
end

---------------------------------------------------------------------------
-- 1.5.10: las bajadas (tools/senderos_saltos.py): dejarte caer o saltar al agua
---------------------------------------------------------------------------
-- Hasta la 1.5.9 todo paso era de ida y vuelta: lo que no se sube tampoco se bajaba (en el Puente Thandol, 734 yd de
-- vuelta para llegar al agua de abajo). Una bajada va en UN sentido, dentro de un pedazo: el texto de cada pedazo son
-- números en base 36 (nodo de arriba * 131072 + nodo de abajo * 4 + clase; nodo = celda * 8 + capa).
-- Clase: 0 al suelo (sin daño), 1 al agua, 2 de muy alto al agua honda (pesa más: solo si ahorra de verdad).
-- 1.9.1: 3 buceando (tools/senderos_buceo.py): la entrada bajo el agua de una cueva; va de ida y de vuelta.
local vetadas = {}          -- [mapa] = { [id del nodo de arriba] = true } (Se.VetarBajadas)
-- 1.8.0 (la flecha: atorado, otro camino): celdas cerradas para ti un rato, por donde te atoraste (un poste o una
-- cerca que el mapa a pie no ve), donde moriste siguiéndola o lo que dijiste con «Por aquí no». No es un muro: entrar
-- a una cuesta CIERRE_YD yd de más (así el destino sigue al alcance si no hay otro paso) y la recta no la cruza.
-- [mapa] = { [R * 4096 + C] = hasta (s, P.Ahora) }; lo vencido se quita al mirar (cierreProx: el primero que vence)
local cerradas, cierreProx = {}, huge
local CIERRE_YD = 120
Se.CIERRE_YD = CIERRE_YD
-- (aquí arriba: la búsqueda y la recta, más abajo, la usan)
-- Lo cerrado de un mapa que sigue vigente -> { [R * 4096 + C] = hasta } | nil (sin nada: nil, sin mirar el reloj)
local function vigentes(mapa)
	local m = cerradas[mapa]
	if not m then return nil end
	local ahora = P.Ahora()
	if ahora < cierreProx then return m end
	cierreProx = huge
	for mp, t in pairs(cerradas) do
		local n = 0
		for k, hasta in pairs(t) do
			if hasta <= ahora then t[k] = nil
			else
				n = n + 1
				if hasta < cierreProx then cierreProx = hasta end
			end
		end
		if n == 0 then cerradas[mp] = nil end
	end
	return cerradas[mapa]
end
Se.CerradasDe = vigentes
-- 1.9.1 (2 y 3): lo que prefieres rodear. Zonas peligrosas por bloques de EVITA_B celdas y lugares donde caes seguido por
-- celda. No es un muro: cuesta de más, y si no hay rodeo razonable el camino pasa. Aparte de «cerradas» (eso se ve en el mapa y
-- vence solo). Se.Estorbo(mapa) -> tabla que se lee como la de cerradas ([R * 4096 + C]) | nil
local EVITA_B = 16
Se.EVITA_B, Se.EVITA_VECES = EVITA_B, 15
local evBloques, evCeldas, estorbos = {}, {}, {}
local function evitada(mapa, k)
	local b = evBloques[mapa]
	if not b then return nil end
	local C = k % 4096
	return b[floor((k - C) / 4096 / EVITA_B) * 256 + floor(C / EVITA_B)]
end
local function estorbo(mapa)
	local m = vigentes(mapa)
	if not (evBloques[mapa] or evCeldas[mapa]) then return m end
	local e = estorbos[mapa]
	if not e then
		e = setmetatable({}, { __index = function(_, k)
			local ce, a = evCeldas[mapa], cerradas[mapa]
			return (a and a[k]) or (ce and ce[k]) or evitada(mapa, k)
		end })
		estorbos[mapa] = e
	end
	return e
end
Se.Estorbo = estorbo
function Se.EsEvitada(mapa, R, C) return evitada(mapa, R * 4096 + C) == true end
-- bloques = { [clave] = true } | nil (nada)          celdas = { x1, y1, x2, y2, ... } (mundo), a `radio` celdas a la redonda
function Se.EvitarBloques(mapa, bloques) evBloques[mapa] = bloques and next(bloques) and bloques or nil end
function Se.EvitarLugares(porMapa, radio)
	evCeldas = {}
	for mapa, l in pairs(porMapa or {}) do
		local t = {}
		for i = 1, #l - 1, 2 do
			local R0, C0 = Se.Celda(l[i], l[i + 1])
			for R = R0 - radio, R0 + radio do
				for C = C0 - radio, C0 + radio do t[R * 4096 + C] = true end
			end
		end
		if next(t) then evCeldas[mapa] = t end
	end
end
local saltosCrudo = {}      -- [mapa] = { { [clave] = texto }, ... }
local COSTO_SALTO = { [0] = 60, 50, 60, 60 } -- yardas (tools/senderos_saltos.py COSTO): solo si de veras ahorra
Se.COSTO_SALTO = COSTO_SALTO
function AlfaSenderos.AgregarSaltos(mapa, t)
	if type(mapa) ~= "number" or type(t) ~= "table" then return end
	local m = saltosCrudo[mapa]
	if not m then m = {} saltosCrudo[mapa] = m end
	m[#m + 1] = t
end
-- Las bajadas de un pedazo leído -> ida { [nodo] = { nodo2, clase, ... } }, vuelta (al revés) | nil
local function saltosDe(p, mapa, clave)
	local ida = p.sIda
	if ida ~= nil then return ida or nil, p.sVuelta end
	ida = false
	local vuelta
	for _, t in ipairs(saltosCrudo[mapa] or {}) do
		local s = t[clave]
		if s then
			ida, vuelta = ida or {}, vuelta or {}
			for w in s:gmatch("%w+") do
				local v = tonumber(w, 36)
				local k = v % 4
				local b = floor(v / 4) % 32768
				local a = floor(v / 131072)
				local l = ida[a]
				if not l then l = {} ida[a] = l end
				l[#l + 1], l[#l + 2] = b, k
				l = vuelta[b]
				if not l then l = {} vuelta[b] = l end
				l[#l + 1], l[#l + 2] = a, k
			end
		end
	end
	p.sIda, p.sVuelta = ida, vuelta
	return ida or nil, vuelta
end
-- ¿Ya se pidió esa franja? (cargada o no)
function Se.Pedida(mapa, k)
	local pd = pedidas[mapa]
	return pd ~= nil and pd[k] == true
end

precargar = function()
	if P.EnCombate() then
		if B.Despues then B.Despues(5, function() precargar() end) end
		return
	end
	-- 1.5.6 (R4): nunca encima de la intro, las notas o un anuncio; se vuelve a ver en 3 s.
	if animando() and not P.sincrono then
		Se.medidas.esperoAnimacion = (Se.medidas.esperoAnimacion or 0) + 1
		if B.Despues then B.Despues(3, function() precargar() end) end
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

---------------------------------------------------------------------------
-- 1.8.2 (32): el mapa a pie, listo antes
---------------------------------------------------------------------------
-- Hasta la 1.8.1 la flecha cargaba su franja y el grafo de puertas (Puertas.lua) al pedir el camino, y esperaba: tras el
-- barco a Theramore, 1,6 s yendo derecho por el mapa a pie de Kalimdor (en el juego de Toxic, «1,6 s esperando el mapa a
-- pie» el peor). Ahora quien sabe el plan (Seguir.lua) dice qué pedirá la flecha (Se.Prever: la franja de donde estás, las
-- de las puntas de la caminata de ahora y de la que sigue, y el grafo de puertas de las largas) y aquí se carga en el
-- fondo, apenas se puede: como lo de la flecha (Se.PuedeCargarFlecha: a los ESPERA_FLECHA s de entrar, menos tras una pantalla de
-- carga; nunca en pelea ni encima de una animación de Alfa), una cosa cada PREVER_CADA s y con el cuadro de fondo libre
-- (N.Tarea; si no, a los PREVER_ESPERA cuadros). Solo esas franjas, no el continente: lo mismo que la flecha cargaría
-- después, antes.
local PREVER_CADA = 0.5   -- s entre dos cargas (lo que deja Se.calma tras cada una)
local PREVER_ESPERA = 10  -- cuadros que se espera a que el cuadro de fondo tenga lugar
local previa, nPrevia = {}, 0 -- pares mapa, franja (0: su grafo de puertas)
local previaEsperas = 0
local previaVa, previaVisto = false, 0 -- (una sola tarea: B.PorPedazos no ve la que espera su rato entre dos cargas)
Se.medidas.previas = 0
local tickPrevia
local function anotarPrevia(mapa, f)
	for j = 1, nPrevia - 1, 2 do if previa[j] == mapa and previa[j + 1] == f then return end end
	previa[nPrevia + 1], previa[nPrevia + 2] = mapa, f
	nPrevia = nPrevia + 2
end
-- lista = { mapa, x, puertas, mapa, x, puertas, ... } (x del mundo: la franja va por filas, que salen de x). Reemplaza lo
-- de antes: un plan nuevo dice lo que hace falta ahora.
function Se.Prever(lista)
	for k = nPrevia, 1, -1 do previa[k] = nil end
	nPrevia = 0
	local Pu = P.Puertas
	for i = 1, #lista - 2, 3 do
		local mapa, x, conPuertas = lista[i], lista[i + 1], lista[i + 2]
		local k = partesDe(mapa) and franjaDe(mapa, x)
		if k and not franjaLista(mapa, k) and not Se.Pedida(mapa, k) then anotarPrevia(mapa, k) end
		if conPuertas and Pu and Pu.Hay(mapa) and not Pu.Cargado(mapa) then anotarPrevia(mapa, 0) end
	end
	previaEsperas = 0
	if nPrevia > 0 and B.PorPedazos and not P.sincrono and (not previaVa or P.Ahora() - previaVisto > 5) then
		previaVa, previaVisto = true, P.Ahora()
		B.PorPedazos(tickPrevia)
	end
end

tickPrevia = function()
	previaVisto = P.Ahora()
	if nPrevia == 0 then previaVa = false return nil end
	-- (lo de la flecha: a su rato de la entrada; en pelea o con una animación de Alfa, se vuelve a ver al rato)
	if not Se.PuedeCargarFlecha() then return PREVER_CADA end
	if P.Ahora() < (Se.calma or 0) then return Se.calma - P.Ahora() + 0.05 end
	local Tr = tarea()
	if Tr and Tr.Queda and Tr.Queda() < (Tr.TOPE or 8) * 0.5 and previaEsperas < PREVER_ESPERA then
		previaEsperas = previaEsperas + 1
		return true
	end
	previaEsperas = 0
	local mapa, k = previa[1], previa[2]
	table.remove(previa, 1)
	table.remove(previa, 1)
	nPrevia = nPrevia - 2
	local antes = Se.precargando
	Se.precargando = true
	if k == 0 then
		local Pu = P.Puertas
		if Pu and not Pu.Cargado(mapa) and Pu.Cargar(mapa) then Se.medidas.previas = Se.medidas.previas + 1 end
	elseif not franjaLista(mapa, k) and Se.Cargar(mapa, k) then
		Se.medidas.previas = Se.medidas.previas + 1
	end
	Se.precargando = antes
	if nPrevia > 0 then return PREVER_CADA end
	previaVa = false
	return nil
end

function V.SenderosListos(c)
	return crudo[c] ~= nil
end

-- ¿El paquete de ese mapa todavía puede llegar? (al entrar se espera unos segundos)
-- (1.5.8: ya no hay «después» de los 30 s de la entrada: nada se corta al entrar)
function V.SenderosPendiente(c)
	return Se.ADDONS[c] ~= nil and crudo[c] == nil and not intentado[c]
end

---------------------------------------------------------------------------
-- Leer un pedazo
---------------------------------------------------------------------------
-- base64 en orden: cada llamada da el byte que sigue (de 4 en 4 letras, sin armar una
-- tabla con todos: leer un pedazo no deja basura de su tamaño). nil al final.
-- 1.5.7 (H8): un solo lector para todos los pedazos (su estado en estas variables).
-- 1.5.8: una lectura que cede a la mitad guarda ese estado y lo pone de vuelta al seguir
-- (mientras, otra lectura pudo usarlo).
local B64 = {}
do
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do B64[byte(abc, i)] = i - 1 end
end
Se.B64 = B64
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
-- (para Puertas.lua: el mismo lector, sin otro; Guardar/Poner para ceder a la mitad de una lectura)
Se.Lector = { De = lectorDe, Sig = sig, Varint = varint,
	Guardar = function() return dS, dPos, dV, dR end,
	Poner = function(s, p, v, r) dS, dPos, dV, dR = s, p, v, r end }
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

-- Los 4 096 bytes de una fila en un solo texto, en bloques de 200.
-- (2.0.0 (6): de la 1.5.7 a la 1.9.9 iban los 4 096 de una vez: tarda lo mismo, pero estira la pila de la búsqueda y
-- dejaba 27 KB de basura por texto en vez de 10)
local PARTES_ = {}
local function textoDeFila(fila)
	local partes, np = PARTES_, 0
	for q = 1, 4096, 200 do
		np = np + 1
		partes[np] = char(unpack(fila, q, min(4096, q + 199)))
	end
	return concat(partes, "", 1, np)
end

-- 1.5.8: los búferes de una lectura (la fila de 4 096 y el orden de los nodos de más). La que
-- corre de una vez usa los de siempre; la que puede ceder a la mitad toma unos suyos (otra
-- lectura, mientras, usa los de siempre) y los devuelve al terminar.
local FILA_, ORDEN_ = {}, {}
local libres = {}
local function tomarBuf()
	local n = #libres
	if n > 0 then local b = libres[n] libres[n] = nil return b end
	return { {}, {} }
end
local function soltarBuf(b) if #libres < 3 then libres[#libres + 1] = b end end

-- 1.5.1: los pedazos abiertos se olvidan por uso (la mitad que hace más que no se
-- tocó), no todos de golpe. El último leído se contesta sin buscarlo.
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

local traerFranja -- 1.5.7 (H1): abajo, junto a la búsqueda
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
Se.FranjasIncompletas = franjasIncompletas
Se.TextoDe = textoDe

-- 1.5.8: leer un pedazo cede a la mitad si se gastó el presupuesto (antes, de una: 1,1 ms de
-- mediana y hasta 12-20 ms en las ciudades, en un solo cuadro). Cada PARTE celdas o registros
-- se mira el reloj; al ceder, el lector guarda su estado.
local PARTE = 256
local function pausaLectura()
	if not enLaBusqueda() or not gastado() then return end
	local s1, p1, v1, r1 = dS, dPos, dV, dR
	ceder("cedidasLectura")
	dS, dPos, dV, dR = s1, p1, v1, r1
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
	if enLaBusqueda() and P.Reloj() - Ri.t0 > Ri.ms * 0.5 then
		ceder("cedidasLeer")
		-- (mientras esperaba, alguien más pudo leerlo)
		p = abiertos[id]
		if p ~= nil then return p or nil end
	end
	local partes = enLaBusqueda()
	local buf = partes and tomarBuf() or nil
	local fila, orden = buf and buf[1] or FILA_, buf and buf[2] or ORDEN_
	lectorDe(s)
	local ver = sig()
	if not VERSIONES[ver] then
		if buf then soltarBuf(buf) end
		abiertos[id] = false
		return nil
	end
	-- (los 4096 bytes de la capa 0 en una tabla que se reusa y luego en un texto)
	local celdas, marca = 0, PARTE
	while celdas < 4096 do
		local largo = varint()
		local v = sig()
		for q = celdas + 1, celdas + largo do fila[q] = v end
		celdas = celdas + largo
		if partes and celdas >= marca then marca = marca + PARTE pausaLectura() end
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
		for q = 1, nr do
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
				orden[nOrden] = base + k
			end
			if partes and q % 16 == 0 then pausaLectura() end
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
			-- (la fila de la capa 0 sigue en el búfer: las celdas con nodo, en orden)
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
				if partes and c % PARTE == 0 then pausaLectura() end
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
					zx[orden[k]] = v
				end
				p.zx = zx
			end
		end
	end
	-- 1.5.8 (formato 6, docs/notas-1.5.8/senderos.md §2): tras las zonas, la marca 0xA6 y los atributos de
	-- cada nodo: «qué se sabe» (bit 0 pendiente, bit 1 interior, bit 2 áreas) y tramos (largo, valor) en el
	-- orden de las zonas: los nodos de capa 0 por celda y luego los de más en el orden de los registros.
	--   p.at (texto: el valor de cada celda de capa 0) · p.atx[k] (los de más): bits 0-1 pendiente, bit 2 interior
	--   (sin p.at / sin p.atx[k]: 0) · p.ar1 (un área para todo el pedazo; con varias, por ahora no se guardan)
	if ver >= 5 and sig() == 166 then
		local sabe = sig() or 0
		p.sabe = sabe
		local l0 = p.l0
		-- (sin funciones nuevas ni textos de más por pedazo: la pendiente y el interior se guardan solo si alguno no
		-- es 0; el área no se usa todavía y se lee sin guardarla: 1.5.8, la memoria de cada lectura)
		if sabe % 4 > 0 then
			local quedan, v, alguno, n0 = 0, 0, false, 0
			for c = 1, 4096 do
				if byte(l0, c) % 2 == 1 then
					if quedan == 0 then quedan = varint() v = sig() end
					quedan = quedan - 1
					fila[c] = v
					if v ~= 0 then alguno = true end
				else
					fila[c] = 0
				end
				if partes and c % PARTE == 0 then pausaLectura() end
			end
			if alguno then p.at = textoDeFila(fila) end
			if nOrden > 0 then
				local atx
				for k = 1, nOrden do
					if quedan == 0 then quedan = varint() v = sig() end
					quedan = quedan - 1
					if v ~= 0 then atx = atx or {} atx[orden[k]] = v end
				end
				p.atx = atx
			end
		end
		if floor(sabe / 4) % 2 == 1 then
			local nA = varint()
			if nA == 1 then
				p.ar1 = varint()
			elseif nA > 1 then
				for _ = 1, nA do varint() end
				local total = nOrden
				for c = 1, 4096 do if byte(l0, c) % 2 == 1 then total = total + 1 end end
				local cuenta = 0
				while cuenta < total do
					cuenta = cuenta + varint()
					sig()
				end
			end
		end
		-- (bit 3: la altura exacta de los nodos de más cuya diferencia con la capa 0 no cabía en ±127 yd: en
		-- Forjaz la ciudad (z≈503) bajo la montaña (z≈717) se leía a 590. docs/notas-1.5.8/senderos.md §2)
		if floor(sabe / 8) % 2 == 1 and p.x then
			local n0 = 0
			for c = 1, 4096 do if byte(l0, c) % 2 == 1 then n0 = n0 + 1 end end
			local q = -1
			for _ = 1, varint() do
				q = q + varint()
				local z = sig() + sig() * 256 - 32768
				local k = orden[q - n0 + 1]
				local v = k and p.x[k]
				if v then p.x[k] = v % 512 + 512 * (z + 32768) end
			end
		end
	end
	dS = "" -- (el texto del pedazo no se queda en el lector)
	if buf then soltarBuf(buf) end
	-- (mientras cedía, otra lectura pudo dejarlo abierto: vale esa)
	local otro = abiertos[id]
	if otro then return otro end
	if nAbiertos >= MAX_PEDAZOS then olvidarMitad() end
	abiertos[id] = p
	nAbiertos = nAbiertos + 1
	tic = tic + 1
	uso[id] = tic
	ultimoId, ultimoP = id, p
	Se.medidas.pedazos = Se.medidas.pedazos + 1
	-- (1.5.6, R4: leer un pedazo cuesta; si la búsqueda ya gastó su parte de este cuadro, cede aquí)
	cederSiToca()
	return p
end
Se.Leer = leer

-- 1.5.8: cuántos pedazos hay abiertos y soltar los que no están en `quedan` ({ [id] = true }:
-- mapa * 4096 + clave). Para Buscador.lua cuando no busca nada (la memoria que sobra).
function Se.Abiertos() return nAbiertos end
-- ¿Ya está leído ese pedazo? (sin leerlo: Piso.lua no lee fuera de una búsqueda)
function Se.EstaAbierto(mapa, clave)
	local p = abiertos[mapa * 4096 + clave]
	return p ~= nil and p ~= false, p == false
end
function Se.SoltarPedazos(quedan)
	local n = 0
	for id, p in pairs(abiertos) do
		if not (quedan and quedan[id]) then
			abiertos[id], uso[id] = nil, nil
			if p then nAbiertos = nAbiertos - 1 n = n + 1 end
		end
	end
	ultimoId, ultimoP = nil, nil
	return n
end

---------------------------------------------------------------------------
-- Lo de cada celda
---------------------------------------------------------------------------
-- La celda global (R, C) de un punto del mundo, y el centro de una celda.
local function celda(x, y) return floor(2048 - x / CEL), floor(2048 - y / CEL) end
local function centro(R, C) return (2048 - R - 0.5) * CEL, (2048 - C - 0.5) * CEL end
Se.Celda, Se.Centro = celda, centro
-- La clave del pedazo de una celda (fila * 64 + columna de pedazos)
local function claveDe(R, C) return floor(R / 64) * 64 + floor(C / 64) end
Se.ClaveDe = claveDe

local function pedazoDe(mapa, R, C)
	if R < 0 or C < 0 or R > 4095 or C > 4095 then return nil end
	return leer(mapa, floor(R / 64) * 64 + floor(C / 64)), (R % 64) * 64 + (C % 64)
end
Se.PedazoDe = pedazoDe

-- El byte de capa 0 de una celda (0: no hay nodo).
local function cero(mapa, R, C)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return 0 end
	return byte(p.l0, cel + 1)
end
Se.Cero = cero

-- Banderas de un nodo | nil
local function bandera(mapa, R, C, capa)
	if capa == 0 then
		local b = cero(mapa, R, C)
		return b % 2 == 1 and b or nil
	end
	local p, cel = pedazoDe(mapa, R, C)
	local v = p and p.x and p.x[cel * CAPAS + capa]
	return v and v % 256 or nil
end
Se.Bandera = bandera

local function bit(v, k) return floor(v / 2 ^ k) % 2 == 1 end
Se.Bit = bit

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
Se.CapasDe = capasDe

-- Los vecinos de un nodo: fn(R2, C2, capa2, dir)
-- 1.5.8: con `soloClave`, los de otro pedazo ni se miran (una búsqueda que no sale de su pedazo no lee el de al lado:
-- al entrar, ni carga su franja)
local DOBLE = { [0] = 32, 64, 128, 256 } -- (el lado d está puesto en el byte b si b % DOBLE[d] >= DOBLE[d] / 2)
local function vecinos(mapa, R, C, capa, fn, soloClave)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return end
	-- (1.5.7: los lados de más se toman antes de mirar a las vecinas: leer una vecina puede olvidar
	-- este pedazo; así nunca se mira un pedazo ya olvidado)
	local lst = p.l and p.l[cel * CAPAS + capa]
	if capa == 0 then
		local l0 = p.l0
		local b = byte(l0, cel + 1)
		if b >= 16 then
			for d = 0, 3 do
				if b % DOBLE[d] >= DOBLE[d] / 2 then fn(R + DR[d], C + DC[d], 0, d) end
			end
		end
		-- (1.9.1: lejos de la orilla del pedazo las vecinas son de este mismo: se leen de su texto, sin buscarlo)
		local r, c = R % 64, C % 64
		local dentro = r > 0 and r < 63 and c > 0 and c < 63
		for d = 4, 7 do
			local R2, C2 = R + DR[d], C + DC[d]
			if dentro then
				local m = DOBLE[ATRAS[d]]
				if byte(l0, cel + 1 + DR[d] * 64 + DC[d]) % m >= m / 2 then fn(R2, C2, 0, d) end
			elseif not soloClave or floor(R2 / 64) * 64 + floor(C2 / 64) == soloClave then
				local b2 = cero(mapa, R2, C2)
				if b2 > 0 and bit(b2, 4 + ATRAS[d]) then fn(R2, C2, 0, d) end
			end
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

local function claseDe(fl) return floor(fl / 4) % 4 end
local function costoDe(fl) return COSTO[floor(fl / 4) % 4] end
Se.CostoDe, Se.ClaseDe = costoDe, claseDe

-- 1.5.8: los costos son los del paquete (AlfaSenderos.COSTO y .PENDIENTE, docs/notas-1.5.8/senderos.md §1):
-- el grafo de puertas se calculó con ellos y la búsqueda fina debe sumar igual. Se leen al cargar y al
-- empezar cada búsqueda (un paquete nuevo los puede traer); sin ellos, los de siempre y sin pendiente.
local PEND = { [0] = 1, 1, 1, 1 }
local function leerCostos()
	local S = rawget(_G, "AlfaSenderos")
	if type(S) ~= "table" then return end
	if type(S.COSTO) == "table" then
		for k = 0, 3 do COSTO[k] = tonumber(S.COSTO[k]) or COSTO[k] end
	end
	if type(S.PENDIENTE) == "table" then
		for k = 0, 3 do PEND[k] = tonumber(S.PENDIENTE[k]) or 1 end
	end
	local m = huge
	for k = 0, 3 do if COSTO[k] * (PEND[0] or 1) < m then m = COSTO[k] * (PEND[0] or 1) end end
	COSTO_MIN = m
	Se.COSTO_MIN = m
end
Se.LeerCostos = leerCostos
leerCostos()

-- Las banderas y el costo de un nodo (su clase de suelo por su pendiente) -> fl, costo | nil
local function nodoCosto(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return nil end
	local fl, a
	if capa == 0 then
		fl = byte(p.l0, cel + 1)
		if fl % 2 == 0 then return nil end
		a = p.at and byte(p.at, cel + 1)
	else
		local v = p.x and p.x[cel * CAPAS + capa]
		if not v then return nil end
		fl = v % 256
		a = p.atx and p.atx[cel * CAPAS + capa]
	end
	local c = COSTO[floor(fl / 4) % 4]
	if a then c = c * (PEND[a % 4] or 1) end
	return fl, c
end
Se.NodoCosto = nodoCosto

-- ¿El piso de un nodo es de adentro (donde IsIndoors() da verdadero)? true | false | nil (el paquete no dice)
local function interiorDe(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not (p and p.sabe and floor(p.sabe / 2) % 2 == 1) then return nil end
	local a
	if capa == 0 then a = p.at and byte(p.at, cel + 1) else a = p.atx and p.atx[cel * CAPAS + capa] end
	return floor((a or 0) / 4) % 2 == 1
end
Se.InteriorDe = interiorDe

-- El área del juego (AreaTable: la subzona) de un nodo | nil
local function areaDe(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return nil end
	return p.ar1
end
Se.AreaDe = areaDe

local function idDe(R, C, capa) return (R * 4096 + C) * CAPAS + capa end
local function deId(id)
	local capa = id % CAPAS
	local rc = (id - capa) / CAPAS
	return floor(rc / 4096), rc % 4096, capa
end
Se.IdDe, Se.DeId = idDe, deId

local function octil(R, C, R2, C2)
	local a, b = abs(R - R2), abs(C - C2)
	if a > b then a, b = b, a end
	return a * DIAG + (b - a) * CEL
end
Se.Octil = octil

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

-- 1.5.8: las zonas escondidas (el suelo bajo las calles de Ventormenta: ninguna puerta ni lado da al
-- exterior y tiene un piso encima) nunca son salida ni llegada. Las dice tools/senderos_empacar.py en
-- SenderosPartes.lua: AlfaSenderos.ESCONDIDAS[mapa] = { [zona] = true }.
local function escondida(mapa, z)
	if not z then return false end
	local S = rawget(_G, "AlfaSenderos")
	local t = type(S) == "table" and type(S.ESCONDIDAS) == "table" and S.ESCONDIDAS[mapa]
	return type(t) == "table" and t[z] == true
end
Se.Escondida = escondida

local PISO = 8 -- yardas: así de cerca de la altura pedida es el mismo piso
Se.PISO = PISO

-- Los nodos cerca de un punto (la celda y, si no hay, anillos hasta `radio` celdas).
-- Con varios pisos: el de la altura `z` (si se sabe); si no, adentro o afuera
-- (`adentro`: true / false / nil). -> lista de { R, C, capa, yardas }
-- 1.5.8: nunca un nodo de una zona escondida si hay otro (se sigue con los anillos).
local PISO_LLEGADA = 15 -- yardas: con la altura de un destino (la de su PNJ, que puede estar sobre una tarima), su piso
Se.PISO_LLEGADA = PISO_LLEGADA
local bajoTierraLlegada -- (1.8.0: Se.BajoTierra, más abajo)
local CIMA_ANILLOS = 2 -- 1.8.0: sin altura, sobre una cueva, lo que se mira alrededor (~17 yd) por un piso bajo el cerro
local TERRENO_ESPERA = 1 -- anillos (~8 yd): lo que el terreno de altura desconocida espera a un piso con techo (con 2, la llegada se alejaba en 79 destinos)
Se.TERRENO_ESPERA = TERRENO_ESPERA
local function cercanos(mapa, x, y, radio, z, adentro)
	local R0, C0 = celda(x, y)
	local out, capas = {}, {}
	local escondidos, otroPiso, otroD, terreno
	local tarde -- (1.6.2: los pisos con techo pasado el terreno)
	-- 1.5.8: con la altura del destino (z, la da el equipo destinos solo para lo que NO está sobre el terreno:
	-- calles sobre el suelo escondido, Forjaz y Entrañas bajo tierra), primero un piso de altura conocida a
	-- PISO_LLEGADA yd o menos, anillo por anillo hasta `radio`; si no hay, el terreno (altura desconocida) más
	-- cercano; si tampoco, el piso más cercano en altura. Antes el primer anillo con algo ganaba: en Forjaz la
	-- celda del PNJ solo tiene la montaña de arriba y el piso de abajo está a 2-3 celdas.
	for d = 0, radio do
		for dr = -d, d do
			for dc = -d, d do
				if max(abs(dr), abs(dc)) == d then
					local R, C = R0 + dr, C0 + dc
					local n = capasDe(mapa, R, C, capas)
					for k = 1, n do
						local cx, cy = centro(R, C)
						local nodo = { R, C, capas[k], sqrt((cx - x) ^ 2 + (cy - y) ^ 2) }
						local nz = z and alturaDe(mapa, R, C, capas[k])
						if escondida(mapa, zonaDe(mapa, R, C, capas[k])) then
							escondidos = escondidos or {}
							escondidos[#escondidos + 1] = nodo
						elseif not z then
							out[#out + 1] = nodo
						elseif terreno and d > terreno.d then
							-- 1.6.2: pasado el terreno, un piso a PISO yd del destino con techo: otro piso de su
							-- celda a más de PISO_LLEGADA yd encima (el cerro sobre la mina, la montaña sobre Forjaz)
							if nz and abs(nz - z) <= PISO then
								for k2 = 1, n do
									-- (el techo, del terreno: no un puente, un techo de casa ni un árbol)
									local z2, objeto2
									if k2 ~= k then z2, objeto2 = alturaDe(mapa, R, C, capas[k2]) end
									if z2 and not objeto2 and z2 > nz + PISO_LLEGADA then
										tarde = tarde or {}
										tarde[#tarde + 1] = nodo
										break
									end
								end
							end
						elseif nz and abs(nz - z) <= PISO_LLEGADA then
							out[#out + 1] = nodo
						elseif nz then
							if not otroD or abs(nz - z) < otroD then otroPiso, otroD = nodo, abs(nz - z) end
						elseif not terreno or terreno.d == d then
							terreno = terreno or { d = d }
							terreno[#terreno + 1] = nodo
						end
					end
				end
			end
		end
		-- (sin altura del destino, el primer anillo con algo; con ella, el primero con un piso a su altura, o
		-- el terreno: la meseta de Kalimdor es terreno, y un piso conocido lejos no gana)
		-- 1.6.2: el terreno es de altura desconocida (celda de un solo piso). Se miran TERRENO_ESPERA anillos más:
		-- si ahí hay un piso a la altura del destino con otro piso encima (una mina o una cueva bajo un cerro, el
		-- cuarto de Forjaz bajo la montaña), el terreno es el cerro y gana ese piso. Si no, el terreno, como antes
		-- (la meseta de Kalimdor: sus pisos conocidos tienen el otro piso abajo, al pie del risco).
		if #out > 0 or (terreno and d >= terreno.d + TERRENO_ESPERA) then break end
	end
	if #out == 0 and terreno and tarde then out = tarde end
	if #out == 0 and terreno then for i = 1, #terreno do out[i] = terreno[i] end end
	if #out == 0 and otroPiso then out[1] = otroPiso end
	if #out == 0 and escondidos then out = escondidos end
	-- 1.8.0 (cerros y cuevas): sin la altura del destino (una veta, un clic en el mapa), no la cima de un cerro con
	-- una mina o una cueva debajo. Si la celda tiene, bajo el terreno, otro piso a más de PISO_LLEGADA yd (el suelo de
	-- la cueva o las tablas de la mina), la meta son los pisos de abajo: los de la celda y, a CIMA_ANILLOS anillos, los
	-- que tienen el cerro encima (bajoTierra); la búsqueda llega al más cercano a pie. Antes llegaba a la cima, y desde el
	-- llano casi siempre era subir el cerro (prueba_180_flecha: la veta de oro de Las Estepas Ardientes, 492 yd hasta la
	-- cima; con su altura, 104 yd por la boca de la mina). Sin cima con cueva debajo, nada cambia.
	if z == nil and #out >= 2 then
		local sin, cimas = {}, 0
		for _, n in ipairs(out) do
			local zn, obj = alturaDe(mapa, n[1], n[2], n[3])
			local cima = false
			if zn and not obj then
				for q = 1, capasDe(mapa, n[1], n[2], capas) do
					local z2 = alturaDe(mapa, n[1], n[2], capas[q])
					if z2 and z2 < zn - PISO_LLEGADA then cima = true break end
				end
			end
			if cima then cimas = cimas + 1 else sin[#sin + 1] = n end
		end
		if cimas > 0 and #sin > 0 then
			for dr = -CIMA_ANILLOS, CIMA_ANILLOS do
				for dc = -CIMA_ANILLOS, CIMA_ANILLOS do
					-- (los de la celda del destino ya están: repetir una meta no cambia nada)
					local R, C = R0 + dr, C0 + dc
					for q = 1, capasDe(mapa, R, C, capas) do
						local k = capas[q]
						if not escondida(mapa, zonaDe(mapa, R, C, k)) and bajoTierraLlegada(mapa, R, C, k) then
							local cx, cy = centro(R, C)
							sin[#sin + 1] = { R, C, k, sqrt((cx - x) ^ 2 + (cy - y) ^ 2) }
						end
					end
				end
			end
			out = sin
		end
	end
	if #out < 2 or (z == nil and adentro == nil) then return out end
	-- escoger el piso
	if z then
		-- con la altura: los pisos a PISO yd o menos de ella (o el más cercano)
		local quedan, mejor, md = {}, nil, huge
		for _, n in ipairs(out) do
			local nz = alturaDe(mapa, n[1], n[2], n[3])
			if nz == nil then
				quedan[#quedan + 1] = n
			else
				local d = abs(nz - z)
				if d <= PISO_LLEGADA then quedan[#quedan + 1] = n end
				if d < md then mejor, md = n, d end
			end
		end
		if #quedan == 0 and mejor then quedan[1] = mejor end
		return #quedan > 0 and quedan or out
	end
	-- 1.5.8: sin tu altura, de los pisos de las celdas con varios, primero los de la zona más grande (las
	-- zonas van numeradas por tamaño: la 1 es la mayor): la calle de Ventormenta y no su suelo escondido
	-- (una zona chica, cerrada), aunque el paquete no diga cuáles son escondidas. Antes «afuera» era el
	-- piso que no es de edificio: en Ventormenta las calles son del edificio de la ciudad y ese piso era el
	-- suelo escondido (el 80 % de los caminos por debajo). Luego, de esos, los de adentro o afuera.
	local zmin
	for _, n in ipairs(out) do
		if alturaDe(mapa, n[1], n[2], n[3]) ~= nil then
			local zn = zonaDe(mapa, n[1], n[2], n[3])
			if zn and (not zmin or zn < zmin) then zmin = zn end
		end
	end
	local quedan = {}
	for _, n in ipairs(out) do
		if alturaDe(mapa, n[1], n[2], n[3]) == nil or not zmin or zonaDe(mapa, n[1], n[2], n[3]) == zmin then
			quedan[#quedan + 1] = n
		end
	end
	local conTecho = {}
	for _, n in ipairs(quedan) do
		local nz, no = alturaDe(mapa, n[1], n[2], n[3])
		-- (con el formato 6, «interior» es lo mismo que mira IsIndoors(); si no, «de edificio u objeto»)
		local int = interiorDe(mapa, n[1], n[2], n[3])
		if int ~= nil then no = int end
		if nz == nil or no == adentro then conTecho[#conTecho + 1] = n end
	end
	if #conTecho > 0 then quedan = conTecho end
	return #quedan > 0 and quedan or out
end
Se.Cercanos = cercanos

-- 1.7.2: a dónde se llega a pie a un destino. La altura sola engaña en unos 300 lugares (una repisa, un puente roto, el
-- fondo de un lago, un cuarto sin más puerta que un portal): esos van en LlegadasPie.lua, decididos de antemano con todo el
-- mapa a la vista (tools/senderos_pisos.py). Lo demás, el piso de siempre. El renglón dice la celda y la altura del
-- piso, no su número: si el mapa a pie se vuelve a armar y ahí ya no hay nada a esa altura, no cuenta.
-- -> lista de { R, C, capa, yardas }, por qué ("p" "c" "a" "t", solo de la tabla)
local LLEGADA_RADIO = 6 -- celdas alrededor del destino
local llegadasDe = {}   -- [mapa] = { [R * 4096 + C] = { { altura | false, R, C, z, clase }, ... } }
local function tablaLlegadas(mapa)
	local S = rawget(_G, "AlfaSenderos")
	local texto = type(S) == "table" and type(S.LLEGADAS) == "table" and S.LLEGADAS[mapa]
	if type(texto) ~= "string" then return nil end
	local t = llegadasDe[mapa]
	if not t then
		t = {}
		for R, C, alt, R2, C2, z2, clase in texto:gmatch("(%d+),(%d+),(%-?%d*),(%d+),(%d+),(%-?%d+),(%a)") do
			local k = R * 4096 + C
			t[k] = t[k] or {}
			t[k][#t[k] + 1] = { tonumber(alt) or false, tonumber(R2), tonumber(C2), tonumber(z2), clase }
		end
		llegadasDe[mapa] = t
	end
	return t
end

function Se.Llegada(mapa, x, y, z)
	local t = tablaLlegadas(mapa)
	local R0, C0 = celda(x, y)
	for _, e in ipairs(t and t[R0 * 4096 + C0] or {}) do
		if (z and e[1] and abs(z - e[1]) <= 2) or (not z and not e[1]) then
			local R, C, capas = e[2], e[3], {}
			local k, dk
			for i = 1, capasDe(mapa, R, C, capas) do
				-- (una celda de un solo piso no dice su altura: es ese)
				local nz = alturaDe(mapa, R, C, capas[i])
				local d = nz and abs(nz - e[4]) or 0
				if d <= PISO / 2 and (not dk or d < dk) then k, dk = capas[i], d end
			end
			if k then
				local cx, cy = centro(R, C)
				return { { R, C, k, sqrt((cx - x) ^ 2 + (cy - y) ^ 2) } }, e[5]
			end
		end
	end
	return cercanos(mapa, x, y, LLEGADA_RADIO, z)
end

-- 1.5.8: ¿la celda del destino ya tiene un piso de altura conocida a la suya (a PISO_LLEGADA yd)? Entonces, si no se une
-- con tu salida, es una zona cerrada de verdad (Dalaran, tras la Muralla de Cringris): «sin camino», sin buscar
-- otra llegada cerca (docs/notas-1.5.8/senderos.md §5).
function Se.CeldaCalza(mapa, x, y, z)
	local R, C = celda(x, y)
	local capas = {}
	local n = capasDe(mapa, R, C, capas)
	for k = 1, n do
		local nz = alturaDe(mapa, R, C, capas[k])
		-- (un piso de altura conocida a la del destino; el terreno, de altura desconocida, no dice nada: en Forjaz
		-- la celda del PNJ es la montaña sola)
		if nz and abs(nz - z) <= PISO_LLEGADA then return true end
	end
	return false
end

-- 1.5.8: los nodos más cerca de un punto que sean de alguna de las zonas `zonas` ({ [zona] = true }),
-- anillo por anillo hasta `radio` celdas (la llegada en Forjaz: la celda del PNJ solo tiene un nodo de
-- una zona chica, la montaña de arriba; el cuarto de abajo está a un par de celdas). -> lista
function Se.CercanosEnZonas(mapa, x, y, radio, zonas, z, estricto)
	local R0, C0 = celda(x, y)
	local out, capas = {}, {}
	local otro, otroD
	for d = 0, radio do
		for dr = -d, d do
			for dc = -d, d do
				if max(abs(dr), abs(dc)) == d then
					local R, C = R0 + dr, C0 + dc
					local n = capasDe(mapa, R, C, capas)
					for k = 1, n do
						local zn = zonaDe(mapa, R, C, capas[k])
						if zn and zonas[zn] and not escondida(mapa, zn) then
							local cx, cy = centro(R, C)
							local nodo = { R, C, capas[k], sqrt((cx - x) ^ 2 + (cy - y) ^ 2) }
							local nz = z and alturaDe(mapa, R, C, capas[k])
							if nz and abs(nz - z) > PISO_LLEGADA then
								if not otroD or abs(nz - z) < otroD then otro, otroD = nodo, abs(nz - z) end
							elseif not estricto or nz then
								-- (estricto: solo un piso de altura conocida y cercana a z; nada de terreno)
								out[#out + 1] = nodo
							end
						end
					end
				end
			end
		end
		if #out > 0 then break end
	end
	if #out == 0 and otro and not estricto then out[1] = otro end
	return out
end

-- 1.5.2: de los nodos de salida y de llegada, los de las zonas que tienen las dos puntas.
-- -> ini, fin (sin cambiar si alguna zona no se sabe: paquete v4) | nil (ninguna en común)
local function mismaZona(mapa, ini, fin)
	local ZI, ZF = {}, {}
	for _, n in ipairs(ini) do
		local z = zonaDe(mapa, n[1], n[2], n[3])
		if not z then return ini, fin end
		ZI[z] = true
	end
	local comun = false
	for _, n in ipairs(fin) do
		local z = zonaDe(mapa, n[1], n[2], n[3])
		if not z then return ini, fin end
		ZF[z] = true
		if ZI[z] then comun = true end
	end
	if not comun then return nil end
	local i2, f2 = {}, {}
	for _, n in ipairs(ini) do if ZF[zonaDe(mapa, n[1], n[2], n[3])] then i2[#i2 + 1] = n end end
	for _, n in ipairs(fin) do if ZI[zonaDe(mapa, n[1], n[2], n[3])] then f2[#f2 + 1] = n end end
	return i2, f2
end
Se.MismaZona = mismaZona

-- 1.5.10: zonas que no se unen a pie pero de una se baja a la otra (AlfaSenderos.BAJADAS[mapa] = { { de, a }, ... }).
-- -> ini, fin (los que se alcanzan) | nil
local alcances = {} -- [mapa] = { [zona] = { [zona] = true } } (se arma una vez)
local function alcanza(mapa, za)
	local S = rawget(_G, "AlfaSenderos")
	local lista = type(S) == "table" and type(S.BAJADAS) == "table" and S.BAJADAS[mapa]
	if not lista then return nil end
	local m = alcances[mapa]
	if not m or m.de ~= lista then m = { de = lista } alcances[mapa] = m end
	local set = m[za]
	if set then return set end
	set = { [za] = true }
	local cambio = true
	while cambio do
		cambio = false
		for _, par in ipairs(lista) do
			if set[par[1]] and not set[par[2]] then set[par[2]] = true cambio = true end
		end
	end
	m[za] = set
	return set
end
function Se.ZonaAlcanza(mapa, ini, fin, soloA)
	local i2, f2, dichos = {}, {}, {}
	for _, n in ipairs(ini) do
		local za = zonaDe(mapa, n[1], n[2], n[3])
		local set = za and alcanza(mapa, za)
		local llega = false
		for k, m in ipairs(set and fin or {}) do
			local zb = zonaDe(mapa, m[1], m[2], m[3])
			if zb and set[zb] and (not soloA or zb == soloA) then
				llega = true
				if not dichos[k] then dichos[k] = true f2[#f2 + 1] = m end
			end
		end
		if llega then i2[#i2 + 1] = n end
	end
	if #i2 == 0 then return nil end
	return i2, f2
end

-- 1.5.10: nadas o no nadas: de unos nodos, los que calzan (sobre un puente no estás en el agua de abajo)
function Se.SegunNado(mapa, lista)
	local f = rawget(_G, "IsSwimming")
	if #lista < 2 or type(f) ~= "function" then return lista end
	local ok, v = pcall(f)
	if not ok or (issecretvalue and issecretvalue(v)) then return lista end
	local out = {}
	for _, n in ipairs(lista) do
		local fl = bandera(mapa, n[1], n[2], n[3])
		if fl and (claseDe(fl) == 2) == (v and true or false) then out[#out + 1] = n end
	end
	return #out > 0 and out or lista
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
Se.CercaEnAltura = cercaEnAltura

---------------------------------------------------------------------------
-- Los pueblos de la otra facción
---------------------------------------------------------------------------
-- 1.5.1: los pueblos de la otra facción (sus maestros de vuelo en la red de viaje)
-- cuestan más: la flecha los rodea si hay por dónde (si la salida o la llegada está
-- adentro, ese pueblo no cuenta). Bloques de 4 celdas (~33 yd) alrededor de cada uno.
local ENEMIGO_YD, ENEMIGO_EXTRA, BLOQUE = 110, 1.5, 4
Se.ENEMIGO_EXTRA, Se.BLOQUE = ENEMIGO_EXTRA, BLOQUE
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
-- b = { mapa, x1, y1, x2, y2 } -> { [bloque] = true } | nil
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
		if n.c == b.mapa and n.faccion == otro and not n.neutral and n.wx and n.wy then -- 1.5.8 (planificador): pueblos neutrales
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
		if n.c == b.mapa and n.faccion == otro and not n.neutral and n.wx and n.wy
			and (n.wx - b.x1) ^ 2 + (n.wy - b.y1) ^ 2 > lejos2 and (n.wx - b.x2) ^ 2 + (n.wy - b.y2) ^ 2 > lejos2 then
			for _, k in ipairs(bloquesDe(n)) do set[k] = true end
		end
	end
	u.red, u.mapa, u.otro, u.firma, u.set = red, b.mapa, otro, firma, set
	return set
end
Se.EnemigosPara = enemigosPara
local function enemigoEn(set, R, C) return set ~= nil and set[floor(R / BLOQUE) * 1024 + floor(C / BLOQUE)] == true end
Se.EnemigoEn = enemigoEn

---------------------------------------------------------------------------
-- La búsqueda de celdas (A* o Dijkstra), con tablas propias de quien busca
---------------------------------------------------------------------------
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
Se.Empujar, Se.Sacar = empujar, sacar

-- 2.0.0 (6): las tablas de una búsqueda se prestan y se devuelven. Cada una armaba cuatro nuevas (costos, «de dónde» y
-- las dos del montículo) y las tiraba al acabar: de ahí salía casi toda la basura del buscador, y recogerla son los
-- tirones más largos del juego. Ahora vuelven vacías a un montón de PRESTADAS_MAX; una con más de PRESTADA_TOPE entradas
-- no se guarda (ocuparía memoria para siempre y vaciarla se notaría). Quien suelta su búsqueda a medias no
-- devuelve nada: esas tablas se van solas y nadie más las toca.
--   Se.Prestar() -> tabla vacía      Se.Devolver(t, cuántas entradas llegó a tener)
--   Se.SoltarBusqueda(o)   al acabar con o.DE (tras Se.Cadena): devuelve lo que dejó Se.Buscar
local PRESTADAS_MAX, PRESTADA_TOPE = 8, 8192
Se.PRESTADAS_MAX, Se.PRESTADA_TOPE = PRESTADAS_MAX, PRESTADA_TOPE
local prestables, nPrestables = {}, 0
local vaciar = rawget(_G, "wipe") or function(t) for k in next, t do t[k] = nil end return t end
local function prestar()
	if nPrestables == 0 then return {} end
	local t = prestables[nPrestables]
	prestables[nPrestables] = nil
	nPrestables = nPrestables - 1
	return t
end
local function devolver(t, n)
	if not t or nPrestables >= Se.PRESTADAS_MAX or (n or 0) > PRESTADA_TOPE then return end
	vaciar(t)
	nPrestables = nPrestables + 1
	prestables[nPrestables] = t
end
Se.Prestar, Se.Devolver = prestar, devolver
function Se.Prestables() return nPrestables end
function Se.OlvidarPrestables() prestables, nPrestables = {}, 0 end
function Se.SoltarBusqueda(o)
	local G, DE = o.G, o.DE
	o.G, o.DE = nil, nil
	devolver(G, o.nG)
	devolver(DE, o.nG)
end

-- El costo de un paso de un nodo al vecino en la dirección d (sin pueblos enemigos) | nil
local function costoPaso(mapa, R1, C1, k1, R2, C2, k2, d)
	local _, c1 = nodoCosto(mapa, R1, C1, k1)
	local _, c2 = nodoCosto(mapa, R2, C2, k2)
	if not (c1 and c2) then return nil end
	local paso = (d == 2 or d == 3 or d == 6 or d == 7) and DIAG or CEL
	return paso * (c1 + c2) * 0.5
end
Se.CostoPaso = costoPaso

-- Se.Buscar(o): una búsqueda sobre las celdas. Corre en la corutina de quien la pide (cede sola con
-- el presupuesto de Ri) y todo lo suyo va en `o` (varias a medias a la vez no se pisan).
--   o.mapa
--   o.ini = { { R, C, capa, costo de salida }, ... }
--   o.metas = { [id] = true } (para al llegar a una) | nil (Dijkstra hasta que alCerrar diga basta)
--   o.GR, o.GC (la celda a la que se estima: A*) · o.W (prisa: estimación = W * yardas; 0 = Dijkstra)
--   o.dentro = clave de pedazo: no sale de ese pedazo (búsquedas acotadas de la búsqueda por niveles)
--   o.enemigo = { [bloque] = true } (pueblos de la otra facción) · o.tope = nodos (nil: sin tope)
--   o.alCerrar = fn(id, g) -> true para parar (al cerrar cada nodo: los árboles de un pedazo)
--   o.parar = true (lo pone quien la suelta: se deja en el siguiente nodo)
-- Deja o.G (costo) y o.DE (de dónde) para la cadena (2.0.0: quien ya no los usa, Se.SoltarBusqueda(o)).
-- -> id hallado, nil, vistos | nil, motivo ("sinCamino" | "lejos" | "parada" | "dejada"), vistos
--   o.alReves (1.5.10): se busca de la llegada hacia atrás (las bajadas van en un solo sentido)
local SALTO_D = 1000 -- (relajar: una «dirección» de 1000 o más es una bajada y su costo)
local function buscar(o, h)
	leerCostos()
	local mapa = o.mapa
	local G, DE = prestar(), prestar()
	o.G, o.DE, o.nG = G, DE, 0
	local metas, alCerrar = o.metas, o.alCerrar
	local GR, GC = o.GR, o.GC
	local w = o.W or W
	if not GR then w = 0 end
	local dentro, enemigo = o.dentro, o.enemigo
	local tope = o.tope or huge
	local uG, uId, uCosto = 0, 0, 1
	-- (1.8.0: lo cerrado para ti cuesta CIERRE_YD de más al entrar; 1.9.1: y lo que rodeas. o.medida: es una distancia para
	-- el plan, no un camino: lo que prefieres rodear no la alarga)
	local cerr = (o.medida and vigentes or estorbo)(mapa)
	local zonas = not o.medida and evBloques[mapa] ~= nil
	local function relajar(R2, C2, capa2, d)
		if dentro and floor(R2 / 64) * 64 + floor(C2 / 64) ~= dentro then return end
		local id2 = (R2 * 4096 + C2) * CAPAS + capa2
		-- (1.9.1: ya se llegó ahí por menos de lo que llevas: ni se lee su suelo; eran más de la mitad de las lecturas)
		local viejo = G[id2]
		if viejo and viejo <= uG then return end
		local fl, cv = nodoCosto(mapa, R2, C2, capa2)
		if not fl then return end
		local paso = (d == 2 or d == 3 or d == 6 or d == 7) and DIAG or CEL
		local nc = uG + (d >= SALTO_D and d - SALTO_D or paso * (uCosto + cv) * 0.5)
		if enemigo and enemigo[floor(R2 / BLOQUE) * 1024 + floor(C2 / BLOQUE)] then nc = nc + paso * ENEMIGO_EXTRA end
		if cerr and cerr[R2 * 4096 + C2] then
			if zonas and evitada(mapa, R2 * 4096 + C2) then nc = nc + paso * Se.EVITA_VECES else nc = nc + CIERRE_YD end
		end
		if not viejo or nc < viejo - 1e-6 then
			if not viejo then o.nG = o.nG + 1 end
			G[id2] = nc
			DE[id2] = uId
			local est = 0
			if w > 0 then
				local a, b = abs(R2 - GR), abs(C2 - GC)
				if a > b then a, b = b, a end
				est = w * (a * DIAG + (b - a) * CEL)
			end
			empujar(h, nc + est, id2)
		end
	end
	local function relajarA(R2, C2, capa2, costo) relajar(R2, C2, capa2, SALTO_D + costo) end
	for _, n in ipairs(o.ini) do
		local id = idDe(n[1], n[2], n[3])
		local g = n[4] or 0
		if not G[id] or g < G[id] then
			G[id] = g
			DE[id] = false
			empujar(h, g + (w > 0 and w * octil(n[1], n[2], GR, GC) or 0), id)
		end
	end
	local vistos, desde = 0, 0
	local sinReloj = P.Reloj() == P.Reloj() and P.Reloj() == 0
	while true do
		if o.parar then return nil, "parada", vistos end
		local u, f = sacar(h)
		if not u then return nil, "sinCamino", vistos end
		local gu = G[u]
		local capa = u % CAPAS
		local rc = (u - capa) / CAPAS
		local R, C = floor(rc / 4096), rc % 4096
		local est = 0
		if w > 0 then
			local a, b = abs(R - GR), abs(C - GC)
			if a > b then a, b = b, a end
			est = w * (a * DIAG + (b - a) * CEL)
		end
		if f <= gu + est + 1e-6 then
			vistos = vistos + 1
			if metas and metas[u] then return u, nil, vistos end
			if alCerrar and alCerrar(u, gu) then return nil, "parada", vistos end
			if vistos > tope then return nil, "lejos", vistos end
			uG, uId = gu, u
			local _, cu = nodoCosto(mapa, R, C, capa)
			uCosto = cu or 1
			vecinos(mapa, R, C, capa, relajar, dentro)
			-- (1.5.10: y si de aquí te puedes dejar caer; al revés, desde dónde se cae aquí)
			local p, cel = pedazoDe(mapa, R, C)
			if p and p.sIda ~= false then
				local ida, vuelta = saltosDe(p, mapa, claveDe(R, C))
				local l = ida and (o.alReves and vuelta or ida)[cel * CAPAS + capa]
				local vet = vetadas[mapa]
				if l and not (vet and not o.alReves and vet[u]) then
					local R0, C0 = R - R % 64, C - C % 64
					for q = 1, #l, 2 do
						local v = l[q]
						local k2 = v % CAPAS
						local c2 = (v - k2) / CAPAS
						local R2, C2 = R0 + floor(c2 / 64), C0 + c2 % 64
						if not (vet and o.alReves and vet[(R2 * 4096 + C2) * CAPAS + k2]) then
							relajarA(R2, C2, k2, COSTO_SALTO[l[q + 1]] or 60)
						end
					end
				end
			end
			-- (un pedazo por cuadro: los ms de Ri; sin reloj fino, POR_CUADRO nodos)
			if vistos % 16 == 0 and enLaBusqueda() then
				if sinReloj then
					if vistos - desde >= POR_CUADRO then ceder("cedidas") desde = vistos end
				elseif gastado() then
					ceder("cedidas")
				end
			end
		end
	end
end
function Se.Buscar(o)
	local h = { n = 0, f = prestar(), v = prestar() }
	local id, motivo, vistos = buscar(o, h)
	-- (el montículo llega a tener menos entradas que nodos vistos, aunque alguno entre dos veces)
	devolver(h.f, o.nG)
	devolver(h.v, o.nG)
	return id, motivo, vistos
end

-- La cadena de nodos de una búsqueda hasta `id` (de la salida a `id`; con un árbol hacia atrás,
-- de `id` a la meta: alReves) -> out
function Se.Cadena(o, id, out, alReves)
	out = out or {}
	local n = #out
	local DE = o.DE
	local k0 = n
	while id do
		n = n + 1
		out[n] = id
		id = DE[id]
	end
	if not alReves then
		local a, b = k0 + 1, n
		while a < b do
			out[a], out[b] = out[b], out[a]
			a, b = a + 1, b - 1
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Alisar: líneas rectas (1.5.8: en todos los pisos)
---------------------------------------------------------------------------
-- ¿Se va derecho del nodo a (R1, C1, k1) al nodo b (R2, C2, k2)? La línea cruza celdas unidas paso a
-- paso siguiendo la superficie: de cada nodo al de la celda siguiente con el que se une (mismo piso
-- primero, si no el más cercano en altura). En una celda de un solo nodo, además, abierta (sin pared
-- adentro). Nunca por un suelo que cueste más que `tope` (a nado, si el camino no nadaba) ni por un
-- pueblo enemigo si `enemigo`. -> true, fracción del recorrido por camino | false
local dvR, dvC, dvK, dvZ, dvMejor, dvMZ -- (lo de la celda que sigue: derecho no cede nunca)
local function dvRecoger(R2, C2, capa2, d)
	if R2 ~= dvR or C2 ~= dvC then return end
	if capa2 == dvK then dvMejor, dvMZ = capa2, -1 return end
	if dvMZ == -1 then return end
	local z = dvZ and alturaDe(Se.mapaDerecho, R2, C2, capa2)
	local dz = (z and dvZ) and abs(z - dvZ) or 50
	if dz < dvMZ then dvMejor, dvMZ = capa2, dz end
end
local function derecho(mapa, R1, C1, R2, C2, k1, k2, tope, enemigo)
	k1, k2 = k1 or 0, k2 or 0
	tope = tope or 1.0
	local antes = Ri.noCeder
	Ri.noCeder = true -- (lee pedazos de una: nada queda a medias)
	Se.mapaDerecho = mapa
	local R, C, k = R1, C1, k1
	local dR, dC = R2 - R1, C2 - C1
	local sR, sC = dR > 0 and 1 or -1, dC > 0 and 1 or -1
	local aR, aC = abs(dR), abs(dC)
	local fl = bandera(mapa, R, C, k)
	if not fl then Ri.noCeder = antes return false end
	local enCamino, total = (claseDe(fl) == 3) and 1 or 0, 1
	local i, j = 0, 0
	local ok = true
	local cerr = estorbo(mapa) -- (1.8.0: la recta no cruza lo cerrado para ti)
	while i < aR or j < aC do
		local dir
		-- ¿qué lado cruza antes la línea? (con el centro de la celda)
		if (0.5 + i) * aC < (0.5 + j) * aR then
			i = i + 1
			dir = sR > 0 and 1 or 5
		else
			j = j + 1
			dir = sC > 0 and 0 or 4
		end
		local Rn, Cn = R + DR[dir], C + DC[dir]
		local kn
		if k == 0 then
			-- (lo de siempre, rápido: capa 0 a capa 0 con los bits de la celda)
			local b = cero(mapa, R, C)
			local b2 = cero(mapa, Rn, Cn)
			if b2 % 2 == 1 and ((dir < 4 and bit(b, 4 + dir)) or (dir >= 4 and bit(b2, 4 + ATRAS[dir]))) then kn = 0 end
		end
		if kn == nil then
			dvR, dvC, dvK, dvMejor, dvMZ = Rn, Cn, k, nil, huge
			dvZ = alturaDe(mapa, R, C, k)
			vecinos(mapa, R, C, k, dvRecoger)
			kn = dvMejor
		end
		if kn == nil then ok = false break end
		local fl2, c2 = nodoCosto(mapa, Rn, Cn, kn)
		if not fl2 or c2 > tope + 1e-6 then ok = false break end
		-- (una celda de un solo nodo: abierta; con varios pisos, que se unan basta)
		if kn == 0 and not bit(fl2, 1) then
			local p, cel = pedazoDe(mapa, Rn, Cn)
			local varios = p and p.x and p.x[cel * CAPAS + 1] ~= nil
			if not varios then ok = false break end
		end
		if enemigo and enemigoEn(enemigo, Rn, Cn) then ok = false break end
		if cerr and cerr[Rn * 4096 + Cn] then ok = false break end
		R, C, k = Rn, Cn, kn
		total = total + 1
		if claseDe(fl2) == 3 then enCamino = enCamino + 1 end
	end
	Ri.noCeder = antes
	if not ok or k ~= k2 then return false end
	return true, enCamino / total
end
Se.Derecho = derecho

local LARGO_MAX = 60 -- celdas (500 yd): un tramo recto no se alarga más

-- Alisa una cadena de nodos (ids): desde cada ancla, salta al nodo más lejano «a la vista» (derecho)
-- sin salirse del camino que seguía la búsqueda (si iba por camino, la recta también, casi toda), sin
-- un suelo más caro que lo más caro de ese tramo y sin entrar a un pueblo enemigo que el tramo no
-- pisaba. -> out = { índices de la cadena que quedan }
local function alisar(mapa, celdas, out, enemigo)
	out[1] = 1
	local no = 1
	local n = #celdas
	local a = 1
	-- (lo de cada nodo desde el ancla, en tablas que se reusan: el costo más caro, cuántos van por
	-- camino y si se pisó un pueblo enemigo, de a hasta k)
	local caroK, sumaK, enemK = Se.Prestar(), Se.Prestar(), Se.Prestar()
	while a < n do
		-- (1.5.6, R4: alisar un camino largo también respeta el presupuesto del cuadro)
		cederSiToca()
		local Ra, Ca, ka = deId(celdas[a])
		local fla, caro = nodoCosto(mapa, Ra, Ca, ka)
		fla, caro = fla or 0, caro or 1
		local suma = claseDe(fla) == 3 and 1 or 0
		local pisa = enemigo ~= nil and enemigoEn(enemigo, Ra, Ca)
		local lim = min(n, a + LARGO_MAX)
		for k = a + 1, lim do
			local R, C, capa = deId(celdas[k])
			local fl, cf = nodoCosto(mapa, R, C, capa)
			if (cf or 1) > caro then caro = cf or 1 end
			if claseDe(fl or 0) == 3 then suma = suma + 1 end
			if enemigo and enemigoEn(enemigo, R, C) then pisa = true end
			caroK[k], sumaK[k], enemK[k] = caro, suma, pisa
		end
		local function vale(k)
			local R, C, capa = deId(celdas[k])
			local ok, frac = derecho(mapa, Ra, Ca, R, C, ka, capa, caroK[k], (not enemK[k]) and enemigo or nil)
			return ok and frac >= sumaK[k] / (k - a + 1) - 0.25
		end
		-- 1.5.8: al galope (2, 4, 8... nodos adelante) y luego a la mitad, en vez de probar uno por uno:
		-- ~8 rectas por ancla en vez de hasta 60 (cada una de hasta 60 celdas: 3 600 pasos y un tirón)
		local bueno, paso = a + 1, 2
		local malo
		while true do
			local k = min(a + paso, lim)
			if k <= bueno then break end
			if vale(k) then
				bueno = k
				if k == lim then break end
				paso = paso * 2
			else
				malo = k
				break
			end
			cederSiToca()
		end
		if malo then
			while malo - bueno > 1 do
				local mitad = floor((bueno + malo) / 2)
				if vale(mitad) then bueno = mitad else malo = mitad end
				cederSiToca()
			end
		end
		no = no + 1
		out[no] = bueno
		a = bueno
	end
	for k = #out, no + 1, -1 do out[k] = nil end
	Se.Devolver(caroK, n)
	Se.Devolver(sumaK, n)
	Se.Devolver(enemK, n)
	return out
end
Se.Alisar = alisar

-- 1.5.10: ¿de a se baja (se cae o se salta) a b? -> clase | nil
function Se.SaltoEntre(mapa, a, b)
	if not (a and b) then return nil end
	local R, C, k = deId(a)
	local R2, C2, k2 = deId(b)
	local clave = claveDe(R, C)
	if clave ~= claveDe(R2, C2) then return nil end
	local p, cel = pedazoDe(mapa, R, C)
	local ida = p and p.sIda ~= false and saltosDe(p, mapa, clave)
	local l = ida and ida[cel * CAPAS + k]
	if not l then return nil end
	local nb = ((R2 % 64) * 64 + C2 % 64) * CAPAS + k2
	for q = 1, #l, 2 do if l[q] == nb then return l[q + 1] end end
	return nil
end
-- 1.5.10: las bajadas de un nodo: f(R, C, capa, clase) (el banco: el caminante que choca también salta)
function Se.BajadasDeNodo(mapa, R, C, k, f)
	local p, cel = pedazoDe(mapa, R, C)
	local ida = p and p.sIda ~= false and saltosDe(p, mapa, claveDe(R, C))
	local l = ida and ida[cel * CAPAS + k]
	if not l then return end
	for q = 1, #l, 2 do
		local k2 = l[q] % CAPAS
		local c2 = (l[q] - k2) / CAPAS
		f(R - R % 64 + floor(c2 / 64), C - C % 64 + c2 % 64, k2, l[q + 1])
	end
end
-- 1.5.10: en esta sesión no se vuelve a mandar por las bajadas de aquí (no se pudo: una cerca, una pared invisible)
-- Cierra las celdas (lista plana R1, C1, R2, C2, ...) por `segundos` -> cuántas se cerraron (o alargaron)
function Se.Cerrar(mapa, celdas, segundos)
	if not (mapa and type(celdas) == "table") then return 0 end
	local hasta = P.Ahora() + (tonumber(segundos) or 1800)
	local m = cerradas[mapa]
	if not m then m = {} cerradas[mapa] = m end
	local n = 0
	for i = 1, #celdas - 1, 2 do
		local k = celdas[i] * 4096 + celdas[i + 1]
		if (m[k] or 0) < hasta then m[k] = hasta n = n + 1 end
	end
	if n > 0 and hasta < cierreProx then cierreProx = hasta end
	if n == 0 and next(m) == nil then cerradas[mapa] = nil end
	return n
end
function Se.Cerrada(mapa, R, C)
	local m = vigentes(mapa)
	return m ~= nil and m[R * 4096 + C] ~= nil
end
-- -> cuántas celdas cerradas hay (todas o de un mapa)
function Se.Cierres(mapa)
	local n = 0
	for mp in pairs(cerradas) do
		if not mapa or mp == mapa then
			local m = vigentes(mp)
			for _ in pairs(m or {}) do n = n + 1 end
		end
	end
	return n
end
function Se.OlvidarCierres() cerradas, cierreProx = {}, huge end

function Se.VetarBajadas(mapa, x, y, radio)
	local R0, C0 = celda(x, y)
	local m = vetadas[mapa] or {}
	vetadas[mapa] = m
	for R = R0 - radio, R0 + radio do
		for C = C0 - radio, C0 + radio do
			for k = 0, CAPAS - 1 do m[(R * 4096 + C) * CAPAS + k] = true end
		end
	end
end
-- 1.5.10: en qué puntos de un camino (la tabla pts) hay que bajar -> { [índice del punto] = clase } | nil
local saltosDePts = setmetatable({}, { __mode = "k" })
function V.BajadasDe(pts) return pts and saltosDePts[pts] or nil end

-- 1.6.2 (cuevas, pedido de Toxic: «me manda por arriba de la montaña y era una cueva»): ¿un nodo
-- está bajo tierra? Otro piso de su celda, del terreno (no un puente, un techo ni un árbol), está a
-- más de PISO_LLEGADA yd encima: el cerro sobre la mina o la cueva.
local capasBT = {}
local function bajoTierra(mapa, R, C, capa)
	local z = alturaDe(mapa, R, C, capa)
	if not z then return false end
	local n = capasDe(mapa, R, C, capasBT)
	for k = 1, n do
		local k2 = capasBT[k]
		if k2 ~= capa then
			local z2, objeto2 = alturaDe(mapa, R, C, k2)
			if z2 and not objeto2 and z2 > z + PISO_LLEGADA then return true end
		end
	end
	return false
end
Se.BajoTierra = bajoTierra
bajoTierraLlegada = bajoTierra

-- 1.6.2 (cuevas): un camino que acaba bajo tierra lleva su entrada: el primer nodo del tramo final que
-- va bajo tierra o por dentro (lo que IsIndoors() da por adentro, la boca de la cueva). -> { x, y,
-- dentro (ya empiezas dentro), yardas (por el camino hasta la entrada) } | nil
local cuevaDePts = setmetatable({}, { __mode = "k" })
function V.CuevaDe(pts) return pts and cuevaDePts[pts] or nil end
-- 1.8.0 (cerros y cuevas): las cuestas empinadas del camino (la pendiente sostenida del mapa a pie, de 35° o más:
-- clase 1 a 3 de tools/senderos_pendiente.py): dónde empieza cada tramo de CUESTA_NODOS nodos seguidos o más (uno de
-- 40° o más basta). -> { { x, y }, ... } | nil. La búsqueda ya las rodea si hay por dónde (cuestan más), así que salen
-- poco: donde no hay otra. El paquete no guarda la altura del terreno: si sube o baja no se sabe, solo que es cuesta.
local cerrosDePts = setmetatable({}, { __mode = "k" })
function V.CerrosDe(pts) return pts and cerrosDePts[pts] or nil end
function Se.CopiarCueva(de, a)
	if de and a then cuevaDePts[a], cerrosDePts[a] = cuevaDePts[de], cerrosDePts[de] end
end
local CUESTA_NODOS = 2
local function pendienteDe(mapa, R, C, capa)
	local p, cel = pedazoDe(mapa, R, C)
	if not p then return 0 end
	local a
	if capa == 0 then a = p.at and byte(p.at, cel + 1) else a = p.atx and p.atx[cel * CAPAS + capa] end
	return a and a % 4 or 0
end
Se.PendienteDe = pendienteDe
local function cerrosDe(mapa, celdas)
	local out, corrida, desde
	for j = 1, #celdas do
		local R, C, k = deId(celdas[j])
		local pd = pendienteDe(mapa, R, C, k)
		if pd >= 1 then
			if not corrida then corrida, desde = 0, j end
			corrida = corrida + 1
			if (corrida >= CUESTA_NODOS or pd >= 2) and desde then
				local x, y = centro(deId(celdas[desde]))
				out = out or {}
				out[#out + 1] = { x = x, y = y }
				desde = nil -- (una vez por tramo)
			end
		else
			corrida, desde = nil, nil
		end
	end
	return out
end
local function cuevaDe(mapa, celdas)
	local n = #celdas
	if n == 0 then return nil end
	local R, C, k = deId(celdas[n])
	if not bajoTierra(mapa, R, C, k) then return nil end
	local j = n
	while j > 1 do
		local R2, C2, k2 = deId(celdas[j - 1])
		if not (bajoTierra(mapa, R2, C2, k2) or interiorDe(mapa, R2, C2, k2) == true) then break end
		j = j - 1
	end
	local x, y = centro(deId(celdas[j]))
	return { x = x, y = y, dentro = j == 1 }
end
Se.CuevaDeCadena = cuevaDe

-- Los puntos de una cadena: alisada, del punto (x1, y1) al (x2, y2) -> pts, yardas
function Se.Puntos(mapa, celdas, x1, y1, x2, y2, enemigo)
	local idx = alisar(mapa, celdas, {}, enemigo)
	local pts = { x1, y1 }
	local bajadas
	local function mirar(k)
		local i = idx[k]
		local s = i and Se.SaltoEntre(mapa, celdas[i], celdas[i + 1])
		if s then
			bajadas = bajadas or {}
			bajadas[#pts / 2] = s
		end
	end
	mirar(1)
	for k = 2, #idx - 1 do
		local R, C = deId(celdas[idx[k]])
		local x, y = centro(R, C)
		-- (bajar dentro de la misma celda: el mismo punto, una vez)
		if x ~= pts[#pts - 1] or y ~= pts[#pts] then
			pts[#pts + 1] = x
			pts[#pts + 1] = y
		end
		mirar(k)
	end
	if bajadas then saltosDePts[pts] = bajadas end
	pts[#pts + 1] = x2
	pts[#pts + 1] = y2
	local yd = 0
	for k = 1, #pts - 3, 2 do
		yd = yd + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2)
	end
	-- 1.6.2 (cuevas): la entrada, y las yardas por el camino hasta ella (hasta el punto del camino más
	-- cercano a la entrada, y de ahí derecho)
	local cv = cuevaDe(mapa, celdas)
	if cv then
		local mejor, md, hasta, acum = 1, huge, 0, 0
		for k = 1, #pts - 1, 2 do
			if k > 1 then acum = acum + sqrt((pts[k] - pts[k - 2]) ^ 2 + (pts[k + 1] - pts[k - 1]) ^ 2) end
			local d = (pts[k] - cv.x) ^ 2 + (pts[k + 1] - cv.y) ^ 2
			if d < md then mejor, md, hasta = k, d, acum end
		end
		cv.yardas = cv.dentro and 0 or (hasta + sqrt(md))
		cv.i = mejor
		cuevaDePts[pts] = cv
	end
	cerrosDePts[pts] = cerrosDe(mapa, celdas)
	return pts, yd
end

---------------------------------------------------------------------------
-- Lo demás
---------------------------------------------------------------------------
-- (para Buscador.lua: la franja que espera una búsqueda; la pide quien corre y la carga su
-- repartidor en el cuadro que sigue)
-- -> true (llegó) | false (no está: no llegará en esta sesión) | nil (todavía no)
traerFranja = function(mapa, k)
	local pd = pedidas[mapa]
	if pd and pd[k] then return franjaLista(mapa, k) end
	if P.sincrono then
		if Se.Cargar(mapa, k) then return true end
		pd = pedidas[mapa]
		if pd and pd[k] then return false end
		return nil
	end
	local t = Ri.tarea
	if not (enLaBusqueda() and t) then return nil end
	t.franja, t.franjaMapa = k, mapa
	Se.medidas.esperas = (Se.medidas.esperas or 0) + 1
	coroutine.yield()
	Ri.t0 = P.Reloj()
	return franjaLista(mapa, k)
end
Se.TraerFranja = traerFranja

-- ¿Estás bajo techo? (sin tu altura, para escoger el piso de salida) -> true | false | nil
function Se.Adentro()
	local f = rawget(_G, "IsIndoors")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f)
	if not ok then return nil end
	return v and true or false
end

-- El banco: olvida lo leído y lo cargado (1.5.7: con soloBusquedas, lo cargado se queda: las
-- franjas siguen; se olvidan los pedazos leídos y lo buscado). Buscador.lua y Puertas.lua se
-- cuelgan de aquí (Se.AlOlvidar) para olvidar lo suyo.
Se.AlOlvidar = {}
function Se.Olvidar(soloBusquedas)
	abiertos, nAbiertos = {}, 0
	uso, ultimoId, ultimoP = {}, nil, nil
	for _, f in ipairs(Se.AlOlvidar) do f(soloBusquedas) end
	if soloBusquedas then return end
	crudo, intentado = {}, {}
	listas, pedidas = {}, {}
	saltosCrudo, vetadas = {}, {}
end

function V.SenderosMedidas() return Se.medidas end
