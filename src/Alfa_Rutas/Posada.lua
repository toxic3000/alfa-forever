-- Alfa - Rutas: dónde dejar la piedra de hogar (1.9.9, punto 9). toxic3000 / La Jauría. GPL-3.0.
--
-- Medido en el banco con 36 tramos de las guías de la Alianza del nivel 34 al 51: mudar la piedra a un pueblo del tramo ahorra 5 minutos o más en 15 de ellos
-- a pie y en 7 montado. Un vuelo que falta, solo en 3 y en 1: por eso esos no se ofrecen.
--
-- Al llegar a un pueblo con posadero (Ps.CERCA), en tu guía de nivel, se cuenta en el fondo lo que falta de este tramo:
--   con la piedra donde la tienes, contra dejarla aquí. Se usa como la usa la flecha (Ps.LARGO, Ps.GANA) y cada uso espera su
--   recarga entera; si ahora se está recargando, también eso. Los viajes van a tu paso (M.Paso) y con los vuelos que ya sabes.
-- Con Ps.MIN o más, una línea del recuadro (Lineas.lua, clase «piedra») lo dice, y su botón pone la flecha en el posadero: el cambio
-- lo hace el jugador hablando con él. No sale si la guía ya la deja en este tramo, si no se sabe dónde la tiene, en una zona de más nivel que
-- el suyo ni en tierra del otro bando. Nada en la pelea.
--
--   Ps.Ahorro(posadero, ceder) -> segundos | nil (no se pudo medir)       Ps.Mirar()   lo pide si toca       Ps.Olvidar()   (el banco)

local ADDON, M = ...
local L, N = M.L, M.N
local T, Ln = M.Tareas, M.Lineas

local type, ipairs, format, floor, max, sqrt = type, ipairs, string.format, math.floor, math.max, math.sqrt

local Ps = {}
M.Posada = Ps

Ps.CERCA = 350      -- yardas del posadero: ya está en el pueblo
Ps.MIN = 300        -- segundos que debe ahorrar en lo que falta del tramo
Ps.VIAJE = 400      -- yardas: menos que eso no es un viaje
Ps.LARGO = 180      -- la flecha usa la piedra en viajes de esto o más...
Ps.GANA = 120       -- ...si ahorra esto (motor/Alfa/Viaje/Ruta.lua)
Ps.USAR = 15        -- segundos de usarla y cargar
Ps.RECARGA = 3600
Ps.OTRA = 30        -- segundos para volver a mirar, si no se pudo
Ps.DURA = 900       -- segundos que se queda la línea
local PIEDRA = 6948

local posaderos           -- los que le sirven a su bando, con su lugar en el mundo
local contado = {}        -- [guía:tramo:posadero:dónde está la piedra] = segundos

local function yardas(a, b)
	if not (a and b) or a.c ~= b.c then return nil end
	local x, y = a.wx - b.wx, a.wy - b.wy
	return sqrt(x * x + y * y)
end
local function mundo(p)
	local c, wx, wy = N.Cliente.MapaAMundo(p.map, p.x, p.y, p.f)
	return c and wx and wy and { c = c, wx = wx, wy = wy } or nil
end
local function yo()
	local p = M.Aqui()
	return p and mundo(p) or nil, p
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function recarga()
	local fn = C_Container and C_Container.GetItemCooldown or rawget(_G, "GetItemCooldown")
	if type(fn) ~= "function" then return 0 end
	local ini, dura = fn(PIEDRA)
	ini, dura = N.LeerNumero(ini, 0), N.LeerNumero(dura, 0)
	return dura > 2 and max(0, ini + dura - GetTime()) or 0
end

-- El tramo que lleva en su guía de nivel -> tramo, guía | nil
local function tramoDe()
	local a = M.Guia.Actual()
	if not (a and M.AlDia.DeNivel(a.id)) then return nil end
	local t = M.Tramos.Ahora(a)
	return t and t.tramo or nil, a
end

