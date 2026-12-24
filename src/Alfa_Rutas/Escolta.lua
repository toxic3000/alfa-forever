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
--   * el tiempo: los datos de Alfa (su límite; nunca se cargan aquí) y, si ya
--     la aceptaste sin ver la ventana (aceptar solo),
--     C_QuestLog.GetTimeAllowed al llegar a tu registro (QUEST_ACCEPTED);
--   * la escolta: el texto de la misión en tu idioma («escolta», «escort»,
--     «eskort», «сопров», «호위», «护送»...) o un objetivo de tipo «suceso»
--     de tu registro con esas palabras en el objetivo.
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
	if type(t) ~= "string" or secreto(t) or t == "" then return false end
	t = lower(t)
	for _, p in ipairs(PALABRAS) do
		if find(t, p, 1, true) then return true end
	end
	return false
end

-- El tiempo de la misión: los datos de Alfa o tu registro.
local function segundos(qid)
	-- 1.4.7: primero los datos de Alfa (su límite de tiempo, en segundos).
	local m = M.MisionPropia(qid)
	local lim = m and tonumber(m.limite)
	if lim and lim > 0 then return lim end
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

-- ¿Tiene un «suceso» (llevar a alguien, llegar a un lugar)? 1.5.0: lo dice el
-- registro del juego (un objetivo de tipo «event»); los datos de Alfa no lo traen.
local function tieneSuceso(qid)
	local QL = rawget(_G, "C_QuestLog")
	if not (QL and type(QL.GetQuestObjectives) == "function") then return false end
	local ok, objs = pcall(QL.GetQuestObjectives, qid)
	if not (ok and type(objs) == "table") then return false end
	for _, o in ipairs(objs) do
		if type(o) == "table" and o.type == "event" then return true end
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

local sospecha = {} -- [qid] = true: solo su historia habla de escoltar (1.9.1)
local alTomar = {} -- [qid] = true: tocaste «Seguirla» antes de tomarla
function Es.Revisar(qid, texto)
	if not encendido() or dentro() then return false end
	qid = N.LeerNumero(qid)
	if not qid or dichas[qid] then return false end
	local t = Es.Tipo(qid, texto)
	-- (1.9.1: lo decía la historia y el registro trae un suceso: sí es de escolta)
	if sospecha[qid] and tieneSuceso(qid) then t = t or { segundos = segundos(qid) } t.escolta = true end
	if not t then return false end
	dichas[qid] = true
	local titulo, cuerpo = textoDe(t)
	-- 1.9.1 (38): «Seguirla»: la flecha y el recuadro van con ella (si aún no la tomas, en cuanto la tomes).
	local accion = { texto = L["Seguirla"], alClic = function()
		if not (M.Seguida and M.Seguida.Seguir(qid)) then alTomar[qid] = true end
	end }
	local function decir()
		M.Aviso(titulo, M.Citar(M.TituloMision(qid)) .. "\n" .. cuerpo,
			{ icono = t.escolta and "ic-manada" or "ic-reloj", tono = "aviso", prioridad = 2, caduca = 60, accion = accion })
	end
	if enCombate() and N.FueraDeCombate then N.FueraDeCombate("rutas.escolta", decir) else decir() end
	return true
end

function Es.Olvidar() dichas, alTomar, sospecha = {}, {}, {} end

local function idDeLaVentana()
	local fn = rawget(_G, "GetQuestID")
	if type(fn) ~= "function" then return nil end
	local ok, q = pcall(fn)
	return ok and N.LeerNumero(q) or nil
end

N.Evento("QUEST_DETAIL", function()
	local qid = idDeLaVentana()
	if not qid then return end
	-- 1.9.1: manda el objetivo. La historia puede nombrar a una escolta sin que la misión lo sea (salía «Misión de escolta»
	-- en «El sendero Escarlata»): eso espera a que la tomes y el registro diga si hay un suceso.
	if hablaDeEscolta(leerTexto("GetQuestText")) then sospecha[qid] = true end
	Es.Revisar(qid, leerTexto("GetObjectiveText"))
end)

-- Aceptada sin ver la ventana (aceptar solo, compartida por el grupo): el
-- reloj ya corre; se dice igual, una vez.
N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local qid = N.LeerNumero(b) or N.LeerNumero(a)
	if not qid or qid <= 0 then return end
	if alTomar[qid] then
		alTomar[qid] = nil
		N.Despues(0.2, function() if M.Seguida then M.Seguida.Seguir(qid) end end)
	end
	if N.Una then N.Una("rutas.escolta." .. qid, 0.5, function() Es.Revisar(qid, nil) end)
	else Es.Revisar(qid, nil) end
end)
