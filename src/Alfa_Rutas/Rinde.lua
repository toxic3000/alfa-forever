-- Alfa - Rutas: lo que rinde cada misión de «Tu ruta» (1.7.2, puntos 12 y 13). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.7.1 «Tu ruta» decía cuánto tarda y no cuánto da, y una misión por tomar entraba solo por quedar cerca:
-- una que da poco y pide mucho alargaba toda la ruta. Aquí, la misma cuenta para todos:
--   * lo que da: la experiencia de entregarla (M.XPMision: la del juego si la llevas) y, para comparar, también la de
--     los enemigos que pide (uno por cada cosa que pide, como cuenta el tiempo Cerrar.lua);
--   * lo que pide: el camino que te ahorras sin ella y lo que se tarda en hacerla.
--
-- 1.9.4 (2): la experiencia completa de una misión, UNA sola cuenta para «Para ti», la tanda y «Tu ruta»: la de entregarla y
-- la de los enemigos que hay que matar para hacerla. Si pide juntar algo que sueltan 3 de cada 10, son más enemigos que
-- cosas; el tiempo (Cerrar.lua, Indice.lua) sale de la misma cuenta (R.Veces), así que suben juntos. En grupo la de los
-- enemigos se reparte y no se sabe cuánto toca: no se suma.
--
--   M.Rinde.Completa(qid, pm, op) -> { entregar, enemigos, total, cosas }   pm: la parte de I.PasosMision, o nil (de los datos);
--       op = { entregar = xp ya sabida, sola = true (aunque vayas en grupo), nivel }; cosas: lo que hay que matar, juntar o usar
--   M.Rinde.Veces(g, n) -> veces, npc | nil     los intentos para n de esa meta (y a quién matas)
--   M.Rinde.XP(partes) -> total | nil, entregar, enemigos   (nil: ya no subes, o no se sabe de ninguna)
--   M.Rinde.Texto(total, entregar, enemigos, una) -> «Unos 24,000 XP: 15,000 al entregarlas y 9,000 cazando.» | nil (sin cazar)
--   M.Rinde.Cuentas(calc, desde, costo) -> { [qid] = { xp, enemigos, seg, porHora } }   (calc: el de Cr.EnOrden)
--   M.Rinde.Pobres(cuentas, puede, hay) -> { cuenta, ... }   las que dan poco, de la que menos rinde a la que más
--       puede(qid): las que se pueden dejar fuera; hay: las misiones por hacer de la ruta (siempre queda una)
--
-- Da poco la que suma más de 5 minutos y en ese tiempo da menos de la mitad que cazar enemigos de tu nivel. (Se probó
-- contra el resto de la ruta: con tres mandados de paso, hasta una buena salía pobre.)

local ADDON, M = ...
local L, N, I = M.L, M.N, M.Indice
local R = {}
M.Rinde = R

local ipairs, pairs, type, min, max, floor, sort = ipairs, pairs, type, math.min, math.max, math.floor, table.sort
local tonumber, rawget, format = tonumber, rawget, string.format

R.PARTE = 0.5       -- la mitad de lo que da cazar ese mismo tiempo
R.SUMA = 300        -- segundos: lo que suma menos que esto va de paso, dé lo que dé
local ENEMIGO = 25  -- segundos por enemigo (TRABAJO_OBJETIVO de Cerrar.lua: los dos lados, con el mismo reloj)
local TOPE_COSAS = 45 -- (más cosas que estas, el tiempo tampoco sube: TOPE_TRABAJO de Cerrar.lua)

local function nivelMio() return M.num(I.Jugador().level, 1) end
-- En el nivel más alto ya no se gana nada: ni se dice ni se compara.
function R.Subes()
	return nivelMio() < M.XP.Max()
end

-- 1.9.4 (2): de cada cuántos lo suelta: { [npc] = %, npc = el que más, pct } por objeto (se guarda: un objeto puede traer cien).
local sueltan, cuantosSueltan = {}, 0
local function deQuien(item)
	local s = sueltan[item]
	if s then return s end
	local it = M.BD.Objeto(item)
	if not it then return nil end
	s = {}
	for _, f in ipairs(it.sources) do
		local p = tonumber(f.chance)
		if f.type == "drop" and f.npc then
			s[f.npc] = p or false
			if not s.pct or (p or 0) > s.pct then s.npc, s.pct = f.npc, p or 0 end
		elseif f.type == "object" and (not s.pct or (p or 0) >= s.pct) then
			s.npc, s.pct = nil, p or 0
		end
	end
	if cuantosSueltan >= 600 then sueltan, cuantosSueltan = {}, 0 end
	sueltan[item], cuantosSueltan = s, cuantosSueltan + 1
	return s
end

function R.Veces(g, n)
	if g.t == "kill" then return n, g.npc end
	if g.t ~= "collect" or g.fromKind ~= "npc" or not g.fromId then return n, nil end
	local s = g.item and deQuien(g.item)
	local p = s and s[g.fromId]
	if not p or p <= 0 then return n, g.fromId end -- (no se sabe cada cuánto: uno por cosa, sin inventar)
	return max(n, floor(n * 100 / min(100, p) + 0.5)), g.fromId
end

function R.VecesDe(item, n)
	local s = deQuien(item)
	return min(max(n, TOPE_COSAS), (R.Veces({ t = "collect", item = item, fromKind = s and s.npc and "npc", fromId = s and s.npc }, n)))
end

