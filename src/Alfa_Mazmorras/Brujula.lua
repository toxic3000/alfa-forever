-- Alfa - Mazmorras: el mapa y la brújula de la mazmorra (1.4.3). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «quiero ver las mazmorras como un mapa, como en Zelda
-- Ocarina of Time: un mapa y una brújula a la vez, que te diga dónde estás,
-- dónde están los jefes y el camino por el que hay que ir». Idea propia de
-- Alfa (nada de código, arte ni datos de otros addons).
--
-- Lo que el juego da (referencia/, EncounterJournalDocumentation.lua):
--   * C_EncounterJournal.GetEncountersOnMap(uiMapID) -> { encounterID, mapX,
--     mapY }: dónde va cada jefe en el plano de ese piso (lo mismo que el
--     mapa del juego). Los jefes de Alfa traen su encuentro (D.Jefes: j.encuentro),
--     así que cada pin sabe su orden y si ya cayó.
--   * Dentro de las mazmorras el juego casi nunca da tu posición. Alfa no la
--     inventa; la acerca así, de lo más seguro a lo menos:
--       1. tu posición, si el juego la da («tú»);
--       2. la sala en la que estás (GetSubZoneText), si Alfa ya sabe dónde
--          queda: se aprende sola al empezar una pelea contra un jefe (el
--          jefe está en esa sala) o cuando el juego da tu posición («sala»);
--       3. el tramo del camino entre el último jefe que cayó y el siguiente
--          («camino»).
--   * La brújula: una placa chica con el siguiente jefe, cuántos van, la sala
--     y una flecha. Con tu posición y tu rumbo la flecha apunta de verdad
--     hacia él; si no, apunta en el plano (con el norte arriba) desde donde
--     Alfa cree que vas. Un clic abre el mapa. Se mueve con «Acomodar».
--   * La tecla del mapa (M) dentro de una mazmorra abre el mapa de Alfa
--     (ajuste mazmorras.mapaConM); Alt + esa tecla abre el del juego. Las
--     teclas se ponen y se quitan solo fuera de combate.
--   Bj.Pines(mapa, key) ; Bj.Donde(s, pines) ; Bj.Rumbo(desde, hacia) ;
--   Bj.Sala() ; Bj.Pintar() ; Bj.Visible()
--
-- 1.4.5 (plan 1.4.4, mejoras 3, 4, 6-10):
--   * 4. Fuera de la mazmorra, si la tecla del mapa sigue abriendo el de Alfa,
--     se devuelve sola y se anota (Bj.RevisarTecla). Si el jugador cambia la
--     tecla del mapa de lugar (UPDATE_BINDINGS con otra tecla), se vuelve a poner.
--   * 6. El consejo del siguiente jefe para tu papel en la ayuda de la brújula
--     (AlfaMazmorras.ConsejoJefe, AntesDelJefe.lua).
--   * 7. La entrada: la de los datos de Alfa o la que aprendió (MapaDentro.lua).
--     Bj.Entrada(mapa) -> x, y, fuente
--   * 8. Aro propio (Media/brujula-aro, tools/brujula.py) con N/O/S/E como
--     texto del Kit; con tu rumbo, el aro y las letras giran contigo.
--   * 9. Pisos: «Sube» / «Baja». Botón «Ver ese piso» abre el mapa en ese piso.
--
-- 1.7.0 (M10): fuera lo que en Forever nunca corre (el juego no trae ni un plano de
--   mazmorra, ni sus pasos, ni sus entradas): la revisión de los jefes del juego, la entrada por
--   su mapa, los pasos entre pisos y las salas de la hermandad (SalasManada.lua). Se queda
--   Bj.DelJuego (lo leen Aprender.lua y Vuelta.lua): la puerta por si el juego trae planos un día.
--   En cambio, la sala en la que peleas con un jefe se aprende ya en el plano de Alfa.
--
-- 1.5.7 (plano, analisis-mapa.md H1-H3, H7; analisis-seguimiento.md H4/P2, H5/P5):
--   * Forever no trae planos: la brújula apunta en el plano de Alfa (MapaDentro.lua,
--     Md.PlanoPropio: sus «pisos» llevan números negativos) desde el último jefe
--     vencido o la entrada; «sube» o «baja» por la altura de los jefes.
--   * Honesta: «¡Ya cayeron todos los jefes!» solo si de verdad se sabe cuántos son y
--     cayeron en ESTA vuelta (M.Vuelta, Vuelta.lua del equipo de la vuelta; sin ella,
--     lo de siempre). Sin total: «Alfa aprende sus jefes al pelear con ellos: llevas N».
--     Sin rumbo, el aro se va y queda la medalla con el número del siguiente jefe.
--     Bj.Cuenta(key) -> vencidos, total | nil, aprendiendo ; Bj.Siguiente(key) -> jefe, i
--     Bj.Vencido(key, jefe) -> bool
--   * Rastreador compacto de la vuelta: «18:32 · récord 13:09 · misiones 1 de 3» (ajuste
--     mazmorras.brujulaVuelta), el reloj cada segundo solo con la placa a la vista; al
--     pasar el ratón (fuera de combate) sus jefes, tus misiones de ahí y la hora.
--   * La M solo se toma si hay un plano que enseñar (Md.HayPlano); sin plano, un clic en
--     la brújula abre sus jefes.
--   * Sonda (H7): si el juego da tu posición dentro de la instancia (UnitPosition), se
--     anota una vez por mazmorra (AlfaNucleoDB.mazmorras.sonda) y Alfa aprende dónde
--     empieza cada pelea y dónde apareces (el plano de las de Forever). /alfa confirmar.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local floor, max, min, sqrt, pi = math.floor, math.max, math.min, math.sqrt, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local ESP = K.ESP

local Bj = {}
M.Brujula = Bj

local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function opt(k) return N.Get(D.ID, k) ~= false end
local function esPropio(mapa) return type(mapa) == "number" and mapa < 0 end

-- 1.5.7: el rastreador compacto de la vuelta en la placa (P2), de fábrica prendido.
if N.Fabrica then N.Fabrica(D.ID or "mazmorras", { brujulaVuelta = true }) end

---------------------------------------------------------------------------
-- 1.5.7 (H3, P1): los jefes de ESTA vuelta
---------------------------------------------------------------------------
-- M.Vuelta (Vuelta.lua, equipo de la vuelta) sabe qué cayó en esta vuelta; sin
-- ella, lo de siempre (D.Vencido / D.Cuenta). El total solo cuando de verdad se
-- sabe: en una de Forever, lo que dijo el juego o tus vueltas, nunca «los que ya conoces».
local function vuelta()
	local x = M.Vuelta
	return type(x) == "table" and x or nil
end

function Bj.Vencido(key, j)
	if type(key) ~= "string" or type(j) ~= "table" then return false end
	local x = vuelta()
	if x and type(x.Vencido) == "function" then
		local ok, r = pcall(x.Vencido, key, j.id)
		if ok then return r and true or false end
	end
	return D.Vencido(key, j.id) ~= nil
end

-- -> vencidos, total | nil (no se sabe), aprendiendo (una de Forever que Alfa aún aprende)
function Bj.Cuenta(key)
	if type(key) ~= "string" then return 0, nil, false end
	local x = vuelta()
	if x and type(x.Cuenta) == "function" then
		local ok, v, t, ap = pcall(x.Cuenta, key)
		if ok and type(v) == "number" then
			t = tonumber(t)
			return v, (t and t > 0) and t or nil, ap and true or false
		end
	end
	local v, t = D.Cuenta(key)
	local deDatos = false
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and not j.aprendido then deDatos = true break end
	end
	if deDatos then return v, (t and t > 0) and t or nil, false end
	-- (sin datos: el total solo si se sabe de verdad; con tres de cuatro, el tercero no es el último)
	local sabido = D.TotalAprendido and D.TotalAprendido(key, true) or nil
	if sabido and sabido < v then sabido = nil end
	return v, (sabido and sabido > 0) and sabido or nil, true
end

-- 1.7.8 (mapa): cuándo cayó un jefe en ESTA vuelta -> segundos desde que empezó la vuelta, hace cuántos
-- segundos | nil (no ha caído en esta vuelta, o la vuelta no lo sabe).
Bj.RECIEN = 120 -- segundos: tras vencer a un jefe, «estás por aquí» es su lugar
function Bj.CuandoCayo(key, j)
	local x = vuelta()
	if type(key) ~= "string" or type(j) ~= "table" or not (x and x.Vencido and x.De) then return nil end
	local ok, r = pcall(x.Vencido, key, j)
	if not ok or type(r) ~= "table" or not tonumber(r.t) then return nil end
	local v = x.De(key)
	local inicio = v and tonumber(v.inicio)
	local ahora = D.Ahora and D.Ahora() or (time and time()) or 0
	return inicio and math.max(0, r.t - inicio) or nil, math.max(0, ahora - r.t)
end

-- El siguiente jefe en esta vuelta -> jefe, índice | nil
function Bj.Siguiente(key)
	if type(key) ~= "string" then return nil end
	local x = vuelta()
	if x and type(x.Siguiente) == "function" then
		local ok, j, i = pcall(x.Siguiente, key)
		if ok and (j == nil or type(j) == "table") then return j, i end
	end
	for i, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and not Bj.Vencido(key, j) then return j, i end
	end
	return nil
end

---------------------------------------------------------------------------
-- Los jefes en el plano
---------------------------------------------------------------------------
local function nombreEncuentro(id)
	local f = rawget(_G, "EJ_GetEncounterInfo")
	if type(f) ~= "function" or type(id) ~= "number" then return nil end
	local ok, nombre = pcall(f, id)
	if not ok or type(nombre) ~= "string" or secreto(nombre) or nombre == "" then return nil end
	return nombre
end

-- 1.4.4 (revisión): el número del diario NO es el del encuentro
-- (ENCOUNTER_START y los jefes de Alfa usan este): va 7.º en EJ_GetEncounterInfo.
local function deEncuentro(id)
	local f = rawget(_G, "EJ_GetEncounterInfo")
	if type(f) ~= "function" or type(id) ~= "number" then return nil end
	local ok, _, _, _, _, _, _, dId = pcall(f, id)
	if not ok then return nil end
	return N.LeerNumero(dId)
end

