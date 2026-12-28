-- Alfa - Núcleo: un resumen chico de cada versión, para compararla con la anterior (1.9.4, punto 8). toxic3000 / La Jauría. GPL-3.0.
--
-- Cada versión promete algo («menos viaje», «menos caídas») y no había cómo saber si se cumplió: las medidas de cada
-- entrada son las últimas 10, «Su hora» guarda 14 días y ninguna dice con qué versión fue. Aquí, una ficha por versión,
-- con sumas y nada más (las TOPE versiones más nuevas, menos de 1 KB cada una):
--   N.Datos("medidas").versiones[versión] = {
--     n (entradas), s (segundos con el juego abierto), t1 y t2 (primera y última vez),
--     act = { [actividad de Su hora] = { s, x, c, vu, pi, ci } },   segundos, experiencia y cobre; el viaje, en vuelo, a pie
--                                                                  o montado, y por una ciudad (Alfa_Nucleo/SuHora.lua)
--     xm, d (experiencia medida y, de ella, la que puso el descanso),
--     ca (caídas), ti y tm (tirones de 25 ms o más jugando, y el más largo),
--     me y mc (KB de Alfa al salir la última vez, y lo más que creció en una sesión),
--     fl = { % de error de la flecha en cada caminata terminada, las FLECHAS últimas },
--     as y at (avisos que salieron y que tocaste), te y ta (tandas que empezaste y que acabaste),
--     sb (cobre que te quedó de tus ventas en la subasta: va aparte del oro de cada actividad) }
-- Las versiones de antes de la 1.9.4 no llevaban esta cuenta: la primera vez, Mv.Sembrar() arma la suya (re = true) con lo
-- que ya había (sus últimas entradas, los días de «Su hora» que se jugaron con una sola versión y las caídas de 7 días, con
-- caS = los segundos de esos días). Así la primera versión nueva ya tiene con qué compararse, aunque esas listas se
-- vayan llenando. Lo que no se puede saber no se pone.
-- No cuenta nada por su lado: cada dato lo dice quien ya lo medía. Solo en tu PC, sin nombres. Lo lee
-- tools/leer_juego.py («Esta versión contra la anterior»); dentro del juego no se ve en ningún lado.
--
--   N.MedidaVersion.Ficha() -> la de la versión de ahora
--   N.MedidaVersion.Sumar(campo [, n])                   te, ta, ca...
--   N.MedidaVersion.Actividad(act, s, x, c, d, parte)    lo llama SuHora.lua con cada rato
--   N.MedidaVersion.Sembrar() -> cuántas versiones armó (una sola vez)
--   N.MedidaVersion.Cerrar(entrada)                      lo llama Medidas.lua al salir del juego

local _, N = ...
local type, pairs, ipairs, tonumber, tostring, floor, max, min, abs, sort, remove =
	type, pairs, ipairs, tonumber, tostring, math.floor, math.max, math.min, math.abs, table.sort, table.remove

local Mv = {}
N.MedidaVersion = Mv

Mv.TOPE = 6       -- versiones guardadas
Mv.FLECHAS = 24   -- caminatas por versión
Mv.OTRA_CAIDA = 10 -- s: un PLAYER_DEAD repetido es la misma caída

local function num(v) return N.LeerNumero(v) or 0 end
local function reloj() return time and time() or 0 end
local function version() return tostring(N.version or "dev"):match("^(%d+%.%d+%.%d+)") or tostring(N.version or "dev") end

-- «1.9.10» va después de «1.9.9»
local function orden(v)
	local a, b, c = tostring(v):match("^(%d+)%.(%d+)%.(%d+)")
	return a and tonumber(a) * 1e6 + tonumber(b) * 1e3 + tonumber(c) or -1
end

local function corta(v) return tostring(v):match("^(%d+%.%d+%.%d+)") end

