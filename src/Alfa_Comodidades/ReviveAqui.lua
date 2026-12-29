-- Alfa - Comodidades: revive donde no te vuelvan a tumbar (1.9.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos caídas seguidas en el mismo lugar casi siempre son revivir encima de los mismos enemigos. Desde la segunda, la flecha
-- de tu espíritu (Fantasma.lua, la única: aquí no se pone ninguna) no va a tu cuerpo sino a un punto desde donde también
-- puedes revivir, lejos de los enemigos que Alfa conoce ahí y de donde caíste.
--   * «Seguidas»: las dos últimas de Alfa_Mundo/Rastro.lua a menos de Rv.JUNTAS yd y Rv.SEG s una de otra. Si alguna fue de
--     otro jugador no hay punto (él se mueve): la tarjeta propone el ángel u otra zona.
--   * Los enemigos: los lugares de aparición de los datos de Alfa que no son de tu bando, no son grises para ti y no venden
--     ni dan misiones. Es donde SUELEN estar, no dónde están ahora: por eso se dice «suele estar libre».
--   * Hasta dónde se puede revivir no está escrito en ninguna parte: se aprende del juego (CORPSE_IN_RANGE y
--     CORPSE_OUT_OF_RANGE dicen cuándo entras y sales). Mientras no se sepa, Rv.ALCANCE yd, menos que lo que se cree.
--   * Que se pueda pisar: por donde ya caminaste hoy, o un lugar del mapa a pie unido con tu cuerpo. Sin eso, no se ofrece.
--   * Si al llegar el juego no te deja revivir, la flecha vuelve a tu cuerpo. Sin datos, sin mejora clara o en una
--     mazmorra: como siempre, a tu cuerpo.
--   * La búsqueda va por pedazos (N.Tarea), una vez por caída.
--
--   Rv.Punto() -> { c, x, y, yd } | nil     Rv.Llego(c, x, y)  (cada segundo, desde Fantasma.lua)     Rv.Alcance() -> yd

local ADDON, M = ...
local N, L = M.N, M.L
local Rv = {}
M.ReviveAqui = Rv

local type, ipairs, pairs, rawget, tonumber, sqrt, floor, min, max = type, ipairs, pairs, rawget, tonumber, math.sqrt, math.floor, math.min,
	math.max

Rv.JUNTAS, Rv.SEG = 60, 600
Rv.ALCANCE = 25             -- yd mientras no se sepa
Rv.MINIMO, Rv.MAXIMO = 15, 60
Rv.MARGEN = 4               -- yd menos que el alcance aprendido
Rv.LEJOS = 18               -- yd: el enemigo conocido más cercano al punto, como mínimo
Rv.MEJORA = 8               -- yd más lejos de ellos que tu cuerpo, como mínimo
Rv.ALREDEDOR = 110          -- yd alrededor de tu cuerpo que se miran
Rv.ESPERA = 4               -- s en el punto sin que el juego deje revivir

local vuelta = 0            -- la caída de la que es lo que se busca
local punto, buscado        -- el resultado
local enRango, llegoEn      -- lo que dijo el juego; desde cuándo estás en el punto

local function reloj() return time and time() or 0 end
local function ahora() return GetTime and GetTime() or 0 end
local function datos()
	local d = N.DatosPersonaje("comodidades")
	if type(d.revive) ~= "table" then d.revive = {} end
	return d.revive
end

function Rv.Alcance()
	local v = tonumber(datos().alcance)
	if not v then return Rv.ALCANCE end
	return max(Rv.MINIMO, min(Rv.MAXIMO, v) - Rv.MARGEN)
end

-- Las dos últimas caídas, si son seguidas, en el mismo lugar y de criaturas -> c, x, y | nil
function Rv.Seguidas()
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.CaidasSemana) ~= "function" then return nil end
	local ok, l = N.Intentar("comodidades.revive", Mu.CaidasSemana)
	if not ok or type(l) ~= "table" then return nil end
	local b, a = l[#l], l[#l - 1]
	if type(a) ~= "table" or type(b) ~= "table" or a[5] or b[5] or a[1] ~= b[1] then return nil end
	if (tonumber(b[4]) or 0) - (tonumber(a[4]) or 0) > Rv.SEG or reloj() - (tonumber(b[4]) or 0) > 3600 then return nil end
	if (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 > Rv.JUNTAS ^ 2 then return nil end
	return b[1], b[2], b[3], a[2], a[3]
end

---------------------------------------------------------------------------
-- Los enemigos conocidos alrededor
---------------------------------------------------------------------------
local LADO = { Alliance = 1, Horde = 2 }
local function esEnemigo(AD, id, gris, lado)
	-- (AD.Campos da nil por cada vacío: sin banderas es 0)
	local hi, banderas, suyo, tipo = AD.Campos("pnj_info", id, 3, 4, 8, 9)
	if (banderas or 0) ~= 0 or (suyo and suyo == lado) or tipo == 8 then return false end
	return hi ~= nil and hi > gris
end

---------------------------------------------------------------------------
-- El punto
---------------------------------------------------------------------------
-- ¿Se puede pisar? Un lugar del mapa a pie en la misma zona unida que tu cuerpo (solo de lo ya cargado: no se lee de más).
local function aPie(c, x, y)
	local P = type(N.Viaje) == "table" and N.Viaje._p
	local Se = type(P) == "table" and P.Senderos
	if type(Se) ~= "table" or not (Se.Celda and Se.ClaveDe and Se.EstaAbierto and Se.Cero and Se.ZonaDe and Se.ClaseDe) then return nil end
	local function zona(px, py)
		local R, C = Se.Celda(px, py)
		if not Se.EstaAbierto(c, Se.ClaveDe(R, C)) then return nil end
		local b = Se.Cero(c, R, C)
		if b % 2 == 0 or Se.ClaseDe(b) == 2 then return nil end -- (sin piso, o agua)
		return Se.ZonaDe(c, R, C, 0)
	end
	local mia = zona(x, y)
	if not mia then return nil end
	return function(px, py) return zona(px, py) == mia end
end

local function cercano(l, x, y)
	local d = 1e9
	for i = 1, #l, 2 do
		local q = (l[i] - x) ^ 2 + (l[i + 1] - y) ^ 2
		if q < d then d = q end
	end
	return sqrt(d)
end

-- enemigos: { x, y, x, y, ... }; caidas: igual; caminado: { x, y, ... } por donde pasaste -> { c, x, y, yd } | nil
function Rv.Elegir(c, x, y, enemigos, caidas, caminado, pisable)
	if #enemigos == 0 then return nil end
	local alcance = Rv.Alcance()
	local base = cercano(enemigos, x, y)
	local mejor, puntos
	local function probar(px, py)
		local d = sqrt((px - x) ^ 2 + (py - y) ^ 2)
		if d > alcance or d < 8 then return end
		local e = cercano(enemigos, px, py)
		if e < Rv.LEJOS or e < base + Rv.MEJORA then return end
		-- (lejos de ellos y, a parejo, de donde ya caíste; más de 45 yd ya da igual)
		local p = min(e, 45) + 0.25 * min(cercano(caidas, px, py), 45)
		if not puntos or p > puntos then mejor, puntos = { c = c, x = px, y = py, yd = floor(d + 0.5) }, p end
	end
	for i = 1, #caminado, 2 do probar(caminado[i], caminado[i + 1]) end
	if pisable then
		for k = 0, 15 do
			local a = k * math.pi / 8
			for _, f in ipairs({ 0.6, 0.8, 0.98 }) do
				local px, py = x + math.cos(a) * alcance * f, y + math.sin(a) * alcance * f
				if pisable(px, py) then probar(px, py) end
			end
		end
	end
	return mejor
end

function Rv.Buscar()
	local c, x, y, ax, ay = Rv.Seguidas()
	local AD = rawget(_G, "AlfaDatos")
	if not c or buscado == vuelta or not (type(AD) == "table" and AD.Listo and AD.Listo() and AD.Recorrer and AD.Campos) then return false end
	buscado = vuelta
	local mia = vuelta
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player")) or 1
	local gris = AD.NivelGris and AD.NivelGris(nivel) or 0
	local lado = LADO[N.Leer(UnitFactionGroup and UnitFactionGroup("player")) or ""]
	local enemigos, cursor = {}, nil
	local R2, pre = Rv.ALREDEDOR ^ 2, "^\t?" .. c .. ","
	local function linea(id, blq, desde, hasta)
		-- (casi todas las líneas son de otro lugar: se comparan los números sin armar tablas)
		local enemigo
		local s = blq:sub(desde, hasta - 1)
		if not s:find(pre) and not s:find("|" .. c .. ",", 1, true) then return end
		for m, px, py in s:gmatch("(%d+),(%-?%d+),(%-?%d+)") do
			px, py = tonumber(px), tonumber(py)
			if tonumber(m) == c and (px - x) ^ 2 + (py - y) ^ 2 <= R2 then
				if enemigo == nil then enemigo = esEnemigo(AD, id, gris, lado) end
				if not enemigo then return end
				enemigos[#enemigos + 1] = px
				enemigos[#enemigos + 1] = py
			end
		end
	end
	local T = N.Tarea
	N.PorPedazos(function()
		if mia ~= vuelta then return nil end
		local t0 = T.Abrir()
		local ok, sigue = N.Intentar("comodidades.revive", AD.Recorrer, "pnj", linea, cursor, function() return T.Sigue(t0) end)
		if ok and sigue then
			cursor = sigue
			T.Cerrar(t0, "Alfa_Comodidades/ReviveAqui.lua")
			return true
		end
		if ok then
			local Mu = rawget(_G, "AlfaMundo")
			local _, caminado = N.Intentar("comodidades.revive", Mu.Caminado, c, x, y, Rv.MAXIMO)
			-- (el mapa a pie de ahí lo abre la flecha al buscar tu cuerpo: Fantasma.lua vuelve a preguntar si aún no estaba)
			Rv.listo = { c = c, x = x, y = y, enemigos = enemigos, caidas = { x, y, ax, ay }, caminado = type(caminado) == "table" and caminado or {} }
			Rv.Resolver()
		end
		T.Cerrar(t0, "Alfa_Comodidades/ReviveAqui.lua")
		return nil
	end)
	return true
end

-- Con los enemigos ya sabidos, el punto. Se repite solo si el mapa a pie no estaba abierto (barato: 48 lugares).
function Rv.Resolver()
	local d = Rv.listo
	if not d or punto or d.fin then return end
	local pisable = aPie(d.c, d.x, d.y)
	local ok, p = N.Intentar("comodidades.revive", Rv.Elegir, d.c, d.x, d.y, d.enemigos, d.caidas, d.caminado, pisable)
	punto = ok and p or nil
	if pisable then d.fin = true end
end

function Rv.Punto()
	if Rv.listo and not punto then Rv.Resolver() end
	if not punto or punto.no or not Rv.Seguidas() then return nil end
	return punto
end

-- ¿Ya estás en el punto y el juego no te deja revivir? Entonces a tu cuerpo.
function Rv.Llego(c, x, y)
	if not punto or punto.no then return end
	if c ~= punto.c or (x - punto.x) ^ 2 + (y - punto.y) ^ 2 > 36 then llegoEn = nil return end
	llegoEn = llegoEn or ahora()
	if not enRango and ahora() - llegoEn >= Rv.ESPERA then punto.no = true end
end

function Rv.Olvidar()
	vuelta = vuelta + 1
	punto, buscado, enRango, llegoEn, Rv.listo = nil, nil, nil, nil, nil
end

---------------------------------------------------------------------------
-- Lo que dice el juego
---------------------------------------------------------------------------
-- A qué distancia de tu cuerpo deja revivir: se mide al cruzar la orilla, caminando (al revivir también suena «lejos»).
local function medir(dentro)
	enRango = dentro
	local espiritu = rawget(_G, "UnitIsGhost")
	if not (type(espiritu) == "function" and N.Leer(espiritu("player"))) then return end
	local Ft = M.Fantasma
	local yd = Ft and Ft.YardasCuerpo and Ft.YardasCuerpo()
	if not yd or yd < Rv.MINIMO or yd > Rv.MAXIMO + 10 then return end
	local d = datos()
	-- (se queda con lo más corto que se haya visto: mejor revivir un poco más cerca que llegar y no poder)
	d.alcance = floor(min(tonumber(d.alcance) or yd, yd) + 0.5)
	d.veces = (tonumber(d.veces) or 0) + 1
end
N.Evento("CORPSE_IN_RANGE", function() N.Intentar("comodidades.revive", medir, true) end)
N.Evento("CORPSE_OUT_OF_RANGE", function() N.Intentar("comodidades.revive", medir, false) end)
N.Evento("PLAYER_DEAD", function()
	Rv.Olvidar()
	-- (Rastro.lua anota la caída en este mismo momento)
	N.Una("comodidades.revive", 0.5, function() N.Intentar("comodidades.revive", Rv.Buscar) end)
end)
N.Evento("PLAYER_UNGHOST", Rv.Olvidar)
