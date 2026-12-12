-- Alfa - Rutas: lo que pide una misión y nadie del mapa lo da (1.7.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Unas 500 misiones por bando decían «Sin datos» a secas: lo que piden no lo suelta nadie que esté en el mapa. Casi todas sí
-- se saben: te lo dan al tomarla, se llena en un pozo, se fabrica, lo da otra misión, se gana en un campo de batalla... Lo
-- arma tools/metas.py (tipos «metas» y «maneras» de Alfa_Datos) y aquí se dice, en una línea. Y la que de verdad no se sabe
-- dice a quién preguntarle: quien la recibe, o la zona de la misión.
--
--   Sl.YaLoTienes(qid, item) -> bool             te lo dan al tomarla, o es lo que la empieza: no hay que buscarlo
--   Sl.Lugares(qid, oi) -> { lugares } | nil, mapa    de su objetivo oi; mapa: está en ese campo de batalla o mazmorra
--   Sl.NombreMapa(mapa) -> texto, campo          «Garganta Grito de Guerra», true si es un campo de batalla
--   Sl.Manera(item) -> texto | nil, falta        «Se fabrica con Herrería 125» (falta: un nombre que el juego aún no da)
--   Sl.Que(qid, pm) -> texto, falta, seSabe      la línea de una misión sin lugar (seSabe: se sabe cómo se consigue; si no,
--                                                a quién preguntarle)

local ADDON, M = ...
local L, N = M.L, M.N
local Sl = {}
M.SinLugar = Sl

local type, ipairs, pairs, pcall, rawget = type, ipairs, pairs, pcall, rawget
local format = string.format

local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end

function Sl.YaLoTienes(qid, item)
	local d = AD()
	local m = d and d.Mision(qid)
	if not m then return false end
	for _, l in ipairs({ m.entregaObj or {}, m.conObjeto or {} }) do
		for _, i in ipairs(l) do if i == item then return true end end
	end
	return false
end

function Sl.Lugares(qid, oi)
	local d = AD()
	local l = d and d.Meta and d.Meta(qid, oi)
	if not l then return nil end
	local out = {}
	for i, s in ipairs(l) do out[i] = { map = s.map, x = s.x, y = s.y, z = s.alt, r = s.r } end
	return #out > 0 and out or nil, l.mapa
end

local CAMPOS = { [30] = true, [489] = true, [529] = true }
function Sl.NombreMapa(mapa)
	local d = AD()
	local s = d and d.Nombre("instancia", mapa)
	return s or (CAMPOS[mapa] and L["un campo de batalla"] or L["una mazmorra"]), CAMPOS[mapa] == true
end

---------------------------------------------------------------------------
-- Cómo se consigue
---------------------------------------------------------------------------

-- El primer nombre que ya se sepa (los demás se le piden al juego).
local function nombre(tipo, ids)
	for _, id in ipairs(ids) do
		local s = M.BD.Nombre(tipo, id)
		if s then return s end
	end
	return nil
end
local function nombreClase(id)
	local f = rawget(_G, "GetClassInfo")
	local ok, s = pcall(f, id)
	return ok and type(s) == "string" and s ~= "" and s or nil
end
local function nombreArea(ids)
	local d = AD()
	for _, id in ipairs(ids) do
		local s = d.Nombre("area", id)
		if s then return s end
	end
	return nil
end

-- forma (AlfaDatos.MANERA) -> { con el nombre, sin él, cómo se llama }
local function oficio(m)
	local s = N.Cliente.NombreOficio(m[1])
	return s and (m[2] or 0) > 1 and s .. " " .. m[2] or s
end
local FORMAS = {
	FABRICA = { L["Se fabrica con %s"], L["Lo fabrica un oficio"], oficio },
	OTRA_MISION = { L["Lo da otra misión: %s"], L["Lo da otra misión"], function(m) return nombre("quest", m) end },
	DESENCANTA = { nil, L["Sale al desencantar objetos"] },
	DESUELLA = { L["Sale al desollar: %s"], L["Sale al desollar"], function(m) return nombre("npc", m) end },
	USA = { L["Sale al usar: %s"], L["Sale al usar otro objeto"], function(m) return nombre("item", m) end },
	SUELTA = { L["Lo suelta %s, que no siempre está"], L["Lo suelta alguien que no siempre está"], function(m) return nombre("npc", m) end },
	CLASE = { L["Se hace con magia: %s"], L["Lo hace la magia de otra clase"], function(m) return nombreClase(m[1]) end },
	DENTRO = { L["Viene dentro de: %s"], L["Viene dentro de otro objeto"], function(m) return nombre("item", m) end },
	PESCA = { L["Se pesca: %s"], L["Se pesca"], nombreArea },
}

function Sl.Manera(item)
	local d = AD()
	local m = d and d.Manera and d.Manera(item)
	if not m then return nil end
	for clave, f in pairs(FORMAS) do
		if d.MANERA[clave] == m.forma then
			if not f[3] then return f[2], false end
			local ok, s = N.Intentar("sinLugar.manera", f[3], m)
			if ok and s then return format(f[1], s), false end
			return f[2], true
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- A quién preguntarle
---------------------------------------------------------------------------

-- El encabezado de tu registro donde va (su zona, en tu idioma).
local function encabezado(qid)
	local QL = C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return nil end
	local ok, n = pcall(QL.GetNumQuestLogEntries)
	local zona
	for i = 1, ok and N.LeerNumero(n, 0) or 0 do
		local okI, info = pcall(QL.GetInfo, i)
		if okI and type(info) == "table" then
			if N.Si(info.isHeader) then zona = N.Leer(info.title)
			elseif N.LeerNumero(info.questID, 0) == qid then return type(zona) == "string" and zona ~= "" and zona or nil end
		end
	end
	return nil
end

-- Se entrega dentro de una mazmorra (o un campo de batalla): su mapa | nil
local function dentroDe(d, m)
	for _, ref in ipairs(m and m.fin or {}) do
		local p = d.Mundo(ref)[1]
		if p and not d.CONTINENTE[p.c] then return p.c end
	end
	return nil
end

local function aQuien(qid, pm)
	local q = M.BD.Mision(qid)
	local I = M.Indice
	local d = AD()
	local m = d and d.Mision(qid)
	local p = pm and pm.fin
	local mapa = not p and m and dentroDe(d, m)
	if mapa then return format(L["Se entrega dentro de %s"], (Sl.NombreMapa(mapa))), d.Nombre("instancia", mapa) == nil end
	local recibe = p ~= nil
	p = p or pm and pm.dador or q and I.FinDe(q.start, nil, I.Jugador())
	local zona = p and M.Zona(p.map)
	if zona then
		local quien = p.name or M.BD.Nombre(p.kind, p.id)
		if quien then return format(L["Pregúntale a %s, en %s"], quien, zona), false end
		return format(recibe and L["Pregunta a quien la recibe, en %s"] or L["Pregunta a quien la da, en %s"], zona), p.kind == "npc"
	end
	zona = m and (m.area or 0) > 0 and d.Nombre("area", m.area) or encabezado(qid)
	if zona then return format(L["Es de %s: pregunta ahí"], zona), false end
	return L["Tu registro dice a dónde ir"], false
end

function Sl.Que(qid, pm)
	for _, g in ipairs(pm and pm.objetivos or {}) do
		if g.sinLugar and g.item then
			local s, falta = Sl.Manera(g.item)
			if s then return s, falta, true end
		end
	end
	local s, falta = aQuien(qid, pm)
	return s, falta, false
end
