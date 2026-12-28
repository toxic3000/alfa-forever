-- Alfa - Rutas: el índice de misiones de este personaje y las piezas para
-- medirlas (XP, oro estimado, dónde empiezan y terminan, cuánto camino y
-- esfuerzo llevan) y para armar sus pasos con el formato de guía del motor.
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Todo sale de los datos de Alfa (M.BD, Datos.lua: AlfaDatos y los nombres
-- del juego): quién da y recibe cada misión, sus objetivos, sus recompensas,
-- su XP. El camino
-- se mide en línea recta (M.LineaRecta): el buscador de rutas tarda más por
-- consulta y aquí se comparan cientos.

--
--   Indice.CodexListo() -> ok, motivo         -- carga los datos de Alfa (nunca en combate)
--   Indice.Pedir(fn(indice | nil, motivo))    -- el índice (lo arma en segundo plano la primera vez)
--   Indice.Listo() -> indice | nil
--   Indice.Disponible(e, usadas, nivel) -> bool
--   Indice.XP(e), Indice.XPPara(e, nivel), Indice.Oro(e), Indice.Esfuerzo(e)
--   Indice.Puntos(e, desde) -> dador, fin      -- puntos { map, x, y, f, kind, id, name }
--   Indice.Objetivo(e, desde) -> punto, grupo, dentro
--   Indice.Viaje(a, b) -> segundos
--   Indice.PasosMision(q, desde) -> partes | nil   -- metas aceptar / objetivos / entregar (1.7.2: sinCargar = no se
--                                                  -- sabe dónde: SinLugar.lua dice qué hacer; campo = campo de batalla)
--   Indice.Recoleccion(itemId, desde) -> lugar | nil
--   Indice.MaterialSugerido() -> itemId | nil, Indice.HayClase() -> bool

local ADDON, M = ...
local L, N = M.L, M.N
local I = {}
M.Indice = I

local type, ipairs, pairs, tonumber, tostring = type, ipairs, pairs, tonumber, tostring
local floor, max, min, format = math.floor, math.max, math.min, string.format

local LEJOS = 7200 -- segundos: un punto que no se puede medir
I.LEJOS = LEJOS
local MAX_NIVEL_NPC = 63

local function LK() return M.BD end
local function CX() return M.BD end
local function CP() return N.Cliente end

local function hecha(id)
	local C = CP()
	return C and C.MisionHecha and C.MisionHecha(id) or false
end
I.Hecha = hecha

local function enRegistro(id)
	local C = CP()
	return C and C.EnMision and C.EnMision(id) or false
end
I.EnRegistro = enRegistro

function I.Jugador()
	local Cp = CP()
	local p = Cp and Cp.Jugador and Cp.Jugador() or {}
	p.level = M.num(p.level, 1)
	p.xp, p.xpMax = M.num(p.xp, 0), M.num(p.xpMax, 0)
	return p
end

-- El nivel con su parte ya ganada: 14.6
function I.NivelDecimal(p)
	p = p or I.Jugador()
	local frac = (p.xpMax or 0) > 0 and (p.xp or 0) / p.xpMax or 0
	return p.level + min(0.99, frac)
end

-- (1.5.0: el nombre de siempre; ahora son los datos de Alfa, M.BD)
function I.CodexListo()
	local ok, motivo = M.BD.Cargar()
	if ok and M.Disp then M.Disp.Cargar() end
	return ok and true or false, motivo
end

-- Por qué no se pudieron leer los datos, en palabras.
function I.TextoMotivo(m)
	if m == "combat" then return L["Espera a salir de combate."] end
	if m == "missing" then return L["Falta la carpeta Alfa_Datos: reinstala Alfa."] end
	if m == "disabled" then return L["Alfa_Datos está apagado en la lista de addons."] end
	return L["No se pudieron leer los datos del juego."]
end

---------------------------------------------------------------------------
-- Puntos y caminos
---------------------------------------------------------------------------

function I.Viaje(a, b)
	if not (a and b and a.map and b.map) then return LEJOS end
	if a == b then return 0 end
	local t = M.LineaRecta(a, b)
	if type(t) == "number" then return t end
	return LEJOS
end

local function marco(f) return f == "e" and "e" or nil end

local function punto(s, kind, id, name)
	if not (s and s.map and s.x and s.y) then return nil end
	return { map = s.map, x = s.x, y = s.y, f = marco(s.f), z = s.z, kind = kind, id = id, name = name }
end

-- Quien da o recibe (M.BD.FinDe) -> punto (nunca uno de la otra facción).
local function finDe(lista, desde, p)
	local Lk = LK()
	if not (Lk and Lk.FinDe) then return nil end
	local e = Lk.FinDe(lista, desde, p, true)
	if not e or e.hostile or not e.spawn then return nil end
	return punto(e.spawn, e.npc and "npc" or "object", e.npc or e.object, e.name)
