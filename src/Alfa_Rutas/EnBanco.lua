-- Alfa - Rutas: «Eso ya lo tienes en el banco» (1.4.3, 34). toxic3000 / La Jauría. GPL-3.0.
--
-- Una misión te pide traer cosas (6 Zarpas de lobo) y tú ya tienes algunas
-- guardadas: en tu banco o con otro de tus personajes. Al ver la misión
-- (QUEST_DETAIL) o al tomarla (QUEST_ACCEPTED), un aviso corto:
--   «Ya tienes 4 Zarpa de lobo en tu banco. Pide 6.»
--   «Tu personaje Lunanegra tiene 4 Zarpa de lobo: mándatelas por correo.»
-- Y al abrir el banco (BANKFRAME_OPENED), lo que conviene sacar para tus
-- misiones de ahora («Saca del banco: 4 Zarpa de lobo para “Pieles y zarpas”»).
-- Los objetos que pide cada misión salen de la base de misiones del motor
-- (QuestDB.GetQuest, objetivos de tipo «item»; nunca se carga aquí). Lo que
-- tienes, de Bolsas: AlfaBolsas.EnBanco(itemID) si existe y, si no,
-- AlfaBolsas.Cuantos / AlfaBolsas.QuienTiene (lo que Bolsas anota de cada
-- personaje). Solo se lee; nada se mueve solo. Una vez por misión en la
-- sesión; nada en combate. Ajuste rutas.avisoBanco (de fábrica, sí).
--
--   Eb.Pide(qid) -> { { id, cuenta }, ... }     lo que pide traer
--   Eb.Tienes(itemID) -> { bolsas, banco, otros = { { nombre, n } } }
--   Eb.Revisar(qid) -> true si avisó          Eb.AlBanco() -> true si avisó

local ADDON, M = ...
local A, L, N = M.A, M.L, M.N
local Eb = {}
M.EnBanco = Eb

A.RegisterDefaults(M.ID, { avisoBanco = true })

local type, ipairs, pairs, pcall, tonumber, rawget = type, ipairs, pairs, pcall, tonumber, rawget
local format, concat = string.format, table.concat

local MAX_LINEAS = 3
local dichas = {} -- qid -> true (en la sesión)

local function encendido() return A.Get(M.ID .. ".avisoBanco") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function num(v) return N.LeerNumero(v) end

