-- Alfa - Rutas: «Eso ya lo tienes en el banco» (1.4.3, 34). toxic3000 / La Jauría. GPL-3.0.
--
-- Una misión te pide traer cosas (6 Zarpas de lobo) y tú ya tienes algunas
-- guardadas: en tu banco o con otro de tus personajes. Al ver la misión
-- (QUEST_DETAIL) o al tomarla (QUEST_ACCEPTED), un aviso corto:
--   «Ya tienes 4 Zarpa de lobo en tu banco. Pide 6.»
--   «Tu personaje Lunanegra tiene 4 Zarpa de lobo: mándatelas por correo.»
-- Y al abrir el banco (BANKFRAME_OPENED), lo que conviene sacar para tus
-- misiones de ahora («Saca del banco: 4 Zarpa de lobo para “Pieles y zarpas”»).
-- Los objetos que pide cada misión salen de los datos de Alfa (objetivos de
-- juntar; nunca se cargan aquí) o, para una de Forever, de tu registro. Lo que
-- tienes, de Bolsas: AlfaBolsas.Cuantos (tus bolsas y TU banco) y
-- AlfaBolsas.QuienTiene (lo que Bolsas anota de tus otros personajes). Solo se lee; nada se mueve solo. Una vez por misión en la
-- sesión; nada en combate. Ajuste rutas.avisoBanco (de fábrica, sí).
--
--   Eb.Pide(qid) -> { { id, cuenta }, ... }     lo que pide traer
--   Eb.Tienes(itemID) -> { bolsas, banco, otros = { { nombre, n } } }
--   Eb.Revisar(qid) -> true si avisó          Eb.AlBanco() -> true si avisó

local ADDON, M = ...
local L, N = M.L, M.N
local Eb = {}
M.EnBanco = Eb

N.Fabrica(M.ID, { avisoBanco = true })

local type, ipairs, pairs, pcall, tonumber, rawget = type, ipairs, pairs, pcall, tonumber, rawget
local format, concat = string.format, table.concat

local MAX_LINEAS = 3
local dichas = {} -- qid -> true (en la sesión)

local function encendido() return N.Ajuste(M.ID .. ".avisoBanco") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function num(v) return N.LeerNumero(v) end

