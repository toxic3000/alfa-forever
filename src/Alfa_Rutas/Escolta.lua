-- Alfa - Rutas: «Ojo: es de escolta» o «con tiempo» antes de aceptarla (1.4.3, 32).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Al abrir una misión para aceptarla (QUEST_DETAIL), si es de escolta (hay que
-- acompañar a alguien hasta un lugar) o tiene reloj (un tiempo para hacerla
-- desde que la aceptas), un aviso corto lo dice antes de que la tomes:
--   «Misión de escolta: no te alejes de quien acompañas y no la tomes con
--    la bolsa llena de pendientes; si muere, la misión falla.»
--   «Misión con tiempo: tienes 15 min desde que la aceptes.»
-- De dónde se sabe:
--   * el tiempo: la base de misiones del motor (QuestDB.TimeLimit; nunca se
--     carga aquí) y, si ya la aceptaste sin ver la ventana (aceptar solo),
--     C_QuestLog.GetTimeAllowed al llegar a tu registro (QUEST_ACCEPTED);
--   * la escolta: el texto de la misión en tu idioma («escolta», «escort»,
--     «eskort», «сопров», «호위», «护送»...) o un objetivo de tipo «suceso»
--     de la base con esas palabras en el objetivo.
-- Una vez por misión en la sesión; nada en combate (el aviso espera) ni en
-- una instancia. Ajuste rutas.avisoEscolta (de fábrica, sí).
--
--   Es.Tipo(qid, texto) -> { escolta = bool, segundos = n | nil } | nil
--   Es.Revisar(qid) -> true si avisó          Es.Olvidar()   (banco)

local ADDON, M = ...
local L, N = M.L, M.N
local Es = {}
M.Escolta = Es

N.Fabrica(M.ID, { avisoEscolta = true })

local type, ipairs, pcall, tonumber, rawget = type, ipairs, pcall, tonumber, rawget
local format, lower, find = string.format, string.lower, string.find

-- Lo que dice una misión de escolta, en cada idioma del juego (en minúsculas).
local PALABRAS = { "escolt", "escort", "eskort", "geleit", "сопровод", "сопроводи", "호위", "护送", "護送" }

local dichas = {} -- qid -> true (en la sesión)

local function encendido() return N.Ajuste(M.ID .. ".avisoEscolta") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end

local function dentro()
	if type(IsInInstance) ~= "function" then return false end
	local ok, si = pcall(IsInInstance)
	return ok and si == true
end

local function leerTexto(fn)
	fn = rawget(_G, fn)
	if type(fn) ~= "function" then return "" end
	local ok, t = pcall(fn)
	if not ok or secreto(t) or type(t) ~= "string" then return "" end
	return t
end

local function hablaDeEscolta(t)
	if type(t) ~= "string" or t == "" or secreto(t) then return false end
	t = lower(t)
	for _, p in ipairs(PALABRAS) do
		if find(t, p, 1, true) then return true end
	end
	return false
end

-- El tiempo de la misión: la base del motor (si está cargada) o tu registro.
local function segundos(qid)
	-- 1.4.7: primero los datos de Alfa (su límite de tiempo, en segundos).
	local m = M.MisionPropia(qid)
	local lim = m and tonumber(m.limite)
	if lim and lim > 0 then return lim end
	local Q = M.Motor("QuestDB")
	if Q and Q.IsLoaded and Q.IsLoaded() and type(Q.TimeLimit) == "function" then
		local ok, s = pcall(Q.TimeLimit, qid)
		s = ok and N.LeerNumero(s) or nil
		if s and s > 0 then return s end
	end
	local QL = rawget(_G, "C_QuestLog")
	if QL and type(QL.GetTimeAllowed) == "function" and type(QL.IsOnQuest) == "function" then
		local okE, en = pcall(QL.IsOnQuest, qid)
		if okE and N.Si(en) then
			local ok, total = pcall(QL.GetTimeAllowed, qid)
			total = ok and N.LeerNumero(total) or nil
			if total and total > 0 then return total end
		end
	end
	return nil
