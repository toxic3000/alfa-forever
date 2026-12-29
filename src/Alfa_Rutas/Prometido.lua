-- Alfa - Rutas: lo que «Tu ruta» y la tanda prometieron contra lo que fue (1.9.4, punto 7). toxic3000 / La Jauría. GPL-3.0.
--
-- Alfa dice «unos 50 min y 24,000 XP» y nadie sabía si se cumplía. Al empezar se guarda lo prometido; al acabar (o dejarla),
-- lo que de verdad fue: minutos de juego (con el juego abierto y sin estar ausente; un /reload o salir y volver no los
-- pierde), experiencia, caídas, paradas y lo saltado. Con Pr.MIN segundos o más se guarda, y el aviso del final que ya salía
-- lo dice: «Prometí 50 min y 24,000 XP; fueron 58 min y 31,000 XP». Todavía no corrige el cálculo: primero hay que ver cuánto
-- falla (tools/leer_juego.py). Las vueltas de oro no entran: ya tienen su propia cuenta (VueltaOro.lua).
--
--   M.Prometido.Empezar(r, res)     r: la ruta guardada (Hacer.lua); res: lo que se armó { seg, xp, pasos, misiones, tanda }
--   M.Prometido.Salto()             saltaste una parada
--   M.Prometido.Acabar(r, hecha) -> anotado | nil, texto | nil     (la quita de r: no se anota dos veces)
--   M.Prometido.Va() -> { s, hecho, caidas, viaje, id } | nil   1.9.5 (8): cómo va la que está en marcha. s: segundos de juego;
--     hecho: lo que se calculó para lo que ya hiciste, contando entera la parada de ahora (y las que saltaste); viaje: segundos
--     medidos en camino | nil. nil si alguna parada no trae sus segundos
--   M.Prometido.Lista() -> { anotado, ... }   las Pr.TOPE últimas de este personaje, la más nueva al final
--     anotado = { t, que = "tanda" | "ruta", modo, nv, g (en grupo), ps, px (prometido: segundos y experiencia), s, x (lo que fue),
--                 c (caídas), p (paradas), sl (saltadas), mi y mh (misiones y hechas), su (misiones que sumaste), h (la acabaste) }
--   Mientras va: r.prometido = { ps, px, p, mi, t, nv, xp, tope, s, c, sl, g }

local ADDON, M = ...
local L, N, I = M.L, M.N, M.Indice
local Pr = {}
M.Prometido = Pr

local type, pairs, tonumber, floor, max, min, format = type, pairs, tonumber, math.floor, math.max, math.min, string.format

Pr.TOPE = 20
Pr.MIN = 300        -- segundos: más corta que esto no dice nada
Pr.OTRA_CAIDA = 10  -- segundos: un PLAYER_DEAD repetido es la misma caída

local desde          -- GetTime() desde que corre el reloj (nil: ausente, o sin ruta)
local ultimaCaida = -1e9

local function ahora() return GetTime and GetTime() or 0 end
local function ausente() return N.SiJuego(rawget(_G, "UnitIsAFK"), "player") end

local function viva()
	local r = M.Hacer and M.Hacer._.ruta()
	return r and type(r.prometido) == "table" and r.prometido or nil
end

-- El reloj: lo que va corriendo pasa a lo guardado.
local function cerrarRato(x)
	if x and desde then x.s = (tonumber(x.s) or 0) + max(0, ahora() - desde) end
	desde = nil
end
-- Lo que N.SuHora lleva medido de viaje, en segundos.
local function viajado()
	local v = N.SuHora and N.SuHora.Viaje and N.SuHora.Viaje()
	return v and v.seg or 0
end
local function correr() desde = not ausente() and ahora() or nil end

function Pr.Lista()
	local p = M.Personaje()
	if type(p.prometido) ~= "table" then p.prometido = {} end
	return p.prometido
end

function Pr.Empezar(r, res)
	if r.oro or not tonumber(res.seg) then return end
	local yo = I.Jugador()
	local mi = 0
	for _ in pairs(res.misiones or {}) do mi = mi + 1 end
	r.prometido = { ps = floor(res.seg + 0.5), px = (tonumber(res.xp) or 0) > 0 and res.xp or nil, p = #res.pasos, mi = mi,
		t = time and time() or 0, nv = yo.level, xp = yo.xp, tope = yo.xpMax, s = 0, c = 0, sl = 0, g = M.Rinde.EnGrupo() or nil, v = viajado() }
	correr()