-- Las entradas guardadas con su hora: { v, a, b, e } (empieza y acaba, en segundos). «f» es «dd/mm HH:MM», sin año.
local function entradas()
	local out, ahora = {}, reloj()
	for _, e in ipairs(N.Medidas and N.Medidas.Entradas() or {}) do
		local d, mes, h, mi = tostring(type(e) == "table" and e.f or ""):match("^(%d%d)/(%d%d) (%d%d):(%d%d)$")
		local v = d and corta(e.v)
		if v then
			local anio = tonumber(date("%Y", ahora))
			local t
			for k = 0, 1 do
				t = time({ year = anio - k, month = tonumber(mes), day = tonumber(d), hour = tonumber(h), min = tonumber(mi), sec = 0 })
				if t and t <= ahora + 300 then break end
				t = nil
			end
			if t then out[#out + 1] = { v = v, a = t, b = t + max(0, num(e.sesion)), e = e } end
		end
	end
	return out
end

local SEMANA = 7 * 86400
function Mv.Sembrar()
	local m = N.Datos("medidas")
	if m.versionesV then return 0 end
	m.versionesV = 1
	if type(m.versiones) ~= "table" then m.versiones = {} end
	local ahora, esta = reloj(), version()
	local l, nuevas, deQuien, n = entradas(), {}, {}, 0
	local function dia(t) return date("%Y%m%d", t) end
	for _, x in ipairs(l) do
		-- (de quién es cada día: con dos versiones el mismo día no se sabe)
		if x.v ~= esta then
			for t = x.a, x.b + 86399, 86400 do
				local k = dia(min(t, x.b))
				deQuien[k] = (deQuien[k] == nil or deQuien[k] == x.v) and x.v or false
			end
		end
		if x.v ~= esta and type(m.versiones[x.v]) ~= "table" then
			local f = nuevas[x.v]
			if not f then
				f = { re = true, n = 0, s = 0, t1 = x.a, act = {}, ti = 0, tm = 0 }
				nuevas[x.v] = f
				n = n + 1
			end
			f.n, f.s, f.t2 = f.n + 1, f.s + x.b - x.a, x.b
			for _, t in ipairs(type(x.e.tirones) == "table" and x.e.tirones or {}) do
				if type(t) == "table" and not t.carga then f.ti, f.tm = f.ti + 1, max(f.tm, num(t.ms)) end
			end
			local fin, base = num(x.e.memFin), num(x.e.memL) > 0 and num(x.e.memL) or num(x.e.mem)
			if fin > 0 then
				f.me = fin
				if base > 0 then f.mc = max(num(f.mc), fin - base) end
			end
			if x.a >= ahora - SEMANA then f.caS, f.ca = num(f.caS) + x.b - x.a, f.ca or 0 end
		end
	end
	if n == 0 then return 0 end
	-- (la lista de entradas tiene tope: el día de la más vieja pudo tener otra antes)
	if l[1] and #l >= 10 then deQuien[dia(l[1].a)] = false end
	local dias = N.DatosPersonaje("suhora").dias
	for k, d in pairs(type(dias) == "table" and dias or {}) do
		local f = nuevas[deQuien[tostring(k)] or ""]
		if f and type(d) == "table" then
			for act, b in pairs(d) do
				if type(b) == "table" then
					local t = f.act[act] or { s = 0, x = 0, c = 0 }
					f.act[act] = t
					t.s, t.x, t.c = t.s + num(b.s), t.x + num(b.x), t.c + num(b.c)
				end
			end
		end
	end
	local ca = N.DatosPersonaje("combate").caidas
	for _, c in ipairs(type(ca) == "table" and type(ca.l) == "table" and ca.l or {}) do
		local t = type(c) == "table" and num(c.t) or 0
		for _, x in ipairs(l) do
			local f = nuevas[x.v]
			if f and f.caS and x.a >= ahora - SEMANA and t >= x.a and t <= x.b + 60 then f.ca = f.ca + 1 break end
		end
	end
	for v, f in pairs(nuevas) do m.versiones[v] = f end
	return n
end

function Mv.Ficha()
	local m = N.Datos("medidas")
	if type(m.versiones) ~= "table" then m.versiones = {} end
	local v = version()
	local f = m.versiones[v]
	if type(f) ~= "table" then
		f = { n = 0, s = 0, t1 = reloj() }
		m.versiones[v] = f
		local l = {}
		for k in pairs(m.versiones) do if k ~= v then l[#l + 1] = k end end
		sort(l, function(a, b)
			local x, y = orden(a), orden(b)
			if x ~= y then return x > y end
			return tostring(a) > tostring(b)
		end)
		for i = Mv.TOPE, #l do m.versiones[l[i]] = nil end
	end
	if type(f.act) ~= "table" then f.act = {} end
	return f
end

function Mv.Sumar(campo, n)
	local f = Mv.Ficha()
	f[campo] = num(f[campo]) + (n or 1)
end

function Mv.Actividad(act, s, x, c, d, parte)
	local f = Mv.Ficha()
	local b = f.act[act]
	if type(b) ~= "table" then b = {} f.act[act] = b end
	b.s, b.x, b.c = num(b.s) + (s or 0), num(b.x) + (x or 0), num(b.c) + (c or 0)
	if parte and (s or 0) > 0 then b[parte] = num(b[parte]) + s end
	if (x or 0) > 0 then f.xm, f.d = num(f.xm) + x, num(f.d) + min(x, d or 0) end
end

-- Lo que falló la flecha en una caminata terminada (AlfaViaje/Cumple.lua), en % de lo que tardaste.
function Mv.Flecha(dicho, real)
	dicho, real = num(dicho), num(real)
	if dicho <= 0 or real <= 0 then return end
	local f = Mv.Ficha()
	if type(f.fl) ~= "table" then f.fl = {} end
	f.fl[#f.fl + 1] = floor(abs(dicho - real) / real * 100 + 0.5)
	while #f.fl > Mv.FLECHAS do remove(f.fl, 1) end
end

-- Los avisos ya los cuenta N.Uso desde siempre y sin versión: aquí, la diferencia de esta sesión.
local avisosAntes
local function avisos()
	local U = N.Uso
	local p = U and U.Datos and U.Datos().p.avisos
	local n, toco = 0, 0
	for _, e in pairs(type(p) == "table" and type(p.b) == "table" and p.b or {}) do
		if type(e) == "table" then n, toco = n + num(e.n), toco + num(e.toco) end
	end
	return n, toco
end

function Mv.Entrar()
	N.Intentar("medidas.sembrar", Mv.Sembrar)
	local f = Mv.Ficha()
	f.n = num(f.n) + 1
	local n, toco = avisos()
	avisosAntes = { n = n, toco = toco }
end

function Mv.Cerrar(e)
	if type(e) ~= "table" then return end
	local f = Mv.Ficha()
	f.t2 = reloj()
	f.s = num(f.s) + max(0, num(e.sesion))
	local M = N.Medidas
	f.ti = num(f.ti) + num(M and M.cuentaTirones)
	f.tm = max(num(f.tm), floor(num(M and M.peorTiron) + 0.5))
	if num(e.memFin) > 0 then
		f.me = floor(num(e.memFin))
		local base = num(e.memL) > 0 and num(e.memL) or num(e.mem)
		if base > 0 then f.mc = max(num(f.mc), floor(f.me - base)) end
	end
	if avisosAntes then
		local n, toco = avisos()
		f.as = num(f.as) + max(0, n - avisosAntes.n)
		f.at = num(f.at) + max(0, toco - avisosAntes.toco)
		avisosAntes = nil
	end
end

local ultimaCaida
N.Evento("PLAYER_DEAD", function()
	local t = GetTime and GetTime() or 0
	if ultimaCaida and t - ultimaCaida < Mv.OTRA_CAIDA then return end
	ultimaCaida = t
	Mv.Sumar("ca")
end)

N.Escuchar("ALFA_ORO", function(d, origen)
	d = N.LeerNumero(d)
	if d and N.Oro and N.Oro.Que(d, origen) == "subasta" then Mv.Sumar("sb", d) end
end)

N.AlConectar(function()
	Mv.Entrar()
	local V = N.Viaje
	local C = V and type(V._p) == "table" and V._p.Cumple
	if type(C) == "table" then C.AlTerminar = Mv.Flecha end
end)
