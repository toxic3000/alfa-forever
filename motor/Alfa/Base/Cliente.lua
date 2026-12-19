-- Alfa - Base: lo que Alfa le pregunta al juego (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- N.Cliente (Cl): cada pregunta al cliente de Forever en un solo lugar, escrita
-- desde la documentación del juego (referencia/wow-ui-source: QuestLog, Map,
-- Item, Spell, SkillInfo, Reputation, AddOns). Todo es a prueba de clientes sin
-- la función (da nil/false/0) y de valores secretos (en combate y mazmorras el
-- juego puede dar un valor «secreto»: nunca se compara ni se prueba en un if;
-- se pregunta antes con Cl.Secreto y cuenta como «no sé»). Las firmas exactas:
-- docs/notas-1.4.8/base.md. La tabla vieja → nueva (lo que cambia tools/migrar.py):
-- tools/migrar.py, CLIENTE.
--
-- Misiones   MisionesDelDiario, ListaParaEntregar, EnMision, MisionHecha, MisionFallida,
--            Trivial, NivelMision, TituloMision, ObjetivosMision, EtiquetaObjetivo,
--            TopeDiario, PedirMision
-- Jugador    Jugador, Faccion, RangoOficio, NombreOficio, OFICIOS, ConoceHechizo,
--            HechizoDelJugador, Reputacion, Hogar, Dinero, EnCombate
-- Mapa       MapaAMundo, MundoAMapa, PosicionJugador, PosicionEnMapa, PosicionUnidad,
--            ZonaUnidad, Continente, NombreMapa, NombreMapaJuego, NombreArea, Orientacion,
--            PuedeAbrirMapa, AbrirMapa, EnInstancia, MapaInstancia, EnVuelo
-- Objetos    PedirObjeto(id, fn), NombreObjeto, CalidadObjeto, CuantosObjetos, EnlaceObjeto,
--            IconoObjeto, ObjetoUsable, IconoHechizo, EnlaceHechizo, RecargaHechizo, PedirHechizo
-- Unidades   NombreCompleto, IdPnj, SoyYo, RemitenteEs, NombreRemitente, Ahora
-- Varios     Secreto, Legible, HayAddon, Mayus, Soporta
--
-- N.ObjetoListo(id, fn) es Cl.PedirObjeto con su aviso (mejora C65).

local B = AlfaBase
local Cl = {}
B.Cliente = Cl

local type, tonumber, select, pcall, ipairs, floor = type, tonumber, select, pcall, ipairs, math.floor

---------------------------------------------------------------------------
-- Secretos
---------------------------------------------------------------------------
local function secreto(v)
	if v == nil or issecretvalue == nil then return false end
	return issecretvalue(v) and true or false
end
Cl.Secreto = secreto

-- El valor tal cual, o nil si el juego lo guarda en secreto.
function Cl.Legible(v)
	if secreto(v) then return nil end
	return v
end
local legible = Cl.Legible

-- Llama a una función del juego que puede no existir o fallar: -> ok, valores...
local function preguntar(fn, ...)
	if type(fn) ~= "function" then return false end
	return pcall(fn, ...)
end

-- Un número legible (nada de secretos, ni NaN), o nil.
local function numero(v)
	if secreto(v) then return nil end
	v = tonumber(v)
	if v == nil or v ~= v then return nil end
	return v
end

-- Un sí legible: un secreto cuenta como «no».
local function si(v)
	if secreto(v) then return false end
	return v and true or false
end

---------------------------------------------------------------------------
-- Misiones (C_QuestLog)
---------------------------------------------------------------------------
local function QL() return C_QuestLog end

-- 1.7.0: lo que entregaste en esta sesión, dicho por el juego en el momento (QUEST_TURNED_IN). A veces tarda unos
-- segundos en ponerla entre las completadas (y hay unas que nunca pone): mientras, la guía la volvía a pedir. Al
-- tomarla otra vez deja de contar. { [misión] = true | "repite" } («repite»: se puede volver a tomar; para una guía
-- ya está, pero no cuenta como hecha: sigue saliendo entre las que puedes tomar)
local entregadas = {}
Cl.Entregadas = entregadas

function Cl.MisionHecha(id)
	if entregadas[id] == true then return true end
	local q = QL()
	if not (q and q.IsQuestFlaggedCompleted) then return false end
	local ok, v = pcall(q.IsQuestFlaggedCompleted, id)
	return ok and si(v)
end

function Cl.EnMision(id)
	local q = QL()
	if not (q and q.IsOnQuest) then return false end
	local ok, v = pcall(q.IsOnQuest, id)
	return ok and si(v)
end

local function repetible(id)
	local q = QL()
	if not (q and q.IsRepeatableQuest) then return false end
	local ok, v = pcall(q.IsRepeatableQuest, id)
	return ok and not secreto(v) and v == true
end

-- (aquí, en la base, para enterarse antes que nadie: los demás módulos preguntan en ese mismo evento)
B.Evento("QUEST_TURNED_IN", function(_, q)
	q = numero(q)
	if q then entregadas[q] = repetible(q) and "repite" or true end
end)
-- (QUEST_ACCEPTED trae la misión en Forever; su renglón y la misión en los clientes viejos)
B.Evento("QUEST_ACCEPTED", function(_, a, b)
	local q = numero(b) or numero(a)
	if q then entregadas[q] = nil end
end)

-- En el diario y lista para entregar (ReadyForTurnIn; si no, IsComplete).
function Cl.ListaParaEntregar(id)
	if not Cl.EnMision(id) then return false end
	local q = QL()
	if q.ReadyForTurnIn then
		local ok, v = pcall(q.ReadyForTurnIn, id)
		if ok and si(v) then return true end
	end
	if q.IsComplete then
		local ok, v = pcall(q.IsComplete, id)
		if ok and si(v) then return true end
	end
	return false
end

-- En el diario y fallida (escolta perdida, tiempo acabado).
function Cl.MisionFallida(id)
	local q = QL()
	if not (q and q.IsFailed) or not Cl.EnMision(id) then return false end
	local ok, v = pcall(q.IsFailed, id)
	return ok and si(v)
end

-- Los objetivos: { { text, type, finished, numFulfilled, numRequired } } o nil.
-- Uno de suceso viene 0/0 en el juego: aquí sale 1 requerido y 0 o 1 según
-- `finished` (lo que de verdad dice si está hecho).
function Cl.ObjetivosMision(id)
	local q = QL()
	if not (q and q.GetQuestObjectives) then return nil end
	local ok, lista = pcall(q.GetQuestObjectives, id)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil end
	local out = {}
	for i = 1, #lista do
		local o = lista[i]
		if secreto(o) then o = nil end
		local hecho = type(o) == "table" and si(o.finished) or false
		local pide = type(o) == "table" and numero(o.numRequired) or 0
		local lleva = type(o) == "table" and numero(o.numFulfilled) or 0
		pide, lleva = pide or 0, lleva or 0
		if pide <= 0 then pide, lleva = 1, hecho and 1 or 0 end
		local texto = type(o) == "table" and legible(o.text) or nil
		local tipo = type(o) == "table" and legible(o.type) or nil
		out[i] = { text = type(texto) == "string" and texto or "", type = type(tipo) == "string" and tipo or "",
			finished = hecho, numFulfilled = lleva, numRequired = pide }
	end
	return out
end

-- El nombre de un objetivo sin sus cuentas: «Lobo muerto: 3/10» -> «Lobo muerto»;
-- «3/10 Lobo muerto» también. Solo cuentas -> "". El francés trae «|4uno:varios;»
-- (gramática del juego, no es parte del nombre) y a veces un espacio duro.
function Cl.EtiquetaObjetivo(texto)
	if type(texto) ~= "string" or secreto(texto) then return "" end
	local s = texto:gsub("|4[^|;]*;", ""):gsub("\194\160", " ")
	s = s:gsub("\239\188\154(%s*%d+%s*/%s*%d+%s*)$", ":%1") -- (los dos puntos anchos del chino)
	s = s:gsub("%s*:%s*%d+%s*/%s*%d+%s*$", "")
	s = s:gsub("^%s*%d+%s*/%s*%d+%s+", "")
	s = s:match("^%s*(.-)%s*$") or ""
	if s == "slain" then return "" end
	return (s:gsub("%s+slain$", ""))
end

function Cl.TituloMision(id)
	local q = QL()
	if not (q and q.GetTitleForQuestID) then return nil end
	local ok, t = pcall(q.GetTitleForQuestID, id)
	t = ok and legible(t) or nil
	if type(t) == "string" and t ~= "" then return t end
	return nil
end

-- Pide al servidor los datos de una misión (QUEST_DATA_LOAD_RESULT avisa).
function Cl.PedirMision(id)
	local q = QL()
	if type(id) == "number" and q and q.RequestLoadQuestByID then pcall(q.RequestLoadQuestByID, id) end
end

-- Las misiones del diario, en su orden (sin encabezados ni ocultas).
function Cl.MisionesDelDiario()
	local out = {}
	local q = QL()
	if not (q and q.GetNumQuestLogEntries and q.GetInfo) then return out end
	local ok, n = pcall(q.GetNumQuestLogEntries)
	n = ok and numero(n) or 0
	for i = 1, n do
		local ok2, info = pcall(q.GetInfo, i)
		if ok2 and type(info) == "table" and not si(info.isHeader) and not si(info.isHidden) then
			local id = numero(info.questID)
			if id and id > 0 then out[#out + 1] = id end
		end
	end
	return out
end

-- Cuántas misiones caben en el diario (el juego; si no dice, las 40 de Forever).
function Cl.TopeDiario()
	local q = QL()
	local ok, n = preguntar(q and q.GetMaxNumQuestsCanAccept)
	n = ok and numero(n) or nil
	if n and n > 0 then return n end
	return 40
end

-- El nivel gris clásico (sin experiencia de misiones a ese nivel o menos).
local function nivelGris(nivel)
	if nivel <= 5 then return 0 end
	if nivel <= 39 then return nivel - 5 - floor(nivel / 10) end
	if nivel <= 59 then return nivel - 1 - floor(nivel / 5) end
	return nivel - 9
end

-- ¿Una misión de nivel `nivelMision` es gris para un personaje de nivel `nivel`?
-- Con el rango del juego (C_QuestLog.GetTrivialRange: gris si queda más abajo
-- que eso); si no, la tabla clásica.
function Cl.Trivial(nivelMision, nivel)
	nivelMision, nivel = numero(nivelMision), numero(nivel)
	if not (nivelMision and nivel) then return false end
	local q = QL()
	local ok, rango = preguntar(q and q.GetTrivialRange)
	rango = ok and numero(rango) or nil
	if rango then return nivel - nivelMision > rango end
	return nivelMision <= nivelGris(nivel)
end

-- El nivel que el diario muestra («[12]»), o nil.
function Cl.NivelMision(id)
	local q = QL()
	local ok, n = preguntar(q and q.GetQuestDifficultyLevel, id)
	n = ok and numero(n) or nil
	if n and n > 0 then return n end
	return nil
end

---------------------------------------------------------------------------
-- Jugador
---------------------------------------------------------------------------
-- "Alliance", "Horde" o nil (neutral, sin leer o secreto).
function Cl.Faccion()
	local ok, f = preguntar(UnitFactionGroup, "player")
	f = ok and legible(f) or nil
	if f == "Alliance" or f == "Horde" then return f end
	return nil
end

-- { name, realm, guid, level, xp, xpMax, race, class, faction } (los nombres de
-- siempre, en inglés, para que quien lo lee no cambie).
function Cl.Jugador()
	local function uno(fn, ...)
		local ok, a, b = preguntar(fn, ...)
		if not ok then return nil, nil end
		return legible(a), legible(b)
	end
	local _, raza = uno(UnitRace, "player")
	local _, clase = uno(UnitClass, "player")
	local nombre = uno(UnitName, "player")
	local reino = uno(GetRealmName)
	return {
		name = nombre,
		realm = reino,
		guid = (uno(UnitGUID, "player")),
		level = numero((uno(UnitLevel, "player"))) or 1,
		xp = numero((uno(UnitXP, "player"))) or 0,
		xpMax = numero((uno(UnitXPMax, "player"))) or 0,
		race = raza,
		class = clase,
		faction = Cl.Faccion() or "Neutral",
	}
end

-- Las líneas de oficio clásicas (SkillLine), para nombrar un oficio en
-- cualquier idioma. Equitación (762) es la única de Forever.
Cl.OFICIOS = {
	alchemy = 171, blacksmithing = 164, enchanting = 333, engineering = 202,
	herbalism = 182, leatherworking = 165, mining = 186, skinning = 393,
	tailoring = 197, cooking = 185, fishing = 356, ["first aid"] = 129,
	riding = 762,
}

-- rango, tope de una línea aprendida (nil si no está aprendida)
local function aprendida(info)
	if type(info) ~= "table" or si(info.isHeader) then return nil end
	local r, t = numero(info.rank) or 0, numero(info.maxRank) or 0
	if r == 0 and t == 0 then return nil end
	return r, t
end

-- Lo que el personaje lleva de un oficio (id de línea o nombre: "Alchemy",
-- "first aid"): rango, tope; nil si no lo tiene o el juego no dice.
function Cl.RangoOficio(lineaONombre)
	local id, nombre
	if type(lineaONombre) == "number" then
		id = lineaONombre
	elseif type(lineaONombre) == "string" then
		nombre = lineaONombre:lower()
		id = Cl.OFICIOS[nombre]
	else
		return nil
	end
	local S = C_SkillInfo
	if id and S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, id)
		if ok then
			local r, t = aprendida(info)
			if r then return r, t end
		end
	end
	if GetProfessions and GetProfessionInfo then
		local lista = { GetProfessions() }
		for i = 1, 5 do
			local indice = lista[i]
			if indice then
				local ok, pnombre, _, r, t, _, _, linea = pcall(GetProfessionInfo, indice)
				pnombre = ok and legible(pnombre) or nil
				if ok and ((id and linea == id) or (nombre and type(pnombre) == "string" and pnombre:lower() == nombre)) then
					return numero(r) or 0, numero(t) or 0
				end
			end
		end
	end
	if S and S.GetNumSkillLines and S.GetSkillLineInfo then
		local ok, n = pcall(S.GetNumSkillLines)
		for i = 1, (ok and numero(n) or 0) do
			local ok2, info = pcall(S.GetSkillLineInfo, i)
			if ok2 and type(info) == "table" then
				local inombre = legible(info.name)
				if (id and info.skillID == id) or (nombre and type(inombre) == "string" and inombre:lower() == nombre) then
					local r, t = aprendida(info)
					if r then return r, t end
				end
			end
		end
	end
	return nil
end

-- El nombre de una línea de oficio en el idioma del juego, o nil.
function Cl.NombreOficio(linea)
	if type(linea) ~= "number" then return nil end
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, linea)
		local n = ok and type(info) == "table" and legible(info.name) or nil
		if type(n) == "string" and n ~= "" then return n end
	end
	if GetProfessions and GetProfessionInfo then
		local lista = { GetProfessions() }
		for i = 1, 5 do
			if lista[i] then
				local ok, pnombre, _, _, _, _, _, l = pcall(GetProfessionInfo, lista[i])
				pnombre = ok and legible(pnombre) or nil
				if ok and l == linea and type(pnombre) == "string" and pnombre ~= "" then return pnombre end
			end
		end
	end
	return nil