function Eb.Pide(qid)
	qid = num(qid)
	-- 1.4.7: primero los datos de Alfa (objetivos de 3 en 3: tipo 2 = juntar).
	local m = qid and M.MisionPropia(qid)
	if m and type(m.objetivos) == "table" then
		local out, visto = {}, {}
		local ob = m.objetivos
		for i = 1, #ob - 2, 3 do
			local id = ob[i] == 2 and ob[i + 1]
			if type(id) == "number" and id > 0 and not visto[id] then
				visto[id] = true
				out[#out + 1] = { id = id, cuenta = ob[i + 2] or 1 }
			end
		end
		if #out > 0 then return out end
	end
	-- 1.5.0: una de Forever que los datos no traen: lo que dice tu registro del
	-- juego (los objetivos de objeto con su objeto, si el juego lo da).
	local QL = rawget(_G, "C_QuestLog")
	if not (qid and QL and type(QL.GetQuestObjectives) == "function") then return {} end
	local ok, objs = pcall(QL.GetQuestObjectives, qid)
	if not (ok and type(objs) == "table") then return {} end
	local out, visto = {}, {}
	for _, o in ipairs(objs) do
		local id = type(o) == "table" and o.type == "item" and num(o.objectID)
		if id and id > 0 and not visto[id] then
			visto[id] = true
			out[#out + 1] = { id = id, cuenta = num(o.numRequired) or 1 }
		end
	end
	return out
end

local function bolsas()
	local B = rawget(_G, "AlfaBolsas")
	return type(B) == "table" and B or nil
end

-- Lo que tienes de un objeto: en tus bolsas, en tu banco y con tus otros personajes.
-- 1.4.4: «tu banco» es solo el tuyo (AlfaBolsas.Cuantos); lo de tus otros
-- personajes (de tu facción) sale de AlfaBolsas.QuienTiene. AlfaBolsas.EnBanco
-- suma los bancos de TODOS tus personajes (de las dos facciones): solo se usa,
-- con tu nombre, para tu banco si no hay Cuantos.
function Eb.Tienes(id)
	local B = bolsas()
	local r = { bolsas = 0, banco = 0, otros = {} }
	if not (B and num(id)) then return r end
	local tuyo = false
	if type(B.Cuantos) == "function" then
		local ok, _, enBolsas, enBanco = pcall(B.Cuantos, id)
		if ok then
			r.bolsas = num(enBolsas) or 0
			r.banco = num(enBanco) or 0
			tuyo = true
		end
	end
	if not tuyo and type(B.EnBanco) == "function" then
		local ok, _, quien = pcall(B.EnBanco, id)
		local yo = UnitName and UnitName("player")
		if ok and type(quien) == "table" and type(yo) == "string" then r.banco = num(quien[yo]) or 0 end
	end
	if type(B.QuienTiene) == "function" then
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
-- 1.9.1 (38): -> líneas, a dónde ir por ello ("bank" | "mailbox"), los objetos que dije que están en tu banco
local function lineas(qid)
	local out, donde, ids = {}, nil, {}
	for _, p in ipairs(Eb.Pide(qid)) do
		local t = Eb.Tienes(p.id)
		if t.bolsas < p.cuenta then
			local nombre = M.NombreObjeto(p.id)
			if t.banco > 0 then
				out[#out + 1] = format(L["Ya tienes %d %s en tu banco (pide %d)."], t.banco, nombre, p.cuenta)
				donde = "bank"
				ids[#ids + 1] = p.id
			elseif t.otros[1] then
				donde = donde or "mailbox"
				local o = t.otros[1]
				out[#out + 1] = format(L["Tu personaje %s tiene %d %s: mándatelos por correo."], o.nombre, o.n, nombre)
			end
		end
		if #out >= MAX_LINEAS then break end
	end
	return out, donde, ids
end
Eb.Lineas = lineas

-- (1.9.1: lo que ya dije que tienes en el banco; Bolsas/ParaMisiones.lua no lo repite al tomar la misión)
local enBancoDicho = {}
function Eb.Dijo(item) return enBancoDicho[num(item) or 0] == true end

function Eb.Revisar(qid)
	qid = num(qid)
	if not qid or not encendido() or dichas[qid] then return false end
	local l, donde, ids = lineas(qid)
	if #l == 0 then return false end
	dichas[qid] = true
	for _, id in ipairs(ids) do enBancoDicho[id] = true end
	local Ce = M.Cerca
	local accion = donde and Ce and Ce.Ir and { texto = donde == "bank" and L["Llévame al banco"] or L["Llévame al buzón"], alClic = function() Ce.Ir(donde) end } or nil
	local function decir()
		M.Aviso(L["Eso ya lo tienes guardado"], M.Citar(M.TituloMision(qid)) .. "\n" .. concat(l, "\n"),
			{ icono = "ic-bolsas", prioridad = 3, caduca = 90, accion = accion })
	end
	if enCombate() and N.FueraDeCombate then N.FueraDeCombate("rutas.enBanco", decir) else decir() end
	return true
end

-- Al abrir el banco: lo que conviene sacar para tus misiones de ahora. 1.9.1 (36 y 38): si Bolsas ya lo dice («Saca lo de
-- tus misiones», con «Sacarlo»), aquí nada: eran dos avisos de lo mismo; y si lo dice este, también saca de un clic.
function Eb.AlBanco()
	local B = bolsas()
	if B and type(B.AvisaMisiones) == "function" and B.AvisaMisiones() then return false end
	if not encendido() or enCombate() then return false end
	local Cp = N.Cliente
	local ids = Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}
	local out = {}
	for _, qid in ipairs(ids) do
		qid = num(qid)
		if qid and not (Cp.ListaParaEntregar and Cp.ListaParaEntregar(qid)) then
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
	M.Aviso(L["Saca del banco"], concat(out, "\n"), { icono = "ic-bolsas", prioridad = 3, caduca = 60, donde = true,
		accion = B and type(B.SacarDeMisiones) == "function" and { texto = L["Sacarlo"], alClic = function() B.SacarDeMisiones() end } or nil })
	return true
end

function Eb.Olvidar() dichas, enBancoDicho = {}, {} end

local function idDeLaVentana()
	local fn = rawget(_G, "GetQuestID")
	if type(fn) ~= "function" then return nil end
	local ok, q = pcall(fn)
	return ok and num(q) or nil
end

N.Evento("QUEST_DETAIL", function()
	local qid = idDeLaVentana()
	if qid then Eb.Revisar(qid) end
end)
N.Evento("QUEST_ACCEPTED", function(_, a, b)
	local qid = num(b) or num(a)
	if qid and qid > 0 then Eb.Revisar(qid) end
end)
N.Evento("BANKFRAME_OPENED", function()
	if N.Una then N.Una("rutas.alBanco", 0.5, Eb.AlBanco) else Eb.AlBanco() end
end)
