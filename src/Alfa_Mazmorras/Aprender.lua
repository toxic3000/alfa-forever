-- Alfa - Mazmorras: Alfa aprende las mazmorras de Forever al jugarlas (1.5.6, F4).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- El Salón de los Señores Feudales, el Sitio de Excavación, las Ruinas de
-- Lordaeron y Dalaran no vienen en las bases (VMaNGOS, CMaNGOS): Alfa no sabía
-- ni sus jefes ni su botín, y son las que más se juegan. Ahora los aprende del
-- juego, sin webs ni otros addons, y los enseña la siguiente vez (la página, el
-- mapa de adentro, la brújula, el pin del jefe, el podio y el resumen):
--   * el diario del juego, si Forever lo trae: al entrar, fuera de combate,
--     C_EncounterJournal.GetEncountersOnMap en cada piso (el encuentro, su
--     nombre y su lugar en el plano) y, si existe, EJ_GetEncounterInfoByIndex
--     (su orden, cuántos son y cuál es el último);
--   * al empezar cada pelea (ENCOUNTER_START): su encuentro, su nombre, su PNJ
--     (boss1..5: el que se llama como el encuentro, o el único), su lugar en el
--     plano (si el juego da tu posición) y sus niveles. En combate solo se anota;
--     se guarda al terminar la pelea;
--   * al vencerlo (Datos.lua): el orden de tus vueltas; al salir vivo de una
--     vuelta en la que caen más jefes que nunca, cuántos tiene y cuál cierra la
--     vuelta (así la siguiente dice «¡Completaste!» en el último, no en cada uno);
--   * al abrir su botín (LOOT_OPENED): el cuerpo de un jefe que viste pelear (su
--     GUID) dice su PNJ si aún no se sabía, y lo que soltó se cuenta (Datos.lua,
--     vistos: el % de cada cosa).
-- Al salir, un solo aviso: «Alfa aprendió N jefes de X». Lo de la manada (Red g,
-- tipos j y k, Alfa_Manada/Aprende.lua) entra con dos lobos que digan lo mismo
-- (Alfa_Nucleo/Aprende.lua, Ap.AlMazmorra). tools/aprende.py lo lleva a los datos.
-- 1.5.7: lo que cayó sale de la vuelta (Vuelta.lua, sobrevive a un /reload); si al salir
-- Alfa aprende el final y cayeron todos, la vuelta cuenta como completa (su tarjeta y su
-- tiempo) y lo aprendido va en esa tarjeta. En una mazmorra con datos, un encuentro con el
-- PNJ de uno de sus jefes es ese jefe (H4: nada de jefes fantasma). Y la entrada de las de
-- Forever se comparte con la manada (H5, Red g tipo e).
-- Nada secreto, nada protegido y nada pesado en combate.
--   Fa.DelDiario(key) -> cuántos jefes del diario   Fa.AlEmpezar(enc, nombre)   Fa.Procesar()
--   Fa.AlVencer(key, enc, jefe)   Fa.AlBotin(key)   Fa.AlSalir() -> true si avisó
--   Fa.Compartir(key, enc)   Fa.CompartirBotin(npc)   Fa.CompartirEntrada(key)   Fa.Vuelta() -> { key, kills, nuevos } | nil
--   Fa.NpcsDe(enc) -> { npc, ... } (los PNJ de boss1..5 que se vieron al empezar ese encuentro)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, tostring, format, rawget = type, ipairs, pairs, pcall, tonumber, tostring, string.format, rawget
local floor = math.floor

local Fa = {}
M.Aprender = Fa

local ID = D.ID
Fa.MAX_BOTIN_MANADA = 40   -- objetos por jefe que la manada puede sumar
Fa.MAX_JEFES_MANADA = 300  -- jefes con botín de la manada

local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function reloj() return GetTime and GetTime() or 0 end

local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local r = { pcall(f, ...) }
	if not r[1] then return nil end
	return unpack(r, 2, table.maxn(r))
end