end

-- ¿La base del motor dice que tiene un «suceso» (llevar a alguien, llegar a un lugar)?
local function tieneSuceso(qid)
	local Q = M.Motor("QuestDB")
	if not (Q and Q.IsLoaded and Q.IsLoaded() and type(Q.GetQuest) == "function") then return false end
	local ok, q = pcall(Q.GetQuest, qid)
	if not (ok and type(q) == "table") then return false end
	for _, o in ipairs(q.objectives or {}) do
		if o.kind == "event" then return true end
	end
	return false
end

function Es.Tipo(qid, texto)
	qid = N.LeerNumero(qid)
	if not qid or qid <= 0 then return nil end
	local escolta = hablaDeEscolta(texto)
	-- Sin texto (aceptada sin ventana): la base sola no basta (un «suceso»
	-- también es llegar a un lugar); el texto del registro sí.
	if not escolta and tieneSuceso(qid) then
		local QL = rawget(_G, "C_QuestLog")
		if QL and type(QL.GetQuestObjectives) == "function" then
			local ok, objs = pcall(QL.GetQuestObjectives, qid)
			if ok and type(objs) == "table" then
				for _, o in ipairs(objs) do
					if type(o) == "table" and hablaDeEscolta(o.text) then escolta = true break end
				end
			end
		end
	end
	local s = segundos(qid)
	if not (escolta or s) then return nil end
	return { escolta = escolta, segundos = s }
end

local function textoDe(t)
	if t.escolta and t.segundos then
		return L["Misión de escolta y con tiempo"],
			format(L["Tienes %s desde que la aceptes. Quédate cerca de quien acompañas: si muere o te alejas, la misión falla."], N.Duracion and N.Duracion(t.segundos, true) or M.Minutos(t.segundos))
	elseif t.escolta then
		return L["Misión de escolta"], L["Vas a acompañar a alguien. Quédate cerca y defiéndelo: si muere o te alejas, la misión falla. Tómala sin prisas."]
	end
	return L["Misión con tiempo"],
		format(L["Tienes %s desde que la aceptes. Si se acaba, la misión falla y la vuelves a pedir."], N.Duracion and N.Duracion(t.segundos, true) or M.Minutos(t.segundos))
end

function Es.Revisar(qid, texto)
	if not encendido() or dentro() then return false end
	qid = N.LeerNumero(qid)
	if not qid or dichas[qid] then return false end
	local t = Es.Tipo(qid, texto)
	if not t then return false end
	dichas[qid] = true
	local titulo, cuerpo = textoDe(t)
	local function decir()
		M.Aviso(titulo, M.Citar(M.TituloMision(qid)) .. "\n" .. cuerpo,
			{ icono = t.escolta and "ic-manada" or "ic-reloj", tono = "aviso", prioridad = 2, caduca = 60})
	end
	if enCombate() and N.FueraDeCombate then N.FueraDeCombate("rutas.escolta", decir) else decir() end
	return true
end

function Es.Olvidar() dichas = {} end

local function idDeLaVentana()
	local fn = rawget(_G, "GetQuestID")
	if type(fn) ~= "function" then return nil end
	local ok, q = pcall(fn)
	return ok and N.LeerNumero(q) or nil
end

N.Evento("QUEST_DETAIL", function()
	local qid = idDeLaVentana()
	if not qid then return end
	Es.Revisar(qid, leerTexto("GetQuestText") .. "\n" .. leerTexto("GetObjectiveText"))
end)

-- Aceptada sin ver la ventana (aceptar solo, compartida por el grupo): el
-- reloj ya corre; se dice igual, una vez.
N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local qid = N.LeerNumero(b) or N.LeerNumero(a)
	if not qid or qid <= 0 then return end
	if N.Una then N.Una("rutas.escolta." .. qid, 0.5, function() Es.Revisar(qid, nil) end)
	else Es.Revisar(qid, nil) end
end)