end
I.FinDe = finDe

function I.Puntos(e, desde, p)
	local C = CX()
	local q = C and C.Mision(e.id)
	if not q then return nil end
	local dador = finDe(q.start, desde, p)
	local fin = finDe(q["end"], dador or desde, p)
	return dador, fin, q
end

---------------------------------------------------------------------------
-- El índice
---------------------------------------------------------------------------

-- 1.5.0: por qué una misión no es para ti (antes Lookup.QuestBlock del motor
-- viejo): otra facción, raza o clase (de los datos de Alfa), el nivel, o ya
-- hecha. -> "faction" | "race" | "class" | "level" | "done" | nil
local function bloqueo(q, p)
	local AD = rawget(_G, "AlfaDatos")
	local m = AD and AD.Listo and AD.Listo() and AD.Mision(q.id) or nil
	if m then
		local lado = AD.Lado and AD.Lado(q.id)
		local fac = (p.faction == "Alliance" and "A") or (p.faction == "Horde" and "H") or nil
		if lado and fac and lado ~= fac then return "faction" end
		local band = M.GuiaP and M.GuiaP.band
		local raza, clase
		if UnitRace then raza = select(3, UnitRace("player")) end
		if UnitClass then clase = select(3, UnitClass("player")) end
		raza, clase = N.LeerNumero(raza, nil), N.LeerNumero(clase, nil)
		if band and raza and (m.razas or 0) > 0 and band(m.razas, 2 ^ (raza - 1)) == 0 then return "race" end
		if band and clase and (m.clases or 0) > 0 and band(m.clases, 2 ^ (clase - 1)) == 0 then return "class" end
	end
	local min = tonumber(q.minLevel) or (m and m.min)
	if min and min > (p.level or 1) then return "level" end
	local Cp = CP()
	if Cp and Cp.MisionHecha and Cp.MisionHecha(q.id) then return "done" end
	return nil
end
I.Bloqueo = bloqueo

local indice -- { lista, porId, clave }
local esperando = {}

local function claveJugador(p)
	return tostring(p.class) .. "/" .. tostring(p.faction) .. "/" .. tostring(p.race)
end

function I.Listo()
	if not indice then return nil end
	if indice.clave ~= claveJugador(I.Jugador()) then return nil end
	return indice
end