function Eb.Pide(qid)
	qid = num(qid)
	local Q = M.Motor("QuestDB")
	if not (qid and Q and Q.IsLoaded and Q.IsLoaded() and type(Q.GetQuest) == "function") then return {} end
	local ok, q = pcall(Q.GetQuest, qid)
	if not (ok and type(q) == "table") then return {} end
	local out, visto = {}, {}
	for _, o in ipairs(q.objectives or {}) do
		local id = o.kind == "item" and num(o.id)
		if id and id > 0 and not visto[id] then
			visto[id] = true
			out[#out + 1] = { id = id, cuenta = num(o.count) or 1 }
		end
	end
	return out
end

local function bolsas()
	local B = rawget(_G, "AlfaBolsas")
	return type(B) == "table" and B or nil
end

-- Lo que tienes de un objeto: en tus bolsas, en tu banco y con tus otros personajes.
function Eb.Tienes(id)
	local B = bolsas()
	local r = { bolsas = 0, banco = 0, otros = {} }
	if not (B and num(id)) then return r end
	-- 1.4.3: la de Bolsas, si ya está (n en tu banco, o una tabla con más).
	if type(B.EnBanco) == "function" then
		local ok, v, w = pcall(B.EnBanco, id)
		if ok and type(v) == "number" then r.banco = v
		elseif ok and type(v) == "table" then
			r.banco = num(v.banco or v.n) or 0
			r.bolsas = num(v.bolsas) or 0
			if type(v.otros) == "table" then
				for _, o in ipairs(v.otros) do
					local n = num(o.banco or o.n or o.cuenta)
					if n and n > 0 then r.otros[#r.otros + 1] = { nombre = o.nombre or "?", n = n } end
				end
			end
		end
		if ok and type(w) == "number" then r.bolsas = w end
	end
	if type(B.Cuantos) == "function" then
		local ok, _, enBolsas, enBanco = pcall(B.Cuantos, id)
		if ok then
			r.bolsas = num(enBolsas) or r.bolsas
			if r.banco == 0 then r.banco = num(enBanco) or 0 end
		end
	end
	if #r.otros == 0 and type(B.QuienTiene) == "function" then
		local ok, lista = pcall(B.QuienTiene, id)
		if ok and type(lista) == "table" then
			for _, p in ipairs(lista) do
				local n = (num(p.bolsas) or 0) + (num(p.banco) or 0)
				if n > 0 and not p.otraFaccion then r.otros[#r.otros + 1] = { nombre = p.nombre or "?", n = n } end
			end
		end
	end
	return r
end

-- Las líneas de lo que ya tienes guardado para la misión (lo que no llevas encima).
local function lineas(qid)
	local out = {}
	for _, p in ipairs(Eb.Pide(qid)) do
		local t = Eb.Tienes(p.id)
		if t.bolsas < p.cuenta then
			local nombre = M.NombreObjeto(p.id)
			if t.banco > 0 then
				out[#out + 1] = format(L["Ya tienes %d %s en tu banco (pide %d)."], t.banco, nombre, p.cuenta)
			elseif t.otros[1] then
				local o = t.otros[1]
				out[#out + 1] = format(L["Tu personaje %s tiene %d %s: mándatelos por correo."], o.nombre, o.n, nombre)
			end
		end
		if #out >= MAX_LINEAS then break end
	end
	return out
end
Eb.Lineas = lineas

function Eb.Revisar(qid)
	qid = num(qid)
	if not qid or not encendido() or dichas[qid] then return false end
	local l = lineas(qid)
	if #l == 0 then return false end
	dichas[qid] = true
	local function decir()
		M.Aviso(L["Eso ya lo tienes guardado"], M.Citar(M.TituloMision(qid)) .. "\n" .. concat(l, "\n"),
			{ icono = "ic-bolsas", prioridad = 3, caduca = 90 })
	end
	if enCombate() and N.FueraDeCombate then N.FueraDeCombate("rutas.enBanco", decir) else decir() end
	return true
end

-- Al abrir el banco: lo que conviene sacar para tus misiones de ahora.
function Eb.AlBanco()
	if not encendido() or enCombate() then return false end
	local Cp = M.Motor("Compat")
	local ids = Cp and Cp.GetLogQuests and Cp.GetLogQuests() or {}
	local out = {}
	for _, qid in ipairs(ids) do
		qid = num(qid)
		if qid and not (Cp.IsQuestReadyForTurnIn and Cp.IsQuestReadyForTurnIn(qid)) then
			for _, p in ipairs(Eb.Pide(qid)) do
				local t = Eb.Tienes(p.id)
				if t.banco > 0 and t.bolsas < p.cuenta then
					local saca = math.min(t.banco, p.cuenta - t.bolsas)
					out[#out + 1] = format(L["%d %s para %s"], saca, M.NombreObjeto(p.id), M.Citar(M.TituloMision(qid)))
				end
			end
		end
		if #out >= MAX_LINEAS then break end
	end
	if #out == 0 then return false end
	M.Aviso(L["Saca del banco"], concat(out, "\n"), { icono = "ic-bolsas", prioridad = 3, caduca = 60 })
	return true
end

function Eb.Olvidar() dichas = {} end

local function idDeLaVentana()
	local fn = rawget(_G, "GetQuestID")
	if type(fn) ~= "function" then return nil end
	local ok, q = pcall(fn)
	return ok and num(q) or nil
end

A.RegisterEvent("QUEST_DETAIL", function()
	local qid = idDeLaVentana()
	if qid then Eb.Revisar(qid) end
end)
A.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local qid = num(b) or num(a)
	if qid and qid > 0 then Eb.Revisar(qid) end
end)
A.RegisterEvent("BANKFRAME_OPENED", function()
	if N.Una then N.Una("rutas.alBanco", 0.5, Eb.AlBanco) else Eb.AlBanco() end
end)