end

-- Un hechizo que el personaje tiene, armas incluidas (el libro de Forever dice
-- que no a esas; IsPlayerSpell sí): true, false o nil si no se puede saber.
function Cl.HechizoDelJugador(id)
	if not id then return nil end
	local ok, v = preguntar(IsPlayerSpell, id)
	if not ok then return nil end
	return si(v)
end

-- En el libro de hechizos, o una receta aprendida (que no están en el libro).
function Cl.ConoceHechizo(id)
	if not id then return false end
	local SB = C_SpellBook
	if SB and SB.IsSpellKnown then
		local ok, v = pcall(SB.IsSpellKnown, id)
		if ok and si(v) then return true end
	elseif IsPlayerSpell then
		local ok, v = pcall(IsPlayerSpell, id)
		if ok and si(v) then return true end
	elseif IsSpellKnown then
		local ok, v = pcall(IsSpellKnown, id)
		if ok and si(v) then return true end
	end
	local T = C_TradeSkillUI
	if T and T.GetRecipeInfo then
		local ok, r = pcall(T.GetRecipeInfo, id)
		if ok and type(r) == "table" and si(r.learned) then return true end
	end
	return false
end

-- Una facción: nivel (1 Odiado .. 8 Exaltado), valor, mínimo, máximo, nombre; nil sin datos.
function Cl.Reputacion(id)
	if not id then return nil end
	local R = C_Reputation
	if R and R.GetFactionDataByID then
		local ok, d = pcall(R.GetFactionDataByID, id)
		if not ok or type(d) ~= "table" or not numero(d.reaction) then return nil end
		return numero(d.reaction), numero(d.currentStanding) or 0, numero(d.currentReactionThreshold) or 0,
			numero(d.nextReactionThreshold) or 0, legible(d.name)
	end
	if GetFactionInfoByID then
		local ok, nombre, _, nivel, minimo, maximo, valor = pcall(GetFactionInfoByID, id)
		if not ok or not numero(nivel) then return nil end
		return numero(nivel), numero(valor) or 0, numero(minimo) or 0, numero(maximo) or 0, legible(nombre)
	end
	return nil
