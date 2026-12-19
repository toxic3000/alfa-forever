-- Alfa - Mazmorras: lo que cae en tus bandas, por jefe (1.7.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Los datos de Alfa no traen lo que sueltan los jefes de Forever, y casi nunca abres tú el cuerpo en una banda.
-- Aquí se anota por ENCUENTRO lo que el juego ya te enseña a ti:
--   1. su historial de tiradas (LOOT_HISTORY_UPDATE_DROP y C_LootHistory)   2. ENCOUNTER_LOOT_RECEIVED
--   3. el cuerpo del jefe que abres (DelCuerpo, desde D.ContarBotin)
--   4. el chat («X recibe botín»), en banda y de raro para arriba: «sin saber de qué jefe», hasta que otra fuente lo
--      diga. Lo que los datos ya saben quién suelta ahí no se apunta (o se quita al tener los datos a la mano)
-- Solo bandas, y las instancias que los datos no traen: las mazmorras de siempre ya vienen en Alfa.
-- Solo números: N.Datos("mazmorras").porEncuentro[encuentro] =
--   { m = mapa, b = 1 si es banda, k = veces que lo venciste, u = hora de la última, [objeto] = { n = en cuántas cayó, u, q } }
-- (encuentro = -mapa: lo que cayó ahí sin saber de quién). Nunca quién tiró ni quién ganó. Un objeto cuenta una vez
-- por derrota, aunque lo digan varias fuentes o recargues; lo de una derrota que no viste se anota con n = 0.
-- En combate solo se apunta el número; se lee un segundo después, fuera de combate. Nada secreto se usa.
--   Be.Cayo(enc, objeto, calidad, hora) -> true si era nuevo (única puerta)
--   Emite ALFA_BOTIN_JEFE: mapa, enc, objeto (nil: venciste al jefe otra vez, cambian las cuentas de todo lo suyo)
--   Be.Visto(mapa, enc) -> { k, objetos = { { id, n, q } } } | nil    Be.QuienLoSolto(objeto) -> { mapa, enc, n, k, q } | nil
--   Be.Jefes(mapa) -> { { encuentro, npc, nombre, n } }, sinSaber     Be.Bandas() -> { [mapa] = es banda }

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, pairs, ipairs, tonumber, rawget = type, pairs, ipairs, tonumber, rawget
local abs, format, sort = math.abs, string.format, table.sort

local Be = {}
M.BotinEnc = Be
Be.MAX_ENC, Be.MAX_OBJ = 120, 60 -- (los 59 jefes de las bandas de siempre, los de Forever y aire)
local REPETIDA = 60    -- s: ENCOUNTER_END y BOSS_KILL del mismo jefe son una derrota
local DE_ESTA = 1800   -- s: lo que sale hasta media hora después de vencerlo es de esa derrota

local function numero(v)
	v = N.LeerNumero(v)
	return v and v > 0 and v < 2 ^ 31 and v or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function guardado()
	local d = N.Datos(D.ID)
	if type(d.porEncuentro) ~= "table" then d.porEncuentro = {} end
	return d.porEncuentro
end

-- (el juego de Forever da otro número a algunos encuentros clásicos: se guarda el de los datos de Alfa)
local function canon(enc) return enc > 0 and D.EncuentroDelJuego(enc) or enc end

local function aqui()
	local C = N.Cliente
	if not (C and D.Llamar(C.EnInstancia)) then return nil end
	return numero(D.Llamar(C.MapaInstancia))
end

local function listos()
	local AD = rawget(_G, "AlfaDatos")
	return AD and AD.Listo and AD.Listo() and AD or nil
end
local function tipoAqui()
	local ok, tipo = D.Llamar(rawget(_G, "IsInInstance"))
	if N.Secreto(ok) or N.Secreto(tipo) then return nil end
	return tipo
end

-- De qué instancia es un encuentro, si de verdad se sabe (lo anotado, los datos, la lista de Forever). Nunca «donde
-- estás»: el historial del juego recuerda los jefes de la banda anterior.
local function mapaDe(enc)
	if enc < 0 then return -enc end
	local r = guardado()[canon(enc)]
	if type(r) == "table" then return r.m end
	local AD = listos()
	local m = AD and numero(D.Llamar(AD.MazmorraDeEncuentro, enc))
	if m then return m end
	for mapa, b in pairs(D.BANDA_FOREVER) do
		for _, e in ipairs(b.encuentros or {}) do if e == enc then return mapa end end
	end
	return nil
end

local CLASICA = { [249] = true, [309] = true, [409] = true, [469] = true, [509] = true, [531] = true, [533] = true }
local function esBanda(mapa)
	if CLASICA[mapa] or D.BANDA_FOREVER[mapa] then return true end
	return not D.CLAVES[mapa] and mapa == aqui() and tipoAqui() == "raid"
end
-- Las mazmorras de siempre no se anotan: lo suyo viene en los datos, y llenarían el lugar de las bandas.
local function seAnota(mapa) return D.FOREVER[mapa] or not D.CLAVES[mapa] or esBanda(mapa) end

-- Lleno: cede su lugar la mazmorra que hace más que no ves. Una banda nunca se borra.
local function hacerLugar(t)
	local n, vieja = 0, nil
	for enc, r in pairs(t) do
		n = n + 1
		if type(r) == "table" and r.b ~= 1 and (not vieja or (r.u or 0) < (t[vieja].u or 0)) then vieja = enc end
	end
	if n < Be.MAX_ENC then return true end
	if not vieja then return false end
	t[vieja], Be.indice = nil, nil
	return true
end

-- (mapa: donde estás; lo que se sabe del encuentro manda)
local function registro(enc, mapa)
	local t = guardado()
	local r = t[enc]
	if type(r) == "table" then return r end
	mapa = mapaDe(enc) or mapa or aqui()
	if not mapa or not seAnota(mapa) or not hacerLugar(t) then return nil end
	r = { m = mapa, b = esBanda(mapa) and 1 or nil, k = 0, u = 0 }
	t[enc] = r
	return r
end

-- Lo que se guardó con el número del juego antes de tener los datos a la mano pasa al de siempre.
local acomodado
local function acomodar()
	if acomodado or enCombate() or not listos() then return end
	acomodado = true
	local t, mover = guardado(), {}
	for enc in pairs(t) do
		if type(enc) == "number" and canon(enc) ~= enc then mover[#mover + 1] = enc end
	end
	for _, enc in ipairs(mover) do
		local a, c = t[enc], canon(enc)
		local b = t[c]
		t[enc], Be.indice = nil, nil
		if type(b) ~= "table" then
			t[c] = a
		elseif type(a) == "table" then
			-- (con los dos números, la misma derrota es una)
			local misma = (a.k or 0) > 0 and (b.k or 0) > 0 and abs((a.u or 0) - (b.u or 0)) < REPETIDA
			b.k, b.u = (b.k or 0) + (a.k or 0) - (misma and 1 or 0), math.max(b.u or 0, a.u or 0)
			for id, o in pairs(a) do
				if type(id) == "number" then
					local x = b[id]
					if x then
						x.n, x.u = math.min(x.n + o.n - ((misma and x.n > 0 and o.n > 0) and 1 or 0), b.k), math.max(x.u, o.u)
					else
						b[id] = o
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- La única puerta
---------------------------------------------------------------------------
function Be.Cayo(enc, objeto, calidad, hora, mapa)
	enc, objeto, calidad = N.LeerNumero(enc), numero(objeto), N.LeerNumero(calidad)
	if not (enc and enc ~= 0 and objeto) or (calidad and calidad < 2) then return false end
	enc = canon(enc)
	local r = registro(enc, mapa)
	if not r then return false end
	-- ¿de la última derrota que viste, o de una de antes de que llegaras?
	hora = hora or D.Ahora()
	local vista = (r.k or 0) > 0 and hora >= r.u - REPETIDA and hora <= r.u + DE_ESTA
	local o = r[objeto]
	local nuevo = type(o) ~= "table"
	if nuevo then
		local n = 0
		for id in pairs(r) do if type(id) == "number" then n = n + 1 end end
		if n >= Be.MAX_OBJ then return false end
		o = { n = 0, u = 0 }
		r[objeto] = o
	end
	o.q = calidad or o.q
	local conto = vista and o.u ~= r.u
	if conto then o.n, o.u = o.n + 1, r.u end
	if enc > 0 then
		local s = guardado()[-r.m]
		if type(s) == "table" and s[objeto] then
			s[objeto] = nil
			local queda
			for id in pairs(s) do if type(id) == "number" then queda = true end end
			if not queda then guardado()[-r.m] = nil end
		end
	end
	if nuevo or conto then
		Be.indice = nil
		N.Emitir("ALFA_BOTIN_JEFE", r.m, enc, objeto)
	end
	return nuevo
end

-- Una derrota (con la hora en que cayó).
local function vencido(enc, hora, mapa)
	enc = canon(enc)
	local r = registro(enc, mapa)
	if not r or ((r.k or 0) > 0 and abs(hora - r.u) < REPETIDA) then return end
	r.k, r.u = (r.k or 0) + 1, hora
	-- («visto en 1 de 2 veces» pasa a «1 de 3» en todo lo suyo)
	Be.indice = nil
	N.Emitir("ALFA_BOTIN_JEFE", r.m, enc)
end

-- Los jefes que no dejan cuerpo: encuentro -> su cofre (los dos, de las mismas bases que el resto).
Be.COFRE = { [671] = 179703, [692] = 181366 } -- Mayordomo Executus; Los Cuatro Jinetes

-- ¿Los datos ya dicen quién lo suelta ahí (un jefe, su cofre o un enemigo de esa banda)? Nunca los carga.
local function explicado(mapa, objeto)
	local AD = listos()
	if not (AD and AD.ObjetosListos and AD.ObjetosListos()) then return false end
	local f = D.Llamar(AD.FuentesDe, objeto)
	if type(f) ~= "table" then return false end
	for _, o in ipairs(f.obj or {}) do
		for enc, cofre in pairs(Be.COFRE) do if cofre == o.id and mapaDe(enc) == mapa then return true end end
	end
	local jefes = {}
	for _, j in ipairs(D.Llamar(AD.JefesMazmorra, mapa) or {}) do if j.npc then jefes[j.npc] = true end end
	for _, p in ipairs(f.pnj or {}) do
		if jefes[p.id] then return true end
		local l = D.Llamar(AD.Mundo, p.id)
		if type(l) == "table" and l[1] and l[1].c == mapa then return true end
	end
	return false
end

-- Lo apuntado sin jefe cuando los datos de objetos aún no estaban: con ellos a la mano, lo ya explicado se va.
local depurado = {}
local function depurar(mapa)
	local t = guardado()
	local s = t[-mapa]
	local AD = listos()
	if type(s) ~= "table" or depurado[mapa] or enCombate() or not (AD and AD.ObjetosListos and AD.ObjetosListos()) then return end
	depurado[mapa] = true
	local fuera, queda = {}, false
	for id in pairs(s) do
		if type(id) == "number" then
			if explicado(mapa, id) then fuera[#fuera + 1] = id else queda = true end
		end
	end
	for _, id in ipairs(fuera) do s[id] = nil end
	if not queda then t[-mapa] = nil end
	if #fuera > 0 then Be.indice = nil end
end

---------------------------------------------------------------------------
-- Lo que se lee
---------------------------------------------------------------------------
function Be.Visto(mapa, enc)
	enc = tonumber(enc)
	if not enc then return nil end
	acomodar()
	if enc < 0 then depurar(-enc) end
	local r = guardado()[enc]
	if type(r) ~= "table" or (mapa and r.m ~= tonumber(mapa)) then return nil end
	local out = {}
	for id, o in pairs(r) do
		if type(id) == "number" and type(o) == "table" then out[#out + 1] = { id = id, n = tonumber(o.n) or 0, q = o.q, u = tonumber(o.u) or nil } end
	end
	sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
	return { k = tonumber(r.k) or 0, objetos = out }
end

function Be.QuienLoSolto(objeto)
	objeto = tonumber(objeto)
	if not objeto then return nil end
	acomodar()
	if not Be.indice then
		local t = {}
		for enc, r in pairs(guardado()) do
			if type(enc) == "number" and type(r) == "table" then
				for id, o in pairs(r) do
					-- (lo confirmado gana a «sin saber de qué jefe»; entre dos jefes, el que más lo soltó)
					if type(id) == "number" and type(o) == "table" then
						local a = t[id]
						if not a or (enc > 0 and (a.enc < 0 or o.n > a.n or (o.n == a.n and enc < a.enc))) then
							t[id] = { mapa = r.m, enc = enc, n = tonumber(o.n) or 0, k = tonumber(r.k) or 0, q = tonumber(o.q) }
						end
					end
				end
			end
		end
		Be.indice = t
	end
	return Be.indice[objeto]
end

function Be.Jefes(mapa)
	mapa = tonumber(mapa)
	if not mapa then return {}, false end
	acomodar()
	depurar(mapa)
	local out, ya = {}, {}
	local key = D.Clave(mapa)
	for i, j in ipairs(key and D.Jefes(key, true) or {}) do
		if not j.rol then
			out[#out + 1] = { encuentro = j.encuentro, npc = j.npc, nombre = j.nombre or format(L["Jefe %d"], i), n = i }
			if j.encuentro then ya[j.encuentro] = true end
		end
	end
	local extra = {}
	for enc, r in pairs(guardado()) do
		if type(enc) == "number" and enc > 0 and type(r) == "table" and r.m == mapa and not ya[enc] then extra[#extra + 1] = enc end
	end
	sort(extra)
	for _, enc in ipairs(extra) do
		local i = #out + 1
		out[i] = { encuentro = enc, nombre = format(L["Jefe %d"], i), n = i }
	end
	return out, type(guardado()[-mapa]) == "table"
end

-- Todo lo anotado: { [objeto] = calidad | 0 } (el catálogo de la Enciclopedia suma lo que no conoce)
function Be.Objetos()
	local t = {}
	for _, r in pairs(guardado()) do
		for id, o in pairs(type(r) == "table" and r or {}) do
			if type(id) == "number" and type(o) == "table" then t[id] = tonumber(o.q) or t[id] or 0 end
		end
	end
	return t
end

function Be.Bandas()
	local t = {}
	for _, r in pairs(guardado()) do if type(r) == "table" and tonumber(r.m) then t[r.m] = t[r.m] or r.b == 1 end end
	return t
end

-- El nombre de un jefe, para un globo (nunca carga los datos) -> texto | nil
function Be.NombreJefe(mapa, enc)
	if not listos() then return nil end
	for _, j in ipairs(Be.Jefes(mapa)) do if j.encuentro == enc then return j.nombre end end
	return nil
end

---------------------------------------------------------------------------
-- Las fuentes
---------------------------------------------------------------------------
local FUENTE = { historial = L["el historial de tiradas"], juego = L["el aviso del jefe"], cuerpo = L["el cuerpo del jefe"] }
local function contesto(cual, mapa) -- (la prueba es de una banda: una mazmorra de 5 no la marca)
	if N.Probado and esBanda(mapa) then N.Probado("mazmorras.botinJefe", "si", FUENTE[cual]) end
end

local porVencer, porLeer, sueltos = {}, {}, {}

-- A qué hora salió una tirada del historial (su reloj pasado a la hora de la PC) | nil
local function horaDe(x)
	local H = rawget(_G, "C_LootHistory")
	local inicio = N.LeerNumero(x.startTime)
	local t = inicio and N.LeerNumero(D.Llamar(H.GetLootHistoryTime) or (GetTime and GetTime()))
	if not t or t < inicio then return nil end
	return D.Ahora() - (t - inicio)
end

local function leerHistorial(enc, mapa)
	local H = rawget(_G, "C_LootHistory")
	if type(H) ~= "table" then return end
	local l = D.Llamar(H.GetSortedDropsForEncounter, enc)
	if N.Secreto(l) or type(l) ~= "table" then return end
	for _, x in ipairs(l) do
		if not N.Secreto(x) and type(x) == "table" then
			local id, _, q = N.IdDeEnlace(x.itemHyperlink)
			if id then
				Be.Cayo(enc, id, q, horaDe(x), mapa)
				contesto("historial", mapa or mapaDe(enc))
			end
		end
	end
end

-- Los encuentros que el historial recuerda (si llegaste a media banda): su nombre y lo que cayó. También recuerda los de
-- la banda anterior: uno que no se sabe de dónde es solo se toma por de esta si es la única en la que has estado y de
-- ella no hay lista completa. -> true si algo quedó por saber (los datos aún no se cargan)
local primera, varias
local function estuve(mapa)
	if primera and primera ~= mapa then varias = true end
	primera = primera or mapa
end
local function repasar(mapa)
	local H = rawget(_G, "C_LootHistory")
	local l = type(H) == "table" and D.Llamar(H.GetAllEncounterInfos)
	if N.Secreto(l) or type(l) ~= "table" then return end
	local key = listos() and D.Clave(mapa) -- (los nombres, solo con los datos ya cargados)
	local x = D.BANDA_FOREVER[mapa]
	local sinLista = not varias and (not D.CLAVES[mapa] or (x and x.abierta))
	local falta = false
	for _, e in ipairs(l) do
		local enc = not N.Secreto(e) and type(e) == "table" and numero(e.encounterID)
		if enc then
			local de = mapaDe(enc)
			local nombre = N.Texto(e.encounterName)
			if key and D.FOREVER[mapa] and de == mapa and nombre and nombre ~= "" and #nombre <= 60 then
				local esta
				for _, j in ipairs(D.Jefes(key, true)) do if j.encuentro == enc then esta = j end end
				if not (esta and esta.nombre) then D.AprenderJefe(key, enc, { n = nombre }) end
			end
			if not de and not listos() then
				falta = true
			elseif de or sinLista then
				leerHistorial(enc, de or mapa)
			end
		end
	end
	return falta
end

-- Todo lo apuntado, fuera de combate.
function Be.Procesar()
	if enCombate() then return end
	acomodar()
	local v, l, s = porVencer, porLeer, sueltos
	porVencer, porLeer, sueltos = {}, {}, {}
	for _, x in ipairs(v) do vencido(x.enc, x.t, x.mapa) end
	for enc, mapa in pairs(l) do
		if enc ~= 0 then
			leerHistorial(enc, mapa)
		elseif mapa == aqui() and repasar(mapa) then
			porLeer[0] = mapa -- (se repasa con lo siguiente que caiga: para entonces ya están los datos)
		end
	end
	for _, x in ipairs(s) do
		if x.enc then
			Be.Cayo(x.enc, x.id, x.q, x.t, x.mapa)
		else
			-- (si otra fuente o los datos ya dicen de quién es, no se apunta como suelto)
			local w = Be.QuienLoSolto(x.id)
			if not (w and w.enc > 0) and not explicado(x.mapa, x.id) then
				depurado[x.mapa] = nil
				Be.Cayo(-x.mapa, x.id, x.q, x.t, x.mapa)
			end
		end
	end
end
local function luego() N.UnaSiNo("mazmorras.botinJefe", 1, Be.Procesar, { fueraDeCombate = true }) end

local function cayo(enc)
	enc = numero(enc)
	local mapa = enc and aqui()
	if not mapa or not seAnota(mapa) then return end
	estuve(mapa)
	porVencer[#porVencer + 1] = { enc = enc, t = D.Ahora(), mapa = mapa }
	porLeer[enc] = mapa
	luego()
end
N.Evento("ENCOUNTER_END", function(_, enc, _, _, _, exito) if numero(exito) == 1 then cayo(enc) end end)
N.Evento("BOSS_KILL", function(_, enc) cayo(enc) end)
N.Evento("LOOT_HISTORY_UPDATE_DROP", function(_, enc)
	enc = numero(enc)
	local mapa = enc and aqui()
	if mapa and seAnota(mapa) then porLeer[enc] = mapa luego() end
end)
N.Evento("ENCOUNTER_LOOT_RECEIVED", function(_, enc, id, link)
	enc, id = numero(enc), numero(id)
	local mapa = enc and id and aqui()
	if not mapa or not seAnota(mapa) or #sueltos >= 80 then return end
	local _, _, q = N.IdDeEnlace(link)
	sueltos[#sueltos + 1] = { enc = enc, id = id, q = q, t = D.Ahora(), mapa = mapa }
	contesto("juego", mapa)
	luego()
end)
N.Evento("CHAT_MSG_LOOT", function(_, texto)
	if tipoAqui() ~= "raid" then return end
	-- (solo «X recibe botín»: lo que alguien fabrica o le da una misión no lo soltó nadie)
	local r = M.Historial.Leer(texto)
	if not r or (r.tipo ~= "recibo" and r.tipo ~= "recibe") then return end
	local id, _, q = N.IdDeEnlace(r.link)
	local mapa = id and q and q >= 3 and #sueltos < 80 and aqui()
	if not mapa then return end
	sueltos[#sueltos + 1] = { id = id, q = q, t = D.Ahora(), mapa = mapa }
	-- (con unos segundos: el historial suele decir de qué jefe es)
	N.UnaSiNo("mazmorras.botinChat", 5, Be.Procesar, { fueraDeCombate = true })
end)
N.Evento("PLAYER_ENTERING_WORLD", function()
	if tipoAqui() ~= "raid" then return end
	N.UnaSiNo("mazmorras.botinRepaso", 8, function()
		local mapa = aqui()
		if mapa then estuve(mapa) porLeer[0] = mapa Be.Procesar() end
	end, { fueraDeCombate = true })
end)

-- El cuerpo de un jefe que abriste (D.ContarBotin ya lo leyó, una vez por cuerpo). Va a la fila de lo demás: puedes
-- abrirlo antes de que se anote que lo venciste.
function Be.DelCuerpo(key, npc, items)
	local enc
	for _, j in ipairs(D.Jefes(key, true)) do if tonumber(j.npc) == npc then enc = j.encuentro end end
	local mapa = enc and aqui()
	if not mapa or not seAnota(mapa) then return end
	for id in pairs(items) do
		local q = D.Llamar(rawget(_G, "C_Item") and C_Item.GetItemQualityByID, id)
		if #sueltos < 80 then sueltos[#sueltos + 1] = { enc = enc, id = id, q = q, t = D.Ahora(), mapa = mapa } end
	end
	contesto("cuerpo", mapa)
	luego()
end

if N.PorProbar then
	N.PorProbar({ id = "mazmorras.botinJefe", modulo = "mazmorras", orden = 60, sonda = true, solo = true, version = "1.7.9",
		titulo = L["Lo que cayó en tus bandas, por jefe"], paso = L["Vence a un jefe en banda y reparte su botín: se marca solo."] })
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Jefes = Be.Jefes
AlfaMazmorras.BotinJefeVisto = Be.Visto
AlfaMazmorras.QuienLoSolto = Be.QuienLoSolto
AlfaMazmorras.Bandas = Be.Bandas
AlfaMazmorras.ObjetosVistos = Be.Objetos
AlfaMazmorras.COFRE_JEFE = Be.COFRE
-- Una instancia de Forever que las bases no traen: { banda, nivel } | nil
AlfaMazmorras.DeForever = function(mapa)
	mapa = tonumber(mapa)
	if not (mapa and D.FOREVER[mapa]) then return nil end
	return { banda = D.BANDA_FOREVER[mapa] ~= nil, nivel = D.BANDA_FOREVER[mapa] and 60 or nil }
end
AlfaMazmorras.NombreJefeVisto = Be.NombreJefe