-- Los encuentros del juego en ese plano -> { { encuentro (diario), dungeon (encuentro), x, y } }
function Bj.DelJuego(mapa)
	local out = {}
	local EJ = rawget(_G, "C_EncounterJournal")
	if esPropio(mapa) or not (type(mapa) == "number" and type(EJ) == "table" and type(EJ.GetEncountersOnMap) == "function") then return out end
	local ok, lista = pcall(EJ.GetEncountersOnMap, mapa)
	if not ok or type(lista) ~= "table" then return out end
	for _, e in ipairs(lista) do
		if type(e) == "table" then
			local id, x, y = N.LeerNumero(e.encounterID), N.LeerNumero(e.mapX), N.LeerNumero(e.mapY)
			if id and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then out[#out + 1] = { encuentro = id, dungeon = deEncuentro(id), x = x, y = y } end
		end
	end
	return out
end

local function bajo(s) return type(s) == "string" and s:lower() or "" end

-- Los pines de un piso, en orden -> { { nombre, x, y, orden, vencido, siguiente, final, aprendido,
--   jefe, diario, dungeon } } (diario/dungeon: los números del juego, solo en los que marca el juego)
-- 1.4.4: se arman una vez por cuadro y por mazmorra (arrastrar el mapa repinta en cada cuadro).
local cache = { t = nil, por = {} }
local armarPines
function Bj.Pines(mapa, key)
	local ahora = GetTime and GetTime() or 0
	local v = type(key) == "string" and Bj.Cuenta(key) or 0
	if cache.t ~= ahora then cache.t, cache.por = ahora, {} end
	local k = tostring(mapa) .. "|" .. tostring(key) .. "|" .. tostring(v) .. "|" .. tostring(D.Historia and D.Historia())
	local c = cache.por[k]
	if not c then c = armarPines(mapa, key) cache.por[k] = c end
	return c
end
function Bj.OlvidarPines() cache.t, cache.por = nil, {} end

armarPines = function(mapa, key)
	local out = {}
	if type(mapa) ~= "number" then return out end
	local jefes = type(key) == "string" and D.Jefes(key) or {}
	local porEnc, porNombre = {}, {}
	local final, ultimoOrden = nil, 0
	for i, j in ipairs(jefes) do
		if not j.rol then
			if type(j.encuentro) == "number" then porEnc[j.encuentro] = j end
			if type(j.nombre) == "string" then porNombre[bajo(j.nombre)] = j end
			local o = tonumber(j.orden) or i
			if o >= ultimoOrden then ultimoOrden, final = o, j end
		end
	end
	-- 1.5.7 (P1): el siguiente y los vencidos de ESTA vuelta (M.Vuelta, si está).
	local sig = key and Bj.Siguiente(key) or nil
	local vistos = {}
	local function poner(j, nombre, x, y, i, aprendido)
		-- (1.7.8: sin nombre, «Jefe N» como en la brújula, nunca «?»)
		local p = { nombre = (j and j.nombre) or nombre or (j and format(L["Jefe %d"], j.indice or tonumber(j.orden) or i)) or "?", x = x, y = y, aprendido = aprendido or nil }
		p.orden = j and (tonumber(j.orden) or j.indice) or (100 + i)
		vistos[bajo(p.nombre)] = true
		-- En modo historia el nombre de un jefe que aún no vences no se adelanta
		-- (igual que el camino de jefes de abajo: «Jefe 2»).
		if j and key and D.Descubierto and not D.Descubierto(key, j) then p.nombre = format(L["Jefe %d"], j.indice or p.orden) p.oculto = true end
		p.vencido = j and key and Bj.Vencido(key, j) or false
		p.siguiente = j ~= nil and sig ~= nil and j.id == sig.id or false
		p.final = j ~= nil and final ~= nil and j.id == final.id or false
		p.jefe = j
		out[#out + 1] = p
	end
	-- 1.5.7 (H2): el plano de Alfa (MapaDentro.lua, Md.PlanoPropio): sus jefes con su
	-- lugar; en un plano por niveles, los de los otros niveles van tenues.
	if esPropio(mapa) then
		local Md = M.MapaDentro
		if Md and Md.PlanoDe and key then Md.PlanoDe(key) end
		local pp, vista
		if Md and Md.VistaPropia then pp, vista = Md.VistaPropia(mapa) end
		if not (pp and pp.key == key) then return out end
		local antes
		for i, j in ipairs(jefes) do
			local q = not j.rol and pp.jefes[j.id]
			if q and (pp.comun or q.vista == vista.i) then
				poner(j, j.nombre, q.x, q.y, i, q.de == "aprendido")
				local p = out[#out]
				p.z, p.propio = q.z, true
				p.invocado = q.de == "invocado" or nil -- (1.7.0, M5)
				p.de = q.de -- (1.7.8, mapa: "tuyo" | "marca" | "datos" | "aprendido" | "invocado")
				p.cayo = Bj.CuandoCayo(key, j)
				if pp.comun and q.vista ~= vista.i then
					p.tenue = true
					p.nivelNombre = pp.vistas[q.vista] and pp.vistas[q.vista].nombre or nil
				end
				if antes and antes.z and q.z and math.abs(q.z - antes.z) > 12 then p.altura = q.z > antes.z and "sube" or "baja" end
				antes = q
			end
		end
		table.sort(out, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.nombre < b.nombre end)
		return out
	end
	for i, e in ipairs(Bj.DelJuego(mapa)) do
		local nombre = nombreEncuentro(e.encuentro)
		-- 1.4.7 (C41): el número del diario (e.encuentro) no se compara con el
		-- del encuentro de los jefes de Alfa: solo si el juego no dio el del
		-- encuentro, y después del nombre (otro jefe puede tener ese número).
		local j = (e.dungeon and porEnc[e.dungeon]) or (nombre and porNombre[bajo(nombre)])
			or (not e.dungeon and porEnc[e.encuentro]) or nil
		poner(j, nombre, e.x, e.y, i)
		-- 1.4.6 (mapa): sus dos números, para su botín y su modelo (PinJefe.lua).
		out[#out].diario, out[#out].dungeon = e.encuentro, e.dungeon
	end
	-- Los que Alfa aprendió al pelear (1.4.0) y el juego no marca.
	local Md = M.MapaDentro
	for i, a in ipairs(Md and Md.Jefes and Md.Jefes(mapa) or {}) do
		if not vistos[bajo(a.nombre)] then poner(porNombre[bajo(a.nombre)], a.nombre, a.x, a.y, 50 + i, true) end
	end
	-- 1.5.6 (F4): los jefes de una mazmorra de Forever con su lugar aprendido en este plano
	-- (Aprender.lua: por su encuentro, aunque su nombre llegue secreto).
	local puestos = {}
	for _, p in ipairs(out) do if p.jefe then puestos[p.jefe] = true end end
	for i, j in ipairs(jefes) do
		local l = j.lugar
		if type(l) == "table" and l.ui == mapa and not puestos[j] and not (j.nombre and vistos[bajo(j.nombre)]) then
			poner(j, j.nombre, l.x, l.y, 70 + i, true)
			out[#out].dungeon = j.encuentro
		end
	end
	table.sort(out, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.nombre < b.nombre end)
	return out
end

---------------------------------------------------------------------------
-- Las salas: dónde quedan (se aprende solo)
---------------------------------------------------------------------------
local TOPE_SALAS = 40

function Bj.Sala()
	local f = rawget(_G, "GetSubZoneText")
	if type(f) ~= "function" then return nil end
	local ok, s = pcall(f)
	if not ok or type(s) ~= "string" or secreto(s) or s == "" then return nil end
	return s
end

local function salas(mapa)
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.salas) ~= "table" then d.salas = {} end
	if type(mapa) ~= "number" then return nil end
	if type(d.salas[mapa]) ~= "table" then d.salas[mapa] = {} end
	return d.salas[mapa]
end

function Bj.AprenderSala(mapa, sala, x, y)
	if type(sala) ~= "string" or sala == "" or type(x) ~= "number" or type(y) ~= "number" then return false end
	local t = salas(mapa)
	if not t then return false end
	if not t[sala] then
		local n = 0
		for _ in pairs(t) do n = n + 1 end
		if n >= TOPE_SALAS then return false end
	end
	t[sala] = { x = floor(x * 1000 + 0.5) / 1000, y = floor(y * 1000 + 0.5) / 1000 }
	return true
end

-- -> x, y | nil
function Bj.LugarSala(mapa, sala)
	local t = type(sala) == "string" and salas(mapa)
	local p = t and t[sala]
	if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then return tonumber(p.x), tonumber(p.y) end
	return nil
end

---------------------------------------------------------------------------
-- 1.4.5 (7): la entrada de la mazmorra
---------------------------------------------------------------------------
-- (la de sus datos por dentro, o la que aprendió: Md.PlanoPropio) -> x, y, "datos" | nil
function Bj.Entrada(mapa)
	if not esPropio(mapa) then return nil end
	local Md = M.MapaDentro
	local pp, vista
	if Md and Md.VistaPropia then pp, vista = Md.VistaPropia(mapa) end
	local e = vista and vista.entrada or (pp and pp.entrada)
	if e then return e.x, e.y, "datos" end
	return nil
end

-- Al entrar a una mazmorra (no al recargar ni al conectarte dentro).
function Bj.AlEntrar()
	-- 1.5.7 (H7): ¿el juego da tu posición dentro? (y, si la da, dónde apareces)
	pcall(Bj.Sonda, "entrada")
	local Md = M.MapaDentro
	local s = Md and Md.Leer()
	return s ~= nil and s.dentro and s.mapa ~= nil and Bj.Entrada(s.mapa) ~= nil or false
end

---------------------------------------------------------------------------
-- Dónde vas y hacia dónde
---------------------------------------------------------------------------
-- s = Md.Leer() ; pines = Bj.Pines(s.ver, s.key)
-- -> { x, y, fuente = "tu" | "sala" | "camino" } | nil
function Bj.Donde(s, pines)
	if not (s and s.ver) then return nil end
	if s.x and s.y and s.ver == s.mapa then return { x = s.x, y = s.y, fuente = "tu" } end
	if s.ver == s.mapa then
		local x, y = Bj.LugarSala(s.mapa, Bj.Sala())
		if x then return { x = x, y = y, fuente = "sala" } end
	end
	-- 1.4.4 (revisión): en un piso donde no estás, no se inventa por dónde vas.
	if s.mapa and s.ver ~= s.mapa then return nil end
	-- Entre el último que cayó y el siguiente (en este piso).
	-- (revisión 1.7.8: con jefes vencidos fuera de orden, «antes» es el vencido justo antes del
	-- siguiente en su orden; antes era el último de la lista y la huella salía detrás del siguiente,
	-- mientras el texto decía «Vas entre el jefe 2 y el 3»)
	local antes, despues
	for _, p in ipairs(pines or {}) do
		if p.siguiente then despues = p end
	end
	local od = despues and tonumber(despues.orden)
	for _, p in ipairs(pines or {}) do
		if p.vencido then
			local o = tonumber(p.orden)
			if not (od and o) then
				if not od then antes = p end
			elseif o < od and (not antes or (tonumber(antes.orden) or -1) < o) then
				antes = p
			end
		end
	end
	-- 1.7.8 (mapa, «que me diga dónde estoy»): recién vencido (Bj.RECIEN), sigues junto a ese jefe.
	local _, hace = Bj.CuandoCayo(s.key, antes and antes.jefe)
	if antes and hace and hace <= Bj.RECIEN then return { x = antes.x, y = antes.y, fuente = "jefe", jefe = antes } end
	if antes and despues then return { x = (antes.x + despues.x) / 2, y = (antes.y + despues.y) / 2, fuente = "camino" } end
	if antes and not despues then return { x = antes.x, y = antes.y, fuente = "jefe", jefe = antes } end
	-- 1.4.5 (7): nadie cayó en este piso todavía: el camino empieza en la entrada.
	if not antes then
		local ex, ey = Bj.Entrada(s.ver)
		if ex then return { x = ex, y = ey, fuente = "entrada" } end
	end
	return nil
end

-- ¿El otro piso queda arriba o abajo? -> "sube" | "baja" | nil (no se sabe)
function Bj.HaciaPiso(s, destino)
	local aqui, alla
	for _, p in ipairs(s and s.pisos or {}) do
		if p.mapa == s.mapa then aqui = p end
		if p.mapa == destino then alla = p end
	end
	if not (aqui and alla) or aqui.altura == alla.altura then return nil end
	return alla.altura > aqui.altura and "sube" or "baja"
end

-- El rumbo en el plano (el norte arriba): ángulo para SetRotation (0 = arriba,
-- crece al girar a la izquierda, como GetPlayerFacing) y su nombre.
local RUMBOS = { "al norte", "al noroeste", "al oeste", "al suroeste", "al sur", "al sureste", "al este", "al noreste" }
-- 1.5.7: ax, ay (opcional): la proporción del plano (ancho y alto, el mayor = 1), para
-- que el rumbo salga bien en un plano que no es cuadrado (el de Alfa).
function Bj.Rumbo(desde, hacia, ax, ay)
	if not (desde and hacia) then return nil end
	local dx, dy = (hacia.x - desde.x) * (ax or 1), (hacia.y - desde.y) * (ay or 1)
	if dx * dx + dy * dy < 0.0004 then return nil, L["aquí mismo"], 0 end
	local ang = atan2(-dx, -dy)
	if ang < 0 then ang = ang + 2 * pi end
	local i = floor((ang + pi / 8) / (pi / 4)) % 8 + 1
	return ang, L[RUMBOS[i]], sqrt(dx * dx + dy * dy)
end

local function rumboJugador()
	local f = rawget(_G, "GetPlayerFacing")
	if type(f) ~= "function" then return nil end
	local ok, r = pcall(f)
	if not ok then return nil end
	return N.LeerNumero(r)
end

-- El siguiente jefe en cualquier piso -> pin, piso (nombre) | nil
local function siguienteEn(s)
	for _, p in ipairs(s.pisos or {}) do
		for _, pin in ipairs(Bj.Pines(p.mapa, s.key)) do
			-- (1.5.7: en el plano de Alfa por niveles, el de otro nivel va tenue en cada uno: cuenta el suyo)
			if pin.siguiente and not pin.tenue then return pin, p end
		end
	end
	return nil
end

-- 1.5.7: la proporción de un plano de Alfa (para Bj.Rumbo) -> ax, ay | nil
local function proporcion(mapa)
	local Md = M.MapaDentro
	local _, v
	if esPropio(mapa) and Md and Md.VistaPropia then _, v = Md.VistaPropia(mapa) end
	local c = v and v.caja
	if not c then return nil end
	local m = math.max(c.ancho, c.alto)
	return c.ancho / m, c.alto / m
end
Bj.Proporcion = proporcion

-- Todo lo que dice la brújula -> { nombre, cuenta, total, sala, texto, flecha (ángulo) | nil, real,
--   cara (tu rumbo, si es real), consejo, papel, piso ("sube" | "baja" | "otro"), pisoMapa, pisoNombre }
local function textoDesde(fuente, nombre)
	if fuente == "camino" or fuente == "jefe" then return format(L["Desde el último jefe, el siguiente queda %s."], nombre) end
	if fuente == "entrada" then return format(L["Desde la entrada, el siguiente jefe queda %s."], nombre) end
	-- (1.5.7: con tu posición pero sin tu rumbo)
	if fuente == "tu" then return format(L["Desde donde estás, el siguiente jefe queda %s."], nombre) end
	return format(L["En el mapa, queda %s de esta sala."], nombre)
end

function Bj.Leer(s)
	s = s or (M.MapaDentro and M.MapaDentro.Leer())
	local r = {}
	if not (s and s.dentro and s.key) then return nil end
	r.key = s.key
	-- 1.5.7 (H3, P1): la cuenta de ESTA vuelta, con el total solo si se sabe.
	r.vencidos, r.total, r.aprendiendo = Bj.Cuenta(s.key)
	r.sala = Bj.Sala()
	local sig, idx = Bj.Siguiente(s.key)
	r.sig, r.indice = sig, sig and (sig.indice or idx) or nil
	r.nombre = sig and sig.nombre or nil
	if sig and D.Descubierto and not D.Descubierto(s.key, sig) then r.nombre = format(L["Jefe %d"], sig.indice or idx or 1) end
	if sig and not r.nombre then r.nombre = format(L["Jefe %d"], sig.indice or idx or 1) end
	-- 1.7.8 (mapa): su PNJ, para su cara en la medalla (no en modo historia si aún no lo descubres).
	-- Sin cargar los datos de Alfa por esto (la placa se pinta al entrar): con ellos ya cargados, los
	-- datos o lo aprendido (Pj.Npc); si no, el de su lista.
	if sig and not (D.Descubierto and not D.Descubierto(s.key, sig)) then
		local AD, Pj = rawget(_G, "AlfaDatos"), M.PinJefe
		if AD and AD.Listo and AD.Listo() and Pj and Pj.Npc then
			local ok, npc = pcall(Pj.Npc, { jefe = sig, nombre = sig.nombre })
			r.npc = ok and tonumber(npc) or nil
		else
			r.npc = tonumber(sig.npc)
		end
	end
	if not sig then
		-- 1.5.7 (H3): «¡Ya cayeron todos!» solo si de verdad se sabe cuántos son y cayeron todos.
		if r.total and r.vencidos >= r.total then
			r.todos = true
			r.texto = L["¡Ya cayeron todos los jefes!"]
		elseif r.total then
			r.texto = L["Alfa aún no conoce a los que faltan: los aprende al pelear con ellos."]
		elseif r.vencidos > 0 then
			r.texto = format(L["Alfa aprende sus jefes al pelear con ellos: llevas %d."], r.vencidos)
		else
			r.texto = L["Alfa aprende sus jefes al pelear con ellos."]
		end
		return r
	end
	-- 1.4.5 (6): lo que te toca ante él (en la ayuda de la placa).
	local Aj = M.AntesDelJefe
	if Aj and Aj.ConsejoJefe then
		local ok, c, papel = pcall(Aj.ConsejoJefe, s.key, sig)
		if ok and c then r.consejo, r.papel = c, papel end
	end
	local pin, piso = siguienteEn(s)
	if not pin then
		-- 1.5.7 (H1): sin plano (o sin el lugar de este jefe), nada de «el juego no marca»: el orden.
		if s.propio or not s.arte then
			r.texto = L["Alfa aún no sabe dónde está este jefe: sigue el orden de sus jefes."]
			r.sinLugar = true
		else
			r.texto = L["El juego no marca a este jefe en el plano: sigue el camino de jefes."]
		end
		return r
	end
	local ax, ay = proporcion(s.mapa)
	if s.mapa and piso and piso.mapa ~= s.mapa then
		-- 1.4.5 (9): sube o baja.
		r.pisoMapa, r.pisoNombre = piso.mapa, piso.nombre or "?"
		r.piso = Bj.HaciaPiso(s, piso.mapa) or (piso.tipo == "ala" and "ala") or "otro"
		r.texto = r.piso == "sube" and format(L["Sube: el siguiente jefe está arriba, en %s."], r.pisoNombre)
			or r.piso == "baja" and format(L["Baja: el siguiente jefe está abajo, en %s."], r.pisoNombre)
			or r.piso == "ala" and format(L["El siguiente jefe está en otra parte de la mazmorra: %s."], r.pisoNombre)
			or format(L["Está en otro piso: %s."], r.pisoNombre)
		return r
	end
	local pines = Bj.Pines(s.mapa, s.key)
	local donde = Bj.Donde({ ver = s.mapa, mapa = s.mapa, x = s.x, y = s.y, key = s.key }, pines)
	if not donde then
		r.texto = L["Ve hacia la marca del siguiente jefe en el mapa."]
		return r
	end
	local ang, nombre = Bj.Rumbo(donde, pin, ax, ay)
	if not ang then
		r.texto = L["Lo tienes muy cerca."]
		return r
	end
	local cara = donde.fuente == "tu" and rumboJugador() or nil
	if cara then
		r.flecha, r.real, r.cara, r.ang = ang - cara, true, cara, ang
		r.texto = format(L["Sigue la flecha: está %s."], nombre)
	else
		r.flecha = ang
		r.texto = textoDesde(donde.fuente, nombre)
	end
	-- 1.5.7 (H2): en el plano de Alfa, «sube» o «baja» por la altura (de donde vienes al siguiente).
	if s.propio and pin.z then
		local z0
		if donde.fuente == "tu" then
			local Md = M.MapaDentro
			if Md and Md.VistaDondeEstas then
				local _, _, _, zz = Md.VistaDondeEstas(s.propio)
				z0 = zz
			end
		elseif donde.fuente == "entrada" then
			z0 = s.propio.entrada and s.propio.entrada.z
		else
			for _, p in ipairs(pines) do if p.vencido and p.z then z0 = p.z end end
		end
		if z0 and math.abs(pin.z - z0) > 12 then
			r.altura = pin.z > z0 and "sube" or "baja"
			r.texto = r.texto .. " " .. (r.altura == "sube" and L["Hay que subir."] or L["Hay que bajar."])
		end
	end
	return r
end
---------------------------------------------------------------------------
-- La placa de la brújula
---------------------------------------------------------------------------
local placa
local ANCHO, ALTO = 300, 68
-- 1.4.5 (8): el aro propio (tools/brujula.py) y la flecha más grande.
Bj.ARO, Bj.FLECHA = 56, 32
Bj.MEDALLA = 40 -- 1.5.7 (H3): la medalla del siguiente jefe cuando no hay rumbo
Bj.RADIO_LETRAS = 0.80 -- (fracción del medio aro: el mismo RADIO_LETRAS de tools/brujula.py)
Bj.TEXTURA_ARO = "Interface\\AddOns\\Alfa_Mazmorras\\Media\\brujula-aro"
Bj.PUNTO = 14 -- 1.7.8 (mapa): el tamaño de un punto del avance (antes de armar la placa)
Bj.MAX_PUNTOS = 10 -- (más jefes que esto: una barra)
-- Los puntos: su letra y su ángulo (0 = norte, crece hacia la izquierda, como GetPlayerFacing).
local CARDINALES = { { "N [rumbo]", 0 }, { "O [rumbo]", pi / 2 }, { "S [rumbo]", pi }, { "E [rumbo]", 3 * pi / 2 } }
local IZQ = Bj.ARO + 2 * ESP.s -- donde empieza el texto

-- Gira la rosa: cara = tu rumbo (con la flecha real) o 0 (el norte arriba).
local function girarRosa(cara)
	cara = cara or 0
	local rosa = placa.Rosa
	if placa.Aro.SetRotation then placa.Aro:SetRotation(-cara) end
	local radio = Bj.ARO / 2 * Bj.RADIO_LETRAS
	for i, c in ipairs(CARDINALES) do
		local t = c[2] - cara
		local letra = placa.Letras[i]
		letra:ClearAllPoints()
		letra:SetPoint("CENTER", rosa, "CENTER", floor(-math.sin(t) * radio + 0.5), floor(math.cos(t) * radio + 0.5))
	end
	placa.cara = cara
end
Bj.GirarRosa = function(cara) if placa then girarRosa(cara) end end

---------------------------------------------------------------------------
-- 1.5.7 (P2): la vuelta en la placa: el tiempo, tu récord y tus misiones de aquí.
-- De M.Vuelta (Vu.Tiempo, Vu.Record, Vu.Misiones) y, sin ella, del cronómetro
-- (M.Crono) y de la línea en vivo (M.EnVivo: tus misiones, leídas fuera de combate).
---------------------------------------------------------------------------
local MISIONES_CADA = 15 -- segundos entre dos lecturas de tus misiones (fuera de combate)
local leidas = {}        -- key -> GetTime() de la última lectura

local function reloj(seg)
	seg = floor(math.max(0, tonumber(seg) or 0) + 0.5)
	local h, m, s = floor(seg / 3600), floor(seg / 60) % 60, seg % 60
	if h > 0 then return format("%d:%02d:%02d", h, m, s) end
	return format("%d:%02d", m, s)
end
Bj.Reloj = reloj

local function misionesDe(key)
	local Ev = M.EnVivo
	if not Ev then return nil end
	local l
	local t = GetTime and GetTime() or 0
	if not enCombate() and Ev.LeerMisiones and (not leidas[key] or t - leidas[key] >= MISIONES_CADA) then
		leidas[key] = t
		local ok, x = pcall(Ev.LeerMisiones, key)
		l = ok and x or nil
	elseif Ev.Misiones then
		l = Ev.Misiones(key)
	end
	return type(l) == "table" and l or nil
end

-- -> { seg, record, listas, misiones, lista (de la línea en vivo) } | nil
function Bj.LeerVuelta(key)
	if type(key) ~= "string" then return nil end
	local o = {}
	local x = vuelta()
	if x then
		local a
		if type(x.Actual) == "function" then
			local ok, v = pcall(x.Actual)
			a = ok and type(v) == "table" and v or nil
		end
		if type(x.Tiempo) == "function" and (not a or a.key == key) then
			local ok, t = pcall(x.Tiempo)
			if ok then o.seg = N.LeerNumero(t) end
		end
		if type(x.Record) == "function" then
			local ok, t = pcall(x.Record, key)
			if ok then o.record = N.LeerNumero(t) end
		end
		if type(x.Misiones) == "function" then
			local ok, a, b = pcall(x.Misiones, key)
			if ok then o.listas, o.misiones = N.LeerNumero(a), N.LeerNumero(b) end
		end
	end
	local Cr = M.Crono
	if not o.seg and Cr and Cr.Estado then
		local ok, e = pcall(Cr.Estado)
		local d = ok and type(e) == "table" and e.dentro
		if d and d.key == key then o.seg = d.seg end
	end
	if not o.record and Cr and Cr.Record then o.record = Cr.Record(key) end
	o.lista = misionesDe(key)
	if not o.misiones and o.lista then
		local n, listas = 0, 0
		for _, m in ipairs(o.lista) do
			n = n + 1
			if m.lista then listas = listas + 1 end
		end
		o.listas, o.misiones = listas, n
	end
	if not (o.seg or o.record or (o.misiones and o.misiones > 0)) then return nil end
	return o
end

-- «18:32 · récord 13:09 · misiones 1 de 3» (seg: el de ahora)
local function lineaVuelta(o, seg)
	if not o then return nil end
	local partes = {}
	if seg then partes[#partes + 1] = format(L["Llevas %s"], reloj(seg)) end
	if o.record then partes[#partes + 1] = format(L["récord %s"], reloj(o.record)) end
	if o.misiones and o.misiones > 0 then partes[#partes + 1] = format(L["misiones %d de %d"], o.listas or 0, o.misiones) end
	if #partes == 0 then return nil end
	return table.concat(partes, "  ·  ")
end
Bj.LineaVuelta = lineaVuelta

---------------------------------------------------------------------------
-- La ayuda de la placa: qué es, tus jefes de esta vuelta, tus misiones de aquí,
-- la hora y, si lo hay, lo que te toca ante el siguiente jefe (fuera de combate:
-- en combate la placa no toma el ratón).
---------------------------------------------------------------------------
local PAPEL = { tanque = "Tanque", cura = "Cura", dano = "Daño" }
local TOPE_LINEAS = 10
local function ayuda()
	local r = placa and placa.r
	local key = placa and placa.key
	local Md = M.MapaDentro
	local conPlano = key and Md and Md.HayPlano and Md.HayPlano(key)
	local x = conPlano and L["El siguiente jefe y hacia dónde queda. Un clic abre el mapa de la mazmorra."]
		or L["El siguiente jefe y cuántos van. Un clic abre sus jefes."]
	-- 1.7.8 (mapa): lo que la placa ya no escribe (para que sea corta) va aquí.
	if placa and placa.textoLargo then x = x .. "\n\n" .. placa.textoLargo end
	if r and r.sala and not (r.flecha or r.piso or r.altura) then x = x .. "\n" .. format(L["Estás en: %s."], r.sala) end
	if key then
		-- Sus jefes, con lo que cayó en esta vuelta.
		local lineas, n = {}, 0
		local Iv = M.Intentos
		for i, j in ipairs(D.Jefes(key) or {}) do
			if not j.rol then
				n = n + 1
				if #lineas < TOPE_LINEAS then
					local oculto = D.Descubierto and not D.Descubierto(key, j)
					local nombre = format("%d. %s", i, oculto and "?" or (j.nombre or format(L["Jefe %d"], i)))
					local caidas = 0
					if Iv and Iv.EnVuelta then
						local ok, c = pcall(Iv.EnVuelta, key, j.id)
						caidas = ok and tonumber(c) or 0
					end
					local extra = caidas > 0 and (" " .. format(L["(intento %d)"], caidas + 1)) or ""
					if Bj.Vencido(key, j) then
						lineas[#lineas + 1] = K.Tenir("exito", nombre .. "  " .. L["vencido [jefe]"]) .. extra
					elseif r and r.sig and r.sig.id == j.id then
						lineas[#lineas + 1] = K.Tenir("acento", nombre .. "  " .. L["sigue [jefe]"]) .. extra
					else
						lineas[#lineas + 1] = K.Tenir("textoSuave", nombre) .. extra
					end
				end
			end
		end
		if n > #lineas then lineas[#lineas + 1] = K.Tenir("textoTenue", format(L["y %d más"], n - #lineas)) end
		if #lineas > 0 then x = x .. "\n\n" .. K.Tenir("acento", L["Sus jefes"]) .. "\n" .. table.concat(lineas, "\n") end
		-- Tus misiones de aquí (lo último leído fuera de combate).
		local o = placa.vuelta
		if o and type(o.lista) == "table" and #o.lista > 0 then
			local ms = {}
			for i, m in ipairs(o.lista) do
				if i > 6 then ms[#ms + 1] = K.Tenir("textoTenue", format(L["y %d más"], #o.lista - 6)) break end
				ms[#ms + 1] = m.lista and K.Tenir("exito", m.texto .. "  " .. L["lista [misión]"]) or K.Tenir("textoSuave", m.texto)
			end
			x = x .. "\n\n" .. K.Tenir("acento", L["Tus misiones de aquí"]) .. "\n" .. table.concat(ms, "\n")
		end
		-- La hora: cuántas instancias llevas (el límite del juego).
		local Cr = M.Crono
		if Cr and Cr.Linea then
			local ok, h = pcall(Cr.Linea)
			if ok and type(h) == "string" and h ~= "" then x = x .. "\n\n" .. K.Tenir("textoTenue", h) end
		end
	end
	if r and r.consejo then
		local quien = r.papel and L[PAPEL[r.papel]] or L["Para todos"]
		x = x .. "\n\n" .. K.Tenir("acento", format(L["Ante %s (%s):"], r.nombre or L["el jefe"], quien)) .. "\n" .. r.consejo
	end
	return L["Brújula de la mazmorra"], x
end
Bj.Ayuda = ayuda

local function verPiso()
	local r = placa and placa.r
	local Md = M.MapaDentro
	if not Md then return end
	if r and r.pisoMapa and Md.VerPiso then Md.VerPiso(r.pisoMapa) elseif Md.Abrir then Md.Abrir() end
end

-- 1.5.7 (H1): un clic abre el mapa si hay un plano; si no, sus jefes en la página.
local function alClic()
	if placa.r and placa.r.pisoMapa then verPiso() return end
	local Md, V = M.MapaDentro, M.V
	local key = placa.key
	if Md and Md.HayPlano and Md.HayPlano(key) and Md.Abrir then Md.Abrir() return end
	if V and V.AbrirMazmorra and key then V.AbrirMazmorra(key, "jefes") end
end
Bj.AlClic = function() if placa then alClic() end end

local function armar()
	placa = CreateFrame("Button", "AlfaBrujula", K.Raiz and K.Raiz() or UIParent)
	placa:SetSize(ANCHO, ALTO)
	placa:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -240, -200)
	placa:SetFrameStrata("MEDIUM")
	placa.caja = K.Caja(placa, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	-- La rosa: el aro, N/O/S/E y la flecha al centro.
	placa.Rosa = CreateFrame("Frame", nil, placa)
	placa.Rosa:SetSize(Bj.ARO, Bj.ARO)
	placa.Rosa:SetPoint("LEFT", placa, "LEFT", ESP.s, 0)
	placa.Aro = placa.Rosa:CreateTexture(nil, "ARTWORK")
	placa.Aro:SetAllPoints(placa.Rosa)
	placa.Aro:SetTexture(Bj.TEXTURA_ARO)
	local r, g, b = K.Color("textoSuave")
	placa.Aro:SetVertexColor(r or 0.8, g or 0.8, b or 0.8, 0.9)
	placa.Letras = {}
	for i, c in ipairs(CARDINALES) do
		local t = K.Texto(placa.Rosa, "pequeno", i == 1 and "acento" or "textoSuave", "OVERLAY")
		K.Escribir(t, L[c[1]])
		t:SetWordWrap(false)
		placa.Letras[i] = t
	end
	placa.Flecha = K.Icono(placa.Rosa, "ic-flecha", Bj.FLECHA, "acento", "OVERLAY")
	placa.Flecha:SetPoint("CENTER", placa.Rosa, "CENTER", 0, 0)
	-- 1.5.7 (H3): sin rumbo, una medalla con el número del siguiente jefe (o la palomita).
	placa.Medalla = CreateFrame("Frame", nil, placa.Rosa)
	placa.Medalla:SetSize(Bj.MEDALLA, Bj.MEDALLA)
	placa.Medalla:SetPoint("CENTER", placa.Rosa, "CENTER", 0, 0)
	placa.Medalla.caja = K.Caja(placa.Medalla, { fondo = "elevado", borde = "lineaFuerte", corte = K.CORTE.chico })
	placa.Medalla.Num = K.Texto(placa.Medalla, "cifra", "acento", "OVERLAY")
	placa.Medalla.Num:SetPoint("CENTER", placa.Medalla, "CENTER", 0, 0)
	placa.Medalla.Num:SetWordWrap(false)
	placa.Medalla.Ic = K.Icono(placa.Medalla, "ic-jefe", 22, "textoSuave", "OVERLAY")
	placa.Medalla.Ic:SetPoint("CENTER")
	-- 1.7.8 (mapa): la cara del siguiente jefe (si Alfa sabe quién es) y su número en la esquina.
	-- Toxic, sobre la tarjeta: «no se ve bien; mejóralo con los íconos de los jefes».
	placa.Medalla.Cara = M.Pz and M.Pz.Cara and M.Pz.Cara(placa.Medalla) or nil
	if placa.Medalla.Cara then
		placa.Medalla.Cara:SetPoint("TOPLEFT", placa.Medalla, "TOPLEFT", 2, -2)
		placa.Medalla.Cara:SetPoint("BOTTOMRIGHT", placa.Medalla, "BOTTOMRIGHT", -2, 2)
		placa.Medalla.Cara.alAusente = function() N.Una("mazmorras.brujulaCambio", 0.5, Bj.Pintar) end
	end
	placa.Medalla.Insignia = CreateFrame("Frame", nil, placa.Medalla)
	placa.Medalla.Insignia:SetSize(18, 18)
	placa.Medalla.Insignia:SetPoint("BOTTOMRIGHT", placa.Medalla, "BOTTOMRIGHT", 6, -6)
	placa.Medalla.Insignia:SetFrameLevel(placa.Medalla:GetFrameLevel() + 5)
	placa.Medalla.Insignia.caja = K.Caja(placa.Medalla.Insignia, { fondo = "fondo", borde = "acento", corte = K.CORTE.chico })
	placa.Medalla.Insignia.Num = K.Texto(placa.Medalla.Insignia, "pequeno", "acento", "OVERLAY")
	placa.Medalla.Insignia.Num:SetPoint("CENTER", placa.Medalla.Insignia, "CENTER", 0, 0)
	placa.Medalla.Insignia:Hide()
	placa.Medalla:Hide()
	girarRosa(0)
	placa.Titulo = K.Texto(placa, "etiqueta", "texto")
	placa.Titulo:SetPoint("TOPLEFT", placa, "TOPLEFT", IZQ, -ESP.s)
	placa.Titulo:SetPoint("RIGHT", placa, "RIGHT", -ESP.s, 0)
	placa.Titulo:SetJustifyH("LEFT")
	placa.Titulo:SetWordWrap(false)
	-- 1.7.8 (mapa): el avance a la vista: un punto por jefe (vencido, el que sigue, los que faltan)
	-- o, con muchos jefes, una barra; y «2 de 4» al lado. Sin texto largo.
	placa.Puntos = CreateFrame("Frame", nil, placa)
	placa.Puntos:SetSize(10, Bj.PUNTO + 2)
	placa.Puntos:SetPoint("TOPLEFT", placa.Titulo, "BOTTOMLEFT", 0, -3)
	placa.Puntos.iconos = {}
	placa.Puntos.Fondo = placa.Puntos:CreateTexture(nil, "ARTWORK")
	placa.Puntos.Fondo:SetTexture("Interface\\Buttons\\WHITE8X8")
	placa.Puntos.Lleno = placa.Puntos:CreateTexture(nil, "OVERLAY")
	placa.Puntos.Lleno:SetTexture("Interface\\Buttons\\WHITE8X8")
	placa.Puntos.Cuenta = K.Texto(placa.Puntos, "pequeno", "textoSuave")
	placa.Puntos.Cuenta:SetWordWrap(false)
	placa.Texto = K.Texto(placa, "pequeno", "textoSuave")
	placa.Texto:SetPoint("TOPLEFT", placa.Puntos, "BOTTOMLEFT", 0, -2)
	placa.Texto:SetJustifyH("LEFT")
	-- 1.5.7 (P2): la línea de la vuelta (tiempo, récord y misiones).
	placa.Vuelta = K.Texto(placa, "pequeno", "textoTenue")
	placa.Vuelta:SetJustifyH("LEFT")
	placa.Vuelta:Hide()
	-- 1.4.5 (9): «Ver ese piso» cuando el siguiente jefe está en otro.
	placa.VerPiso = K.Boton(placa, L["Ver ese piso"], verPiso, { tipo = "secundario", tam = "chico", icono = "ic-mapa",
		ayuda = L["Abre el mapa de la mazmorra en el piso del siguiente jefe."] })
	placa.VerPiso:Hide()
	placa:SetScript("OnClick", alClic)
	if K.ConInfo then K.ConInfo(placa, ayuda) end
	placa:RegisterForClicks("LeftButtonUp")
	-- 1.4.1: los scripts de ratón ya puestos; en combate no toma clics.
	placa:EnableMouse(not enCombate())
	placa.VerPiso:EnableMouse(not enCombate())
	if K.Movible then pcall(K.Movible, placa, "mazmorras.brujula", { nombre = L["Brújula de la mazmorra"], orden = 70 }) end
	placa:Hide()
end

---------------------------------------------------------------------------
-- 1.7.8 (mapa): los puntos del avance. Toxic: «que el cuadro de avance sea algo más visual».
-- Un punto por jefe en su orden: vencido (palomita verde), el que sigue (resaltado y un poco más
-- grande), los que faltan (tenues; el final, dorado). Con más de Bj.MAX_PUNTOS jefes, una barra.
--   Bj.Puntos(key, r) -> { { estado = "vencido" | "sigue" | "falta", final, desconocido } }, vencidos, total
---------------------------------------------------------------------------
function Bj.Puntos(key, r)
	local out, v = {}, 0
	if type(key) ~= "string" then return out, 0, 0 end
	local sig = r and r.sig
	for _, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol then
			local e = Bj.Vencido(key, j) and "vencido" or ((sig and sig.id == j.id) and "sigue") or "falta"
			if e == "vencido" then v = v + 1 end
			out[#out + 1] = { estado = e, final = j.final and true or nil }
		end
	end
	-- (los que aún no conoce, si se sabe cuántos tiene)
	local total = r and tonumber(r.total) or #out
	for _ = #out + 1, min(total, 40) do out[#out + 1] = { estado = "falta", desconocido = true } end
	return out, max(v, r and tonumber(r.vencidos) or 0), max(total, #out)
end

local function pintarPuntos(r, key, ancho)
	local P = placa.Puntos
	local lista, v, total = Bj.Puntos(key, r)
	if total == 0 then P:Hide() return 0 end
	K.Escribir(P.Cuenta, (r.aprendiendo and not r.total) and format(L["%d vencidos"], v) or format(L["%d de %d"], v, total))
	local wC = K.num(K.Ajustar and K.Ajustar(P.Cuenta), 40)
	local alto = Bj.PUNTO + 2
	if #lista <= Bj.MAX_PUNTOS then
		P.Fondo:Hide()
		P.Lleno:Hide()
		local x = 0
		for i, p in ipairs(lista) do
			local ic = P.iconos[i]
			if not ic then
				ic = K.Icono(P, "ic-jefe", Bj.PUNTO, "textoTenue", "OVERLAY")
				P.iconos[i] = ic
			end
			local tam = p.estado == "sigue" and (Bj.PUNTO + 2) or Bj.PUNTO
			local color = p.estado == "vencido" and "exito" or (p.estado == "sigue" and "acento") or (p.final and "oro") or "textoTenue"
			K.SetIcono(ic, p.estado == "vencido" and "ic-exito" or "ic-jefe", color)
			ic:SetSize(tam, tam)
			ic:SetAlpha(p.estado == "falta" and 0.75 or 1)
			ic.alfaEstado = p.estado
			ic:ClearAllPoints()
			ic:SetPoint("LEFT", P, "LEFT", x, 0)
			ic:Show()
			x = x + tam + 3
		end
		for i = #lista + 1, #P.iconos do P.iconos[i]:Hide() P.iconos[i].alfaEstado = nil end
		P.Cuenta:ClearAllPoints()
		P.Cuenta:SetPoint("LEFT", P, "LEFT", x + ESP.xs, 0)
		P:SetSize(max(1, x + ESP.xs + wC), alto)
	else
		for _, ic in ipairs(P.iconos) do ic:Hide() ic.alfaEstado = nil end
		local wb = max(40, floor(ancho - wC - ESP.s))
		local r0, g0, b0 = K.Color("linea")
		P.Fondo:SetVertexColor(r0 or 1, g0 or 1, b0 or 1, 0.6)
		P.Fondo:ClearAllPoints()
		P.Fondo:SetPoint("LEFT", P, "LEFT", 0, 0)
		P.Fondo:SetSize(wb, 6)
		P.Fondo:Show()
		local r1, g1, b1 = K.Color("exito")
		P.Lleno:SetVertexColor(r1 or 0.4, g1 or 0.8, b1 or 0.4, 1)
		P.Lleno:ClearAllPoints()
		P.Lleno:SetPoint("LEFT", P, "LEFT", 0, 0)
		P.Lleno:SetSize(max(1, floor(wb * min(1, v / total) + 0.5)), 6)
		P.Lleno:SetShown(v > 0)
		P.Cuenta:ClearAllPoints()
		P.Cuenta:SetPoint("LEFT", P, "LEFT", wb + ESP.s, 0)
		P:SetSize(wb + ESP.s + wC, alto)
	end
	P:Show()
	return alto
end
Bj.PintarPuntos = function(r, key, ancho) if placa then return pintarPuntos(r, key, ancho) end return 0 end

local function debeVerse(s)
	return opt("brujula") and s and s.dentro and s.key ~= nil and not (N.Permitido and not N.Permitido())
end

-- 1.5.7 (P2): el reloj de la vuelta, cada segundo y solo con la placa a la vista:
-- nada más que el texto de su línea (ni medidas, ni jefes, ni misiones).
function Bj.TicReloj()
	local o = placa and placa:IsShown() and placa.vuelta
	if not (o and o.seg and placa.relojDesde) then N.Quitar("mazmorras.brujulaReloj") return end
	local t = GetTime and GetTime() or 0
	local linea = lineaVuelta(o, o.seg + (t - placa.relojDesde))
	if linea and linea ~= placa.Vuelta:GetText() then placa.Vuelta:SetText(linea) end
end

-- 1.7.9 (22): la primera pintura de cada entrada va en tres cuadros: armar la placa, leer el plano y pintar. Las dos
-- sesiones que empezaron dentro de una mazmorra tuvieron 78-80 ms al entrar, 50-55 de la brújula en un solo cuadro.
-- La placa sale medio segundo después de entrar y nadie la espera antes; en pelea, sigue al terminar (luego()).
local function otroCuadro() N.Despues(0, Bj.Pintar) end
function Bj.Pintar()
	local s = M.MapaDentro and M.MapaDentro.Leer()
	if not debeVerse(s) then
		if placa then placa:Hide() placa.pintada, placa.leida = nil, nil end
		N.Quitar("mazmorras.brujula")
		N.Quitar("mazmorras.brujulaGiro")
		N.Quitar("mazmorras.brujulaReloj")
		return
	end
	if not placa then
		armar()
		placa:Hide()
		Bj.partes = 1
		return otroCuadro()
	end
	local r
	if placa.leida == s.key and placa.pintada ~= s.key then
		-- (tercer cuadro: lo leído en el anterior)
		r = placa.r
	else
		-- Lo que se aprende de paso: con tu posición, la sala en la que estás.
		if s.x and s.mapa then
			local sala = Bj.Sala()
			if sala and not Bj.LugarSala(s.mapa, sala) then Bj.AprenderSala(s.mapa, sala, s.x, s.y) end
		end
		r = Bj.Leer(s)
	end
	placa.r, placa.key = r, s.key
	if r and placa.pintada ~= s.key and placa.leida ~= s.key then
		placa.leida = s.key
		placa:Hide()
		Bj.partes = 2
		return otroCuadro()
	end
	placa.pintada, placa.leida = s.key, nil
	Bj.partes = 3
	Bj.repintes = (Bj.repintes or 0) + 1
	if not r then
		placa:Hide()
		N.Quitar("mazmorras.brujula")
		N.Quitar("mazmorras.brujulaGiro")
		N.Quitar("mazmorras.brujulaReloj")
		return
	end
	-- 1.7.8 (mapa): arriba el siguiente jefe; debajo, sus puntos con «2 de 4» (la cuenta ya no va
	-- en el título); el texto solo si dice hacia dónde ir (lo demás, al pasar el ratón).
	local titulo = r.todos and L["¡Ya cayeron todos los jefes!"] or r.nombre or L["Brújula de la mazmorra"]
	K.Escribir(placa.Titulo, titulo)
	if K.Encajar then pcall(K.Encajar, placa.Titulo, ANCHO - IZQ - ESP.s, { "etiqueta", "pequeno", "nota" }) end
	local anchoTexto = ANCHO - IZQ - ESP.s
	local hP = pintarPuntos(r, s.key, anchoTexto)
	local rumbo = r.flecha ~= nil or r.piso ~= nil or r.altura ~= nil
	local corto = rumbo or (not r.sig and not r.todos)
	local texto = corto and (r.texto or "") or ""
	if rumbo and r.sala and texto ~= "" then texto = format(L["Estás en: %s."], r.sala) .. " " .. texto end
	placa.textoLargo = (not corto) and r.texto or nil
	K.Escribir(placa.Texto, texto)
	placa.Texto:ClearAllPoints()
	placa.Texto:SetPoint("TOPLEFT", hP > 0 and placa.Puntos or placa.Titulo, "BOTTOMLEFT", 0, -2)
	-- La placa crece con su texto (hasta 2 renglones), el botón del piso y la línea de la
	-- vuelta: nada se sale de su caja.
	local hT = texto ~= "" and K.Parrafo(placa.Texto, anchoTexto, 2) or 0
	placa.Texto:SetShown(hT > 0)
	local hTi = K.num(K.AltoTexto and K.AltoTexto(placa.Titulo), 14)
	local alto = ESP.s * 2 + hTi + (hP > 0 and (3 + hP) or 0) + (hT > 0 and (2 + hT) or 0)
	local abajo = hT > 0 and placa.Texto or (hP > 0 and placa.Puntos) or placa.Titulo
	if r.pisoMapa then
		placa.VerPiso:ClearAllPoints()
		placa.VerPiso:SetPoint("TOPLEFT", abajo, "BOTTOMLEFT", 0, -ESP.xs)
		placa.VerPiso:Show()
		alto = alto + ESP.xs + K.num(placa.VerPiso:GetHeight(), 20)
		abajo = placa.VerPiso
	else
		placa.VerPiso:Hide()
	end
	-- 1.5.7 (P2): la vuelta (de fábrica; mazmorras.brujulaVuelta = false la quita).
	-- (lo de la vuelta se lee de nuevo a los 5 s o cuando cambia: un jefe, tus misiones, un ajuste;
	-- con tu posición la placa se repinta cada 2 s y no hace falta leerlo cada vez)
	local t = GetTime and GetTime() or 0
	local o
	if placa.vueltaKey == s.key and placa.vueltaT and t - placa.vueltaT < Bj.VUELTA_CADA then
		o = placa.vuelta
	else
		o = opt("brujulaVuelta") and Bj.LeerVuelta(s.key) or nil
		placa.vuelta, placa.vueltaKey, placa.vueltaT, placa.relojDesde = o, s.key, t, t
	end
	local linea = lineaVuelta(o, o and o.seg and (o.seg + (t - (placa.relojDesde or t))))
	if linea then
		K.Escribir(placa.Vuelta, linea)
		placa.Vuelta:ClearAllPoints()
		placa.Vuelta:SetPoint("TOPLEFT", abajo, "BOTTOMLEFT", 0, -ESP.xs)
		local hV = K.Parrafo(placa.Vuelta, anchoTexto, 2)
		alto = alto + ESP.xs + hV
		placa.Vuelta:Show()
	else
		placa.Vuelta:Hide()
	end
	placa:SetHeight(max(ALTO, floor(alto + 0.5)))
	-- 1.5.7 (H3): con rumbo, la rosa y la flecha; sin él, la medalla del siguiente jefe
	-- (una brújula que nunca apunta confunde).
	-- (1.7.8, mapa: sin tu posición real la flecha no gira contigo; si Alfa sabe la cara del siguiente
	-- jefe, va su cara —lo que Toxic pidió para esta tarjeta— y el rumbo queda en el texto; con el
	-- plano de Alfa, que sí sabe dónde está cada jefe, sigue la flecha)
	local Md = M.MapaDentro
	local propio = Md and Md.PlanoPropio and r.key and Md.PlanoPropio(r.key)
	local juego = Md and Md.PlanoJuego and r.key and Md.PlanoJuego(r.key)
	local quiereCara = not r.real and not r.todos and r.npc ~= nil and placa.Medalla.Cara ~= nil and (juego or not propio)
	local conFlecha = r.flecha ~= nil and placa.Flecha.SetRotation ~= nil and not quiereCara
	placa.Aro:SetShown(conFlecha)
	for _, l in ipairs(placa.Letras) do l:SetShown(conFlecha) end
	placa.Medalla:SetShown(not conFlecha)
	if conFlecha then
		girarRosa(r.real and r.cara or 0)
		placa.Flecha:SetRotation(r.flecha)
		placa.Flecha:Show()
		K.SetIcono(placa.Flecha, "ic-flecha", r.real and "acento" or "aviso")
	else
		placa.Flecha:Hide()
		girarRosa(0) -- (la rosa escondida vuelve con la N arriba)
		local num = r.indice and tostring(r.indice) or nil
		K.Escribir(placa.Medalla.Num, num or "")
		-- 1.7.8 (mapa): con su cara, el número va en la insignia de la esquina.
		local Cara = placa.Medalla.Cara
		local cara = Cara and not r.todos and r.npc and Cara:Poner(r.npc) and Cara:IsShown() or false
		if Cara and not cara and (r.todos or not r.npc) then Cara:Quitar() end
		placa.Medalla.Insignia:SetShown(cara and num ~= nil)
		K.Escribir(placa.Medalla.Insignia.Num, num or "")
		placa.Medalla.Num:SetShown(num ~= nil and not cara)
		placa.Medalla.Ic:SetShown(num == nil and not cara)
		K.SetIcono(placa.Medalla.Ic, r.todos and "ic-exito" or "ic-jefe", r.todos and "exito" or "textoSuave")
	end
	placa:Show()
	-- 1.4.8 (O55): con tu posición real la flecha gira contigo cada 0,2 s (solo
	-- el giro: ni textos ni medidas) y todo se repinta con los eventos y cada 2 s
	-- (tu posición cambia la dirección poco a poco). Sin ella, basta con los cambios.
	if r.real then
		if not N.HayTarea("mazmorras.brujula") then N.Cada("mazmorras.brujula", Bj.REPINTE, Bj.Pintar) end
		if not N.HayTarea("mazmorras.brujulaGiro") then N.Cada("mazmorras.brujulaGiro", Bj.GIRO, Bj.Girar) end
	else
		N.Quitar("mazmorras.brujula")
		N.Quitar("mazmorras.brujulaGiro")
	end
	if o and o.seg then
		if not N.HayTarea("mazmorras.brujulaReloj") then N.Cada("mazmorras.brujulaReloj", 1, Bj.TicReloj) end
	else
		N.Quitar("mazmorras.brujulaReloj")
	end
end
Bj.REPINTE, Bj.GIRO = 2, 0.2

-- Solo el giro: la rosa y la flecha con tu rumbo de ahora.
function Bj.Girar()
	local r = placa and placa:IsShown() and placa.r
	if not (r and r.real and r.ang) then N.Quitar("mazmorras.brujulaGiro") return end
	local cara = rumboJugador()
	if not cara or cara == placa.cara then return end
	girarRosa(cara)
	r.cara, r.flecha = cara, r.ang - cara
	if placa.Flecha.SetRotation then placa.Flecha:SetRotation(r.flecha) end
end

function Bj.Visible() return placa ~= nil and placa:IsShown() end
function Bj.Placa() return placa end

local function luego() N.Una("mazmorras.brujulaCambio", 0.5, Bj.Pintar) end
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "BOSS_KILL" }) do
	pcall(N.Evento, ev, luego)
end
-- 1.5.7 (P1): la vuelta cambió (Vuelta.lua: empieza, cae un jefe o se cierra).
Bj.VUELTA_CADA = 5
function Bj.RefrescarVuelta() if placa then placa.vueltaT = nil end end
if D.AlCambiar then D.AlCambiar(function(que) if que == "vuelta" then Bj.RefrescarVuelta() luego() end end) end
-- 1.5.7 (P2): tus misiones de aquí cambian (solo si la brújula está a la vista).
pcall(N.Evento, "QUEST_LOG_UPDATE", function()
	if placa and placa:IsShown() then N.Una("mazmorras.brujulaMisiones", 2, function() Bj.RefrescarVuelta() Bj.Pintar() end) end
end)
-- (al cambiar de zona o caer un jefe, la vuelta se lee otra vez)
for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD" }) do pcall(N.Evento, ev, function() Bj.RefrescarVuelta() end) end
local function ratonPlaca(si)
	if not placa then return end
	placa:EnableMouse(si)
	if placa.VerPiso then placa.VerPiso:EnableMouse(si) end
end
N.Evento("PLAYER_REGEN_DISABLED", function() ratonPlaca(false) end)
N.Evento("PLAYER_REGEN_ENABLED", function() ratonPlaca(true) luego() end)
N.Escuchar("SETTING_CHANGED", function(path) if type(path) == "string" and path:find("^" .. (D.ID or "mazmorras") .. "%.") then Bj.RefrescarVuelta() luego() end end)

-- 1.4.5 (7): al entrar a la mazmorra (no al recargar ni al conectarte dentro), la entrada.
local oido = CreateFrame("Frame")
oido:RegisterEvent("PLAYER_ENTERING_WORLD")
N.Script(oido, "OnEvent", function(_, ev, login, recarga)
	if ev == "PLAYER_ENTERING_WORLD" then
		-- (1.5.7: tras recargar dentro, solo la sonda: no es la entrada)
		if login or recarga then N.Una("mazmorras.entradaAlEntrar", 3, function() pcall(Bj.Sonda, "recarga") end) return end
		N.Una("mazmorras.entradaAlEntrar", 2.2, function() pcall(Bj.AlEntrar) end) -- (1.8.8: su turno)
	elseif ev == "UPDATE_BINDINGS" then
		if Bj.AlCambiarTeclas then Bj.AlCambiarTeclas() end
	end
end)
Bj.Oido = oido

-- Al empezar la pelea contra un jefe: la sala en la que estás queda en su pin.
N.Evento("ENCOUNTER_START", function(_, encuentro)
	encuentro = N.LeerNumero(encuentro)
	if not encuentro then return end
	-- 1.5.7 (H7): con tu posición, dónde empieza la pelea con este jefe (el plano de Alfa).
	pcall(Bj.Sonda, "jefe", encuentro)
	-- 1.7.0 (M10): en el plano que haya (en Forever, el de Alfa; antes solo en el del juego, que no
	-- existe): su pin dice dónde queda la sala en la que estás, y la huella te pone en ella al volver.
	local sala = Bj.Sala()
	local Md = M.MapaDentro
	local s = sala and Md and Md.Leer()
	if not (s and s.dentro and s.key and s.mapa) then return end
	for _, pz in ipairs(s.pisos and #s.pisos > 0 and s.pisos or { { mapa = s.mapa } }) do
		for _, p in ipairs(Bj.Pines(pz.mapa, s.key)) do
			local suyo = p.dungeon == encuentro or (p.jefe and p.jefe.encuentro == encuentro) or (p.dungeon == nil and p.diario == encuentro)
			if suyo and not p.tenue then Bj.AprenderSala(pz.mapa, sala, p.x, p.y) return end
		end
	end
end)

---------------------------------------------------------------------------
-- La tecla del mapa dentro de la mazmorra
---------------------------------------------------------------------------
local dueno = CreateFrame("Frame")
local botonTecla = CreateFrame("Button", "AlfaMazmorraMapaTecla", UIParent)
botonTecla:SetScript("OnClick", function() if M.MapaDentro then M.MapaDentro.Alternar() end end)
botonTecla:EnableMouse(false)
botonTecla:Hide()
local puestas = false
local teclaJuego = nil   -- 1.7.8: «Alt+M», si Alfa la puso
local teclasPuestas = {} -- 1.4.5 (4): las teclas que Alfa tomó (para revisarlas al salir)
local ultimas = nil      -- las teclas del mapa la última vez (UPDATE_BINDINGS)

local function teclasMapa()
	local f = rawget(_G, "GetBindingKey")
	if type(f) ~= "function" then return {} end
	local ok, a, b = pcall(f, "TOGGLEWORLDMAP")
	if not ok then return {} end
	local t = {}
	if type(a) == "string" and a ~= "" then t[#t + 1] = a end
	if type(b) == "string" and b ~= "" then t[#t + 1] = b end
	return t
end

function Bj.Teclas()
	if enCombate() then N.FueraDeCombate("mazmorras.teclaMapa", Bj.Teclas) return end
	local limpiar, clic, poner = rawget(_G, "ClearOverrideBindings"), rawget(_G, "SetOverrideBindingClick"), rawget(_G, "SetOverrideBinding")
	if type(limpiar) ~= "function" or type(clic) ~= "function" then return end
	local s = M.MapaDentro and M.MapaDentro.Leer()
	-- 1.7.8 (mapa): dentro de cualquier mazmorra la M abre el de Alfa: su plano, el esquema de sus
	-- jefes o, en una que Alfa no conoce, lo de esta visita (antes, sin plano, salía el mapa del mundo).
	local quiere = opt("mapaConM") and s and ((s.dentro and s.key ~= nil) or s.otra) and true or false
	local teclas = teclasMapa()
	ultimas = table.concat(teclas, ",")
	if puestas then pcall(limpiar, dueno) puestas = false end
	if not quiere then
		-- 1.4.5 (4): fuera de la mazmorra, la tecla es del juego (si algo quedó, se devuelve y se anota).
		Bj.RevisarTecla(s)
		teclasPuestas = {}
		return
	end
	teclasPuestas = {}
	teclaJuego = nil
	for _, tecla in ipairs(teclas) do
		pcall(clic, dueno, false, tecla, "AlfaMazmorraMapaTecla")
		teclasPuestas[#teclasPuestas + 1] = tecla
		-- Alt + la tecla: el mapa del juego, como siempre.
		-- (1.4.4: solo si esa tecla está libre: nunca se pisa lo que el jugador tenga ahí.)
		local accion = rawget(_G, "GetBindingAction")
		local libre = type(accion) ~= "function" or (select(2, pcall(accion, "ALT-" .. tecla)) or "") == ""
		if type(poner) == "function" and libre and not tecla:find("ALT%-") then
			pcall(poner, dueno, false, "ALT-" .. tecla, "TOGGLEWORLDMAP")
			teclaJuego = teclaJuego or ("Alt+" .. tecla)
		end
		puestas = true
	end
end
function Bj.TeclasPuestas() return puestas end
-- 1.7.8 (mapa): la tecla que abre el mapa del juego dentro de la mazmorra («Alt+M») | nil
function Bj.TeclaJuego() return puestas and teclaJuego or nil end

-- 1.4.5 (4): ¿la tecla del mapa sigue abriendo el de Alfa fuera de la mazmorra?
-- Si sí, se devuelve sola (ClearOverrideBindings de Alfa) y se anota en
-- /alfa errores. -> true si la devolvió, false si estaba bien, nil si no se puede ver.
function Bj.RevisarTecla(s)
	if enCombate() then return nil end
	s = s or (M.MapaDentro and M.MapaDentro.Leer())
	if s and (s.dentro or s.otra) then return nil end
	local accion = rawget(_G, "GetBindingAction")
	if type(accion) ~= "function" then return nil end
	local revisar, vistas = {}, {}
	local function anotar(t) if type(t) == "string" and t ~= "" and not vistas[t] then vistas[t] = true revisar[#revisar + 1] = t end end
	for _, t in ipairs(teclasPuestas) do anotar(t) end
	for _, t in ipairs(teclasMapa()) do anotar(t) end
	anotar("M")
	local tomada
	for _, tecla in ipairs(revisar) do
		local ok, a = pcall(accion, tecla, true)
		if ok and type(a) == "string" and a:find("AlfaMazmorraMapaTecla", 1, true) then tomada = tecla break end
	end
	if not tomada then return false end
	local limpiar = rawget(_G, "ClearOverrideBindings")
	if type(limpiar) == "function" then pcall(limpiar, dueno) end
	puestas = false
	if N.AnotarError then
		N.AnotarError(format("Interface/AddOns/Alfa_Mazmorras/Brujula.lua: la tecla %s seguía abriendo el mapa de Alfa fuera de la mazmorra (ya se devolvió)", tomada), nil)
	end
	return true
end

-- Si el jugador cambia su tecla del mapa de lugar (UPDATE_BINDINGS): solo si
-- de verdad cambió (poner las de Alfa también lo dispara: sin esto, vueltas sin fin).
function Bj.AlCambiarTeclas()
	local ahora = table.concat(teclasMapa(), ",")
	if ahora == ultimas then return end
	N.Una("mazmorras.teclaMapa", 1, Bj.Teclas)
end
pcall(oido.RegisterEvent, oido, "UPDATE_BINDINGS")

for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
	pcall(N.Evento, ev, function() N.Una("mazmorras.teclaMapa", 1, Bj.Teclas) end)
end
N.Escuchar("SETTING_CHANGED", function(path) if path == (D.ID or "mazmorras") .. ".mapaConM" then Bj.Teclas() end end)
-- 1.5.7 (H1): si los datos o los jefes llegan después de entrar, la M se vuelve a decidir (hay plano o no).
if D.AlCambiar then
	D.AlCambiar(function(que) if que == "jefes" or que == "codex" or que == "entrada" then N.Una("mazmorras.teclaMapa", 1, Bj.Teclas) end end)
end

---------------------------------------------------------------------------
-- 1.5.7 (H7): ¿el juego da tu posición dentro de la instancia?
---------------------------------------------------------------------------
-- Solo lectura (UnitPosition y GetPlayerFacing, con pcall y sin nada secreto),
-- al entrar, tras recargar y al empezar cada pelea con un jefe. Se anota por
-- mazmorra y se vuelve a anotar si cambia la respuesta:
--   AlfaNucleoDB.mazmorras.sonda[key] = { t, pos, inst, cara, mapa, motivo, veces }
-- Si la da, Alfa aprende dónde apareces y dónde empieza cada pelea: con eso
-- dibuja el plano de las mazmorras que sus datos no traen (las de Forever).
--   Bj.Sonda(motivo, encuentro) -> true (la da) | false | nil (no estás en una)
function Bj.Sonda(motivo, enc)
	local key = D.MazmorraActual and D.MazmorraActual()
	if not key then return nil end
	-- 1.7.2 (35): tu lugar contra el del plano, para /alfa confirmar (Contraste.lua).
	if M.Contraste then pcall(M.Contraste.Medir, motivo, enc) end
	local inst = D.MapaDe and D.MapaDe(key)
	local Md = M.MapaDentro
	local wx, wy, z, c
	if Md and Md.MiLugarMundo then wx, wy, z, c = Md.MiLugarMundo(nil) end
	local pos = wx ~= nil and inst ~= nil and c == inst
	local cara = rumboJugador() ~= nil
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.sonda) ~= "table" then d.sonda = {} end
	local viejo = d.sonda[key]
	if type(viejo) ~= "table" or viejo.pos ~= pos or viejo.cara ~= cara or (pos and viejo.inst ~= c) then
		d.sonda[key] = { t = D.Ahora and D.Ahora() or 0, pos = pos, inst = c, cara = cara, mapa = D.MapaUI and D.MapaUI() or nil,
			motivo = motivo, veces = (type(viejo) == "table" and tonumber(viejo.veces) or 0) + 1 }
	end
	if pos and Md then
		local nuevo = false
		if motivo == "entrada" and Md.AprenderEntradaMundo then nuevo = Md.AprenderEntradaMundo(inst, wx, wy, z) end
		if motivo == "jefe" and enc and Md.AprenderJefeMundo then nuevo = Md.AprenderJefeMundo(inst, enc, wx, wy, z) end
		-- (con lo aprendido puede haber plano: la M se vuelve a decidir, fuera de combate)
		if nuevo then N.Una("mazmorras.teclaMapa", 1, Bj.Teclas) end
	end
	return pos
end

-- -> lo que dijo la sonda en esa mazmorra (o en la última que la anotó) | nil
function Bj.LeerSonda(key)
	local d = N.Datos(D.ID or "mazmorras")
	local t = type(d.sonda) == "table" and d.sonda or nil
	if not t then return nil end
	if key then return type(t[key]) == "table" and t[key] or nil end
	local mejor
	for _, x in pairs(t) do if type(x) == "table" and (not mejor or (x.t or 0) > (mejor.t or 0)) then mejor = x end end
	return mejor
end

---------------------------------------------------------------------------
-- 1.4.5 (2-4, 7, 9, 10): lo que solo se confirma en el juego (/alfa confirmar)
---------------------------------------------------------------------------
if N.Confirmar then
	N.Confirmar("mazmorras", {
		-- 1.5.7 (H2): el plano lo dibuja Alfa (Forever no trae ninguno).
		{ id = "jefesPlano", area = L["Mapa de la mazmorra"], titulo = L["El plano de Alfa de la mazmorra"],
			texto = L["Entra a una mazmorra clásica y aprieta M; pasa el ratón por un jefe y haz clic.\nFunciona si: salen los jefes numerados y la entrada, con su consejo, y el clic enseña lo que suelta."],
			abrir = function() if M.MapaDentro then M.MapaDentro.Abrir() end end },
		-- 1.5.7 (H7): lo que dice la sonda.
		{ id = "posicion", area = L["Mapa de la mazmorra"], titulo = L["¿Alfa sabe dónde estás dentro de una mazmorra?"],
			texto = L["Camina un poco dentro de una mazmorra y abre su mapa.\nFunciona si: tu flecha sale en el plano y la brújula gira contigo, o dice «Vas por aquí (aprox.)»: cualquiera de las dos sirve."],
			abrir = function() if M.MapaDentro then M.MapaDentro.Abrir() end end },
		{ id = "teclaM", area = L["Mapa de la mazmorra"], titulo = L["La tecla M al salir de la mazmorra"],
			texto = L["Aprieta M dentro de una mazmorra y otra vez al salir; cambia tu tecla del mapa y repite.\nFunciona si: dentro sale el mapa de Alfa, fuera el del juego, y la tecla nueva también sirve."] },
		{ id = "entrada", area = L["Mapa de la mazmorra"], titulo = L["La entrada marcada en el plano"],
			texto = L["1. Entra a una mazmorra por su puerta (no recargando la interfaz ya dentro).\n2. Abre su mapa.\nFunciona si: la entrada sale marcada y el camino punteado empieza en ella (si el juego no da tu posición, sale cuando Alfa ya conoce la sala de la entrada)."],
			abrir = function() if M.MapaDentro then M.MapaDentro.Abrir() end end },
		{ id = "pisos", area = L["Mapa de la mazmorra"], titulo = L["Sube o baja en la brújula"],
			texto = L["En una mazmorra con jefes arriba y abajo, vence a uno.\nFunciona si: la brújula dice bien «Hay que subir» o «Hay que bajar» y el plano marca el nivel del siguiente jefe."] },
	})
end

-- 1.7.1 (P2, T1): lo que falta probar de esta versión. El lugar lo dice la sonda, sola; si el plano se
-- entiende sin paredes (M6), solo lo dice el ojo del jugador.
if N.PorProbar then
	-- 1.7.2 (42): callada: se contesta en la misma visita que «El plano y tu lugar coinciden» (Contraste.lua), que ya dice si
	-- el juego no da tu lugar. Una sola pendiente para las dos; las dos respuestas salen en lo ya visto.
	N.PorProbar({ id = "mazmorras.lugar", modulo = "mazmorras", orden = 21, callado = true, titulo = L["¿Alfa sabe dónde estás dentro de una mazmorra?"],
		paso = L["Se marca al entrar a una mazmorra."],
		hecho = function()
			local s = Bj.LeerSonda()
			if not s then return nil end
			if s.pos then return "si", L["El juego sí dice dónde estás: el plano te sigue."] end
			return "no", L["El juego no lo dice: tu lugar en el plano sale aproximado."]
		end })
	N.PorProbar({ id = "mazmorras.plano", modulo = "mazmorras", orden = 20, minutos = 5, titulo = L["El plano de la mazmorra"],
		paso = L["Entra a una mazmorra, aprieta M y ve hacia el siguiente jefe mirando el plano."],
		ojo = { pregunta = L["¿Con el plano supiste hacia dónde ir?"], si = L["Sí, se entiende"], no = L["No, le faltan paredes"] } })
end

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Brujula = function() return Bj.Leer() end
