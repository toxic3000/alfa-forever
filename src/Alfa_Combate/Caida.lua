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
--   * 1.8.2 (13): UNA tarjeta por caída. Antes eran hasta cuatro mensajes (la frase de Lya al caer, esta
--     tarjeta, «Corre a tu cuerpo» en el chat y otra tarjeta de Lya ya como espíritu). Ahora esta lo dice
--     todo: el golpe final, cuántos te pegaron en esa pelea (los nombres del medidor: dos murlocs con el
--     mismo nombre y el mismo golpe son dos), un consejo concreto (Ca.Consejo), si conviene tu cuerpo o el
--     ángel (AlfaComodidades.CuerpoOAngel, Fantasma.lua) y el botón «Vuelve a tu cuerpo» (te libera con
--     RepopMe, que lo pide tu clic, y la flecha va a tu cuerpo). Lya y Fantasma callan lo que la tarjeta ya
--     dijo (AlfaCombate.TarjetaCaida / TarjetaAlCaer); si el medidor no se deja leer, hablan como antes.
--   * 1.8.2 (13): cada caída se guarda (N.DatosPersonaje("combate").caidas.l, 7 días, Ca.TOPE_HISTORIA):
--     cuándo, zona, si fue dentro de una mazmorra o banda, el golpe final y cuántos eran. Lo lee
--     tools/leer_juego.py («Por qué caes»).
--
--   Ca.Leer() -> { total, evitable, golpes = { { nombre, quien, valor, veces } }, final, cuantos } | nil
--   Ca.Ultima() -> lo guardado | nil   Ca.Texto(c, vivo) -> texto   Ca.Ver(pedido) -> true | false
--   Ca.Consejo(c) -> consejo, corto   Ca.Historia() -> { { t, zona, mapa, dentro, mazmorra, final, cuantos, ev } }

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