local function guid(u)
	local g = llamar(rawget(_G, "UnitGUID"), u)
	if type(g) ~= "string" or secreto(g) then return nil end
	return g
end

local function npcDe(g)
	local Pj = M.PinJefe
	if Pj and Pj.NpcDeGuid then return Pj.NpcDeGuid(g) end
	return nil
end

local function nombreDe(u)
	local n = llamar(rawget(_G, "UnitName"), u)
	if type(n) ~= "string" or secreto(n) or n == "" then return nil end
	return n
end

-- ¿Lo traen los datos? (entonces no se aprende: los datos mandan) -> true, el jefe de los datos
-- 1.5.7 (H6): las 4 de Forever vienen en los datos con su número y su orden, pero sin PNJ: de esos
-- se aprende lo que falta (su PNJ, su nombre, su lugar y sus niveles), que D.Jefes les junta.
local function jefesDeDatos(key)
	local AD = rawget(_G, "AlfaDatos")
	local mapa = D.MapaDe(key)
	if not (mapa and type(AD) == "table" and AD.Listo and AD.Listo() and AD.Mazmorra and D.JefesDeDatos) then return nil end
	local ok, l = pcall(D.JefesDeDatos, key, AD)
	return ok and type(l) == "table" and l or nil
end
local function enLosDatos(key, enc)
	for _, b in ipairs(jefesDeDatos(key) or {}) do if b.encuentro == enc then return true, b end end
	return false
end
local function completoEnLosDatos(key, enc)
	local esta, b = enLosDatos(key, enc)
	return esta and type(b) == "table" and b.npc ~= nil
end

local function conDatos(key)
	local l = jefesDeDatos(key)
	return l ~= nil and #l > 0
end
Fa.ConDatos = conDatos

---------------------------------------------------------------------------
-- La vuelta de ahora (en memoria): qué cayó y qué se aprendió
---------------------------------------------------------------------------
local vuelta -- { key, kills = { enc, ... }, ya = { [enc] = true }, nuevos = { [enc] = true }, ultimo }
function Fa.Vuelta() return vuelta end
local function laVuelta(key)
	if not vuelta or vuelta.key ~= key then vuelta = { key = key, kills = {}, ya = {}, nuevos = {} } end
	return vuelta
end

---------------------------------------------------------------------------
-- La manada: lo que sale
---------------------------------------------------------------------------
function Fa.Compartir(key, enc)
	local Ap = N.Aprende
	if not (Ap and Ap.Compartir) then return false end
	local mapa = D.MapaDe(key)
	local a = D.AprendidasLeer(key)
	local j = type(a.jefes) == "table" and a.jefes[enc]
	if not (mapa and type(j) == "table") or j.f == 2 then return false end
	Ap.Compartir("j", mapa, { enc = enc, npc = j.npc, orden = j.orden, ui = j.ui,
		x = j.x and floor(j.x * 1000 + 0.5) or nil, y = j.y and floor(j.y * 1000 + 0.5) or nil,
		total = a.ff ~= 2 and a.total or nil, final = a.ff ~= 2 and a.final or nil })
	return true
end

-- 1.5.7 (H5): la entrada de una mazmorra de Forever (por donde entraste), para tu manada y, con
-- tools/aprende.py, para los datos de Alfa. Solo el mapa de la instancia y el punto del mapa de la
-- zona (sale con la espera de los lugares y nunca desde dentro de una instancia: Alfa_Manada/Aprende.lua).
function Fa.CompartirEntrada(key)
	local Ap = N.Aprende
	if not (Ap and Ap.Compartir) then return false end
	local mapa = D.MapaDe(key)
	local e = D.AprendidasLeer(key).entrada
	if not (mapa and D.FOREVER[mapa] and type(e) == "table" and tonumber(e.m) and tonumber(e.x) and tonumber(e.y)) or e.f == 2 then return false end
	Ap.Compartir("e", mapa, { ui = tonumber(e.m), x = floor(tonumber(e.x) * 10 + 0.5), y = floor(tonumber(e.y) * 10 + 0.5) })
	return true