end

-- Donde está atada la piedra de hogar, o nil.
function Cl.Hogar()
	local ok, l = preguntar(GetBindLocation)
	l = ok and legible(l) or nil
	if type(l) ~= "string" or l == "" then return nil end
	return l
end

-- El dinero del personaje en cobres (0 si el juego no dice).
function Cl.Dinero()
	local ok, c = preguntar(GetMoney)
	return ok and numero(c) or 0
end

function Cl.EnCombate()
	if InCombatLockdown and InCombatLockdown() then return true end
	local ok, v = preguntar(UnitAffectingCombat, "player")
	return ok and si(v)
end

---------------------------------------------------------------------------
-- Mapa y posiciones
--   (las x, y de un mapa van en 0-100; las del mundo, como las da el juego:
--   wx al norte, wy al oeste)
---------------------------------------------------------------------------
local vector -- uno solo, reusado (la flecha pregunta muchas veces por segundo)
local function vec(x, y)
	if not vector then
		local crear = rawget(_G, "CreateVector2D")
		vector = type(crear) == "function" and crear(0, 0) or {}
	end
	vector.x, vector.y = x, y
	return vector
end

local function xy(v)
	if secreto(v) or (type(v) ~= "table" and type(v) ~= "userdata") then return nil end
	if v.GetXY then return v:GetXY() end
	return v.x, v.y