local function armar(ceder)
	local C, Lk, Cp = CX(), LK(), CP()
	local p = I.Jugador()
	local ids = {}
	C.CadaMision(function(id) if type(id) == "number" then ids[#ids + 1] = id end end)
	local lista, porId = {}, {}
	local total = #ids
	for i, id in ipairs(ids) do
		local q = C.Mision(id)
		if q and M.num(q.level, 0) > 0 and q.level <= MAX_NIVEL_NPC then
			local why = bloqueo(q, p)
			if not why or why == "level" then
				local st, fin = q.start or {}, q["end"] or {}
				local dador = #(st.npc or {}) + #(st.object or {}) > 0
				local entrega = #(fin.npc or {}) + #(fin.object or {}) > 0
				if entrega and (dador or enRegistro(id)) then
					local quien = Lk.ParaQuien(q)
					local e = {
						id = id, lvl = q.level, min = M.num(q.minLevel, 1), xp = M.num(q.xp), zone = q.zone,
						money = M.num(q.money), -- 1.5.5 (PL17): el dinero que da (los datos de Alfa lo traen)
						clase = quien and quien.classes ~= nil or false,
						rew = q.rewards, cho = q.choices, pre = q.pre, preAny = q.preAny,
						nobj = #(q.objectives or {}),
					}
					lista[#lista + 1] = e
					porId[id] = e
				end
			end
		end
		if i % 100 == 0 then M.Tareas.Avance("indice", i / max(1, total)) end
		ceder()
	end
	return { lista = lista, porId = porId, clave = claveJugador(p) }
end

-- fn(indice) cuando esté (al momento si ya está). Sin Codex: fn(nil, motivo).
function I.Pedir(fn, alAvanzar)
	local listo = I.Listo()
	if listo then return fn(listo) end
	local ok, motivo = I.CodexListo()
	if not ok then return fn(nil, motivo) end
	esperando[#esperando + 1] = fn
	if M.Tareas.Corriendo("indice") then return end
	M.Tareas.Lanzar("indice", armar, function(res, err)
		indice = res
		local lista = esperando
		esperando = {}
		for _, f in ipairs(lista) do
			local bien, e2 = pcall(f, res, err and "error" or nil)
			if not bien then N.Error(e2) end
		end
	end, alAvanzar)
end

-- Al subir de nivel cambian las misiones abiertas: el índice se queda (sus
-- límites se miran al momento), pero la vista se entera.
N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, f) return f end)("rutas.indice", function() M.Avisar("NIVEL") end)) -- 1.3.7: tras la animación del juego

---------------------------------------------------------------------------
-- Medidas de una misión
---------------------------------------------------------------------------

-- ¿Se puede tomar ya? usadas: las que la ruta hace antes (cuentan como
-- hechas). nivel: el nivel de verdad del personaje (la regla: nunca una
-- misión que todavía no se puede tomar). Primero lo barato del índice y
-- después la revisión completa (Disponible.lua: previas, excluyentes,
-- profesión, facción, raza y clase).
function I.Disponible(e, usadas, nivel)
	if usadas[e.id] or hecha(e.id) then return false end
	local enLog = enRegistro(e.id)
	if enLog then return true end
	if (e.min or 1) > floor(nivel) then return false end
	for _, pid in ipairs(e.pre or {}) do
		if not (usadas[pid] or hecha(pid)) then return false end
	end
	local any = e.preAny
	if type(any) == "table" and #any > 0 then
		local alguna = false
		for _, pid in ipairs(any) do
			if usadas[pid] or hecha(pid) then alguna = true break end
		end
		if not alguna then return false end
	end
	local D = M.Disp
	if D then return (D.Estado(e.id, { usadas = usadas, nivel = nivel })) and true or false end
	return true
end

-- La XP completa (estimada por el nivel cuando el Codex no la sabe).
function I.XP(e)
	return e.xp or floor((e.lvl or 1) * 65)
end

-- La XP que te da a `nivel` (menos si está muy por debajo de ti).
function I.XPPara(e, nivel)
	local parte = M.num(M.XP.Parte(floor(nivel), e.lvl), 1)
	return floor(I.XP(e) * parte + 0.5)
end

-- Lo que un objeto se vende al comerciante, si el cliente lo conoce ya
-- (C_Item.GetItemInfo: su 11.º valor). pedir: si no lo conoce, se lo pide
-- al servidor para la próxima vez (pocas veces: cada pedido es tráfico).
local function venta(id, pedir)
	local f = C_Item and C_Item.GetItemInfo
	if type(f) ~= "function" or type(id) ~= "number" then return 0 end
	local r = { pcall(f, id) }
	if r[1] and r[2] and type(r[12]) == "number" then return r[12] end
	if pedir ~= false then
		local C = CP()
		if C and C.PedirObjeto then C.PedirObjeto(id) end
	end
	return 0
end
I.Venta = venta

-- Cobre estimado: el juego no publica el dinero de cada misión, así que se
-- calcula por su XP y su nivel, más lo que valen sus recompensas.
-- 1.5.5 (PL17): los datos de Alfa sí traen el dinero de cada misión (Datos.lua, money):
-- con él, ese; la cuenta por la XP queda para las que no lo traen.
function I.Oro(e, pedir)
	local base = (tonumber(e.money) and e.money > 0) and e.money or I.XP(e) * (0.35 + 0.035 * (e.lvl or 1))
	local fijo = 0
	for _, id in ipairs(e.rew or {}) do fijo = fijo + venta(id, pedir) end
	local mejor = 0
	for _, id in ipairs(e.cho or {}) do mejor = max(mejor, venta(id, pedir)) end
	return floor(base + fijo + mejor)
end

-- Segundos de trabajo de sus objetivos, a ojo.
function I.Esfuerzo(e)
	local C = CX()
	local q = C and C.Mision(e.id)
	local s = 45
	for _, o in ipairs(q and q.objectives or {}) do
		local n = M.num(o.count, 1)
		if o.type == "kill" then s = s + n * 22
		elseif o.type == "item" then
			-- (1.9.4: lo que sueltan 3 de cada 10 pide matar más; la misma cuenta que su experiencia, Rinde.lua)
			local v = o.id and M.Rinde.VecesDe(o.id, n) or n
			s = s + n * 30 + (v - n) * 22
		elseif o.type == "object" then s = s + n * 15
		elseif o.type == "talk" then s = s + 20
		else s = s + 120 end
	end
	return s
end

-- Un PNJ que pide grupo afuera: élite, raro élite o jefe (como el motor).
local function grupoDe(npc)
	if not (npc and (npc.elite or npc.boss)) or npc.instance or npc.faction then return nil end
	if npc.level and npc.level > MAX_NIVEL_NPC then return nil end
	return { kind = "elite", rank = npc.boss and 3 or (npc.rare and 2) or 1, lvl = npc.level }
end
I.GrupoDe = grupoDe

-- 1.4.0: ¿están leídos los datos de ese grupo ("npc", "object", "item"...)?
-- Sin datos, un objetivo sin lugar no es «dentro de una mazmorra» (la misión
-- iba a «Para después»). 1.5.0: los datos de Alfa van en un solo paquete.
function I.Cargado(grupo)
	return M.BD.Listo()
end

-- Dónde se junta un objeto de misión: la fuente con más probabilidad que
-- tenga lugar conocido. -> spawn, registro, tipo, id, lista de spawns, sinCargar
-- (1.7.0: desde una tarea, ceder: un objeto que sueltan cien criaturas eran 22 ms de un jalón)
local function fuenteObjeto(itemId, desde, ceder)
	local C, Lk = CX(), LK()
	-- 1.5.0: sin lugar en los datos de Alfa no es «dentro de una mazmorra»: solo
	-- lo es lo que tiene sus lugares en una (r.instance). Lo demás: no se sabe (falta).
	local item = C.Objeto(itemId)
	if not item then return nil, nil, nil, nil, nil, true end
	-- 1.5.0: la fuente que menos tarda, no solo la más probable: el camino hasta su
	-- lugar más cercano más lo que cuesta juntarlo (100 / % por unos segundos por
	-- intento), como Recoleccion. Así un 20 % al lado gana a un 40 % en otra zona.
	local adentro = false
	local mejor, mejorC, rec, tipo, fid, spawns
	for _, src in ipairs(item.sources or {}) do
		local r, k, id
		if src.type == "drop" and src.npc then r, k, id = C.Pnj(src.npc), "npc", src.npc
		elseif src.type == "object" and src.object then r, k, id = C.ObjetoMundo(src.object), "object", src.object end
		if r and r.instance then adentro = true end
		local p = math.max(1, src.chance or 1)
		local junta = (100 / p) * (k == "npc" and 25 or 20)
		-- (1.7.2: si juntarlo ahí ya tarda más que todo lo del mejor, no se miden sus lugares: un agua que sueltan 262 criaturas)
		if r and r.spawns and #r.spawns > 0 and not r.instance and not (mejor and junta >= mejorC) then
			local s, t = Lk.Cerca(r.spawns, desde, true)
			local c = M.num(t, LEJOS) + junta
			if s and (not mejor or c < mejorC) then
				mejor, mejorC, rec, tipo, fid, spawns = s, c, r, k, id, r.spawns
			end
		end
		if ceder then ceder() end
	end
	-- 1.7.2 (14): nadie lo suelta en el mapa, pero alguien de tu bando lo vende (el más cerca).
	if not mejor and not adentro then
		for _, src in ipairs(item.sources or {}) do
			local r = src.type == "vendor" and C.Pnj(src.npc)
			if r and r.spawns and #r.spawns > 0 and M.BD.LadoBien(r.faction, I.Jugador()) then
				local s, t = Lk.Cerca(r.spawns, desde, true)
				local c = M.num(t, LEJOS)
				if s and (not mejor or c < mejorC) then mejor, mejorC, rec, tipo, fid, spawns = s, c, r, "vendor", src.npc, r.spawns end
			end
			if ceder then ceder() end
		end
	end
	return mejor, rec, tipo, fid, spawns, (mejor == nil and not adentro)
end

-- Las misiones de mazmorra (las que los datos de Alfa ponen en cada una): sus
-- objetivos se hacen DENTRO, aunque el dato del objeto o del PNJ traiga un
-- punto en el mapa de afuera (el cofre del Manuscrito de Lorgalis, en
-- Cavernas de Brazanegra, mandaba la flecha a ese punto). -> clave, nombre
function I.Mazmorra(qid)
	local clave, nombre = M.BD.MazmorraDeMision(qid)
	return clave, nombre
end

-- Si el registro del juego marca la misión como de mazmorra o banda (el
-- "(Calabozo)" junto al nombre): se hace dentro aunque el motor no la liste.
local ETIQUETA_DENTRO = { [81] = true, [62] = true, [88] = true, [89] = true } -- calabozo, banda, banda (10/25)
function I.EtiquetaMazmorra(qid)
	qid = tonumber(qid)
	local QL = C_QuestLog
	if not (qid and QL and QL.GetQuestTagInfo) then return false end
	local ok, info = pcall(QL.GetQuestTagInfo, qid)
	if not (ok and type(info) == "table") then return false end
	local id = tonumber(info.tagID)
	return id ~= nil and ETIQUETA_DENTRO[id] == true
end

-- La entrada de esa mazmorra como punto { map, x, y, f } (o nil).
function I.EntradaMazmorra(clave)
	return M.BD.EntradaMazmorra(clave)
end

-- El primer lugar de sus objetivos, si piden grupo y si algo queda dentro
-- de una mazmorra (sin lugar en el mundo). 1.4.0: el cuarto valor, sinCargar,
-- dice que no se sabe dónde está algo porque los datos no están leídos
-- (no es «dentro»).
function I.Objetivo(e, desde, ceder)
	local C, Lk = CX(), LK()
	local q = C and C.Mision(e.id)
	-- una misión de mazmorra: dentro, con la entrada como lugar
	local mz = I.Mazmorra(e.id)
	if q and mz then
		local entrada = I.EntradaMazmorra(mz)
		return entrada and punto(entrada) or nil, true, true
	end
	if not q then return nil, nil, nil, not I.Cargado("quest") end
	local lugar, grupo, dentro, sinCargar
	for oi, o in ipairs(q.objectives or {}) do
		local s, falta
		if o.type == "item" and M.SinLugar.YaLoTienes(e.id, o.id) then -- (1.7.2: te lo dan al tomarla)
			s = nil
		elseif (o.type == "kill" or o.type == "talk") and o.id then
			local npc = C.Pnj(o.id)
			if npc then
				if npc.instance then dentro = true end
				if o.type == "kill" and grupoDe(npc) then grupo = true end
				s = Lk.Cerca(npc.spawns, desde, true)
				falta = not npc.instance
			else
				falta = true
			end
		elseif o.type == "item" and o.id then
			local rec, _
			s, rec, _, _, _, falta = fuenteObjeto(o.id, desde, ceder)
			if rec and grupoDe(rec) then grupo = true end
		elseif o.type == "object" and o.id then
			local obj = C.ObjetoMundo(o.id)
			s = obj and Lk.Cerca(obj.spawns, desde, true)
			falta = not (obj and obj.instance)
		elseif o.map then
			s = o
		end
		local aparte
		if falta and not s then -- 1.7.2 (14): la zona que marca el juego
			local l
			l, aparte = M.SinLugar.Lugares(e.id, oi)
			s = l and Lk.Cerca(l, desde, true)
		end
		if s and s.map then
			lugar = lugar or punto(s)
		elseif falta and not aparte then
			sinCargar = true
		elseif aparte or falta == false then
			dentro = true
		end
	end
	return lugar, grupo, dentro, sinCargar
end

---------------------------------------------------------------------------
-- Los pasos de una misión, midiendo en línea recta.
---------------------------------------------------------------------------

local SPOTS_CAMPO, SPOTS_AREA, AREA_YARDAS = 6, 10, 250

-- Los lugares donde está el objetivo en el mapa de la meta, el más cercano
-- primero (o en recorrido cuando están desparramados): la flecha los visita.
local function lugares(meta, spawns)
	if not (meta.map and type(spawns) == "table") then return meta end
	local Cp = CP()
	local aMundo = Cp and Cp.MapaAMundo
	if type(aMundo) ~= "function" then return meta end
	local c0, gx, gy = aMundo(meta.map, meta.x, meta.y, meta.f)
	if not c0 then return meta end
	local pts, sx, sy = {}, 0, 0
	for _, s in ipairs(spawns) do
		if s.map == meta.map and marco(s.f) == meta.f and s.x and s.y then
			local c, wx, wy = aMundo(s.map, s.x, s.y, meta.f)
			if c == c0 and wx then
				pts[#pts + 1] = { x = s.x, y = s.y, wx = wx, wy = wy }
				sx, sy = sx + wx, sy + wy
			end
		end
		if #pts >= 40 then break end
	end
	local n = #pts
	if n < 2 then return meta end
	local cx, cy = sx / n, sy / n
	local lejos = 0
	for _, p in ipairs(pts) do lejos = max(lejos, ((p.wx - cx) ^ 2 + (p.wy - cy) ^ 2) ^ 0.5) end
	local area = lejos > AREA_YARDAS
	local function d(a, bx, by) return (a.wx - bx) ^ 2 + (a.wy - by) ^ 2 end
	local orden = {}
	if area then
		local quedan, ax, ay = {}, gx, gy
		for i, p in ipairs(pts) do quedan[i] = p end
		while #quedan > 0 do
			local bi = 1
			for i = 2, #quedan do if d(quedan[i], ax, ay) < d(quedan[bi], ax, ay) then bi = i end end
			local p = table.remove(quedan, bi)
			orden[#orden + 1] = p
			ax, ay = p.wx, p.wy
		end
	else
		for i, p in ipairs(pts) do orden[i] = p end
		table.sort(orden, function(a, b) return d(a, gx, gy) < d(b, gx, gy) end)
	end
	local tope = area and SPOTS_AREA or SPOTS_CAMPO
	local spots = {}
	for i, p in ipairs(orden) do
		if i > tope * 2 then break end
		spots[i] = { x = p.x, y = p.y, r = area and 60 or 30, n = 1, alt = i > tope or nil }
	end
	meta.spots = spots
	if area then meta.spread = true end
	return meta
end
I.Lugares = lugares

local function en(meta, s)
	if s and s.map and s.x and s.y then
		meta.map, meta.x, meta.y, meta.f, meta.z = s.map, s.x, s.y, marco(s.f), s.z
	end
	return meta
end

-- 1.7.0 (R1): dónde más se puede hacer una meta (su criatura u objeto sale en varios lados) | nil
function I.Sitios(g)
	local r
	if g.t == "kill" then r = g.npc and CX().Pnj(g.npc)
	elseif g.t == "interact" then r = g.object and CX().ObjetoMundo(g.object)
	elseif g.t == "collect" and g.fromId then r = (g.fromKind == "npc" or g.fromKind == "vendor") and CX().Pnj(g.fromId) or g.fromKind == "object" and CX().ObjetoMundo(g.fromId) or nil end
	local l = r and not r.instance and r.spawns
	if g.deMeta then l = M.SinLugar.Lugares(g.quest, g.oi) end
	return type(l) == "table" and #l > 1 and l or nil
end
-- La meta, en otro de sus sitios (y sus lugares cercanos, desde ahí).
function I.Mover(g, s)
	g.spots, g.spread = nil, nil
	return lugares(en(g, s), I.Sitios(g))
end

local function metaNpc(t, q, pt)
	local g = { t = t, quest = q.id, title = q.title }
	if pt.kind == "object" then g.object, g.objName = pt.id, pt.name else g.npc, g.npcName = pt.id, pt.name end
	en(g, pt)
	local Lk = LK()
	if Lk and Lk.Altura then
		local z = Lk.Altura(pt.kind == "object" and "object" or "npc", pt.id, pt)
		if z then g.z = z end
	end
	return g
end

-- q: registro de M.BD.Mision. -> { aceptar = meta | nil, objetivos = { meta... }, entregar = meta,
--   dador, objetivo, fin (puntos), grupo, dentro } | nil (sin entrega conocida)
-- (1.7.2: ceder, desde una tarea: lo que sueltan o venden cincuenta se lee en pedacitos)
function I.PasosMision(q, desde, ceder)
	local C, Lk = CX(), LK()
	if not (q and C and Lk) then return nil end
	local p = I.Jugador()
	local dador = finDe(q.start, desde, p)
	local fin = finDe(q["end"], dador or desde, p)
	if not fin then return nil end
	local out = { objetivos = {}, dador = dador, fin = fin }
	local enLog = enRegistro(q.id)
	if dador then
		out.aceptar = metaNpc("accept", q, dador)
	elseif q.start and q.start.item and q.start.item[1] then
		local it = q.start.item[1]
		out.aceptar = { t = "accept", quest = q.id, title = q.title, item = it, itemName = M.NombreObjeto(it) }
	elseif not enLog then
		return nil
	end
	if out.aceptar then
		out.aceptar.minLevel = q.minLevel
		-- (1.5.0: lo que pide antes lo lleva el orden de la ruta; AlfaGuia no usa preAll/preAny)
	end
	local aqui = enLog and desde or dador or desde -- (1.7.0: si ya la llevas, quien la dio ya no cuenta)
	local evento
	for oi, o in ipairs(q.objectives or {}) do
		local n = M.num(o.count, 1)
		local g, falta
		if o.type == "item" and M.SinLugar.YaLoTienes(q.id, o.id) then
			-- 1.7.2 (14): te lo dan al tomarla: no hay nada que buscar, solo entregarla. Si lleva reloj y aún no la tomas,
			-- como antes: no entra sola a una ruta (con otras paradas en medio se te vence).
			if q.limit and not enLog then out.sinCargar = true end
		elseif o.type == "kill" and o.id then
			local npc = C.Pnj(o.id)
			falta = not (npc and npc.instance)
			local nombre = (npc and npc.name) or o.text or format(L["PNJ %d"], o.id)
			local s = npc and Lk.Cerca(npc.spawns, aqui, true)
			g = en({ t = "kill", target = nombre, npc = o.id, tame = o.tame, quest = q.id, oi = oi, count = n, title = q.title, group = grupoDe(npc) }, s)
			lugares(g, npc and npc.spawns)
			if npc and npc.instance then out.dentro = true end
			if g.group then out.grupo = true end
		elseif o.type == "item" and o.id then
			local nombre = (C.Nombre("item", o.id)) or o.text or M.NombreObjeto(o.id)
			local s, rec, tipo, fid, spawns
			s, rec, tipo, fid, spawns, falta = fuenteObjeto(o.id, aqui, ceder)
			g = en({ t = "collect", item = o.id, itemName = nombre, quest = q.id, oi = oi, count = n, title = q.title, group = grupoDe(tipo == "npc" and rec or nil) }, s)
			if rec then g.from, g.fromId, g.fromKind = rec.name, fid, tipo end
			lugares(g, spawns)
			if g.group then out.grupo = true end
		elseif o.type == "talk" and o.id then
			local npc = C.Pnj(o.id)
			falta = not (npc and npc.instance)
			local s = npc and Lk.Cerca(npc.spawns, aqui, true)
			g = en({ t = "talk", npc = o.id, npcName = (npc and npc.name) or o.text or format(L["PNJ %d"], o.id), quest = q.id, oi = oi, title = q.title }, s)
		elseif o.type == "object" and o.id then
			local obj = C.ObjetoMundo(o.id)
			falta = not (obj and obj.instance)
			local s = obj and Lk.Cerca(obj.spawns, aqui, true)
			g = en({ t = "interact", object = o.id, objName = (obj and obj.name) or o.text or L["Objeto"], quest = q.id, oi = oi, count = n, title = q.title }, s)
			lugares(g, obj and obj.spawns)
		else
			evento = evento or o
		end
		if g then
			-- 1.7.2 (14): nadie del mapa lo da, pero el juego marca dónde se hace
			if falta and not g.map then
				local l, aparte = M.SinLugar.Lugares(q.id, oi)
				if l then
					g.deMeta = true
					lugares(en(g, Lk.Cerca(l, aqui, true)), l)
				elseif aparte then
					g.dentroDe, out.campo = M.SinLugar.NombreMapa(aparte)
					if out.campo then out.campo = g.dentroDe else out.mazmorra = g.dentroDe end
					falta = false
				end
			end
			-- sin lugar: dentro de una mazmorra, salvo que falten datos por leer (1.4.0)
			if not g.map then
				if falta then out.sinCargar, g.sinLugar = true, true else out.dentro = true end
			end
			out.objetivos[#out.objetivos + 1] = g
			if g.map and not out.objetivo then out.objetivo = { map = g.map, x = g.x, y = g.y, f = g.f } end
		end
		if ceder then ceder() end -- (1.7.3: cada cosa que pide, en su pedazo)
	end
	if evento then
		local g = en({ t = "complete", quest = q.id, title = q.title, text = evento.text }, evento.map and evento or nil)
		out.objetivos[#out.objetivos + 1] = g
		if g.map and not out.objetivo then out.objetivo = { map = g.map, x = g.x, y = g.y, f = g.f } end
	end
	-- Sin objetivos en el Codex pero con objetivos en tu registro (un dato que
	-- falta): lo que pide el juego, como meta "complete" (el motor muestra sus
	-- líneas del registro). Si no, el plan solo decía "Entrega" y te mandaba
	-- al PNJ con la misión sin terminar.
	if #out.objetivos == 0 and enLog then
		local Cp = CP()
		if Cp and Cp.ObjetivosMision and Cp.ObjetivosMision(q.id) then
			out.objetivos[1] = { t = "complete", quest = q.id, title = q.title }
		end
	end
	-- Misión de mazmorra: lo que pide se consigue dentro; la flecha lleva a la
	-- entrada (nunca al punto de afuera que trae el dato) y queda marcada para
	-- que el plan no la meta sin que la pidas.
	local clave, nombreMz = I.Mazmorra(q.id)
	if clave then
		out.dentro, out.grupo, out.mazmorra = true, true, nombreMz
		local entrada = I.EntradaMazmorra(clave)
		for _, g in ipairs(out.objetivos) do
			g.map, g.x, g.y, g.f, g.z, g.spots, g.spread = nil, nil, nil, nil, nil, nil, nil
			if entrada then en(g, entrada) end
			g.dentroDe = nombreMz
		end
		out.objetivo = entrada and { map = entrada.map, x = entrada.x, y = entrada.y, f = entrada.f } or nil
	end
	out.entregar = metaNpc("turnin", q, fin)
	return out
end

---------------------------------------------------------------------------
-- Profesiones: qué material conviene y dónde se junta
---------------------------------------------------------------------------

-- { itemId, habilidad desde la que conviene }, de menor a mayor.
I.MATERIALES = {
	[186] = { { 2770, 1 }, { 2771, 65 }, { 2772, 125 }, { 3858, 175 }, { 10620, 245 } }, -- Minería
	[182] = { { 2447, 1 }, { 785, 50 }, { 2450, 70 }, { 2453, 100 }, { 3355, 115 }, { 3356, 125 }, { 3357, 150 },
		{ 3818, 160 }, { 3821, 170 }, { 4625, 205 }, { 8838, 230 }, { 8846, 250 }, { 13463, 270 }, { 13465, 280 } }, -- Herboristería
	[393] = { { 2318, 1 }, { 2319, 100 }, { 4234, 150 }, { 4304, 200 }, { 8170, 250 } }, -- Desuello
}
-- Sin profesión de recolección: tela, por tu nivel.
I.TELAS = { { 2589, 1 }, { 2592, 15 }, { 4306, 25 }, { 4338, 35 }, { 14047, 48 } }
I.PROFESIONES = { 186, 182, 393 }

local function mejorDe(lista, valor)
	local id = lista[1][1]
	for _, par in ipairs(lista) do
		if valor >= par[2] then id = par[1] end
	end
	return id
end

-- -> itemId, línea de habilidad (nil para tela)
function I.MaterialSugerido()
	local Cp = CP()
	for _, linea in ipairs(I.PROFESIONES) do
		local rango = Cp and Cp.RangoOficio and Cp.RangoOficio(linea)
		if type(rango) == "number" then return mejorDe(I.MATERIALES[linea], rango), linea end
	end
	return mejorDe(I.TELAS, I.Jugador().level), nil
end

-- La línea de habilidad que recoge un material de la tabla, si es uno.
function I.LineaDe(itemId)
	for linea, lista in pairs(I.MATERIALES) do
		for _, par in ipairs(lista) do
			if par[1] == itemId then return linea end
		end
	end
	return nil
end

-- Los materiales que se ofrecen en el editor (los de tus profesiones y tela).
function I.MaterialesOfrecidos()
	local out, Cp = {}, CP()
	for _, linea in ipairs(I.PROFESIONES) do
		local rango = Cp and Cp.RangoOficio and Cp.RangoOficio(linea)
		if type(rango) == "number" then
			for _, par in ipairs(I.MATERIALES[linea]) do out[#out + 1] = { item = par[1], desde = par[2], linea = linea } end
		end
	end
	for _, par in ipairs(I.TELAS) do out[#out + 1] = { item = par[1], nivel = par[2] } end
	return out
end

-- Dónde juntar un material: la fuente que menos tarda (nodos de mineral o
-- hierba, o bichos que lo sueltan), con todos sus lugares de ese mapa.
-- -> { map, x, y, f, spots, spread, from, fromId, fromKind } | nil
function I.Recoleccion(itemId, desde)
	local C, Lk = CX(), LK()
	local item = C and C.Objeto(itemId, true) -- (los materiales vienen del catálogo de Alfa)
	if not (item and Lk) then return nil end
	local nivel = I.Jugador().level
	local mejor, costo
	local nodos = {}
	for _, src in ipairs(item.sources or {}) do
		local r, k, id, p
		if src.type == "object" and src.object and (src.chance == nil or src.chance >= 25) then
			r, k, id, p = C.ObjetoMundo(src.object), "object", src.object, src.chance or 100
		elseif src.type == "drop" and src.npc and (src.chance or 0) >= 5 and not src.instance then
			local npc = C.Pnj(src.npc)
			if npc and not npc.instance and not grupoDe(npc) and M.num(npc.level, nivel) <= nivel + 2 then
				r, k, id, p = npc, "npc", src.npc, src.chance
			end
		end
		if r and r.spawns and #r.spawns > 0 then
			local s, t = Lk.Cerca(r.spawns, desde, true)
			t = M.num(t, LEJOS)
			local c = t + (k == "npc" and (100 / p) * 25 or (100 / p) * 20)
			if s and (not costo or c < costo) then
				mejor, costo = { s = s, rec = r, kind = k, id = id }, c
			end
			if k == "object" then nodos[#nodos + 1] = r end
		end
	end
	if not mejor then return nil end
	local s = mejor.s
	local lugar = { map = s.map, x = s.x, y = s.y, f = marco(s.f), from = mejor.rec.name, fromId = mejor.id, fromKind = mejor.kind }
	-- Los nodos de todas las vetas o plantas de ese material, no solo una.
	local todos = mejor.rec.spawns
	if mejor.kind == "object" and #nodos > 1 then
		todos = {}
		for _, r in ipairs(nodos) do
			for _, sp in ipairs(r.spawns) do todos[#todos + 1] = sp end
		end
	end
	lugares(lugar, todos)
	if lugar.spots and not lugar.spread and #lugar.spots > 2 then lugar.spread = true end
	return lugar
end

-- ¿Hay misiones de clase cerca de tu nivel? (para la plantilla de Alfa)
function I.HayClase()
	local idx = I.Listo()
	if not idx then return false end
	local nivel = I.Jugador().level
	for _, e in ipairs(idx.lista) do
		if e.clase and not hecha(e.id) and e.lvl <= nivel + 4 and (e.min or 1) <= nivel + 2 then return true end
	end
	return false
end