end

function Pr.Va()
	local x = viva()
	local a = x and M.Hacer._.laMia()
	local seg = a and M.Guia.Segundos(a.id)
	if not seg then return nil end
	local hecho = 0
	for i in ipairs(a.pasos) do
		if M.Guia.EstadoPaso(i) ~= "pendiente" then hecho = hecho + (tonumber(seg[i]) or 0) end
	end
	local viaje = tonumber(x.v) and viajado() - x.v or nil
	return { s = (tonumber(x.s) or 0) + (desde and max(0, ahora() - desde) or 0), hecho = hecho, caidas = tonumber(x.c) or 0,
		viaje = viaje and viaje >= 0 and viaje or nil, id = x.t } -- (cambió el día y salió uno viejo de la cuenta: no se sabe)
end

function Pr.Salto()
	local x = viva()
	if x then x.sl = (tonumber(x.sl) or 0) + 1 end
end

-- La experiencia ganada desde que empezó, con las subidas de nivel dentro | nil (un nivel que no se sabe cuánto pide)
local function ganada(x)
	local yo = I.Jugador()
	if yo.level <= x.nv then return max(0, yo.xp - x.xp) end
	local total = ((tonumber(x.tope) or 0) > 0 and x.tope or M.XP.Nivel(x.nv) or 0) - x.xp
	for n = x.nv + 1, yo.level - 1 do
		local t = M.XP.Nivel(n)
		if not t then return nil end
		total = total + t
	end
	return max(0, total + yo.xp)
end

function Pr.Acabar(r, hecha)
	local x = r and r.prometido
	if type(x) ~= "table" then return nil end
	cerrarRato(x)
	r.prometido = nil
	if (tonumber(x.s) or 0) < Pr.MIN then return nil end
	local mh, ahoraSon = 0, 0
	for q in pairs(r.misiones or {}) do
		ahoraSon = ahoraSon + 1
		if I.Hecha(q) then mh = mh + 1 end
	end
	local a = { t = time and time() or 0, que = r.tanda and "tanda" or "ruta", modo = r.tanda and r.tanda.modo or nil, nv = x.nv, g = x.g,
		ps = x.ps, px = x.px, s = floor(x.s + 0.5), x = ganada(x), c = x.c, p = x.p, sl = x.sl, mi = x.mi, mh = mh,
		su = ahoraSon > x.mi and ahoraSon - x.mi or nil, h = hecha and true or false }
	local l = Pr.Lista()
	l[#l + 1] = a
	while #l > Pr.TOPE do table.remove(l, 1) end
	if N.UnaSiNo and N.RevisarPorProbar then N.UnaSiNo("rutas.prometido.confirmar", 2, N.RevisarPorProbar, { fueraDeCombate = true }) end
	return a, Pr.Texto(a)
end

function Pr.Texto(a)
	if a.px and a.x then
		return format(L["Prometí %s y %s XP; fueron %s y %s XP."], M.Minutos(a.ps), M.Miles(a.px), M.Minutos(a.s), M.Miles(a.x))
	end
	return format(L["Prometí %s; fueron %s."], M.Minutos(a.ps), M.Minutos(a.s))
end

N.Evento("PLAYER_DEAD", function()
	local x = viva()
	local t = ahora()
	if not x or t - ultimaCaida < Pr.OTRA_CAIDA then return end
	ultimaCaida = t
	x.c = (tonumber(x.c) or 0) + 1
end)
N.Evento("PLAYER_FLAGS_CHANGED", function(_, u)
	if u ~= nil and u ~= "player" then return end
	local x = viva()
	if not x or (desde == nil) == ausente() then return end
	cerrarRato(x)
	correr()
end)
N.Evento("PLAYER_LOGOUT", function() cerrarRato(viva()) end)
N.AlConectar(function() if viva() and not desde then correr() end end)

-- Para revisar jugando: /alfa confirmar lo marca solo al acabar la primera, con lo que salió (y queda en Pr.Lista).
if N.PorProbar then
	N.PorProbar({ id = "rutas.prometido", modulo = "rutas", orden = 12, solo = true, version = "1.9.4", titulo = L["Lo que promete tu tanda"],
		paso = L["Acaba una tanda o una ruta de 5 minutos o más: el aviso del final compara lo prometido con lo que fue."],
		hecho = function()
			local l = Pr.Lista()
			for i = #l, 1, -1 do if l[i].h then return "si", Pr.Texto(l[i]) end end
			return nil
		end })
end
