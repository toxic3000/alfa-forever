-- Alfa - Combate: «¿Qué me tumbó?», lo que te tumbó al caer (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Al morir, cuando el juego deja leer los números (fuera de combate), un
-- aviso corto: el golpe final, los tres golpes que más daño te hicieron (y
-- de quién) y cuánto de ese daño se podía evitar (lo del suelo, lo que el
-- juego marca como evitable). Así sabes qué cambiar en el siguiente intento.
-- De dónde sale: el medidor oficial del juego (C_DamageMeter), tipo
-- DamageTaken de tu propia fila (GetCombatSessionSourceFromType con tu
-- GUID): sus hechizos traen isDeadly, isAvoidable y overkillAmount. El
-- registro de combate es restringido en Forever: no se usa.
-- Reglas:
--   * Nada en combate: se lee 1,5 s después de caer y fuera de combate; si
--     el juego aún lo da secreto (tu grupo sigue peleando), se intenta otra
--     vez unos segundos después (hasta 3 veces). Lo secreto no se lee: si un
--     nombre llega secreto, esa parte no sale.
--   * Nada se manda a nadie. La última caída se guarda por personaje para
--     verla otra vez desde Combate, el menú del medidor o /alfa combate caida.
--   * Ajuste combate.caida (sí): apagado no sale el aviso, pero se guarda.
--   * 1.5.7 (P7): ante un jefe de mazmorra, un solo aviso por caída: si el grupo
--     cayó, lo dice el de Mazmorras («Cayeron ante X», con lo que te tumbó y
--     «¿Qué me tumbó?»); aquí se espera a que termine esa pelea y solo sale si
--     lo vencieron (AlfaMazmorras.CaidaEnJefe).
--
--   Ca.Leer() -> { total, evitable, golpes = { { nombre, quien, valor } }, final } | nil
--   Ca.Ultima() -> lo guardado | nil   Ca.Texto(c) -> texto   Ca.Ver(pedido) -> true | false

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Ca = {}
M.Caida = Ca

local type, ipairs, pcall, floor, min, max, format, tostring, tonumber = type, ipairs, pcall, math.floor, math.min, math.max, string.format, tostring, tonumber

M.AJUSTES.caida = true -- el aviso al caer (siempre se guarda)

Ca.INTENTOS = 3   -- cuántas veces se intenta leer si llega secreto
Ca.ESPERA = 5     -- segundos entre intentos
Ca.TOPE = 3       -- cuántos golpes se dicen

local function numero(v)
	if M.Secreto(v) or type(v) ~= "number" then return nil end
	return v
end

local function texto(v)
	if M.Secreto(v) or type(v) ~= "string" or v == "" then return nil end
	return v
end

local function actual()
	local E = Enum and Enum.DamageMeterSessionType
	return E and E.Current or 1
end

local function num(v)
	if M.Medidor and M.Medidor.Numero then return M.Medidor.Numero(v) end
	return tostring(floor((v or 0) + 0.5))
end

---------------------------------------------------------------------------
-- Leer
---------------------------------------------------------------------------
-- El nombre de un golpe: su hechizo; sin hechizo, cuerpo a cuerpo si alguien
-- te lo dio, o el entorno (una caída, la lava, el agua).
local function nombreGolpe(id, quien)
	if id and id > 0 then
		local n = M.NombreHechizo(id)
		if n then return n end
	end
	if quien then return L["Golpes cuerpo a cuerpo"] end
	return L["El entorno (una caída, lava o el agua)"]
end

function Ca.Leer()
	local D = M.Medidor
	if not (D and D.Existe() and D.Disponible()) then return nil end
	if M.EnCombate() then return nil, "combate" end
	local fn = C_DamageMeter.GetCombatSessionSourceFromType
	if type(fn) ~= "function" then return nil end
	local guid = M.Legible(M.Llamar(UnitGUID, "player"))
	if type(guid) ~= "string" then return nil end
	local tipo = D.EnumTipo and D.EnumTipo("DamageTaken") or 7
	local s = M.Llamar(fn, actual(), tipo, guid)
	if M.Secreto(s) then return nil, "secreto" end
	local lista = type(s) == "table" and s.combatSpells
	if M.Secreto(lista) then return nil, "secreto" end
	if type(lista) ~= "table" then return nil end
	local todos, total, evitable, final = {}, 0, 0, nil
	local oculto, traeMortal = false, false
	for _, x in ipairs(lista) do
		if type(x) == "table" then
			local v = numero(x.totalAmount)
			if M.Secreto(x.totalAmount) then oculto = true end
			if x.isDeadly ~= nil or x.overkillAmount ~= nil then traeMortal = true end
			if v and v > 0 then
				local id = numero(x.spellID)
				local quien = texto(x.creatureName)
				local g = { id = id, quien = quien, valor = v, nombre = nombreGolpe(id, quien) }
				todos[#todos + 1] = g
				total = total + v
				if M.Legible(x.isAvoidable) == true then evitable = evitable + v g.evitable = true end
				-- El golpe final: el que el juego marca como mortal, o el que pasó de largo tu vida.
				local mortal = M.Legible(x.isDeadly) == true or (numero(x.overkillAmount) or 0) > 0
				if mortal and (not final or v > final.valor) then final = g end
			end
		end
	end
	if #todos == 0 then return nil, oculto and "secreto" or nil end
	-- 1.4.3 (5): el medidor no trae isDeadly ni overkillAmount: del registro de tu muerte.
	local aprox
	if not final and not traeMortal then
		final = Ca.UltimoGolpe(fn, guid)
		aprox = final and final.aprox or nil
	end
	table.sort(todos, function(a, b) return a.valor > b.valor end)
	local golpes = {}
	for i = 1, min(Ca.TOPE, #todos) do
		local g = todos[i]
		golpes[i] = { nombre = g.nombre, quien = g.quien, valor = g.valor, evitable = g.evitable }
	end
	return { total = total, evitable = evitable, golpes = golpes,
		final = final and { nombre = final.nombre, quien = final.quien, aprox = aprox } or nil }
end

-- 1.4.3 (5): sin isDeadly ni overkillAmount (hay clientes cuyo medidor no los
-- trae), el golpe final sale del registro de tu muerte del medidor (tipo
-- Deaths): el que marque mortal es el golpe final. 1.4.4: combatSpells viene
-- SUMADO por hechizo y su orden no es el del tiempo (DamageMeterDocumentation:
-- «aggregated data for all spells of the same ID»), así que «el último de la
-- lista» no es lo último que te pegó: sin uno mortal se dice el que MÁS te
-- pegó al caer (aprox, «Lo que más te pegó al caer»). Del daño recibido de
-- toda la pelea no se saca: eso ya lo dicen los tres golpes de abajo.
local function mayorDe(lista)
	if type(lista) ~= "table" or M.Secreto(lista) then return nil end
	local mejor
	for _, x in ipairs(lista) do
		if type(x) == "table" and not M.Secreto(x) then
			local id, quien, v = numero(x.spellID), texto(x.creatureName), numero(x.totalAmount)
			if (id or quien) and v and v > 0 and (not mejor or v > mejor.valor) then
				mejor = { nombre = nombreGolpe(id, quien), quien = quien, valor = v, aprox = true }
			end
		end
	end
	return mejor
end

function Ca.UltimoGolpe(fn, guid)
	local E = Enum and Enum.DamageMeterType
	local tipo = E and type(E.Deaths) == "number" and E.Deaths or nil
	if tipo then
		local s = M.Llamar(fn, actual(), tipo, guid)
		local lista = type(s) == "table" and not M.Secreto(s) and s.combatSpells or nil
		if type(lista) == "table" and not M.Secreto(lista) then
			for _, x in ipairs(lista) do
				if type(x) == "table" and M.Legible(x.isDeadly) == true then
					local id, quien = numero(x.spellID), texto(x.creatureName)
					return { nombre = nombreGolpe(id, quien), quien = quien, valor = numero(x.totalAmount) or 0 }
				end
			end
			return mayorDe(lista)
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Decirlo
---------------------------------------------------------------------------
-- 1.4.3 (10b): con tres golpes y un enemigo de nombre largo el aviso se
-- cortaba (le caben 6 renglones). Ahora los nombres largos se acortan, la
-- frase final se acorta si hace falta y, si aún no cabe, se quitan golpes de
-- abajo hacia arriba (se mide con un texto escondido de la letra y casi el
-- ancho del texto de un aviso, Kit/Ventanas.lua).
Ca.LETRAS_QUIEN = 22
Ca.LETRAS_GOLPE = 24
Ca.RENGLONES = 6

-- Acorta por letras (no por bytes: los acentos son dos) y pone «…».
local function corto(s, n)
	if type(s) ~= "string" then return s end
	local letras, corte = 0, nil
	for p in s:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
		letras = letras + 1
		if letras == n + 1 then corte = p end
	end
	if letras <= n + 1 or not corte then return s end
	return (s:sub(1, corte - 1):gsub("%s+$", "")) .. "\226\128\166"
end
Ca.Corto = corto

local medidor
local function renglones(t)
	if not (K.Texto and K.Parrafo and K.ANCHO and K.ANCHO.aviso) then return 0 end
	if not medidor then
		local f = CreateFrame("Frame", nil, UIParent)
		f:Hide()
		if f.EnableMouse then f:EnableMouse(false) end
		medidor = K.Texto(f, "nota", "textoSuave")
		medidor.uno = K.Texto(f, "nota", "textoSuave")
	end
	local ancho = K.ANCHO.aviso - 84
	K.Escribir(medidor.uno, "A")
	local h1 = K.Parrafo(medidor.uno, ancho)
	if not (type(h1) == "number" and h1 > 0) then return 0 end
	-- Renglón por renglón (cada uno empieza en su propia línea).
	local n = 0
	for linea in (t .. "\n"):gmatch("(.-)\n") do
		K.Escribir(medidor, linea)
		local h = K.Parrafo(medidor, ancho)
		n = n + max(1, floor((tonumber(h) or h1) / h1 + 0.5))
	end
	return n
end
Ca.Renglones = renglones

function Ca.Texto(c)
	if type(c) ~= "table" then return nil end
	local cabeza
	local f = c.final
	if type(f) == "table" and f.nombre then
		local nombre, quien = corto(f.nombre, Ca.LETRAS_GOLPE), corto(f.quien, Ca.LETRAS_QUIEN)
		if f.aprox then
			cabeza = quien and format(L["Lo que más te pegó al caer: %s, de %s."], nombre, quien) or format(L["Lo que más te pegó al caer: %s."], nombre)
		else
			cabeza = quien and format(L["El golpe final: %s, de %s."], nombre, quien) or format(L["El golpe final: %s."], nombre)
		end
	end
	local golpes = {}
	for _, g in ipairs(c.golpes or {}) do
		local nombre, quien = corto(g.nombre, Ca.LETRAS_GOLPE), corto(g.quien, Ca.LETRAS_QUIEN)
		-- Quien ya se nombró en el golpe final no se repite.
		if quien and type(f) == "table" and g.quien == f.quien then quien = nil end
		golpes[#golpes + 1] = format("\194\183 %s: %s", quien and format(L["%s (de %s)"], nombre, quien) or nombre, num(g.valor))
	end
	local cola, colaCorta
	local total, ev = tonumber(c.total) or 0, tonumber(c.evitable) or 0
	if total > 0 and ev > 0 then
		local pct = floor(ev * 100 / total + 0.5)
		if pct >= 1 then
			cola = format(L["El %d %% de ese daño se podía evitar: muévete de lo que hay en el suelo y de lo que el jefe avisa."], pct)
			colaCorta = format(L["Se podía evitar el %d %%."], pct)
		end
	end
	if not cabeza and #golpes == 0 and not cola then return nil end
	local function unir(n, final)
		local t = {}
		if cabeza then t[1] = cabeza end
		for i = 1, n do t[#t + 1] = golpes[i] end
		if final then t[#t + 1] = final end
		return table.concat(t, "\n")
	end
	-- Lo que quepa: todo; con la frase corta; con menos golpes (al menos uno).
	local n = #golpes
	local texto = unir(n, cola)
	if renglones(texto) <= Ca.RENGLONES then return texto end
	while true do
		texto = unir(n, colaCorta)
		if renglones(texto) <= Ca.RENGLONES or n <= 1 then return texto end
		n = n - 1
	end
end

function Ca.Ultima()
	local u = N.DatosPersonaje(M.ID).ultimaCaida
	return type(u) == "table" and u or nil
end

-- -> true si la última caída guardada fue hace `segundos` o menos (Ca.RECIENTE de omisión).
Ca.RECIENTE = 600
function Ca.Reciente(segundos)
	local u = Ca.Ultima()
	local cuando = u and tonumber(u.cuando)
	local ahora = time and time()
	if not (cuando and ahora) then return false end
	return ahora - cuando <= (tonumber(segundos) or Ca.RECIENTE)
end

-- pedido: lo pediste tú (sale ya, sin esperar su turno).
function Ca.Ver(pedido)
	local u = Ca.Ultima()
	if not u then
		if pedido then N.Imprimir(L["Todavía no has caído en una pelea: aquí saldrá lo que te tumbó."]) end
		return false
	end
	local t = Ca.Texto(u)
	if not t then return false end
	K.Aviso({ id = "combate.caida", titulo = L["Lo que te tumbó"], texto = t, icono = "ic-alerta", tono = "aviso", sirve = 600,
		duracion = 16, pedido = pedido and true or nil, prioridad = 3, agrupar = false,
		donde = L["Combate > Tu última caída"],
		-- 1.4.3 (UX-B24): «Ver en Combate» abre la página con tu caída (si no estás peleando).
		acciones = { { texto = L["Ver en Combate"], alClic = function()
			-- 1.4.8 (U26): en combate queda en espera y se abre al terminar.
			if InCombatLockdown and InCombatLockdown() then
				N.FueraDeCombate("combate.verCaida", function() N.Abrir(M.ID) end)
				N.Imprimir(L["Lo abro en cuanto termine la pelea."])
				return
			end
			N.Abrir(M.ID)
		end } } })
	return true
end

---------------------------------------------------------------------------
-- Al caer
---------------------------------------------------------------------------
local intentos = 0

-- 1.5.7 (P7): una caída ante un jefe de mazmorra la cuenta UN solo aviso, el de Mazmorras
-- («Cayeron ante X», con «Te tumbó: …» y «¿Qué me tumbó?»). Mientras la pelea con el jefe
-- sigue, se espera a que termine: si el grupo cayó, ese aviso ya lo dijo; si lo vencieron,
-- sale el de aquí. Mazmorras apagado (o sin pelea de jefe): como siempre.
--   AlfaMazmorras.CaidaEnJefe() -> "pelea" | "cayeron" | nil
Ca.ESPERA_JEFE, Ca.VECES_JEFE = 3, 40
local function enJefe()
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) ~= "table" or type(Mz.CaidaEnJefe) ~= "function" then return nil end
	local ok, r = pcall(Mz.CaidaEnJefe)
	return ok and r or nil
end
Ca.EnJefe = enJefe

local esperas = 0
local function decir()
	local que = enJefe()
	if que == "pelea" and esperas < Ca.VECES_JEFE then
		esperas = esperas + 1
		N.Una("combate.caidaJefe", Ca.ESPERA_JEFE, function() N.FueraDeCombate("combate.caidaJefe", decir) end)
		return false
	end
	esperas = 0
	if que == "cayeron" then return false end
	return Ca.Ver(false)
end
Ca.Decir = decir

local function revisar()
	local c, porque = Ca.Leer()
	if not c then
		if (porque == "secreto" or porque == "combate") and intentos < Ca.INTENTOS then
			intentos = intentos + 1
			N.Una("combate.caida", Ca.ESPERA, function() N.FueraDeCombate("combate.caida", revisar) end)
		end
		return false
	end
	intentos = 0
	local z = GetRealZoneText and GetRealZoneText()
	c.zona = texto(z)
	c.cuando = time and time() or nil
	N.DatosPersonaje(M.ID).ultimaCaida = c
	-- 1.7.9 (mejora 43): qué te tumbó, a tu calavera de «Dónde caíste hoy» (Alfa_Mundo/Rastro.lua).
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) == "table" and type(Mu.CaidaQue) == "function" and type(AlfaCombate) == "table" and AlfaCombate.GolpeFinal then
		local ok, que = pcall(AlfaCombate.GolpeFinal, c)
		if ok and que then N.Intentar("combate.caida", Mu.CaidaQue, que) end
	end
	M.Avisar()
	if M.Opt("caida") then esperas = 0 decir() end
	return true
end
Ca.Revisar = revisar

-- 1.5.7 (P7): para Mazmorras (su aviso de la caída del grupo lleva lo que te tumbó).
if type(AlfaCombate) == "table" then
	-- -> lo que te tumbó (leído ahora, fuera de combate) | nil
	AlfaCombate.LeerCaida = function() local ok, c = pcall(Ca.Leer) return ok and c or nil end
	-- -> «Arañazo, de Garra Vieja» | nil   (el golpe final, en corto)
	AlfaCombate.GolpeFinal = function(c)
		c = c or Ca.Ultima()
		local f = type(c) == "table" and c.final
		if type(f) ~= "table" or not f.nombre then return nil end
		local nombre, quien = corto(f.nombre, Ca.LETRAS_GOLPE), corto(f.quien, Ca.LETRAS_QUIEN)
		return quien and format(L["%s, de %s"], nombre, quien) or nombre
	end
	AlfaCombate.VerCaida = function(pedido) return Ca.Ver(pedido) end
	-- 1.7.9 (74): ¿hay una caída de hace poco que enseñar? (el consuelo de Lya ofrece «¿Qué me tumbó?»)
	-- Solo si fue en los últimos `segundos` (Ca.RECIENTE = 10 min, la ventana del consuelo): la de
	-- ayer no es «lo que te tumbó» hoy si ahora caíste de una altura o ahogado (eso no guarda caída).
	AlfaCombate.HayCaida = function(segundos) return Ca.Reciente(segundos) end
end

function Ca.AlCaer()
	intentos = 0
	N.Una("combate.caida", 1.5, function() N.FueraDeCombate("combate.caida", revisar) end)
end

N.Evento("PLAYER_DEAD", function() K.Llamar(Ca.AlCaer) end)

N.AlConectar(function()
	M.Ensenar({ id = "combate.caida", icono = "ic-alerta",
		pregunta = L["¿Qué me tumbó?"],
		respuesta = L["Cuando caes, Alfa te dice el golpe final, lo que más daño te hizo y cuánto se podía evitar. Lo ves otra vez en Combate, en el menú del medidor o con /alfa combate caida."] })
end)
