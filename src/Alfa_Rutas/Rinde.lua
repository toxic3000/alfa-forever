-- Alfa - Rutas: lo que rinde cada misión de «Tu ruta» (1.7.2, puntos 12 y 13). toxic3000 / La Jauría. GPL-3.0.
--
-- Hasta la 1.7.1 «Tu ruta» decía cuánto tarda y no cuánto da, y una misión por tomar entraba solo por quedar cerca:
-- una que da poco y pide mucho alargaba toda la ruta. Aquí, la misma cuenta para todos:
--   * lo que da: la experiencia de entregarla (M.XPMision: la del juego si la llevas) y, para comparar, también la de
--     los enemigos que pide (uno por cada cosa que pide, como cuenta el tiempo Cerrar.lua);
--   * lo que pide: el camino que te ahorras sin ella y lo que se tarda en hacerla.
--
--   M.Rinde.XP(partes) -> xp | nil        lo que dan juntas al entregarlas (nil: ya no subes, o no se sabe de ninguna)
--   M.Rinde.Cuentas(calc, desde, costo) -> { [qid] = { xp, enemigos, seg, porHora } }   (calc: el de Cr.EnOrden)
--   M.Rinde.Pobres(cuentas, puede, hay) -> { cuenta, ... }   las que dan poco, de la que menos rinde a la que más
--       puede(qid): las que se pueden dejar fuera; hay: las misiones por hacer de la ruta (siempre queda una)
--
-- Da poco la que suma más de 5 minutos y en ese tiempo da menos de la mitad que cazar enemigos de tu nivel. (Se probó
-- contra el resto de la ruta: con tres mandados de paso, hasta una buena salía pobre.)

local ADDON, M = ...
local N, I = M.N, M.Indice
local R = {}
M.Rinde = R

local ipairs, pairs, type, min, max, floor, sort = ipairs, pairs, type, math.min, math.max, math.floor, table.sort

R.PARTE = 0.5       -- la mitad de lo que da cazar ese mismo tiempo
R.SUMA = 300        -- segundos: lo que suma menos que esto va de paso, dé lo que dé
local ENEMIGO = 25  -- segundos por enemigo (TRABAJO_OBJETIVO de Cerrar.lua: los dos lados, con el mismo reloj)
local TOPE_COSAS = 21 -- (más cosas que estas, el tiempo tampoco sube: TOPE_TRABAJO de Cerrar.lua)

local function nivelMio() return M.num(I.Jugador().level, 1) end
-- En el nivel más alto ya no se gana nada: ni se dice ni se compara.
function R.Subes()
	return nivelMio() < M.XP.Max()
end

function R.XP(partes)
	if not R.Subes() then return nil end
	local xp = 0
	for _, pm in ipairs(partes) do
		if pm.q.id > 0 and not pm.sinEntregar then xp = xp + M.num(M.XPMision(pm.q.id), 0) end
	end
	return xp > 0 and xp or nil
end

-- Lo que dan los enemigos que pide (una muerte por cosa; de lo que no es un enemigo, nada).
local function deEnemigos(pm, nivel)
	local xp, n = 0, 0
	for _, g in ipairs(pm.objetivos or {}) do
		local id = g.t == "kill" and g.npc or g.t == "collect" and g.fromKind == "npc" and g.fromId
		local npc = id and M.BD.Pnj(id)
		if npc and npc.level then
			local k = min(TOPE_COSAS - n, M.num(g.count, 1))
			if k > 0 then
				n = n + k
				xp = xp + k * M.num(M.XP.Enemigo(nivel, npc.level, npc.elite), 0)
			end
		end
	end
	return floor(xp + 0.5)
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
			out[q] = { qid = q, seg = 0, xp = M.num(M.XPMision(q), 0), enemigos = deEnemigos(s.pm, nivel) }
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