end

-- Los marcos de las zonas de la época clásica (map -> { c, top, bottom, left, right }):
-- los llena quien tiene esos datos (el puente: los de las guías del motor).
Cl.MARCOS_ERA = Cl.MARCOS_ERA or {}

-- 1.5.0 (oleada 3, B): sin Polestar nadie los llena, así que cada marco se saca
-- cuando hace falta y se recuerda: primero lo medido con /alfa mapas
-- (AlfaNucleoDB.mapas.marcos), si no, el juego mismo (las esquinas (0,0) y
-- (1,1) del mapa con C_Map.GetWorldPosFromMapPos). En combate no se mide:
-- se responde «no sé» y se vuelve a intentar después. Un mapa sin marco se
-- recuerda como «no hay» (false) para no preguntar cada vez.
local sinMarco = {}
local function marcoDelJuego(mapa)
	local M = rawget(_G, "C_Map")
	if not (M and M.GetWorldPosFromMapPos and type(mapa) == "number") then return nil end
	local ok, c, p0 = pcall(M.GetWorldPosFromMapPos, mapa, vec(0, 0))
	if not ok or not c or secreto(c) or not p0 then return nil end
	local ok2, c2, p1 = pcall(M.GetWorldPosFromMapPos, mapa, vec(1, 1))
	if not ok2 or c2 ~= c or not p1 then return nil end
	local top, left = xy(p0)
	local bottom, right = xy(p1)
	if secreto(top) or secreto(left) or secreto(bottom) or secreto(right) then return nil end
	top, left, bottom, right = tonumber(top), tonumber(left), tonumber(bottom), tonumber(right)
	if not (top and left and bottom and right) or top == bottom or left == right then return nil end
	return { c = c, top = top, left = left, bottom = bottom, right = right }
end
function Cl.MarcoDeMapa(mapa)
	if type(mapa) ~= "number" then return nil end
	local m = rawget(Cl.MARCOS_ERA, mapa)
	if m then return m end
	if sinMarco[mapa] then return nil end
	local db = rawget(_G, "AlfaNucleoDB")
	local med = type(db) == "table" and type(db.mapas) == "table" and type(db.mapas.marcos) == "table" and db.mapas.marcos[mapa]
	if type(med) == "table" and med.c and med.top and med.bottom and med.left and med.right then
		m = { c = med.c, top = med.top, bottom = med.bottom, left = med.left, right = med.right }
	else
		local pelea = rawget(_G, "InCombatLockdown")
		if pelea and pelea() then return nil end
		m = marcoDelJuego(mapa)
	end
	if m then rawset(Cl.MARCOS_ERA, mapa, m) else sinMarco[mapa] = true end
	return m
end
if getmetatable(Cl.MARCOS_ERA) == nil then
	setmetatable(Cl.MARCOS_ERA, { __index = function(_, mapa) return Cl.MarcoDeMapa(mapa) end })
end

local function aMundo(mapa, x, y)
	local M = C_Map
	if not (M and M.GetWorldPosFromMapPos) then return nil end
	local ok, c, pos = pcall(M.GetWorldPosFromMapPos, mapa, vec(x / 100, y / 100))
	if not ok or secreto(c) then return nil end
	local wx, wy = xy(pos)
	if not c or not wx or secreto(wx) or secreto(wy) then return nil end
	return c, wx, wy
end

-- (mapa, x, y en 0-100, marco) -> continente, wx, wy | nil. marco "e": las
-- coordenadas de la época clásica (Cl.MARCOS_ERA); si no, las del juego.
function Cl.MapaAMundo(mapa, x, y, marco)
	if not (mapa and x and y) then return nil end
	if marco == "e" then
		local b = Cl.MARCOS_ERA[mapa]
		if not b then return nil end
		return b.c, b.top + (b.bottom - b.top) * y / 100, b.left + (b.right - b.left) * x / 100
	end
	return aMundo(mapa, x, y)
end