-- 1.9.1 (1): un golpe sin nombre de criatura puede ser de otro jugador: el medidor da su clase aparte. Solo la clase
-- (nunca su nombre: no se guarda ni se enseña). Si el juego no la da, no se adivina. -> "WARRIOR" | nil
local function claseJugador(d)
	if M.Secreto(d) or type(d) ~= "table" then return nil end
	if M.Legible(d.isMob) ~= false or M.Legible(d.isPet) == true then return nil end
	local nombre, clase = texto(d.unitName), texto(d.unitClassFilename)
	if not clase or (nombre and nombre == M.Legible(M.Llamar(UnitName, "player"))) then return nil end
	return clase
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
	local jugador -- 1.9.1 (1): la clase de otro jugador que te pegó
	local porNombre = {} -- 1.8.2 (13): nombre -> { [hechizo] = veces }
	local juntos = {}    -- 1.8.2 (13): el mismo golpe del mismo nombre, en un renglón
	for _, x in ipairs(lista) do
		if type(x) == "table" then
			local v = numero(x.totalAmount)
			if M.Secreto(x.totalAmount) then oculto = true end
			if x.isDeadly ~= nil or x.overkillAmount ~= nil then traeMortal = true end
			if v and v > 0 then
				local id = numero(x.spellID)
				local quien = texto(x.creatureName)
				if not quien and not jugador then jugador = claseJugador(x.combatSpellDetails) end
				if quien then
					local t = porNombre[quien] or {}
					porNombre[quien] = t
					t[id or 0] = (t[id or 0] or 0) + 1
				end
				local nombre = nombreGolpe(id, quien)
				local clave = nombre .. "\001" .. (quien or "")
				local g = juntos[clave]
				if g then
					g.valor, g.veces = g.valor + v, g.veces + 1
				else
					g = { id = id, quien = quien, valor = v, nombre = nombre, veces = 1 }
					juntos[clave] = g
					todos[#todos + 1] = g
				end
				total = total + v
				if M.Legible(x.isAvoidable) == true then evitable = evitable + v g.evitable = true end
				-- El golpe final: el que el juego marca como mortal, o el que pasó de largo tu vida.
				local mortal = M.Legible(x.isDeadly) == true or (numero(x.overkillAmount) or 0) > 0
				if mortal and (not final or v > final.valor) then 
					final = { nombre = g.nombre, quien = g.quien, valor = v, clase = not quien and claseJugador(x.combatSpellDetails) or nil }
				end
			end
		end
	end
	if #todos == 0 then return nil, oculto and "secreto" or nil end
	-- 1.8.2 (13): cuántos te pegaron: por cada nombre, las veces que se repite su mismo golpe.
	local cuantos = 0
	for _, t in pairs(porNombre) do
		local m = 0
		for _, n in pairs(t) do if n > m then m = n end end
		cuantos = cuantos + m
	end
	-- 1.4.3 (5): el medidor no trae isDeadly ni overkillAmount: del registro de tu muerte.
	local aprox
	if not final and not traeMortal then
		final = Ca.UltimoGolpe(fn, guid)
		aprox = final and final.aprox or nil
	end
	-- (1.9.1: sabiendo cuál golpe te tumbó, la causa es quien lo dio, no el jugador que te pegó antes)
	if final and not aprox then jugador = final.clase end
	table.sort(todos, function(a, b) return a.valor > b.valor end)
	local golpes = {}
	for i = 1, min(Ca.TOPE, #todos) do
		local g = todos[i]
		golpes[i] = { nombre = g.nombre, quien = g.quien, valor = g.valor, evitable = g.evitable, veces = g.veces > 1 and g.veces or nil }
	end
	return { total = total, evitable = evitable, golpes = golpes, jugador = jugador, cuantos = cuantos > 0 and cuantos or nil,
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
					return { nombre = nombreGolpe(id, quien), quien = quien, valor = numero(x.totalAmount) or 0,
						clase = not quien and claseJugador(x.combatSpellDetails) or nil }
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

-- 1.8.2 (13): un consejo concreto, de lo que pasó: lo evitable, cuántos eran, lo que llevabas para curarte
-- (c.curar, contado al caer) o el golpe final. -> consejo, corto
local function pct(c)
	local total, ev = tonumber(c.total) or 0, tonumber(c.evitable) or 0
	if total <= 0 or ev <= 0 then return 0 end
	return floor(ev * 100 / total + 0.5)
end
local function colaEvitable(p)
	return format(L["El %d %% de ese daño se podía evitar: muévete de lo que hay en el suelo y de lo que el jefe avisa."], p),
		format(L["Se podía evitar el %d %%."], p)
end
function Ca.Consejo(c)
	if type(c) ~= "table" then return nil end
	if c.jugador then
		return L["Te tumbó otro jugador: si te espera junto a tu cuerpo, revive lejos o ve con el ángel."], L["Fue otro jugador: revive lejos."]
	end
	local p = pct(c)
	if p >= 20 then return colaEvitable(p) end
	local n = max(tonumber(c.cuantos) or 0, tonumber(c.iban) or 0) -- (1.9.7: o los que iban por ti: Quienes.lua)
	if n >= 3 then
		return L["Jala de uno en uno: tira de lejos al primero y retrocede para que no lleguen juntos."], L["Jala de uno en uno."]
	end
	if n == 2 then
		return L["Eran dos: jala a uno solo o acaba primero con el que tenga menos vida."], L["Jala a uno solo."]
	end
	local cur = tonumber(c.curar)
	if cur and cur < 2 then
		return format(L["Llevabas %d pociones o vendas: con dos a la mano aguantas la siguiente."], cur), L["Lleva dos pociones o vendas."]
	end
	if p >= 1 then return colaEvitable(p) end
	local f = c.final
	if type(f) == "table" and f.quien and f.nombre and not f.aprox and f.nombre ~= L["Golpes cuerpo a cuerpo"] then
		local nombre, quien = corto(f.nombre, Ca.LETRAS_GOLPE), corto(f.quien, Ca.LETRAS_QUIEN)
		return format(L["Si %s lanza %s otra vez, córtalo o apártate."], quien, nombre), L["Córtalo o apártate."]
	end
	if c.quien and c.lanza then -- 1.9.7 (1): sin golpe final, lo que se le vio lanzar
		return format(L["Si %s lanza %s otra vez, córtalo o apártate."], corto(c.quien, Ca.LETRAS_QUIEN), corto(c.lanza, Ca.LETRAS_GOLPE)), L["Córtalo o apártate."]
	end
	return L["Empieza cada pelea con la vida llena: come o descansa entre una y otra."], L["Empieza con la vida llena."]
end

-- 1.9.7 (1): quién fue, de la lista de la pelea (Quienes.lua), cuando el medidor no trae el nombre. Uno solo: él. Varios
-- distintos: «uno de estos» (la lista dice quién iba por ti, no quién dio el golpe). Lo que mata sin nombre (una caída, lava)
-- no se le achaca a nadie: solo quiénes iban por ti. -> texto | nil
function Ca.TextoQuienes(c)
	if c.jugador or type(c.posibles) ~= "table" or (type(c.final) == "table" and c.final.quien) then return nil end
	local nombres, distintos = M.Quienes.Nombres(c.posibles, Ca.LETRAS_QUIEN)
	if not nombres then return nil end
	if c.neutro then return format(L["Iban por ti: %s."], nombres) end
	if c.quien and distintos == 1 then return format(#c.posibles == 1 and L["Te tumbó %s."] or L["Te tumbó uno de estos: %s."], nombres) end
	if c.quien then return format(L["Te tumbó %s."], c.nivel and format(L["%s (nivel %s)"], corto(c.quien, Ca.LETRAS_QUIEN), c.nivel) or corto(c.quien, Ca.LETRAS_QUIEN)) end
	return format(L["Te tumbó uno de estos: %s."], nombres)
end

-- Lo de la lista, a lo leído del medidor (o solo, si el medidor no dijo nada).
local foto -- la de la caída de ahora
local function conQuienes(c)
	local f = foto
	if not f then return c end
	if not c then
		if f.iban == 0 and not f.jugador then return nil end
		c = { total = 0, evitable = 0, golpes = {}, deLista = true }
	end
	-- (solo otro jugador te apuntaba y nadie más iba por ti: fue él, su clase)
	if f.iban == 0 then
		if not c.jugador and c.deLista then c.jugador = f.jugador end
		return c
	end
	if c.jugador then return c end
	c.iban, c.posibles = f.iban, f.lista
	local fin = type(c.final) == "table" and c.final or nil
	local ent = L["El entorno (una caída, lava o el agua)"]
	local quien = fin and fin.quien
	if not quien then
		local _, distintos = M.Quienes.Nombres(f.lista)
		-- (murió por algo sin nombre, o también te apuntaba otro jugador: no se sabe)
		if (fin and fin.nombre == ent) or f.jugador then c.neutro = true
		elseif distintos == 1 then quien = f.lista[1].n
		else quien = M.Quienes.DelRegistro(f.lista) end
	end
	if quien then
		-- (con un golpe final a medias, «lo que más te pegó», no se sabe quién fue: no se le anota)
		c.quien, c.seguro = quien, not (fin and fin.quien and fin.aprox) or nil
		c.nivel, c.lanza = M.Quienes.NivelDe(f.lista, quien)
	end
	return c
end

-- vivo (1.8.2, 13): { cuerpo = "Corre a tu cuerpo: …" } solo en la tarjeta de la caída de ahora.
function Ca.Texto(c, vivo)
	if type(c) ~= "table" then return nil end
	local cabeza
	local f = c.final
	if type(f) == "table" and f.nombre then
		local nombre, quien = corto(f.nombre, Ca.LETRAS_GOLPE), corto(f.quien, Ca.LETRAS_QUIEN)
		if quien and c.nivel then quien = format(L["%s (nivel %s)"], quien, c.nivel) end -- 1.9.7 (1)
		if f.aprox then
			cabeza = quien and format(L["Lo que más te pegó al caer: %s, de %s."], nombre, quien) or format(L["Lo que más te pegó al caer: %s."], nombre)
		else
			cabeza = quien and format(L["El golpe final: %s, de %s."], nombre, quien) or format(L["El golpe final: %s."], nombre)
		end
	end
	-- 1.9.7 (1): si el medidor no dijo de quién fue, quién era (o quiénes) de los que iban por ti.
	local quienes = Ca.TextoQuienes(c)
	local golpes = {}
	for _, g in ipairs(c.golpes or {}) do
		local nombre, quien = corto(g.nombre, Ca.LETRAS_GOLPE), corto(g.quien, Ca.LETRAS_QUIEN)
		-- Quien ya se nombró en el golpe final no se repite.
		if quien and type(f) == "table" and g.quien == f.quien then quien = nil end
		local valor = num(g.valor)
		if (tonumber(g.veces) or 1) > 1 then valor = format("%s (\195\151%d)", valor, g.veces) end
		golpes[#golpes + 1] = format("\194\183 %s: %s", quien and format(L["%s (de %s)"], nombre, quien) or nombre, valor)
	end
	-- 1.8.2 (13): cuántos eran, el consejo y lo de tu cuerpo (en vez de solo lo evitable).
	local cuantos = (tonumber(c.cuantos) or 0) >= 2 and format(L["Te pegaron %d en esa pelea."], c.cuantos)
		or (tonumber(c.iban) or 0) >= 2 and not c.neutro and format(L["Iban %d por ti."], c.iban) or nil
	local cola, colaCorta = Ca.Consejo(c)
	-- 2.0.0: en tu primera caída, qué pasa ahora (Alfa_Nucleo/Lecciones.lua) en vez del consejo
	if type(vivo) == "table" and vivo.leccion then cola, colaCorta = vivo.leccion, vivo.leccion end
	local extra = type(vivo) == "table" and type(vivo.cuerpo) == "string" and vivo.cuerpo or nil
	if not cabeza and quienes then cabeza, quienes = quienes, nil end
	if not cabeza and #golpes == 0 and not c.jugador then return nil end
	local function unir(n, final)
		local t = {}
		if cabeza then t[1] = cabeza end
		if quienes then t[#t + 1] = quienes end
		if cuantos then t[#t + 1] = cuantos end
		for i = 1, n do t[#t + 1] = golpes[i] end
		if final then t[#t + 1] = final end
		if extra then t[#t + 1] = extra end
		return table.concat(t, "\n")
	end
	-- Lo que quepa: todo; con menos golpes (sin ninguno si ya se dijo el golpe final); con el consejo corto.
	-- (1.8.2: el consejo pesa más que la lista de golpes)
	local menos = cabeza and 0 or 1
	local texto, n
	for _, final in ipairs({ cola, colaCorta }) do
		n = #golpes
		while true do
			texto = unir(n, final)
			if renglones(texto) <= Ca.RENGLONES then return texto end
			if n <= menos then break end
			n = n - 1
		end
	end
	-- (sin que quepa ni así: fuera el número de enemigos, que el consejo ya lo dice)
	if renglones(texto) > Ca.RENGLONES and cuantos then
		cuantos = nil
		texto = unir(n, colaCorta)
	end
	if quienes and renglones(texto) > Ca.RENGLONES then
		quienes = nil
		texto = unir(n, colaCorta)
	end
	return texto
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

---------------------------------------------------------------------------
-- 1.8.2 (13): la tarjeta de la caída de ahora
---------------------------------------------------------------------------
local function siJuego(n)
	local f = rawget(_G, n)
	if type(f) ~= "function" then return false end
	return M.Legible(M.Llamar(f, "player")) == true
end
local function muerto() return siJuego("UnitIsDead") and not siJuego("UnitIsGhost") end
local function espiritu() return siJuego("UnitIsGhost") end
Ca.Muerto, Ca.Espiritu = muerto, espiritu

-- La caída de ahora: { t, choice } desde que caíste hasta que revives (la leen Lya y Fantasma).
local tarjeta
local function comodidades()
	local C = rawget(_G, "AlfaComodidades")
	return type(C) == "table" and C or nil
end

-- «Vuelve a tu cuerpo»: tú lo pides, así que se libera tu espíritu (RepopMe; no es protegida) y la
-- flecha va a tu cuerpo (Fantasma.lua la sostiene, aunque el ángel saliera mejor).
function Ca.Volver()
	local C = comodidades()
	if C and type(C.AlCuerpo) == "function" then pcall(C.AlCuerpo) end
	if muerto() then
		local f = rawget(_G, "RepopMe")
		if type(f) == "function" then N.Intentar("combate.volver", f) end
	end
end

-- pedido: lo pediste tú (sale ya, sin esperar su turno).
function Ca.Ver(pedido)
	local u = Ca.Ultima()
	if not u then
		if pedido then N.Imprimir(L["Todavía no has caído en una pelea: aquí saldrá lo que te tumbó."]) end
		return false
	end
	-- 1.8.2 (13): la de ahora (sigues muerto o eres espíritu) dice qué conviene y trae el botón.
	local vivo, ahora
	if not pedido and (muerto() or espiritu()) then
		ahora = true
		local C = comodidades()
		if C and type(C.CuerpoOAngel) == "function" then
			local ok, r = pcall(C.CuerpoOAngel)
			if ok and type(r) == "table" and type(r.nota) == "string" then vivo = { cuerpo = r.nota, choice = r.choice, dentro = r.dentro } end
		end
	end
	if vivo and Ca.Texto(u, vivo) and N.Leccion and N.Leccion("caida") then
		-- (lo que enseña tiene que ser lo mismo que conviene: hasta el nivel 10 no hay mareo y conviene el ángel; adentro de
		-- una mazmorra tu cuerpo queda adentro)
		vivo.leccion = vivo.choice == "healer" and L["Caer no te quita experiencia ni objetos: libera tu espíritu y habla con el ángel para revivir."]
			or vivo.dentro and L["Caer no te quita experiencia ni objetos: vuelve a entrar y revives."]
			or L["Caer no te quita experiencia ni objetos: sigue la flecha a tu cuerpo y revives ahí."]
	end
	local t = Ca.Texto(u, vivo)
	if not t then return false end
	local acciones = {}
	if vivo then
		acciones[1] = { texto = vivo.choice == "healer" and L["Ve con el ángel"] or L["Vuelve a tu cuerpo"], alClic = function()
			if vivo.choice == "healer" then
				local f = rawget(_G, "RepopMe")
				if muerto() and type(f) == "function" then N.Intentar("combate.volver", f) end
				return
			end
			Ca.Volver()
		end }
	end
	-- 1.9.1 (4): a la tercera caída en la misma zona, la salida va en esta misma tarjeta (ningún aviso más).
	local racha = ahora and Ca.Racha() or nil
	if racha then t = t .. "\n" .. Ca.TextoRacha(racha) end
	-- 1.9.7 (8): si te tumbó otro jugador, la salida va desde la primera: puede seguir ahí.
	local salida = racha or (ahora and u.jugador and not Ca.Dentro())
	if salida then acciones[#acciones + 1] = Ca.BotonOtraZona() end
	-- 1.4.3 (UX-B24): «Ver en Combate» abre la página con tu caída (si no estás peleando).
	if not salida then acciones[#acciones + 1] = { texto = L["Ver en Combate"], alClic = function()
		-- 1.4.8 (U26): en combate queda en espera y se abre al terminar.
		if InCombatLockdown and InCombatLockdown() then
			N.FueraDeCombate("combate.verCaida", function() N.Abrir(M.ID) end)
			N.Imprimir(L["Lo abro en cuanto termine la pelea."])
			return
		end
		N.Abrir(M.ID)
	end } end
	local tope
	if vivo and vivo.leccion then tope = false end -- (2.0.0: es una vez: sale aunque estés en Tranquilo)
	K.Aviso({ id = "combate.caida", titulo = L["Lo que te tumbó"], texto = t, tope = tope, icono = "ic-alerta", tono = "aviso", sirve = 600,
		duracion = ahora and 30 or 16, pedido = pedido and true or nil, prioridad = 3, agrupar = false,
		donde = L["Combate > Tu última caída"], acciones = acciones })
	if ahora then tarjeta = { t = time and time() or 0, choice = vivo and vivo.choice or nil } end
	return true
end

---------------------------------------------------------------------------
-- 1.8.2 (13): por qué caes (cada caída, 7 días)
---------------------------------------------------------------------------
Ca.TOPE_HISTORIA = 100
Ca.DIAS_HISTORIA = 7
local function historia()
	local d = N.DatosPersonaje(M.ID)
	if type(d.caidas) ~= "table" or type(d.caidas.l) ~= "table" then d.caidas = { l = {} } end
	return d.caidas
end
function Ca.Historia() return historia().l end
-- ¿La última caída fue dentro de una mazmorra o banda?
function Ca.Dentro() local h = historia().l return type(h[#h]) == "table" and h[#h].dentro ~= nil end

local function dondeEstas()
	local zona = texto(GetRealZoneText and GetRealZoneText())
	local mapa
	local Mp = rawget(_G, "C_Map")
	if type(Mp) == "table" and Mp.GetBestMapForUnit then mapa = numero(M.Llamar(Mp.GetBestMapForUnit, "player")) end
	local dentro, mazmorra
	local f = rawget(_G, "IsInInstance")
	if type(f) == "function" then
		local si, tipo = f()
		si, tipo = M.Legible(si), M.Legible(tipo)
		if si and (tipo == "party" or tipo == "raid") then dentro = tipo end
	end
	if dentro then
		local g = rawget(_G, "GetInstanceInfo")
		mazmorra = type(g) == "function" and texto((g())) or nil
	end
	return zona, mapa, dentro, mazmorra
end

-- Al caer: dónde (aún sin saber qué te tumbó: eso llega al leer el medidor).
function Ca.Anotar()
	local h = historia()
	local ahora = time and time() or 0
	local zona, mapa, dentro, mazmorra = dondeEstas()
	h.l[#h.l + 1] = { t = ahora, zona = zona, mapa = mapa, dentro = dentro, mazmorra = mazmorra }
	-- (lo de hace más de 7 días y lo que pase del tope, fuera)
	local lim, j = ahora - Ca.DIAS_HISTORIA * 86400, 0
	for i = 1, #h.l do
		local x = h.l[i]
		if type(x) == "table" and (tonumber(x.t) or 0) >= lim then j = j + 1 h.l[j] = x end
	end
	for i = #h.l, j + 1, -1 do h.l[i] = nil end
	while #h.l > Ca.TOPE_HISTORIA do table.remove(h.l, 1) end
end

-- 1.9.1 (4): las caídas de las últimas dos horas en la zona donde estás (fuera de mazmorras).
Ca.RACHA, Ca.RACHA_SEG = 3, 7200
function Ca.Racha()
	local h = historia().l
	local u = h[#h]
	if type(u) ~= "table" or u.dentro or not u.mapa then return nil end
	local n, perdido, hoy = 0, 0, time and time() or 0
	for _, x in ipairs(h) do
		if x.mapa == u.mapa and not x.dentro and hoy - (tonumber(x.t) or 0) <= Ca.RACHA_SEG then
			n, perdido = n + 1, perdido + (tonumber(x.perdido) or 0)
		end
	end
	if n < Ca.RACHA then return nil end
	return { n = n, perdido = perdido }
end
function Ca.TextoRacha(r)
	local min1 = floor((r.perdido or 0) / 60 + 0.5)
	if min1 >= 1 then return format(L["Van %d caídas aquí y %d min en volver."], r.n, min1) end
	return format(L["Van %d caídas en esta zona."], r.n)
end
-- 1.9.4 (6): «Otra zona» arma la tanda tranquila, fuera de esta (AlfaRuta.OtraZona); si no se puede, la guía de tu nivel.
function Ca.BotonOtraZona()
	return { texto = L["Otra zona"], alClic = function()
		N.FueraDeCombate("combate.otraZona", function()
			local R = rawget(_G, "AlfaRuta")
			local h = historia().l
			local u = h[#h]
			if type(R) == "table" and type(R.OtraZona) == "function" then
				local ok, si = N.Intentar("combate.otraZona", R.OtraZona, type(u) == "table" and u.mapa or nil)
				if ok and si then return end
			end
			if type(N.SalidaPeligro) == "function" then N.SalidaPeligro() end
		end)
	end }
end
-- 1.9.1 (7): lo que tardaste en volver (de caer a estar vivo otra vez), en esa caída. Más de media hora no es volver: no cuenta.
Ca.VOLVER_MAX = 1800
function Ca.AlRevivir()
	local h = historia().l
	local x = h[#h]
	if type(x) ~= "table" or x.perdido then return end
	local s = (time and time() or 0) - (tonumber(x.t) or 0)
	if s >= 0 and s <= Ca.VOLVER_MAX then x.perdido = s end
end

-- Lo leído del medidor, a la caída de hace un momento.
local function completar(c)
	local h = historia().l
	local x = h[#h]
	local ahora = time and time() or 0
	if type(x) ~= "table" or ahora - (tonumber(x.t) or 0) > 180 then return end
	local gf = AlfaCombate and AlfaCombate.GolpeFinal
	x.final = gf and type(c.final) == "table" and gf({ final = c.final }) or nil
	x.jugador = c.jugador
	if c.jugador then -- (1.9.4, 6: ni la misión ni el lugar tuvieron la culpa)
		for _, t in ipairs({ "AlfaRuta", "AlfaMundo" }) do
			local api = rawget(_G, t)
			if type(api) == "table" and type(api.CaidaDeJugador) == "function" then N.Intentar("combate.jugador", api.CaidaDeJugador) end
		end
	end
	-- 1.9.1 (1): sin golpe final, el que más te pegó (el juego los dio y se perdían: 0 de 5 caídas con su causa).
	local g = c.golpes and c.golpes[1]
	if not x.final and type(g) == "table" and g.nombre then
		x.final, x.aprox = gf and gf({ final = g }) or g.nombre, true
	end
	if not x.final and gf then x.final = gf(c) end -- (1.9.7: ni un golpe leído: quién fue, de la lista)
	if not c.deLista then x.sin = nil end
	x.cuantos = c.cuantos
	-- 1.9.7 (1): quién, su nivel y cuántos iban por ti; y al que ya se sabe que fue, «Cuidado con este» (PuedoCon.lua).
	x.iban, x.nivel = c.iban, c.nivel
	if c.quien and c.seguro then
		x.quien = c.quien
		if not x.dentro then M.Quienes.Tumbo(c.quien, c.nivel, c.lanza, c.iban) end
	end
	local p = pct(c)
	x.ev = p > 0 and p or nil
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
	-- 1.9.7 (1): si a la segunda el medidor sigue sin decir nada (o no hay medidor), con la lista de la pelea basta.
	if c or intentos >= 1 or not (M.Medidor and M.Medidor.Existe() and M.Medidor.Disponible()) then
		if c or porque ~= "combate" then c = conQuienes(c) end
	end
	if not c then
		-- 1.9.1 (1): vacío también se reintenta (el medidor cierra la pelea un momento después); si no hay modo, queda por qué.
		if intentos < Ca.INTENTOS then
			intentos = intentos + 1
			N.Una("combate.caida", Ca.ESPERA, function() N.FueraDeCombate("combate.caida", revisar) end)
		else
			local h = historia().l
			local x = h[#h]
			if type(x) == "table" and not x.final then x.sin = porque or "vacio" end
			local r = M.Opt("caida") and (muerto() or espiritu()) and Ca.Racha()
			if r then
				K.Aviso({ id = "combate.caida", titulo = L["Lo que te tumbó"], texto = Ca.TextoRacha(r), icono = "ic-alerta", tono = "aviso",
					sirve = 600, duracion = 30, prioridad = 3, agrupar = false, acciones = { Ca.BotonOtraZona() } })
			end
		end
		return false
	end
	intentos = 0
	local z = GetRealZoneText and GetRealZoneText()
	c.zona = texto(z)
	c.cuando = time and time() or nil
	-- 1.8.2 (13): lo que llevabas para curarte (Alfa_Inicio/Comida.lua), para el consejo.
	local In = rawget(_G, "AlfaInicio")
	if type(In) == "table" and type(In.Comida) == "function" then
		local ok, _, _, cur = pcall(In.Comida)
		if ok and type(cur) == "number" then c.curar = cur end
	end
	N.DatosPersonaje(M.ID).ultimaCaida = c
	completar(c)
	if c.deLista then local h = historia().l if h[#h] then h[#h].sin = porque or "vacio" end end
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
		if type(f) ~= "table" or not f.nombre then return type(c) == "table" and c.quien and corto(c.quien, Ca.LETRAS_QUIEN) or nil end -- (1.9.7: de la lista)
		local nombre, quien = corto(f.nombre, Ca.LETRAS_GOLPE), corto(f.quien, Ca.LETRAS_QUIEN)
		return quien and format(L["%s, de %s"], nombre, quien) or nombre
	end
	AlfaCombate.VerCaida = function(pedido) return Ca.Ver(pedido) end
	-- 1.8.2 (13): la tarjeta de la caída de ahora ya salió -> { t, choice } | nil (Lya y Fantasma callan lo que dijo).
	AlfaCombate.TarjetaCaida = function() return tarjeta end
	-- 1.8.2 (13): ¿va a salir la tarjeta al caer? (el ajuste y el medidor del juego; si luego no se deja leer, no sale)
	AlfaCombate.TarjetaAlCaer = function()
		local D = M.Medidor
		return M.Opt("caida") and (D and D.Existe() and D.Disponible() or M.Quienes.Hay()) and true or false
	end
	AlfaCombate.HistoriaCaidas = function() return Ca.Historia() end
	-- 1.7.9 (74): ¿hay una caída de hace poco que enseñar? (el consuelo de Lya ofrece «¿Qué me tumbó?»)
	-- Solo si fue en los últimos `segundos` (Ca.RECIENTE = 10 min, la ventana del consuelo): la de
	-- ayer no es «lo que te tumbó» hoy si ahora caíste de una altura o ahogado (eso no guarda caída).
	AlfaCombate.HayCaida = function(segundos) return Ca.Reciente(segundos) end
end

function Ca.AlCaer()
	intentos = 0
	tarjeta = nil
	local ok, f = N.Intentar("combate.quienes", M.Quienes.Foto) -- (1.9.7: antes de que se borren las placas)
	foto = ok and f or nil
	N.Intentar("combate.caida", Ca.Anotar)
	N.Una("combate.caida", 1.5, function() N.FueraDeCombate("combate.caida", revisar) end)
end

N.Evento("PLAYER_DEAD", function() K.Llamar(Ca.AlCaer) end)
-- 1.8.2 (13): vivo otra vez, la tarjeta de esa caída ya no cuenta.
N.Evento("PLAYER_UNGHOST", function() tarjeta = nil K.Llamar(Ca.AlRevivir) end)
N.Evento("PLAYER_ALIVE", function() if not (muerto() or espiritu()) then tarjeta = nil K.Llamar(Ca.AlRevivir) end end)

N.AlConectar(function()
	M.Ensenar({ id = "combate.caida", icono = "ic-alerta",
		pregunta = L["¿Qué me tumbó?"],
		respuesta = L["Cuando caes, Alfa te dice el golpe final, lo que más daño te hizo y cuánto se podía evitar. Lo ves otra vez en Combate, en el menú del medidor o con /alfa combate caida."] })
end)