-- Lo que pide una misión de los datos, con la forma de las metas de I.PasosMision (sin lugares).
local function metasDe(qid)
	local out = {}
	local q = M.BD.Mision(qid)
	for oi, o in ipairs(q and q.objectives or {}) do
		local n = M.num(o.count, 1)
		if o.type == "kill" then out[#out + 1] = { t = "kill", npc = o.id, count = n, oi = oi }
		elseif o.type == "item" and o.id and not M.SinLugar.YaLoTienes(qid, o.id) then
			local s = deQuien(o.id)
			out[#out + 1] = { t = "collect", item = o.id, count = n, oi = oi, fromKind = s and s.npc and "npc" or nil, fromId = s and s.npc or nil }
		elseif o.type ~= "item" then out[#out + 1] = { t = o.type, count = n, oi = oi } end
	end
	return out
end

-- Lo que falta de una meta (si ya la llevas, lo dice tu registro).
function R.Faltan(g, lleva)
	local o = lleva and lleva[g.oi or 0]
	return max(0, o and (o.finished and 0 or M.num(o.numRequired, 1) - M.num(o.numFulfilled, 0)) or M.num(g.count, 1))
end

local function enGrupo() return N.SiJuego(rawget(_G, "IsInGroup")) and true or false end
R.EnGrupo = enGrupo

function R.Completa(qid, pm, op)
	op = op or {}
	local nivel = op.nivel or nivelMio()
	local Cp = N.Cliente
	local entregar = op.entregar or (pm and pm.sinEntregar) and 0 or M.num(M.XPMision(qid), 0)
	local xp, cosas = 0, 0
	if not (pm and pm.listo) then
		local lleva = I.EnRegistro(qid) and Cp and Cp.ObjetivosMision and Cp.ObjetivosMision(qid) or nil
		for _, g in ipairs(pm and pm.objetivos or metasDe(qid)) do
			local veces, id = R.Veces(g, R.Faltan(g, lleva))
			local k = min(TOPE_COSAS - cosas, veces)
			if k > 0 then
				cosas = cosas + k
				local npc = id and M.BD.Pnj(id)
				if npc and npc.level then xp = xp + k * M.num(M.XP.Enemigo(nivel, npc.level, npc.elite), 0) end
			end
		end
	end
	if not op.sola and enGrupo() then xp = 0 end
	xp = floor(xp + 0.5)
	return { entregar = entregar, enemigos = xp, total = entregar + xp, cosas = cosas }
end

function R.XP(partes)
	if not R.Subes() then return nil end
	local entregar, enemigos = 0, 0
	for _, pm in ipairs(partes) do
		if pm.q.id > 0 then
			local c = R.Completa(pm.q.id, pm)
			entregar, enemigos = entregar + c.entregar, enemigos + c.enemigos
		end
	end
	if entregar + enemigos <= 0 then return nil end
	return entregar + enemigos, entregar, enemigos
end

function R.Texto(total, entregar, enemigos, una)
	if (enemigos or 0) <= 0 then return nil end
	return format(una and L["Unos %s XP: %s al entregarla y %s cazando."] or L["Unos %s XP: %s al entregarlas y %s cazando."],
		M.Miles(total), M.Miles(entregar), M.Miles(enemigos))
end

function R.Cuentas(calc, desde, costo)
	local paradas, orden = calc.paradas, calc.orden
	local out = {}
	if not (paradas and orden) then return out end
	local nivel = nivelMio()
	local function va(a, b)
		local t = a and b and costo(a, b)
		return type(t) == "number" and t < I.LEJOS and t or nil
	end
	for k, p in ipairs(orden) do
		local s = paradas[p]
		local q = s.pm.q.id
		if q > 0 and not out[q] then
			-- (contra cazar: los dos lados, a solas)
			local x = R.Completa(q, s.pm, { nivel = nivel, sola = true })
			out[q] = { qid = q, seg = 0, xp = x.entregar, enemigos = x.enemigos }
		end
	end
	for q, c in pairs(out) do
		-- El mismo orden sin ella: el camino que desaparece, y lo que se hacía en sus paradas.
		local antesCon, antesSin, con, sin = desde, desde, 0, 0
		for _, p in ipairs(orden) do
			local s = paradas[p]
			local t = va(antesCon, s.inP)
			if not t then con = nil break end
			con, antesCon = con + t, s.outP or s.inP
			if s.pm.q.id == q then
				c.seg = c.seg + M.num(s.hace, 0)
			else
				local u = va(antesSin, s.inP)
				if not u then con = nil break end
				sin, antesSin = sin + u, s.outP or s.inP
			end
		end
		if con then c.seg = c.seg + con - sin else c.seg = nil end
		c.porHora = c.seg and (c.xp + c.enemigos) / max(60, c.seg) * 3600 or nil
	end
	return out
end

-- Lo que da cazar enemigos de tu nivel, por hora (con el mismo reloj de «Tu ruta»).
-- 1.7.9 (75): el enemigo también a tu ritmo medido (Cerrar.lua, Cr.Ritmo): los dos lados con el mismo reloj.
function R.DeCaza()
	local nivel = nivelMio()
	local Cr = M.Cerrar
	local f = Cr and Cr.Ritmo and Cr.Ritmo() or 1
	return M.num(M.XP.Enemigo(nivel, nivel), 0) / (ENEMIGO * f) * 3600
end

local function laQueMenos(a, b)
	if a.porHora ~= b.porHora then return a.porHora < b.porHora end
	return a.qid < b.qid
end
function R.Pobres(cuentas, puede, hay)
	local out = {}
	if not R.Subes() then return out end
	local tope = R.DeCaza() * R.PARTE
	for q, c in pairs(cuentas) do
		if c.porHora and c.seg > R.SUMA and c.porHora < tope and puede(q) then out[#out + 1] = c end
	end
	sort(out, laQueMenos)
	while #out >= hay and #out > 0 do out[#out] = nil end -- (pediste misiones: si todas dan poco, va la mejor)
	return out
end
