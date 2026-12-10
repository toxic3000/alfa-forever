-- Alfa - La Jauría: cazar juntos (1.2.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Quien comparte su rastro también dice a la manada qué misiones lleva (solo
-- sus números, como mucho MAX). Con los lobos de tu zona que hacen alguna
-- misión contigo: su tarjeta en la página dice «Hacen N misiones contigo».
-- 1.7.0 (G1): el aviso que salía solo («Ana también hace “X”. ¿Cazan juntos?»)
-- ya no sale: lo reemplaza el número de lobos en cada objetivo del rastreador
-- (J.ConMision) y «Cazan contigo» (CazanContigo.lua), que se abren con tu clic.
--
-- Mensaje (Red.lua, prefijo AlfaManada, solo entre quienes comparten):
--   1M|<id>,<id>,...     tus misiones (vacío: ninguna)
-- Sale cuando cambia tu diario, como mucho una vez cada HUECO segundos, y
-- se repite cada REFRESCO para quien llegó después. Nada en combate (el
-- diario se lee al terminar). Se apaga con manada.cazarJuntos.
-- 1.4.9 (O54): escucha el único oído del diario (N.AlDiario, Núcleo/Diario.lua)
-- y solo relee y manda si cambió QUÉ misiones llevas (su firma): el avance
-- de un objetivo, el botín o una ráfaga de QUEST_LOG_UPDATE ya no cuestan.
--
--   J.Mias() -> { [id] = título }        tus misiones ahora
--   J.Comunes(clave) -> n, { ids }       las que haces con ese lobo (de tu zona)
--   J.Enviar(forzar)                     manda tu lista si toca
--   J.De(nombre) -> { [id] = true } | nil (1.3.1) las que dijo, esté donde esté
--                                        (AlfaManada.MisionesDe)
--   J.OfrecerATodos(), J.Cuantos()       (1.3.1) cada 20 s: lo caducado se
--                                        olvida (1.7.0: ya no ofrece nada)
--   J.ConMision(q) -> n, { claves }      (1.7.0, G1) los lobos que llevan `q`
--                                        (frescos), sin tu grupo ni los silenciados
-- 1M solo se acepta por el canal o la hermandad, nunca por susurro (1.3.1).

local ADDON, M = ...
local N = AlfaNucleo
local U, L, ID = M.U, M.L, M.ID

local J = {}
M.Juntos = J

local type, tonumber, pairs, ipairs, pcall, format = type, tonumber, pairs, ipairs, pcall, string.format
local concat, sort = table.concat, table.sort

local V = "1"
local MAX = 15         -- misiones por mensaje
local HUECO = 60       -- segundos entre dos envíos
local REFRESCO = 300   -- se repite la lista (para quien llegó después)
local CADUCA = 900     -- lo que dijo otro vale esto

local function on(clave) return N.Get(ID, clave) and true or false end
local function activo() return on("compartir") and N.Get(ID, "cazarJuntos") ~= false end

J.version = 0
local function cambio()
	J.version = J.version + 1
	if M.Avisar then M.Avisar() end
end
-- 1.7.0 (G1): el rastreador se repinta solo si cambió quién lleva TUS misiones
-- (no con cada 1M que llega: hay decenas de lobos).
local function avisarRastreador()
	if N.Emitir then N.Emitir("ALFA_MANADA_MISIONES") end
end

---------------------------------------------------------------------------
-- Tus misiones
---------------------------------------------------------------------------

local function leerDiario()
	local out, orden = {}, {}
	local Q = C_QuestLog
	if type(Q) == "table" and type(Q.GetNumQuestLogEntries) == "function" and type(Q.GetInfo) == "function" then
		local ok, n = pcall(Q.GetNumQuestLogEntries)
		n = ok and U.Numero(n) or 0
		for i = 1, math.min(n, 60) do
			local okI, info = pcall(Q.GetInfo, i)
			if okI and type(info) == "table" and not U.Leer(info.isHeader) and not U.Leer(info.isHidden) then
				local id = U.Numero(info.questID)
				if id and id > 0 and not out[id] then
					out[id] = U.Texto(info.title) or ""
					orden[#orden + 1] = id
				end
			end
		end
	elseif type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
		local ok, n = pcall(GetNumQuestLogEntries)
		n = ok and U.Numero(n) or 0
		for i = 1, math.min(n, 60) do
			local okI, titulo, _, _, cabeza, _, _, _, id = pcall(GetQuestLogTitle, i)
			id = okI and U.Numero(id) or nil
			if id and id > 0 and not U.Leer(cabeza) and not out[id] then
				out[id] = U.Texto(titulo) or ""
				orden[#orden + 1] = id
			end
		end
	end
	return out, orden
end

local mias, ordenMias = {}, {}
function J.Mias() return mias end

---------------------------------------------------------------------------
-- Lo que dicen los lobos
---------------------------------------------------------------------------

local suyas = {} -- clave -> { ids = { [id] = true }, at, remitente }

-- Tu zona ahora, o false (sin posición).
local function miZona()
	local map = U.MiPosicion()
	return map and U.ZonaDe(map) or false
end

-- El mismo continente y la misma zona que tú (con su última posición).
-- `zona` (1.3.1): tu zona ya calculada (una vez por vuelta, no por lobo).
local function deMiZona(clave, zona)
	if zona == nil then zona = miZona() end
	if not zona then return false end
	local G = M.Gente
	local e = G.Alfa(clave) or G.EnGrupo(clave)
	if not (e and e.map) then return false end
	return U.ZonaDe(e.map) == zona
end

function J.Comunes(clave, zona)
	local s = clave and suyas[clave]
	if not s or not activo() or U.Ahora() - s.at > CADUCA or not deMiZona(clave, zona) then return 0, {} end
	local lista = {}
	for id in pairs(s.ids) do
		if mias[id] then lista[#lista + 1] = id end
	end
	sort(lista)
	return #lista, lista
end

-- 1.3.7: los títulos de las misiones que haces con ese lobo, en corto:
-- "“A”, “B” y 2 más" (para su tarjeta en la página).
function J.Titulos(ids, tope)
	tope = tope or 2
	local t = {}
	for _, id in ipairs(ids or {}) do
		local titulo = mias[id]
		if type(titulo) == "string" and titulo ~= "" then t[#t + 1] = format(L["“%s”"], U.Cortar(titulo, 32)) end
	end
	if #t == 0 then return nil end
	if #t <= tope then
		if #t == 1 then return t[1] end
		return format(L["%s y %s"], concat(t, ", ", 1, #t - 1), t[#t])
	end
	return format(L["%s y %s"], concat(t, ", ", 1, tope), format(L["%d más"], #t - tope))
end

-- (1.3.1) A todos los lobos que dijeron sus misiones, de una vez: lo que
-- caducó se olvida (la tabla no crece con cada lobo del reino).
-- 1.7.0 (G1): ya no ofrece nada solo (el aviso «X también hace Y» se fue: lo
-- reemplaza el número de lobos del rastreador, que abre «Cazan contigo» con tu clic).
local function ofrecerATodos()
	local ahora, hubo = U.Ahora(), false
	for clave, s in pairs(suyas) do
		if ahora - (s.at or 0) > CADUCA then
			-- (si llevaba una de tus misiones, el número del rastreador baja)
			for id in pairs(s.ids) do if mias[id] then hubo = true break end end
			suyas[clave] = nil
		end
	end
	if hubo then avisarRastreador() end
end
J.OfrecerATodos = ofrecerATodos

-- 1.7.0 (G1): los lobos que dijeron (1M, en los últimos CADUCA segundos) que llevan `q`, sin los
-- de tu grupo (ya cazan contigo: su avance va bajo el objetivo, G4) ni los que silenciaste.
-- -> n, { claves } (ordenadas)
function J.ConMision(q)
	q = tonumber(q)
	if not q or not activo() then return 0, {} end
	local ahora = U.Ahora()
	local Ca = M.Callados
	local out = {}
	for clave, s in pairs(suyas) do
		if s.ids[q] and ahora - (s.at or 0) <= CADUCA and not (Ca and Ca.Esta and Ca.Esta(clave))
			and not U.EnMiGrupo(s.remitente) then
			out[#out + 1] = clave
		end
	end
	sort(out)
	return #out, out
end

-- ¿Cambió cuántos de tus misiones lleva ese lobo? (para no repintar el rastreador por nada)
local function tocaMias(a, b)
	for id in pairs(a or {}) do if mias[id] and not (b and b[id]) then return true end end
	for id in pairs(b or {}) do if mias[id] and not (a and a[id]) then return true end end
	return false
end

-- Para el banco y /alfa rendimiento: cuántos lobos dijeron sus misiones.
function J.Cuantos()
	local n = 0
	for _ in pairs(suyas) do n = n + 1 end
	return n
end

-- "Ana Smith-Reino" -> "Ana Smith" (1.3.1, para J.De).
local function sinReino(s) return type(s) == "string" and s:match("^(.-)%-[^%-%s]+$") or s end

local function numeros(s)
	local ids, n = {}, 0
	if type(s) ~= "string" or #s > 200 then return nil end
	for p in s:gmatch("[^,]+") do
		if not p:match("^%d+$") or #p > 9 then return nil end
		n = n + 1
		if n > MAX then break end
		ids[tonumber(p)] = true
	end
	return ids
end

M.Red.Oyentes.M = function(clave, remitente, _, f, canal)
	if canal == "WHISPER" or N.Get(ID, "cazarJuntos") == false then return end -- (1.3.1) nunca por susurro
	local ids = numeros(f[1] or "")
	if not ids then return end
	local antes = suyas[clave]
	suyas[clave] = { ids = ids, at = U.Ahora(), remitente = remitente, corta = U.Clave(sinReino(remitente)) }
	cambio()
	-- 1.7.0 (G1): sin aviso: el número del rastreador (si toca a tus misiones).
	if tocaMias(antes and antes.ids, ids) then avisarRastreador() end
end

-- (1.3.1) Las misiones que dijo un lobo: { [id] = true } (una copia), o nil
-- si no se sabe (no compartes, cazarJuntos apagado, nunca lo dijo o hace más
-- de CADUCA). Acepta "Ana Smith", "Ana-Smith" y "Ana Smith-Reino": el de otro
-- reino llega con su reino y el cuadro del grupo puede darlo sin él.
function J.De(nombre)
	if not activo() then return nil end
	local clave = U.Clave(nombre)
	if not clave then return nil end
	local s = suyas[clave]
	if not s then
		-- Sin reino de un lado: se compara sin el reino de los dos (y solo si es uno).
		local corta = U.Clave(sinReino(U.Texto(nombre)))
		for _, x in pairs(suyas) do
			if x.corta and (x.corta == corta or x.corta == clave) then
				if s then return nil end
				s = x
			end
		end
	end
	if not s or U.Ahora() - s.at > CADUCA then return nil end
	local out = {}
	for id in pairs(s.ids) do out[id] = true end
	return out
end

-- Quien deja de compartir se olvida también aquí.
local olvidarGente = M.Gente.Olvidar
M.Gente.Olvidar = function(clave, ...)
	if suyas[clave] then suyas[clave] = nil cambio() avisarRastreador() end
	return olvidarGente(clave, ...)
end

---------------------------------------------------------------------------
-- Enviar tu lista
---------------------------------------------------------------------------

local enviada, enviadaEn, programado = nil, -math.huge, false

function J.Texto()
	local ids = {}
	for i = 1, math.min(#ordenMias, MAX) do ids[i] = tostring(ordenMias[i]) end
	return V .. "M|" .. concat(ids, ",")
end

function J.Enviar(forzar)
	if not activo() then return false end
	local texto = J.Texto()
	local ahora = U.Ahora()
	if texto == enviada and not forzar then return false end
	if ahora - enviadaEn < HUECO then
		-- Muy pronto: sale cuando se cumpla el hueco.
		if not programado then
			programado = true
			N.Despues(HUECO - (ahora - enviadaEn) + 0.1, function()
				programado = false
				J.Enviar(forzar)
			end)
		end
		return false
	end
	if not M.Red.Enviar("M", texto) then return false end
	enviada, enviadaEn = texto, ahora
	return true
end

-- El diario cambió: se lee (fuera de combate) y sale si es otro.
local function alDiario()
	N.FueraDeCombate("manada.juntos", function()
		mias, ordenMias = leerDiario()
		J.Enviar()
		ofrecerATodos()
		cambio()
		avisarRastreador() -- (1.7.0: tus misiones cambiaron: el número de cada una también)
	end)
end
J.AlDiario = alDiario

-- Qué misiones llevas (sin su avance): de la firma del diario «id:listo:avance,...».
local function soloIds(firma)
	if type(firma) ~= "string" then return nil end
	local ids = {}
	for q in firma:gmatch("(%d+):%d+:%d+") do ids[#ids + 1] = q end
	table.sort(ids)
	return concat(ids, ",")
end
J.SoloIds = soloIds

local ultimaFirma -- la de la última lectura
J.lecturas = 0 -- (para el banco: cuántas veces se leyó el diario)
local function alCambiarDiario(_, firma)
	local f = soloIds(firma)
	if f and f == ultimaFirma then return end
	ultimaFirma = f
	J.lecturas = J.lecturas + 1
	alDiario()
end
J.AlCambiarDiario = alCambiarDiario

if N.AlDiario then
	N.AlDiario("manada.juntos", alCambiarDiario)
else
	local pendiente = false
	local function luego()
		if pendiente then return end
		pendiente = true
		N.Despues(2, function()
			pendiente = false
			J.lecturas = J.lecturas + 1
			alDiario()
		end)
	end
	for _, ev in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do
		N.Evento(ev, luego)
	end
end

N.AlConectar(function()
	N.Despues(25, alDiario)
	M.Cada("manada.juntos", REFRESCO, function()
		if activo() and #ordenMias > 0 then J.Enviar(true) end
	end)
	-- Su lista pudo llegar antes que su posición: se vuelve a mirar.
	-- (1.3.1) Y lo que caducó se olvida aquí.
	M.Cada("manada.juntosOfrecer", 20, function()
		if InCombatLockdown and InCombatLockdown() then return end
		ofrecerATodos()
	end)
end)

-- Para el banco: lo que dijo cada lobo.
function J.Olvidar() suyas = {} end