-- Las esquinas de un mapa en el mundo, una vez por mapa (respaldo de MundoAMapa).
local esquinas = {}
local function esquinasDe(mapa)
	local e = esquinas[mapa]
	if e == nil then
		e = false
		local c1, arriba, izq = aMundo(mapa, 0, 0)
		local c2, abajo, der = aMundo(mapa, 100, 100)
		if c1 and c1 == c2 and arriba ~= abajo and izq ~= der then
			e = { c = c1, top = arriba, bottom = abajo, left = izq, right = der }
		end
		esquinas[mapa] = e
	end
	return e or nil
end

-- (continente, wx, wy, mapa) -> x, y en 0-100 sobre ese mapa | nil
function Cl.MundoAMapa(continente, wx, wy, mapa)
	if not (continente and wx and wy and mapa) then return nil end
	local M = C_Map
	if M and M.GetMapPosFromWorldPos then
		local ok, m, pos = pcall(M.GetMapPosFromWorldPos, continente, vec(wx, wy), mapa)
		if ok and m == mapa then
			local x, y = xy(pos)
			if x and not secreto(x) then return x * 100, y * 100 end
		end
	end
	local e = esquinasDe(mapa)
	if not e or e.c ~= continente then return nil end
	return (wy - e.left) / (e.right - e.left) * 100, (wx - e.top) / (e.bottom - e.top) * 100
end

-- Dónde está una unidad sobre su mejor mapa, preguntándole al juego (sin caché).
local function posicionDe(unidad)
	local M = C_Map
	if not (M and M.GetBestMapForUnit and M.GetPlayerMapPosition) then return nil end
	local ok, mapa = pcall(M.GetBestMapForUnit, unidad)
	mapa = ok and numero(mapa) or nil
	if not mapa then return nil end
	local ok2, pos = pcall(M.GetPlayerMapPosition, mapa, unidad)
	if not ok2 then return nil end
	local x, y = xy(pos)
	if secreto(x) or secreto(y) or type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return nil end
	return mapa, x * 100, y * 100
end

---------------------------------------------------------------------------
-- 1.5.6 (R8): tu posición, una sola vez por cuadro.
-- C_Map.GetPlayerMapPosition da una tabla nueva en cada pregunta, y la flecha,
-- el mapa, el minimapa y la manada preguntaban de 1,5 a 3,4 veces por cuadro.
-- Ahora la primera pregunta de cada cuadro va al juego y las demás leen lo
-- guardado (GetTime() no cambia dentro de un cuadro). Y afuera de instancias la
-- del mundo sale de UnitPosition: cuatro números, sin tabla y sin pasar por el
-- mapa. N.MiPosicion() / N.MiPosicionMundo() (Alfa_Nucleo/Posicion.lua) son
-- la cara de esto para los módulos.
-- En el banco el reloj no corre solo (las escenas mueven al jugador sin mover
-- NOW): ahí todo sigue como antes, salvo con BANCO_POSICION_CUADRO = true.
---------------------------------------------------------------------------
local cuadroMapa, pMapa, pX, pY
local cuadroMundo, wC, wX, wY
-- Cuántas veces se le preguntó de verdad al juego (para /alfa rendimiento y el banco).
Cl.POSICION_PREGUNTAS = { mapa = 0, mundo = 0 }
local preguntas = Cl.POSICION_PREGUNTAS

local function cuadroActual()
	if rawget(_G, "FIRE_EVENT") ~= nil and rawget(_G, "BANCO_POSICION_CUADRO") ~= true then return nil end
	local t = rawget(_G, "GetTime")
	return type(t) == "function" and t() or nil
end

-- Olvida lo guardado de este cuadro (al cambiar de zona o de mapa a la mitad).
function Cl.OlvidarPosicion() cuadroMapa, cuadroMundo = nil, nil end

-- Tu mapa y tu lugar en él: mapa, x, y (0-100) | nil. Una pregunta por cuadro.
function Cl.MiPosicion()
	local t = cuadroActual()
	if t and t == cuadroMapa then return pMapa, pX, pY end
	preguntas.mapa = preguntas.mapa + 1
	local m, x, y = posicionDe("player")
	cuadroMapa, pMapa, pX, pY = t, m, x, y
	return m, x, y
end

-- Tu lugar en el mundo por UnitPosition (afuera de instancias): c, wx, wy | nil.
local function mundoPorUnidad()
	local f = rawget(_G, "UnitPosition")
	if type(f) ~= "function" or Cl.EnInstancia() then return nil end
	local ok, wx, wy, _, c = pcall(f, "player")
	if not ok or secreto(wx) or secreto(wy) or secreto(c) then return nil end
	if type(wx) ~= "number" or type(wy) ~= "number" or type(c) ~= "number" then return nil end
	if wx == 0 and wy == 0 then return nil end
	return c, wx, wy
end

-- Tu lugar en el mundo: continente, wx, wy | nil. Una pregunta por cuadro.
function Cl.MiPosicionMundo()
	local t = cuadroActual()
	if t and t == cuadroMundo then return wC, wX, wY end
	preguntas.mundo = preguntas.mundo + 1
	local c, wx, wy
	-- en el banco, UnitPosition solo con el caché prendido (las escenas viejas
	-- mueven al jugador por el mapa y su UnitPosition no se entera)
	if t then c, wx, wy = mundoPorUnidad() end
	if not c then
		local mapa, x, y = Cl.PosicionEnMapa()
		if mapa then c, wx, wy = Cl.MapaAMundo(mapa, x, y) end
	end
	cuadroMundo, wC, wX, wY = t, c, wx, wy
	return c, wx, wy
end

-- Dónde está una unidad del grupo sobre su mejor mapa: mapa, x, y (0-100) | nil.
-- La tuya ("player") sale de Cl.MiPosicion (una vez por cuadro).
function Cl.PosicionUnidad(unidad)
	if unidad == "player" then return Cl.MiPosicion() end
	return posicionDe(unidad)
end

function Cl.PosicionEnMapa() return Cl.PosicionUnidad("player") end

-- Dónde está el jugador en el mundo: continente, wx, wy | nil.
function Cl.PosicionJugador() return Cl.MiPosicionMundo() end