end

function Fa.CompartirBotin(npc)
	local Ap = N.Aprende
	npc = tonumber(npc)
	if not (Ap and Ap.Compartir and npc) then return false end
	local v = N.Datos(ID).vistos
	local t = type(v) == "table" and v[npc]
	if type(t) ~= "table" then return false end
	local ve = {}
	for item in pairs(t) do if type(item) == "number" then ve[#ve + 1] = item end end
	table.sort(ve)
	if #ve == 0 then return false end
	Ap.Compartir("k", npc, { ve = ve })
	return true
end

local function aprender(key, enc, info, f)
	local j, nuevo, cambio = D.AprenderJefe(key, enc, info, f)
	if j and (nuevo or cambio) and not f then
		local v = laVuelta(key)
		if nuevo then v.nuevos[enc] = true end
		Fa.Compartir(key, enc)
	end
	return j, nuevo, cambio
end
Fa.Aprender = aprender

---------------------------------------------------------------------------
-- El diario del juego (si Forever lo trae): al entrar, fuera de combate
---------------------------------------------------------------------------
local function nombreDiario(id)
	local f = rawget(_G, "EJ_GetEncounterInfo")
	local nombre = type(id) == "number" and llamar(f, id) or nil
	if type(nombre) ~= "string" or secreto(nombre) or nombre == "" then return nil end
	return nombre
end

function Fa.DelDiario(key)
	if enCombate() or type(key) ~= "string" or conDatos(key) then return 0 end
	local n = 0
	-- Su orden, cuántos son y el último (si el juego trae el diario por índice).
	local porIndice = rawget(_G, "EJ_GetEncounterInfoByIndex")
	local CEJ = rawget(_G, "C_EncounterJournal")
	local inst
	local mapa = D.MapaDe(key)
	if type(CEJ) == "table" and type(CEJ.GetInstanceForGameMap) == "function" and mapa then inst = N.LeerNumero((llamar(CEJ.GetInstanceForGameMap, mapa))) end
	if not inst then
		local f = rawget(_G, "EJ_GetInstanceForMap")
		local ui = D.MapaUI and D.MapaUI()
		if type(f) == "function" and ui then inst = N.LeerNumero((llamar(f, ui))) end
	end
	if type(porIndice) == "function" and inst and inst > 0 then
		local ultimo, cuantos = nil, 0
		for i = 1, D.MAX_APRENDIDOS do
			local nombre, _, _, _, _, _, enc = llamar(porIndice, i, inst)
			if type(nombre) ~= "string" or secreto(nombre) then break end
			enc = N.LeerNumero(enc)
			if enc and enc > 0 then
				cuantos, ultimo = cuantos + 1, enc
				aprender(key, enc, { n = nombre, orden = i, diario = true })
				n = n + 1
			end
		end
		if cuantos > 0 and D.AprenderFinal(key, cuantos, ultimo, nil, true) then Fa.Compartir(key, ultimo) end
	end
	-- Su lugar en cada piso (y los que el índice no trajo).
	local Bj, Md = M.Brujula, M.MapaDentro
	if Bj and Bj.DelJuego and Md and Md.Leer then
		local ok, s = pcall(Md.Leer)
		local pisos = ok and type(s) == "table" and s.pisos or {}
		for _, p in ipairs(pisos) do
			for _, e in ipairs(Bj.DelJuego(p.mapa) or {}) do
				local enc = N.LeerNumero(e.dungeon)
				if enc and enc > 0 then
					local _, nuevo = aprender(key, enc, { n = nombreDiario(e.encuentro), ui = p.mapa, x = e.x, y = e.y })
					if nuevo then n = n + 1 end
				end
			end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- Al empezar cada pelea (en combate solo se anota)
---------------------------------------------------------------------------
local peleas = {}  -- enc -> { nombre, npcs = { npc, ... }, elegido, ui, x, y, l1, l2, guids }
local guidsJefe = {} -- GUID -> enc (los cuerpos de los jefes que viste pelear, esta sesión)
local nGuids = 0
local npcsVistos, nVistos = {}, 0 -- 1.5.7 (H4): enc -> { npc, ... } (boss1..5 al empezar, esta sesión)

function Fa.NpcsDe(enc)
	local t = npcsVistos[tonumber(enc) or 0]
	return t
end

function Fa.AlEmpezar(enc, nombre)
	enc = N.LeerNumero(enc)
	if not enc or enc <= 0 then return end
	if secreto(nombre) or type(nombre) ~= "string" or nombre == "" then nombre = nil end
	local p = peleas[enc] or { npcs = {}, guids = {} }
	peleas[enc] = p
	p.nombre = p.nombre or nombre
	for i = 1, 5 do
		local u = "boss" .. i
		local g = guid(u)
		local npc = g and npcDe(g)
		if npc then
			p.npcs[#p.npcs + 1] = npc
			p.guids[g] = npc
			if not p.elegido and nombre and nombreDe(u) == nombre then p.elegido = npc end
			local lv = N.LeerNumero(llamar(rawget(_G, "UnitLevel"), u))
			if lv and lv > 0 then
				if not p.l1 or lv < p.l1 then p.l1 = lv end
				if not p.l2 or lv > p.l2 then p.l2 = lv end
			end
		end
	end
	-- (sin marcos de jefe: tu blanco, si es una criatura)
	if #p.npcs == 0 then
		local g = guid("target")
		local npc = g and npcDe(g)
		if npc then p.npcs[1] = npc p.guids[g] = npc end
	end
	-- 1.5.7 (H4): quién era, para cuando el encuentro termine (Datos.lua: el número del juego -> el jefe).
	if #p.npcs > 0 then
		if not npcsVistos[enc] then
			if nVistos >= 60 then npcsVistos, nVistos = {}, 0 end
			nVistos = nVistos + 1
		end
		local l = {}
		if p.elegido then l[1] = p.elegido end
		for _, n in ipairs(p.npcs) do if n ~= p.elegido then l[#l + 1] = n end end
		npcsVistos[enc] = l
	end
	-- Su lugar: tu posición en el plano de la mazmorra (si el juego la da).
	local ui = D.MapaUI and D.MapaUI()
	local Md = M.MapaDentro
	if ui and not p.ui then
		local x, y
		if Md and Md.Posicion then x, y = Md.Posicion(ui) end
		p.ui, p.x, p.y = ui, x, y
	end
	N.FueraDeCombate("mazmorras.aprender", Fa.Procesar)
end

function Fa.Procesar()
	if enCombate() then return end
	local key = D.MazmorraActual and D.MazmorraActual()
	local lista = {}
	for enc in pairs(peleas) do lista[#lista + 1] = enc end
	table.sort(lista)
	for _, enc in ipairs(lista) do
		local p = peleas[enc]
		peleas[enc] = nil
		for g, npc in pairs(p.guids) do
			if not guidsJefe[g] then
				if nGuids > 200 then guidsJefe, nGuids = {}, 0 end
				guidsJefe[g], nGuids = enc, nGuids + 1
			end
		end
		if key and not enLosDatos(key, enc) then
			local npc = p.elegido or (#p.npcs == 1 and p.npcs[1]) or (D.NpcDelEncuentro and D.NpcDelEncuentro(enc)) or nil
			-- 1.5.7 (H4): en una mazmorra con datos, el PNJ de uno de sus jefes dice que este número del
			-- juego es ese jefe (se anota, no se aprende otro); sin saber quién es, no se aprende nada.
			local datosNpc = D.NpcsDeDatos and D.NpcsDeDatos(key)
			local suyo
			if datosNpc then
				for _, n in ipairs(p.elegido and { p.elegido } or p.npcs) do if datosNpc[n] then suyo = n break end end
			end
			if suyo then
				if D.AnotarEncuentro then D.AnotarEncuentro(enc, suyo) end
			elseif (not datosNpc or npc) and not (D.EsSoloJuego and D.EsSoloJuego(enc)) then
				aprender(key, enc, { npc = npc, n = p.nombre, ui = p.ui, x = p.x, y = p.y, l1 = p.l1, l2 = p.l2 })
			end
		elseif key and not completoEnLosDatos(key, enc) then
			-- (1.5.7, H6: de los datos, pero sin su PNJ: lo que falta)
			local npc = p.elegido or (#p.npcs == 1 and p.npcs[1]) or nil
			aprender(key, enc, { npc = npc, n = p.nombre, ui = p.ui, x = p.x, y = p.y, l1 = p.l1, l2 = p.l2 })
		end
	end
end

---------------------------------------------------------------------------
-- Al vencerlo y al abrir su botín
---------------------------------------------------------------------------
function Fa.AlVencer(key, enc, j)
	if type(key) ~= "string" or not enc then return end
	local v = laVuelta(key)
	if not v.ya[enc] then
		v.ya[enc] = true
		v.kills[#v.kills + 1] = enc
	end
	v.ultimo = enc
	if type(j) == "table" and j.aprendido then
		if j.final then vuelta = nil end -- (la vuelta terminó: la siguiente empieza de cero)
		Fa.Compartir(key, enc)
	end
end

-- LOOT_OPENED (antes de contar lo que soltó, Datos.lua): un cuerpo de jefe sin PNJ sabido.
function Fa.AlBotin(key)
	if type(key) ~= "string" or not next(guidsJefe) then return end
	local n = N.LeerNumero(llamar(rawget(_G, "GetNumLootItems")))
	if not n or n <= 0 then return end
	for slot = 1, math.min(n, 30) do
		local fuentes = { llamar(rawget(_G, "GetLootSourceInfo"), slot) }
		for i = 1, #fuentes, 2 do
			local g = fuentes[i]
			local enc = type(g) == "string" and not secreto(g) and guidsJefe[g]
			if enc and not completoEnLosDatos(key, enc) then
				local a = D.AprendidasLeer(key)
				local j = type(a.jefes) == "table" and a.jefes[enc]
				if type(j) == "table" and not j.npc then aprender(key, enc, { npc = npcDe(g) }) end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Al salir vivo de una vuelta: el final y un solo aviso con lo aprendido
---------------------------------------------------------------------------
local function muerto() return N.SiJuego(rawget(_G, "UnitIsDeadOrGhost"), "player") end

-- 1.5.7: lo que cayó en la vuelta de esa mazmorra (Vuelta.lua: sobrevive a un /reload), en el
-- orden en que cayó. -> { enc, ... }, el último | nil
local function caidos(key)
	local Vu = M.Vuelta
	local v = Vu and Vu.Registro and Vu.Registro()
	if not (v and v.key == key and Vu.Sigue(v) and type(v.vencidos) == "table") then return nil end
	local l = {}
	for _, r in pairs(v.vencidos) do
		if type(r) == "table" and tonumber(r.enc) then l[#l + 1] = { enc = tonumber(r.enc), t = tonumber(r.t) or 0 } end
	end
	table.sort(l, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.enc < b.enc end)
	local out = {}
	for i, x in ipairs(l) do out[i] = x.enc end
	return out, out[#out]
end

-- deDonde: la mazmorra de la que saliste (si la vuelta en memoria se perdió con un /reload).
function Fa.AlSalir(deDonde)
	local v = vuelta
	if muerto() then return false end
	local key = v and v.key or deDonde
	if type(key) ~= "string" then return false end
	if conDatos(key) then vuelta = nil return false end
	-- Cuántos jefes tiene y cuál cierra la vuelta: los de la vuelta con más jefes vencidos.
	local a = D.AprendidasLeer(key)
	local kills, ultimo = caidos(key)
	if not kills and v then kills, ultimo = v.kills, v.ultimo end
	local n = kills and #kills or 0
	if n >= 2 and not a.fd and (not a.total or n > a.total) and ultimo then
		if D.AprenderFinal(key, n, ultimo) then Fa.Compartir(key, ultimo) end
	end
	local nuevos = 0
	for _ in pairs(v and v.nuevos or {}) do nuevos = nuevos + 1 end
	vuelta = nil
	-- 1.5.7 (P4): si ahora se sabe cuántos tiene y cayeron todos, la vuelta cuenta como completa: su
	-- tarjeta, su tiempo y su récord, con lo que Alfa aprendió dentro (un aviso menos).
	local Vu = M.Vuelta
	if Vu and Vu.CerrarSiCompleta then
		local ok, cerro = pcall(Vu.CerrarSiCompleta, key, nuevos)
		if ok and cerro then return true end
	end
	if nuevos == 0 or not (K and K.Aviso) then return false end
	local nombre = D.Nombre(key) or key
	K.Aviso({ id = "mazmorras.aprendi", icono = "ic-mazmorra", tono = "acento", modulo = "mazmorras", duracion = 12,
		prioridad = "util", caduca = 600,
		titulo = format(L["Alfa aprendió %s de %s"], N.Plural(nuevos, L["%d jefe"], L["%d jefes"]), nombre),
		texto = L["La próxima vez te enseña su orden, su lugar en el mapa y lo que sueltan."],
		accion = { texto = L["Ver sus jefes"], alClic = function() if M.V and M.V.AbrirMazmorra then M.V.AbrirMazmorra(key, "jefes") end end } })
	return true
end

---------------------------------------------------------------------------
-- La manada: lo que llega (Alfa_Nucleo/Aprende.lua decide si ya lo dijeron dos lobos)
---------------------------------------------------------------------------
local function jefeAprendido(key, enc)
	local a = D.AprendidasLeer(key)
	local j = type(a.jefes) == "table" and a.jefes[tonumber(enc) or 0]
	return type(j) == "table" and j or nil
end

local function vistosManada()
	local d = N.Datos(ID)
	if type(d.vistosManada) ~= "table" then d.vistosManada = {} end
	return d.vistosManada
end

local PUENTE = {
	Sabe = function(parte, id, dato)
		if parte == "botin" then
			local npc, item = tonumber(id), tonumber(dato.item)
			local d = N.Datos(ID)
			local v = type(d.vistos) == "table" and d.vistos[npc]
			local m = type(d.vistosManada) == "table" and d.vistosManada[npc]
			return (type(v) == "table" and v[item] ~= nil) or (type(m) == "table" and m[item] ~= nil) or false
		end
		local key = D.ClaveDe(id)
		-- 1.5.7 (H5): la entrada de una de Forever (la tuya manda; una de los datos no se cambia).
		if parte == "entrada" then
			if not (key and D.FOREVER[id]) then return true end
			local e = D.AprendidasLeer(key).entrada
			return type(e) == "table" and e.m ~= nil
		end
		local enc = tonumber(dato.enc)
		if not key or not enc then return true end -- (una mazmorra que Alfa no conoce: nada que guardar)
		if completoEnLosDatos(key, enc) then return true end
		-- 1.5.7 (H4): un número que los datos no traen con el PNJ de uno de sus jefes es ese jefe con el
		-- número del juego, no uno más (sin PNJ, no se sabe quién es: nada que guardar).
		local datosNpc = D.NpcsDeDatos and D.NpcsDeDatos(key)
		if datosNpc and not enLosDatos(key, enc) and (not tonumber(dato.npc) or datosNpc[tonumber(dato.npc)]) then return true end
		local j = jefeAprendido(key, enc)
		if parte == "jefe" then return j ~= nil and j.npc ~= nil end
		if parte == "lugar" then return j ~= nil and j.ui ~= nil end
		if parte == "final" then return D.AprendidasLeer(key).final ~= nil end
		return true
	end,
	Guardar = function(parte, id, dato)
		if parte == "botin" then
			local npc, item = tonumber(id), tonumber(dato.item)
			if not (npc and item) then return false end
			local t = vistosManada()
			local l = t[npc]
			if type(l) ~= "table" then
				local n = 0
				for _ in pairs(t) do n = n + 1 end
				if n >= Fa.MAX_JEFES_MANADA then return false end
				l = {}
				t[npc] = l
			end
			local n = 0
			for _ in pairs(l) do n = n + 1 end
			if n >= Fa.MAX_BOTIN_MANADA then return false end
			l[item] = true
			D.Avisar("botin")
			return true
		end
		local key = D.ClaveDe(id)
		if parte == "entrada" then
			local ui, x, y = tonumber(dato.ui), tonumber(dato.x), tonumber(dato.y)
			if not (key and D.FOREVER[id] and ui and x and y) then return false end
			local ok = D.AprenderEntrada(key, { map = ui, x = x / 10, y = y / 10 }, 2)
			if ok then D.Avisar("progreso") end
			return ok and true or false
		end
		local enc = tonumber(dato.enc)
		if not (key and enc) then return false end
		local cambio
		if parte == "jefe" then
			local _, nuevo, c = D.AprenderJefe(key, enc, { npc = dato.npc, orden = dato.orden }, 2)
			cambio = nuevo or c
		elseif parte == "lugar" then
			local _, nuevo, c = D.AprenderJefe(key, enc, { ui = dato.ui, x = (tonumber(dato.x) or -1000) / 1000, y = (tonumber(dato.y) or -1000) / 1000 }, 2)
			cambio = nuevo or c
		elseif parte == "final" then
			cambio = D.AprenderFinal(key, dato.total, dato.final, 2)
		end
		if cambio then D.Avisar("progreso") end
		return cambio and true or false
	end,
}
Fa.Puente = PUENTE
if N.Aprende and N.Aprende.AlMazmorra then N.Aprende.AlMazmorra(PUENTE) end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
N.Evento("ENCOUNTER_START", function(_, enc, nombre) pcall(Fa.AlEmpezar, enc, nombre) end)

local estaba -- la mazmorra en la que estabas (para saber cuándo sales)
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.Una("mazmorras.aprenderEntrada", 3.4, function() -- (1.8.8: ni junto al cronómetro ni a los nombres)
		N.FueraDeCombate("mazmorras.aprenderEntrada", function()
			local key = D.MazmorraActual and D.MazmorraActual()
			if key then
				estaba = key
				-- (una vuelta de otra mazmorra que no terminó: se olvida)
				if vuelta and vuelta.key ~= key then vuelta = nil end
				local libre = N.AlLibre or function(_, f) f() end
				libre("mazmorras.diario", function() pcall(Fa.DelDiario, key) end, 4)
				return
			end
			if estaba then
				local de = estaba
				estaba = nil
				pcall(Fa.AlSalir, de)
			end
		end)
	end)
end)

---------------------------------------------------------------------------
-- Para La Jauría (/alfa aprende) y la Enciclopedia: cuánto sabe Alfa de las de Forever.
---------------------------------------------------------------------------
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
-- -> mazmorras, jefes (lo aprendido al jugarlas)
AlfaMazmorras.Aprendido = function()
	local a = N.Datos(ID).aprendidas
	local nm, nj = 0, 0
	for _, x in pairs(type(a) == "table" and a or {}) do
		local n = 0
		for _ in pairs(type(x) == "table" and type(x.jefes) == "table" and x.jefes or {}) do n = n + 1 end
		if n > 0 then nm, nj = nm + 1, nj + n end
	end
	return nm, nj
end
-- -> «Y 7 jefes de 2 mazmorras de Forever.» | nil (para /alfa aprende, Alfa_Manada/Aprende.lua)
AlfaMazmorras.AprendidoTexto = function()
	local nm, nj = AlfaMazmorras.Aprendido()
	if nm == 0 then return nil end
	return format(L["Y %s de %s de Forever."], N.Plural(nj, L["%d jefe"], L["%d jefes"]), N.Plural(nm, L["%d mazmorra"], L["%d mazmorras"]))
end