-- Los viajes que faltan del tramo: { { a, b, t = segundos hasta entonces } } | nil (la guía ya deja la piedra)
local function viajes(ceder)
	local t, a = tramoDe()
	local Pm = M.GuiaP
	if not t then return nil end
	local estados, seg, factor = Pm.ev.estados, M.Guia.Segundos(a.id), M.Hora.Factor()
	local aqui, va, out = yo(), 0, {}
	for i = Pm.Vivo() or t.ini, t.fin do
		local e = estados[i]
		if e == "vivo" or e == "pendiente" then
			local paso, p = a.pasos[i], nil
			for _, o in ipairs(paso.objetivos) do
				if o.tipo == "piedra" and o.fijar then return nil end
				if o.mision and not p then
					local x = Pm.Lugar(o, aqui and aqui.c, aqui and aqui.wx, aqui and aqui.wy, ceder)
					p = x and x.c and x.wx and x or nil
				end
			end
			if p then
				local d = yardas(aqui, p)
				if aqui and (not d or d > Ps.VIAJE) then out[#out + 1] = { a = aqui, b = p, t = va } end
				va = va + (seg and seg[i] or 60) * factor
				aqui = { c = p.c, wx = p.wx, wy = p.wy }
			end
			if ceder then ceder() end
		end
	end
	return out
end

function Ps.Ahorro(posadero, ceder)
	local V = N.Viaje
	local hoy, l = V.Posada(), viajes(ceder)
	if not (hoy and l) then return nil end
	local op = { velocidad = M.Paso() }
	local function tarda(a, b)
		local s = V.Estimar(a, b, op, true)
		if ceder then ceder() end
		return s
	end
	-- Lo que ahorra la piedra desde un sitio, en lo que falta
	local function gana(sitio)
		local suma, lista = 0, recarga()
		for _, v in ipairs(l) do
			if v.s >= Ps.LARGO and v.t >= lista then
				local s = tarda(sitio, v.b)
				if not s and enCombate() then return nil end
				local x = s and v.s - s - Ps.USAR or 0
				if x >= Ps.GANA then suma, lista = suma + x, v.t + Ps.RECARGA end
			end
		end
		return suma
	end
	for _, v in ipairs(l) do
		v.s = tarda(v.a, v.b)
		if not v.s then
			if enCombate() then return nil end
			v.s = 0 -- (sin camino medido, no cuenta)
		end
	end
	local con, sin = gana(posadero), gana(hoy)
	return con and sin and con - sin or nil
end

---------------------------------------------------------------------------
-- Al llegar a un pueblo
---------------------------------------------------------------------------
local function buscarPosaderos(ceder)
	local l = M.CercaBuscar.Lugares("innkeeper", nil, nil, ceder)
	if not l then return nil end
	local out = {}
	for i, p in ipairs(l) do
		local w = mundo(p)
		if w then
			p.c, p.wx, p.wy = w.c, w.wx, w.wy
			out[#out + 1] = p
		end
		if i % 15 == 0 then ceder() end
	end
	return out
end

local function elDeAqui()
	local w = yo()
	local cual, menos
	for _, p in ipairs(w and posaderos or {}) do
		local d = yardas(w, p)
		if d and d <= (menos or Ps.CERCA) then cual, menos = p, d end
	end
	return cual
end

local function leSirve(p)
	local Pt = M.ParaTi
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), 1)
	local lo = N.NivelesZona and N.NivelesZona(p.map)
	if lo and lo > nivel + 1 then return false end
	return not Pt.Ajena(Pt.Bando(p.map), N.Leer((UnitFactionGroup("player"))))
end

local function clave(p)
	local t, a = tramoDe()
	local hoy = N.Viaje.Posada()
	if not (t and hoy) or (yardas(hoy, p) or 1e9) <= Ps.CERCA then return nil end
	return format("%s:%d:%d:%d:%d", a.id, t.ini, p.id, floor(hoy.wx), floor(hoy.wy))
end

local function decir(p, k, seg)
	if seg < Ps.MIN then return end
	Ln.Poner("piedra", { tono = "neutro", icono = "ic-ruta", clave = "piedra:" .. p.id,
		alVerse = function() M.Personaje().posadaDicha = true end,
		titulo = format(L["Deja aquí tu piedra de hogar: te ahorra unos %d min en lo que falta de este tramo."], floor(seg / 60 + 0.5)),
		uno = { L["Ir con el posadero"], function() M.CercaBuscar.IrA(p, L["Posadero"]) end } },
		function() return elDeAqui() == p and clave(p) == k end, Ps.DURA)
end

local function otroRato() N.Una("rutas.posada", Ps.OTRA, Ps.Mirar) end

function Ps.Mirar()
	if not N.Viaje.Posada() or not tramoDe() or not yo() then return end
	if enCombate() then return otroRato() end
	if T.Corriendo("posada") then return end
	if not posaderos then
		T.Lanzar("posada", buscarPosaderos, function(l)
			posaderos = l
			if l then N.Una("rutas.posada", 1, Ps.Mirar) end
		end)
		return
	end
	local p = elDeAqui()
	local k = p and leSirve(p) and clave(p)
	if not k or not Ln.Puede("piedra", "piedra:" .. p.id) then return end
	if contado[k] then return decir(p, k, contado[k]) end
	T.Lanzar("posada", function(ceder) return Ps.Ahorro(p, ceder) or false end, function(seg, err)
		if err then return N.Error(err) end
		if not seg then
			if enCombate() then otroRato() else contado[k] = 0 end
			return
		end
		contado[k] = seg
		if elDeAqui() == p and clave(p) == k then decir(p, k, seg) else N.Una("rutas.posada", 1, Ps.Mirar) end -- (se movió mientras tanto)
	end)
end

function Ps.Olvidar() posaderos, contado = nil, {} Ln.Quitar("piedra") end

local function luego() N.Una("rutas.posada", 2, Ps.Mirar) end
for _, ev in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "HEARTHSTONE_BOUND" }) do N.Evento(ev, luego) end
N.Escuchar("ALFA_GUIA_PASO", luego)

if N.PorProbar then
	N.PorProbar({ id = "rutas.posada", modulo = "rutas", orden = 17, solo = true, version = "1.9.9", titulo = L["Dónde dejar tu piedra de hogar"],
		paso = L["Entra a un pueblo con posadero siguiendo tu guía de nivel: si dejar ahí la piedra ahorra 5 minutos o más, el recuadro lo dice."],
		hecho = function() if M.Personaje().posadaDicha then return "si", L["Salió con sus minutos."] end end })
end