local TIPO_CONTINENTE, TIPO_ZONA = 2, 3 -- Enum.UIMapType

-- 1.8.4 (extra 3): lo que el juego dice de un mapa (nombre, tipo, padre) no cambia en la sesión: se pregunta una vez por mapa
-- (la zona, el continente y el nombre lo pedían 1 093 veces en una sesión corta). Solo se guarda si no vino nada en secreto.
local infoMapas, infoMapaPreguntas = {}, 0
function Cl.PreguntasInfoMapa() return infoMapaPreguntas end
local infoMapasF
local function infoMapa(mapa)
	local M = C_Map
	if not (M and M.GetMapInfo) then return nil end
	if infoMapasF ~= M.GetMapInfo then infoMapas, infoMapasF = {}, M.GetMapInfo end -- (otra función del juego: lo guardado ya no es suyo)
	local g = infoMapas[mapa]
	if g then return g end
	infoMapaPreguntas = infoMapaPreguntas + 1
	local ok, i = pcall(M.GetMapInfo, mapa)
	if ok and type(i) == "table" then
		if not (secreto(i.name) or secreto(i.mapType) or secreto(i.parentMapID) or secreto(i.mapID)) then infoMapas[mapa] = i end
		return i
	end
	return nil
end

-- La zona de una unidad: su mejor mapa, subiendo por los padres desde cuevas,
-- pueblos y mapas chicos. nil si el juego no dice (instancia).
function Cl.ZonaUnidad(unidad)
	local M = C_Map
	local ok, mapa = preguntar(M and M.GetBestMapForUnit, unidad)
	mapa = ok and numero(mapa) or nil
	if not mapa then return nil end
	for _ = 1, 12 do
		local i = infoMapa(mapa)
		local padre = i and numero(i.parentMapID)
		if not i or (numero(i.mapType) or TIPO_ZONA) <= TIPO_ZONA or not padre or padre == 0 then break end
		mapa = padre
	end
	return mapa
end

-- El continente de un mapa (subiendo por los padres), o nil.
local continentes = {}
function Cl.Continente(mapa)
	if not mapa then return nil end
	local c = continentes[mapa]
	if c ~= nil then return c or nil end
	c = false
	local m = mapa
	for _ = 1, 12 do
		local i = infoMapa(m)
		if not i then break end
		if i.mapType == TIPO_CONTINENTE then c = i.mapID or m break end
		local padre = numero(i.parentMapID)
		if not padre or padre == 0 or padre == m then break end
		m = padre
	end
	continentes[mapa] = c
	return c or nil
end

-- El nombre de un mapa como lo da el juego, o nil.
function Cl.NombreMapaJuego(mapa)
	if not mapa then return nil end
	local i = infoMapa(mapa)
	local n = i and legible(i.name)
	if type(n) == "string" then return n end
	return nil
end

-- El nombre de un mapa para mostrar: el del juego; si no, el de quien sepa
-- (Cl.NombreMapaRespaldo, que llena el puente con las zonas del motor).
function Cl.NombreMapa(mapa)
	if not mapa then return nil end
	local n = Cl.NombreMapaJuego(mapa)
	if n and n ~= "" then return n end
	local r = Cl.NombreMapaRespaldo
	if type(r) == "function" then
		local ok, otro = pcall(r, mapa)
		if ok and type(otro) == "string" and otro ~= "" then return otro end
	end
	return nil
end

-- El nombre de un área (AreaTable) en el idioma del juego, o nil.
function Cl.NombreArea(area)
	if type(area) ~= "number" then return nil end
	local M = C_Map
	local ok, n = preguntar(M and M.GetAreaInfo, area)
	n = ok and legible(n) or nil
	if type(n) ~= "string" or n == "" then return nil end
	return n
end

function Cl.Orientacion()
	local ok, o = preguntar(GetPlayerFacing)
	return ok and numero(o) or nil
end

-- Abrir el mapa del mundo: con el abridor del juego (C_Map.OpenWorldMap; el
-- OpenWorldMap global deja el mapa «manchado» y bloquea abrirlo en combate),
-- nunca en combate ni con la interfaz de mando (su foco se queda con el mapa).
local function abridor()
	if B.ConMando() then return nil end
	if C_Map and C_Map.OpenWorldMap then return C_Map.OpenWorldMap end
	return OpenWorldMap
end

function Cl.PuedeAbrirMapa() return abridor() ~= nil end

function Cl.AbrirMapa(mapa)
	local abrir = abridor()
	if not abrir or Cl.EnCombate() then return false end
	return pcall(abrir, mapa) and true or false
end

-- -> dentro, tipo ("party", "raid", "pvp"...; nil afuera). Un secreto cuenta como afuera.
function Cl.EnInstancia()
	local ok, dentro, tipo = preguntar(IsInInstance)
	if not ok or not si(dentro) then return false end
	return true, legible(tipo)
end

-- El mapa de la instancia donde estás (8.º valor de GetInstanceInfo), o nil.
function Cl.MapaInstancia()
	if not Cl.EnInstancia() or not GetInstanceInfo then return nil end
	local ok, _, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
	return ok and numero(id) or nil
end

function Cl.EnVuelo()
	local ok, v = preguntar(UnitOnTaxi, "player")
	return ok and si(v)
end

---------------------------------------------------------------------------
-- Objetos y hechizos
---------------------------------------------------------------------------
local function I() return C_Item end

-- Lo que espera a un objeto: id -> { fn, ... }
local esperando = {}
local oyendo = false

local function llego(_, id, exito)
	id = numero(id)
	local lista = id and esperando[id]
	if not lista then return end
	esperando[id] = nil
	local bien = not secreto(exito) and exito ~= false
	for i = 1, #lista do B.LlamarProtegido(lista[i], id, bien) end
end

local function oir()
	if oyendo then return end
	oyendo = true
	B.Evento("GET_ITEM_INFO_RECEIVED", llego)
	B.Evento("ITEM_DATA_LOAD_RESULT", llego)
end

-- true si el juego ya tiene el objeto; si no, lo pide al servidor y da false.
-- Con fn: fn(id, bien) en cuanto llega (al momento si ya estaba), una vez,
-- con el primero de GET_ITEM_INFO_RECEIVED o ITEM_DATA_LOAD_RESULT.
function Cl.PedirObjeto(id, fn)
	if type(id) ~= "number" then return false end
	local C = I()
	if C and C.IsItemDataCachedByID then
		local ok, ya = pcall(C.IsItemDataCachedByID, id)
		if ok and ya == true then
			if type(fn) == "function" then B.LlamarProtegido(fn, id, true) end
			return true
		end
	end
	if type(fn) == "function" then
		oir()
		local lista = esperando[id]
		if not lista then lista = {} esperando[id] = lista end
		lista[#lista + 1] = fn
	end
	if C and C.RequestLoadItemDataByID then pcall(C.RequestLoadItemDataByID, id) end
	return false
end

-- (para el banco) cuántas funciones esperan a ese objeto
function Cl.Esperando(id) local l = esperando[id] return l and #l or 0 end

-- El nombre de un objeto en el idioma del juego, o nil mientras no llegue.
function Cl.NombreObjeto(id)
	local C = I()
	if type(id) ~= "number" or not (C and C.GetItemNameByID) then return nil end
	local ok, n = pcall(C.GetItemNameByID, id)
	n = ok and legible(n) or nil
	if type(n) == "string" and n ~= "" then return n end
	return nil
end

-- La calidad (0 pobre .. 7 reliquia), o nil mientras no llegue.
function Cl.CalidadObjeto(id)
	if type(id) ~= "number" then return nil end
	local C = I()
	if C and C.GetItemQualityByID then
		local ok, q = pcall(C.GetItemQualityByID, id)
		q = ok and numero(q) or nil
		if q then return q end
	end
	local info = (C and C.GetItemInfo) or GetItemInfo
	if info then
		local ok, _, _, q = pcall(info, id)
		q = ok and numero(q) or nil
		if q then return q end
	end
	return nil
end

-- Cuántos tienes (conBanco: también los del banco).
function Cl.CuantosObjetos(id, conBanco)
	local C = I()
	local fn = (C and C.GetItemCount) or GetItemCount
	if type(fn) ~= "function" then return 0 end
	local ok, n = pcall(fn, id, conBanco and true or nil)
	return ok and numero(n) or 0
end

-- ¿Hace algo al usarlo (tiene hechizo)? true si el juego no sabe decir.
function Cl.ObjetoUsable(id)
	local C = I()
	local fn = (C and C.GetItemSpell) or GetItemSpell
	if type(fn) ~= "function" then return true end
	local ok, h = pcall(fn, id)
	if not ok then return true end
	return h ~= nil
end

-- El enlace del objeto, o nil mientras no llegue.
function Cl.EnlaceObjeto(id)
	if type(id) ~= "number" then return nil end
	local C = I()
	local ok, _, enlace = preguntar((C and C.GetItemInfo) or GetItemInfo, id)
	if ok and type(enlace) == "string" and not secreto(enlace) then return enlace end
	return nil
end

-- El ícono (el juego lo sabe sin tener el objeto), o nil.
function Cl.IconoObjeto(id)
	if type(id) ~= "number" then return nil end
	local C = I()
	local ok, ic = preguntar((C and C.GetItemIconByID) or GetItemIcon, id)
	if ok and ic and not secreto(ic) then return ic end
	return nil
end

function Cl.IconoHechizo(id)
	if type(id) ~= "number" then return nil end
	local S = C_Spell
	local ok, ic = preguntar((S and S.GetSpellTexture) or GetSpellTexture, id)
	if ok and ic and not secreto(ic) then return ic end
	return nil
end

function Cl.EnlaceHechizo(id)
	if type(id) ~= "number" then return nil end
	local S = C_Spell
	local ok, e = preguntar((S and S.GetSpellLink) or GetSpellLink, id)
	if ok and type(e) == "string" and not secreto(e) then return e end
	return nil
end

-- La recarga de un hechizo: inicio (GetTime), duración; 0, 0 si está listo o es secreto.
function Cl.RecargaHechizo(id)
	local inicio, dur
	local S = C_Spell
	if S and S.GetSpellCooldown then
		local ok, info = pcall(S.GetSpellCooldown, id)
		if ok and type(info) == "table" then inicio, dur = info.startTime, info.duration end
	elseif GetSpellCooldown then
		local ok, a, b = pcall(GetSpellCooldown, id)
		if ok then inicio, dur = a, b end
	end
	inicio, dur = numero(inicio), numero(dur)
	if not (inicio and dur) then return 0, 0 end
	return inicio, dur
end

-- true si el hechizo ya está; si no, lo pide (SPELL_DATA_LOAD_RESULT avisa) y da false.
function Cl.PedirHechizo(id)
	local S = C_Spell
	if type(id) ~= "number" or not S then return false end
	if S.IsSpellDataCached then
		local ok, ya = pcall(S.IsSpellDataCached, id)
		if ok and ya == true then return true end
	end
	if S.RequestLoadSpellData then pcall(S.RequestLoadSpellData, id) end
	return false
end

---------------------------------------------------------------------------
-- Unidades y mensajes. Los personajes de Forever llevan apellido: el juego da
-- el de alguien del grupo como segundo valor de UnitName (otros clientes dan
-- ahí el reino), y el remitente de un mensaje llega «Ana Pérez» (con
-- «-Reino» si es de otro reino).
---------------------------------------------------------------------------
local function separador()
	local c = Constants and Constants.CharacterNameSeparatorConsts
	local s = c and c.CHARACTERNAME_SURNAME_SEPARATOR
	if type(s) == "string" and s ~= "" then return s end
	return " "
end

-- ¿Este cliente usa apellidos? (el jugador trae un segundo nombre, o un espacio)
local function conApellidos()
	for _, fn in ipairs({ UnitNameUnmodified or false, UnitName or false }) do
		if fn then
			local ok, a, b = pcall(fn, "player")
			if ok then
				a, b = legible(a), legible(b)
				if type(b) == "string" and b ~= "" then return true end
				if type(a) == "string" and a:find(separador(), 1, true) then return true end
			end
		end
	end
	return false
end

-- El nombre completo de una unidad como lo da un remitente («Ana Pérez» en
-- Forever; «Ana» o «Ana-OtroReino» en otros), y su primer nombre. nil si el
-- juego no lo sabe, false si lo guarda en secreto.
function Cl.NombreCompleto(unidad)
	if not UnitName then return nil end
	local ok, nombre, segundo = pcall(UnitName, unidad)
	if not ok then return nil end
	if secreto(nombre) or secreto(segundo) then return false end
	if type(nombre) ~= "string" or nombre == "" or nombre == UNKNOWNOBJECT then return nil end
	local sep = separador()
	local corte = nombre:find(sep, 1, true)
	if corte and corte > 1 then return nombre, nombre:sub(1, corte - 1) end
	if type(segundo) ~= "string" or segundo == "" then return nombre, nombre end
	if conApellidos() then return nombre .. sep .. segundo, nombre end
	return nombre .. "-" .. segundo:gsub("[%s%-]", ""), nombre
end

-- Un remitente de chat o de mensaje de addon en la forma de NombreCompleto, o nil.
function Cl.NombreRemitente(remitente)
	if type(remitente) ~= "string" or secreto(remitente) or remitente == "" then return nil end
	local n = remitente
	if Ambiguate then
		local ok, a = pcall(Ambiguate, remitente, "none")
		if ok then n = a end
	end
	if type(n) ~= "string" or secreto(n) then return nil end
	if conApellidos() then n = n:match("^([^%-]+)") or n end
	return n
end

-- ¿El juego dice que el remitente es esa unidad? false si no puede o es secreto.
function Cl.RemitenteEs(remitente, unidad)
	if type(remitente) ~= "string" or secreto(remitente) or not UnitIsUnit then return false end
	local n = remitente
	if Ambiguate then
		local ok, a = pcall(Ambiguate, remitente, "none")
		if ok then n = a end
	end
	if type(n) ~= "string" or secreto(n) then return false end
	local ok, igual = pcall(UnitIsUnit, n, unidad)
	if not ok then return false end
	return si(igual)
end

-- ¿El remitente eres tú? (el juego devuelve los mensajes del grupo a quien los mandó)
function Cl.SoyYo(remitente)
	local n = Cl.NombreRemitente(remitente)
	if n ~= nil and n == Cl.NombreCompleto("player") then return true end
	return Cl.RemitenteEs(remitente, "player")
end

-- El id de un PNJ (o de un objeto del mundo) desde su GUID o una unidad
-- («Creature-0-4372-0-17-6-0000123456» -> 6); nil para jugadores y mascotas.
function Cl.IdPnj(guidOUnidad)
	local guid = guidOUnidad
	if guid == nil then guid = "npc" end
	if type(guid) == "string" and not secreto(guid) and not guid:find("-", 1, true) then
		local ok, g = preguntar(UnitGUID, guid)
		guid = ok and g or nil
	end
	if type(guid) ~= "string" or secreto(guid) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", guid)
	if tipo == "Creature" or tipo == "Vehicle" or tipo == "GameObject" then return tonumber(id) end
	return nil
end

-- Segundos desde 1970 en el reloj del servidor (igual en todos tus personajes).
function Cl.Ahora()
	if GetServerTime then return GetServerTime() end
	return time and time() or 0
end

---------------------------------------------------------------------------
-- Varios
---------------------------------------------------------------------------
-- Otro addon instalado y prendido (cargado, o que cargará después).
function Cl.HayAddon(nombre)
	local A = C_AddOns
	if not A then return false end
	if A.IsAddOnLoaded then
		local ok, v = pcall(A.IsAddOnLoaded, nombre)
		if ok and v then return true end
	end
	if not (A.DoesAddOnExist and A.GetAddOnInfo) then return false end
	local ok, existe = pcall(A.DoesAddOnExist, nombre)
	if not ok or not existe then return false end
	local ok2, _, _, _, cargable = pcall(A.GetAddOnInfo, nombre)
	return ok2 and cargable and true or false
end

function Cl.Mayus() return IsShiftKeyDown and IsShiftKeyDown() and true or false end

-- ¿Este cliente sabe contestar esto? "skill", "spell", "faction", "explore",
-- "achievement" (sirve para no dejar un objetivo que nunca se cumpliría).
function Cl.Soporta(que)
	if que == "skill" then
		return (C_SkillInfo and (C_SkillInfo.GetSkillLineInfoByID or C_SkillInfo.GetSkillLineInfo)
			or (GetProfessions and GetProfessionInfo)) and true or false
	elseif que == "spell" then
		return ((C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
			or (C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo)) and true or false
	elseif que == "faction" then
		return ((C_Reputation and C_Reputation.GetFactionDataByID) or GetFactionInfoByID) and true or false
	elseif que == "explore" then
		return (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition) and true or false
	elseif que == "achievement" then
		return GetAchievementInfo and true or false
	end
	return false
end

-- C65: N.ObjetoListo(id, fn) -> true si ya estaba (fn corre al momento).
function B.ObjetoListo(id, fn) return Cl.PedirObjeto(id, fn) end

B.Publicar("Cliente", "ObjetoListo")
