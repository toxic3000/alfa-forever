-- Alfa - Mundo: tu camino de hoy en el mapa de Alfa (1.3.7c). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- Mientras juegas, Alfa anota por dónde pasas (un punto cada RECORRIDO
-- yardas, revisando cada CADA segundos: nada en combate ni en instancias,
-- nada en grifo). En el mapa de Alfa se dibuja como un rastro de puntitos del
-- color de Alfa, tenues los de la mañana y más vivos los de hace poco; donde
-- empezaste el día, una huella. Se guarda por personaje. Como mucho MAX puntos (el rastro más viejo
-- se ralea).
-- 1.7.9 (14): el día del rastro es el de tu sesión. Antes se borraba al cambiar la fecha en plena
-- partida (jugando de noche, a las 00:00 se perdía todo el camino). Ahora empieza de nuevo solo al
-- entrar al juego (no con /reload) si es de otro día o si llevas más de Ra.QUIETO s sin anotar nada;
-- y, sin salir del juego, solo tras Ra.QUIETO s sin moverte y con otra fecha.
--
-- Interruptor: la capa «Tu camino de hoy» (mundo.rastro, de fábrica prendida)
-- en el control de capas del mapa y en Ajustes > Mundo.
--   Ra.Crear(vista)  Ra.Colocar(cu, cv, k, vw, vh, z)  Ra.Latido()
--   Ra.Anotar()      una revisión ya (el reloj la llama)
--   Ra.Puntos() -> n  Ra.Dibujados() -> n  Ra.Olvidar()   (para el banco)
--   Ra.AlEntrar(inicial) -> true si empezó un día nuevo

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pcall, tonumber, floor, max, min = type, pcall, tonumber, math.floor, math.max, math.min

local Ra = {}
M.Rastro = Ra

local CADA = 5          -- s entre revisiones
local RECORRIDO = 25    -- yardas entre un punto y el siguiente
local MAX = 1800        -- puntos guardados como mucho
local MAX_DIBUJO = 700  -- puntos dibujados como mucho
local SEPARA = 6        -- unidades de la vista entre dos puntos dibujados
-- 1.8.1 (punto 5): más chico y más tenue que la ruta (sus puntos miden 6 y van enteros), para que no parezca otro camino.
-- Antes 5 y de 0,3 a 0,8: con la ruta en puntos se confundía con ella.
local TAM = 3           -- lado de un punto (unidades de la vista)
local ALFA_VIEJO, ALFA_NUEVO = 0.2, 0.45 -- lo de la mañana y lo de hace poco
local NAV = "Interface\\AddOns\\Alfa\\Media\\Nav\\"
local UI = "Interface\\AddOns\\Alfa\\Media\\UI\\"
Ra.RECORRIDO, Ra.MAX = RECORRIDO, MAX

local function prendido() return N.Ajuste("mundo.rastro") ~= false end

local function hoy() return date and date("%Y-%m-%d") or "?" end
local function ahora() return time and time() or 0 end
Ra.QUIETO = 4 * 3600 -- s sin anotar nada tras los que el rastro es de otro día
local revision = 0 -- sube con cada punto nuevo

-- Lo guardado: { dia, t, c = {}, x = {}, y = {} } (x norte, y oeste, en yardas; t = time() del último punto).
-- (1.7.9, 14: ya no se compara la fecha aquí: a media sesión el día no cambia)
-- 1.8.6 (M4, M11): el día que se va no se pierde: queda, ralo (Ra.PUNTOS_ANTES como mucho) y tenue, junto al de hoy,
-- hasta Ra.DIAS_ANTES días y Ra.EDAD_ANTES s. d.antes = { { dia, t, c = {}, x = {}, y = {} }, ... } (el más nuevo primero)
Ra.DIAS_ANTES = 2
Ra.PUNTOS_ANTES = 120
Ra.EDAD_ANTES = 4 * 86400
local function adelgazar(c, x, y, tope)
	local n = #c
	if n <= tope then return c, x, y end
	local oc, ox, oy = {}, {}, {}
	local paso = n / tope
	local i = 1
	while floor(i + 0.5) <= n and #oc < tope do
		local j = floor(i + 0.5)
		oc[#oc + 1], ox[#ox + 1], oy[#oy + 1] = c[j], x[j], y[j]
		i = i + paso
	end
	return oc, ox, oy
end
local function guardarAntes(d, r)
	if type(r) ~= "table" or type(r.c) ~= "table" or type(r.x) ~= "table" or type(r.y) ~= "table" then return end
	if #r.c < 3 then return end
	if type(d.antes) ~= "table" then d.antes = {} end
	local c, x, y = {}, {}, {}
	local p = d.antes[1]
	-- (dos ratos del mismo día, uno detrás de otro: un solo día)
	if type(p) == "table" and p.dia == r.dia and type(p.c) == "table" then
		for i = 1, #p.c do c[#c + 1], x[#x + 1], y[#y + 1] = p.c[i], p.x[i], p.y[i] end
		table.remove(d.antes, 1)
	end
	for i = 1, #r.c do c[#c + 1], x[#x + 1], y[#y + 1] = r.c[i], r.x[i], r.y[i] end
	c, x, y = adelgazar(c, x, y, Ra.PUNTOS_ANTES)
	table.insert(d.antes, 1, { dia = r.dia, t = tonumber(r.t) or ahora(), c = c, x = x, y = y })
	for k = #d.antes, Ra.DIAS_ANTES + 1, -1 do d.antes[k] = nil end
end
local function nuevo(d)
	guardarAntes(d, d.rastro)
	local r = { dia = hoy(), t = ahora(), c = {}, x = {}, y = {} }
	d.rastro = r
	return r
end
local function datos()
	local d = N.DatosPersonaje("mundo")
	local r = d.rastro
	if type(r) ~= "table" or type(r.c) ~= "table" or type(r.x) ~= "table" or type(r.y) ~= "table" then r = nuevo(d) end
	return r
end
local function viejo(r)
	local t = tonumber(r.t)
	return t ~= nil and ahora() - t > Ra.QUIETO
end

-- Al entrar al juego (no en un /reload): un día nuevo si el rastro es de otra fecha o llevas mucho sin moverte.
function Ra.AlEntrar(inicial)
	if not inicial then return false end
	local d = N.DatosPersonaje("mundo")
	local r = d.rastro
	if type(r) ~= "table" then return false end
	if r.dia ~= hoy() or viejo(r) then
		nuevo(d)
		revision = revision + 1
		return true
	end
	return false
end

local function numero(v)
	if N.Secreto(v) then return nil end
	return type(v) == "number" and v or nil
end

-- 1.8.1 (un solo camino): lo que te lleva un barco, un zepelín o el tranvía no es tu camino (antes se anotaba y en el
-- mapa salía una fila de puntos por el mar hasta el muelle, como otra ruta). Te lleva si tu ruta lo sabe (N.Viaje,
-- Seguir.lua: el transporte ya salió contigo, o vas a bordo quieto y te mueves) o si te llevaba en la revisión de antes
-- y sigues quieto moviéndote (el último rato hasta el muelle). Sin ruta, un barco se anota como antes.
local rev = {} -- la revisión de antes: c, x, y y si te llevaba un transporte
local function velocidad()
	local f = rawget(_G, "GetUnitSpeed")
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, "player")
	return ok and numero(v) or nil
end
local function enTransporte(c, x, y)
	local V = N.Viaje
	local S = V and type(V.Seguimiento) == "function" and V.Seguimiento() or nil
	local quietoTu = velocidad() == 0
	local movido = rev.c == c and rev.x ~= nil and (x - rev.x) ^ 2 + (y - rev.y) ^ 2 >= 25
	local si = (type(S) == "table" and (S.salioEn ~= nil or S.enTunel == true or (S.abordo == true and quietoTu and movido)))
		or (rev.llevado and quietoTu and movido) or false
	rev.c, rev.x, rev.y, rev.llevado = c, x, y, si
	return si
end
Ra.EnTransporte = function() return rev.llevado == true end -- (para el banco: la última revisión)

local function yo()
	local C = N.Cliente
	if not (C and type(C.PosicionJugador) == "function") then return nil end
	local ok, c, x, y = pcall(M.MiMundo) -- (1.5.6, R8: una vez por cuadro)
	if not ok then return nil end
	c, x, y = numero(c), numero(x), numero(y)
	if not (c and x and y) then return nil end
	return c, x, y
end

local function quieto()
	if InCombatLockdown and InCombatLockdown() then return true end
	if N.SiJuego(UnitOnTaxi, "player") then return true end
	if N.SiJuego(IsInInstance) then return true end
	return false
end


-- Quita uno de cada dos de `hasta` hacia atrás hasta el 2 (los mismos que antes quitaba un
-- table.remove por punto) moviendo cada uno una sola vez.
function Ra.Ralear(r, hasta)
	local c, x, y = r.c, r.x, r.y
	local n, j = #c, 0
	for i = 1, n do
		if not (i >= 2 and i <= hasta and (hasta - i) % 2 == 0) then
			j = j + 1
			c[j], x[j], y[j] = c[i], x[i], y[i]
		end
	end
	for i = n, j + 1, -1 do c[i], x[i], y[i] = nil, nil, nil end
	return j
end

-- Una revisión: si te moviste lo bastante desde el último punto, otro más.
function Ra.Anotar()
	if not prendido() or quieto() then return false end
	local c, x, y = yo()
	if not c then return false end
	if enTransporte(c, x, y) then return false end
	local r = datos()
	-- (1.7.9, 14: sin salir del juego, solo si llevas Ra.QUIETO s sin moverte y ya es otro día)
	if r.dia ~= hoy() and viejo(r) then
		r = nuevo(N.DatosPersonaje("mundo"))
		Ra.PublicarCaidas() -- (1.7.9, 43: las caídas se van con el rastro del día)
	end
	local n = #r.c
	if n > 0 and r.c[n] == c then
		local dx, dy = x - r.x[n], y - r.y[n]
		if dx * dx + dy * dy < RECORRIDO * RECORRIDO then return false end
	end
	n = n + 1
	-- 1.4.9 (O59): yardas enteras (una décima no se ve en el mapa y pesa en lo guardado).
	r.c[n], r.x[n], r.y[n] = c, floor(x + 0.5), floor(y + 0.5)
	r.t = ahora()
	-- Lleno: uno de cada dos de la primera mitad se va (el rastro viejo se ralea),
	-- 1.4.9 (O59): en una sola pasada (antes, un table.remove por punto: n² movidas).
	if n > MAX then Ra.Ralear(r, floor(MAX / 2)) end
	revision = revision + 1
	return true
end

function Ra.Puntos() return #datos().c end

---------------------------------------------------------------------------
-- 1.7.9 (mejora 43): dónde caíste hoy
---------------------------------------------------------------------------
-- Al caer fuera de una instancia, tu lugar se anota con el rastro del día (r.caidas, se borra con
-- él): { c, x, y, minuto del día, qué te tumbó }, como mucho Ra.TOPE_CAIDAS (las más viejas se
-- van). Qué te tumbó va una sola vez en r.tumbo y la caída guarda su número (caer 20 veces ante el
-- mismo pesa como una): 24 caídas, menos de 1 KB. Sin dato no se anota (en pelea la posición puede llegar secreta). Qué te tumbó lo da
-- Combate (Caida.lua) unos segundos después, por AlfaMundo.CaidaQue. Se pinta con N.Pines en la
-- capa «Dónde caíste hoy» (mundo.caidas): una calavera tenue por caída, sin avisos.
--   Ra.AnotarCaida() -> true si se anotó   Ra.CaidaQue(texto) -> true si se le puso a la última
--   Ra.Caidas() -> { { c, x, y, minuto, n.º en r.tumbo }, ... }   Ra.Tumbo(p) -> texto | nil
--   Ra.PublicarCaidas()
-- 1.8.2 (38): dónde caes seguido. El rastro de hoy (y sus calaveras) se borra cada día; las caídas también se guardan 7
-- días aparte (N.DatosPersonaje("mundo").caidasSemana = { l = { {c, x, y, t}, ... }, n, rep }), y si el camino de la
-- flecha pasa cerca de un lugar donde caíste 2 veces o más, el recuadro lo dice en una línea («Aquí caíste 3 veces»).
-- n y rep son el KPI: caídas y cuántas fueron donde ya habías caído esa semana (lo lee tools/leer_juego.py).
--   Ra.CaidasSemana() -> { {c, x, y, t}, ... }   Ra.LugaresDeCaida() -> { { c, x, y, n }, ... }
--   Ra.CaidasEnCamino() -> lugar | nil, aqui     (AlfaMundo.CaidasEnCamino; aqui = a menos de Ra.CERCA_TI de ti)
--   Ra.PodarSemana()
Ra.TOPE_CAIDAS = 50
Ra.QUE_LETRAS = 48       -- qué te tumbó, como mucho (lo guardado pesa poco)
Ra.QUE_ESPERA = 120      -- s tras caer en los que Combate puede decir qué te tumbó
local CAPA_CAIDAS = "mundo.caidas"
local ultimaCaida        -- time() de la última caída anotada en esta sesión (no se guarda)

local function caidasPrendido() return N.Ajuste("mundo.caidas") ~= false end

function Ra.Caidas()
	local r = datos()
	if type(r.caidas) ~= "table" then r.caidas = {} end
	return r.caidas
end

local function minutoDelDia()
	if not date then return nil end
	local h, m = tonumber(date("%H")), tonumber(date("%M"))
	if not (h and m) then return nil end
	return h * 60 + m
end

local function hora(min)
	min = tonumber(min)
	if not min then return nil end
	return string.format("%d:%02d", floor(min / 60), min % 60)
end

-- Qué te tumbó en la caída p (de r.tumbo).
function Ra.Tumbo(p)
	local i = type(p) == "table" and tonumber(p[5])
	local tumbo = datos().tumbo
	local que = i and type(tumbo) == "table" and tumbo[i]
	return type(que) == "string" and que ~= "" and que or nil
end

local function textoCaida(p)
	local t = { (hora(p[4]) and string.format(L["Caíste aquí a las %s."], hora(p[4]))) or L["Caíste aquí hoy."] }
	local que = Ra.Tumbo(p)
	if que then t[2] = string.format(L["Te tumbó: %s."], que) end
	return table.concat(t, "\n")
end
Ra.TextoCaida = textoCaida

---------------------------------------------------------------------------
-- 1.8.2 (38): las caídas de la semana
---------------------------------------------------------------------------
Ra.DIAS_CAIDAS = 7
Ra.TOPE_SEMANA = 150   -- caídas guardadas como mucho (20 al día de 7 días)
Ra.JUNTAS = 40         -- yd: dos caídas así de cerca son el mismo lugar
Ra.CERCA_CAMINO = 60   -- yd: el camino pasa por un lugar
Ra.CERCA_TI = 120      -- yd: «Aquí» (si no, «En tu camino»)
Ra.MIN_LUGAR = 2       -- caídas para que un lugar cuente
local revCaidas = 0    -- sube con cada cambio de la semana

local function semana()
	local d = N.DatosPersonaje("mundo")
	local s = d.caidasSemana
	if type(s) ~= "table" or type(s.l) ~= "table" then
		s = { l = {}, n = 0, rep = 0 }
		-- (lo de hoy anotado antes de la 1.8.2 entra con su hora)
		local r = d.rastro
		local m0 = minutoDelDia()
		if type(r) == "table" and type(r.caidas) == "table" and r.dia == hoy() then
			for _, p in ipairs(r.caidas) do
				if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3]) then
					local hace = (m0 and tonumber(p[4])) and max(0, m0 - p[4]) * 60 or 0
					s.l[#s.l + 1] = { p[1], p[2], p[3], ahora() - hace }
				end
			end
		end
		d.caidasSemana = s
		revCaidas = revCaidas + 1
	end
	return s
end
function Ra.CaidasSemana() return semana().l end

function Ra.PodarSemana()
	local s = semana()
	local l, lim, j = s.l, ahora() - Ra.DIAS_CAIDAS * 86400, 0
	for i = 1, #l do
		local p = l[i]
		if type(p) == "table" and (tonumber(p[4]) or 0) >= lim then j = j + 1 l[j] = p end
	end
	for i = #l, j + 1, -1 do l[i] = nil end
	while #l > Ra.TOPE_SEMANA do table.remove(l, 1) end
	revCaidas = revCaidas + 1
end

-- Los lugares: las caídas a menos de Ra.JUNTAS una de otra, juntas (el centro es su promedio).
-- (1.9.4: sirve: qué caídas entran | nil, todas)
local lugares, lugaresRev
local function juntar(sirve)
	local out = {}
	for _, p in ipairs(semana().l) do
		if type(p) == "table" and sirve and not sirve(p) then p = nil end
		local c, x, y = type(p) == "table" and tonumber(p[1]), type(p) == "table" and tonumber(p[2]), type(p) == "table" and tonumber(p[3])
		if c and x and y then
			local g
			for _, o in ipairs(out) do
				if o.c == c and (o.x - x) ^ 2 + (o.y - y) ^ 2 <= Ra.JUNTAS ^ 2 then g = o break end
			end
			if g then
				g.x, g.y, g.n = (g.x * g.n + x) / (g.n + 1), (g.y * g.n + y) / (g.n + 1), g.n + 1
			else
				out[#out + 1] = { c = c, x = x, y = y, n = 1 }
			end
		end
	end
	return out
end
-- 1.9.7 (7): por dónde pasaste hoy a `radio` yd o menos de (x, y) -> { x, y, x, y, ... }
function Ra.Caminado(c, x, y, radio)
	local r, out = datos(), {}
	for i = 1, #r.c do
		if r.c[i] == c and (r.x[i] - x) ^ 2 + (r.y[i] - y) ^ 2 <= radio * radio then out[#out + 1], out[#out + 2] = r.x[i], r.y[i] end
	end
	return out
end
function Ra.LugaresDeCaida()
	if not (lugares and lugaresRev == revCaidas) then lugares, lugaresRev = juntar(), revCaidas end
	return lugares
end

-- 1.9.4 (6): los lugares con Ra.MIN_LUGAR caídas o más desde `desde` (cuando subiste de nivel), sin las que fueron de otro
-- jugador (p[5]): los lee Rutas (Muertes.lua) para dejar al final lo que se hace ahí. AlfaMundo.LugaresPeligro(desde)
local malos, malosRev, malosDesde
function Ra.LugaresPeligro(desde)
	desde = tonumber(desde) or 0
	if malos and malosRev == revCaidas and malosDesde == desde then return malos end
	malos, malosRev, malosDesde = {}, revCaidas, desde
	for _, l in ipairs(juntar(function(p) return not p[5] and (tonumber(p[4]) or 0) >= desde end)) do
		if l.n >= Ra.MIN_LUGAR then malos[#malos + 1] = l end
	end
	return malos
end
-- La última caída fue de otro jugador (lo llama Combate, Caida.lua).
function Ra.CaidaDeJugador()
	local l = semana().l
	local p = l[#l]
	if type(p) ~= "table" or not ultimaCaida or ahora() - ultimaCaida > 180 then return false end
	p[5] = true
	revCaidas = revCaidas + 1
	return true
end

-- 1.9.1 (3): la flecha rodea los lugares con Ra.MIN_LUGAR caídas o más (con el mismo interruptor de las caídas).
function Ra.Rodear()
	local V = N.Viaje
	if not (V and V.RodearLugares) then return false end
	local por = {}
	if N.Ajuste("mundo.caidas") ~= false then
		for _, l in ipairs(Ra.LugaresDeCaida()) do
			if l.n >= Ra.MIN_LUGAR then
				local t = por[l.c] or {}
				por[l.c] = t
				t[#t + 1], t[#t + 2] = l.x, l.y
			end
		end
	end
	return V.RodearLugares(por)
end

-- Lo que separa (px, py) del tramo (ax, ay) -> (bx, by).
local function alTramo(px, py, ax, ay, bx, by)
	local vx, vy = bx - ax, by - ay
	local l2 = vx * vx + vy * vy
	local t = l2 > 0 and ((px - ax) * vx + (py - ay) * vy) / l2 or 0
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	local qx, qy = ax + vx * t - px, ay + vy * t - py
	return math.sqrt(qx * qx + qy * qy)
end

-- ¿El camino de la flecha (lo que te falta de él: N.Viaje.CaminoFlecha, desde el tramo en que vas) pasa por un lugar
-- donde caíste Ra.MIN_LUGAR veces o más? -> el de más caídas, y si está junto a ti. Se guarda por versión del camino,
-- caídas y avance (el recuadro lo pregunta en cada repintado).
local enCamino = {}
function Ra.CaidasEnCamino()
	if not caidasPrendido() then return nil end
	local V = N.Viaje
	local g = V and type(V.CaminoFlecha) == "function" and V.CaminoFlecha() or nil
	local pts = type(g) == "table" and g.pts
	if type(pts) ~= "table" or #pts < 2 then return nil end
	local sig = tonumber(g.sigue) or 1
	local clave = tostring(g.version) .. ":" .. revCaidas .. ":" .. floor(sig / 4)
	local r = enCamino.r
	if enCamino.clave ~= clave then
		r = nil
		local desde = max(1, 2 * sig - 3)
		for _, l in ipairs(Ra.LugaresDeCaida()) do
			if l.n >= Ra.MIN_LUGAR and l.c == g.c and (not r or l.n > r.n) then
				local cerca = #pts < 4 and alTramo(l.x, l.y, pts[1], pts[2], pts[1], pts[2]) <= Ra.CERCA_CAMINO
				for k = desde, #pts - 3, 2 do
					if cerca then break end
					cerca = alTramo(l.x, l.y, pts[k], pts[k + 1], pts[k + 2], pts[k + 3]) <= Ra.CERCA_CAMINO
				end
				if cerca then r = l end
			end
		end
		enCamino.clave, enCamino.r = clave, r
	end
	if not r then return nil end
	local c, x, y = yo()
	return r, (c == r.c and x and (x - r.x) ^ 2 + (y - r.y) ^ 2 <= Ra.CERCA_TI ^ 2) or false
end

-- 1.8.6 (M5, M8, M9, M10): las caídas de la semana en el mapa, no solo las de hoy.
--   * Ra.CaidasAntes() -> { { c, x, y, n, t }, ... }: las de otros días de los últimos Ra.DIAS_CAIDAS, juntas por lugar
--     (t = la última). Las de más días ya no se pintan aunque nadie las haya podado (PodarSemana solo corría al caer).
--   * la capa «mundo.caidasSemana»: una calavera más chica y tenue por lugar, con cuántas veces y cuándo fue la última;
--   * la capa «mundo.caidasRepetidas» (solo el minimapa): los lugares donde caíste Ra.MIN_LUGAR veces o más esta semana,
--     para verlos al acercarte; y la calavera de hoy dice cuántas veces has caído ahí esta semana.
-- Las tres cuelgan del mismo interruptor (mundo.caidas): ninguno nuevo.
Ra.CAPA_SEMANA, Ra.CAPA_REPETIDAS = "mundo.caidasSemana", "mundo.caidasRepetidas"
local function dia(t) return date and date("%Y-%m-%d", t) or "?" end
local function fechaCorta(t) return date and date("%d/%m", t) or "?" end

function Ra.CaidasAntes()
	Ra.PodarSemana()
	local hoyS = hoy()
	local out = {}
	for _, p in ipairs(semana().l) do
		local c, x, y, t = type(p) == "table" and tonumber(p[1]), tonumber(p[2]), tonumber(p[3]), tonumber(p[4])
		if c and x and y and t and dia(t) ~= hoyS then
			local g
			for _, o in ipairs(out) do
				if o.c == c and (o.x - x) ^ 2 + (o.y - y) ^ 2 <= Ra.JUNTAS ^ 2 then g = o break end
			end
			if g then
				g.x, g.y, g.n, g.t = (g.x * g.n + x) / (g.n + 1), (g.y * g.n + y) / (g.n + 1), g.n + 1, max(g.t, t)
			else
				out[#out + 1] = { c = c, x = x, y = y, n = 1, t = t }
			end
		end
	end
	return out
end

-- Cuántas caídas de la semana (con la de hoy) hay donde está (c, x, y)
local function vecesAqui(c, x, y)
	for _, l in ipairs(Ra.LugaresDeCaida()) do
		if l.c == c and (l.x - x) ^ 2 + (l.y - y) ^ 2 <= Ra.JUNTAS ^ 2 then return l.n end
	end
	return 1
end

local function colorPeligro()
	local K = N.Kit
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "danger")
		if ok and type(r) == "number" then return r, g, b end
	end
	return 0.94, 0.54, 0.29
end

function Ra.PublicarSemana()
	N.Intentar("mundo.rodear", Ra.Rodear) -- 1.9.1 (3)
	local Pn = N.Pines
	if not (Pn and Pn.Capa) then return end
	if not caidasPrendido() then
		if Pn.Limpiar then Pn.Limpiar(Ra.CAPA_SEMANA) Pn.Limpiar(Ra.CAPA_REPETIDAS) end
		return
	end
	local cr, cg, cb = colorPeligro()
	local pines = {}
	for _, o in ipairs(Ra.CaidasAntes()) do
		local texto = o.n > 1 and string.format(L["Caíste aquí %d veces esta semana (la última, el %s)."], o.n, fechaCorta(o.t))
			or string.format(L["Caíste aquí el %s."], fechaCorta(o.t))
		pines[#pines + 1] = { c = o.c, wx = o.x, wy = o.y, icon = "map:kill", medal = false, size = 9,
			color = { cr, cg, cb, o.n > 1 and 0.4 or 0.28 }, priority = -2, tooltip = texto }
	end
	if #pines > 0 then
		Pn.Capa(Ra.CAPA_SEMANA, pines, { mundo = true, minimapa = false, tipoMinimo = 3 })
	elseif Pn.Limpiar then
		Pn.Limpiar(Ra.CAPA_SEMANA)
	end
	-- los lugares de siempre (2 o más), para el minimapa
	local rep = {}
	for _, l in ipairs(Ra.LugaresDeCaida()) do
		if l.n >= Ra.MIN_LUGAR then
			rep[#rep + 1] = { c = l.c, wx = l.x, wy = l.y, icon = "map:kill", medal = false, size = 10,
				color = { cr, cg, cb, 0.55 }, priority = -2,
				tooltip = string.format(L["Aquí caíste %d veces esta semana."], l.n) }
		end
	end
	if #rep > 0 then
		Pn.Capa(Ra.CAPA_REPETIDAS, rep, { mundo = false, minimapa = true, tipoMinimo = 3 })
	elseif Pn.Limpiar then
		Pn.Limpiar(Ra.CAPA_REPETIDAS)
	end
end

function Ra.PublicarCaidas()
	local Pn = N.Pines
	if not (Pn and Pn.Capa) then return end
	Ra.PublicarSemana()
	if not caidasPrendido() then
		if Pn.Limpiar then Pn.Limpiar(CAPA_CAIDAS) end
		return
	end
	local lista = Ra.Caidas()
	local K = N.Kit
	local cr, cg, cb = 0.94, 0.54, 0.29
	if K and type(K.Color) == "function" then
		local ok, r, g, b = pcall(K.Color, "danger")
		if ok and type(r) == "number" then cr, cg, cb = r, g, b end
	end
	local pines = {}
	for i, p in ipairs(lista) do
		if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3]) then
			-- Tenues: la más reciente un poco más viva.
			local a = i == #lista and 0.8 or 0.5
			local texto = textoCaida(p)
			local veces = vecesAqui(p[1], p[2], p[3])
			if veces >= Ra.MIN_LUGAR then texto = texto .. "\n" .. string.format(L["Esta semana has caído aquí %d veces."], veces) end
			pines[#pines + 1] = { c = p[1], wx = p[2], wy = p[3], icon = "map:kill", medal = false, size = 11,
				color = { cr, cg, cb, a }, priority = -1, tooltip = texto }
		end
	end
	Pn.Capa(CAPA_CAIDAS, pines, { mundo = true, minimapa = false, tipoMinimo = 3 }) -- (3: Enum.UIMapType.Zone)
end

-- Al caer: tu lugar (nada en instancias, en grifo ni si el juego no lo da).
function Ra.AnotarCaida()
	if N.SiJuego(IsInInstance) then return false end
	if N.SiJuego(UnitOnTaxi, "player") then return false end
	local c, x, y = yo()
	if not c then return false end
	local s = semana() -- (1.9.1: antes de anotar la de hoy: la primera vez copia las de hoy, y esta entraba dos veces)
	local lista = Ra.Caidas()
	lista[#lista + 1] = { c, floor(x + 0.5), floor(y + 0.5), minutoDelDia() }
	while #lista > Ra.TOPE_CAIDAS do table.remove(lista, 1) end
	-- 1.8.2 (38): y en la semana, con el KPI (¿ya habías caído aquí?)
	local ya = false
	for _, l in ipairs(Ra.LugaresDeCaida()) do
		if l.c == c and (l.x - x) ^ 2 + (l.y - y) ^ 2 <= Ra.JUNTAS ^ 2 then ya = true break end
	end
	s.n, s.rep = (tonumber(s.n) or 0) + 1, (tonumber(s.rep) or 0) + (ya and 1 or 0)
	s.l[#s.l + 1] = { c, floor(x + 0.5), floor(y + 0.5), ahora() }
	Ra.PodarSemana()
	ultimaCaida = ahora()
	Ra.PublicarCaidas()
	N.Intentar("mundo.rodear", Ra.Rodear)
	return true
end

-- Qué te tumbó (de Combate), a la última caída anotada si fue hace poco y aún no lo tiene.
function Ra.CaidaQue(que)
	if type(que) ~= "string" or N.Secreto(que) or que == "" then return false end
	if not ultimaCaida or ahora() - ultimaCaida > Ra.QUE_ESPERA then return false end
	local lista = Ra.Caidas()
	local p = lista[#lista]
	if type(p) ~= "table" or p[5] then return false end
	que = N.Cortar and N.Cortar(que, Ra.QUE_LETRAS, true) or que
	local r = datos()
	if type(r.tumbo) ~= "table" then r.tumbo = {} end
	local tumbo = r.tumbo
	local n
	for i = 1, #tumbo do if tumbo[i] == que then n = i break end end
	if not n then
		-- Lleno de nombres que ya ninguna caída usa: se rehace con los que sí.
		if #tumbo >= Ra.TOPE_CAIDAS then
			local nuevo, de = {}, {}
			for _, q in ipairs(lista) do
				local v = type(q) == "table" and tonumber(q[5]) and tumbo[q[5]]
				if v then
					if not de[v] then nuevo[#nuevo + 1] = v de[v] = #nuevo end
					q[5] = de[v]
				else
					q[5] = nil
				end
			end
			r.tumbo, tumbo = nuevo, nuevo
		end
		n = #tumbo + 1
		tumbo[n] = que
	end
	p[5] = n
	Ra.PublicarCaidas()
	return true
end

do
	local API = type(rawget(_G, "AlfaMundo")) == "table" and AlfaMundo or nil
	if API then API.CaidaQue = function(que) return Ra.CaidaQue(que) end end
	if API then API.LugaresPeligro, API.CaidaDeJugador = Ra.LugaresPeligro, Ra.CaidaDeJugador end -- 1.9.4 (6)
	-- 1.9.7 (7): para el punto donde revivir (Alfa_Comodidades/ReviveAqui.lua)
	if API then API.CaidasSemana, API.Caminado = Ra.CaidasSemana, Ra.Caminado end
	if API then API.CaidasEnCamino = function() return Ra.CaidasEnCamino() end end -- 1.8.2 (38)
end

function Ra.Olvidar()
	local d = N.DatosPersonaje("mundo")
	d.rastro, d.antes = nil, nil
	revision = revision + 1
	ultimaCaida = nil
	Ra.PublicarCaidas()
end

N.Cada("mundo.rastro", CADA, function() Ra.Anotar() end)
N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial)
	Ra.AlEntrar(inicial == true)
	Ra.PublicarCaidas()
	if inicial == true then Ra.PodarSemana() end -- 1.8.2 (38)
end)
N.Evento("PLAYER_DEAD", function() Ra.AnotarCaida() end)

---------------------------------------------------------------------------
-- En el mapa de Alfa
---------------------------------------------------------------------------

-- Para no rehacer 700 texturas en cada cuadro al arrastrar el mapa: cada
-- punto se pasa una vez a unidades del lienzo (lienzoX/Y, se rehace solo con
-- puntos nuevos); se dibuja dentro de «capa», pegada a la esquina del lienzo,
-- con un margen de media vista alrededor. Al arrastrar sin cambiar el zoom
-- solo se mueve la capa; si te sales del margen, cambia el zoom o llegan
-- puntos, se vuelve a dibujar (y cada textura solo cambia lo que cambió).
local raiz, capa
local puntos = {}
local usados = 0
local dibujada = -1
local vista = {}
local lienzoX, lienzoY, lienzoRev = {}, {}, -1
-- 1.8.6: lo que se dibuja = los días de antes (del más viejo al más nuevo) y luego hoy; sd[i] = 0 hoy, 1 ayer, 2 antes
local sc, sx, sy, sd, hoy0, serieRev = {}, {}, {}, {}, 1, -1
local ALFA_ANTES = { 0.16, 0.1 } -- ayer y antes de ayer: más tenues que lo más viejo de hoy (ALFA_VIEJO)
Ra.ALFA_ANTES = ALFA_ANTES

-- Los días de antes que siguen vigentes -> lista (el más viejo primero, con su dia = 1 ayer, 2...)
function Ra.DiasAntes()
	local d = N.DatosPersonaje("mundo")
	local out = {}
	if type(d.antes) ~= "table" then return out end
	local lim = ahora() - Ra.EDAD_ANTES
	for k = #d.antes, 1, -1 do
		local a = d.antes[k]
		if type(a) == "table" and type(a.c) == "table" and type(a.x) == "table" and type(a.y) == "table"
			and (tonumber(a.t) or 0) >= lim then
			out[#out + 1] = a
		end
	end
	return out
end

local function serie(r)
	if serieRev == revision then return end
	serieRev = revision
	local n = 0
	local antes = Ra.DiasAntes()
	for k, a in ipairs(antes) do
		local dia = min(#antes - k + 1, #ALFA_ANTES)
		for i = 1, #a.c do
			n = n + 1
			sc[n], sx[n], sy[n], sd[n] = a.c[i], a.x[i], a.y[i], dia
		end
	end
	hoy0 = n + 1
	for i = 1, #r.c do
		n = n + 1
		sc[n], sx[n], sy[n], sd[n] = r.c[i], r.x[i], r.y[i], 0
	end
	for i = #sc, n + 1, -1 do sc[i], sx[i], sy[i], sd[i] = nil, nil, nil, nil end
end
function Ra.Serie() serie(datos()) return #sc, hoy0 end -- (para el banco) cuántos puntos y dónde empieza hoy
local hecho = {}   -- lo del último dibujo completo: k, vw, vh, ox, oy, color...

local function acento()
	local T = N.Kit
	if T and type(T.Acento) == "function" then
		local ok, r, g, b = pcall(T.Acento)
		if ok and type(r) == "number" then return r, g, b end
	end
	return 0.545, 0.878, 0.306
end

local function punto(i)
	local t = puntos[i]
	if t then return t end
	t = capa:CreateTexture(nil, "ARTWORK")
	puntos[i] = t
	return t
end

-- Cada punto en unidades del lienzo (sin zoom ni arrastre): un pcall por
-- punto, solo cuando cambian los puntos. -> true si se pudo
local function aLienzo(r)
	serie(r)
	if lienzoRev == revision then return true end
	local Tr, Lz = M.Trayecto, M.Lienzo
	local a = Lz and Lz.Ahora and Lz.Ahora()
	if not (Tr and Tr.AVista and a and a.ox and type(a.k) == "number" and a.k > 0) then return false end
	local ox, oy, k = a.ox, a.oy, a.k
	local bien = 0
	for i = 1, #sc do
		local ok, vx, vy = pcall(Tr.AVista, sc[i], sx[i], sy[i])
		if ok and type(vx) == "number" and type(vy) == "number" then
			bien = bien + 1
			lienzoX[i], lienzoY[i] = (vx - ox) / k, (vy - oy) / k
		else
			lienzoX[i], lienzoY[i] = false, false
		end
	end
	for i = #sc + 1, #lienzoX do lienzoX[i], lienzoY[i] = nil, nil end
	-- (sin proyección todavía, se vuelve a intentar en el siguiente dibujo)
	if bien > 0 or #sc == 0 then lienzoRev = revision end
	return true
end

-- Una textura: solo se toca lo que cambió.
local function pintar(t, huella, alfa, x, y, cr, cg, cb)
	if t.alfaHuella ~= huella then
		t.alfaHuella = huella
		if huella then
			t:SetTexture(UI .. "ic-huella")
			t:SetDrawLayer("OVERLAY")
			t:SetSize(13, 13) -- (la huella, como antes: 5 × 2,6)
		else
			t:SetTexture(NAV .. "pin-fill")
			t:SetDrawLayer("ARTWORK")
			t:SetSize(TAM, TAM)
		end
		t.alfaA = nil
	end
	if t.alfaA ~= alfa or t.alfaR ~= cr or t.alfaG ~= cg or t.alfaB ~= cb then
		t.alfaA, t.alfaR, t.alfaG, t.alfaB = alfa, cr, cg, cb
		t:SetVertexColor(cr, cg, cb, alfa)
	end
	if t.alfaX ~= x or t.alfaY ~= y then
		t.alfaX, t.alfaY = x, y
		t:ClearAllPoints()
		t:SetPoint("CENTER", capa, "TOPLEFT", x, -y)
	end
	if not t.alfaVisible then t.alfaVisible = true t:Show() end
end

local function esconder(t)
	if t.alfaVisible ~= false then t.alfaVisible = false t:Hide() end
end

-- La capa pegada a la esquina del lienzo (en un píxel entero, como Lz.Colocar).
local function moverCapa(ox, oy)
	if hecho.cx == ox and hecho.cy == oy then return end
	hecho.cx, hecho.cy = ox, oy
	capa:ClearAllPoints()
	capa:SetPoint("TOPLEFT", raiz, "TOPLEFT", ox, -oy)
	capa:SetSize(1, 1)
end

local function dibujar()
	if not raiz then return end
	dibujada = revision
	local n = 0
	local oculto = N.Oculto and N.Oculto()
	local a = M.Lienzo and M.Lienzo.Ahora and M.Lienzo.Ahora()
	local r = datos()
	if prendido() and not oculto and vista.vw and a and a.ox and aLienzo(r) then
		local total = #sc
		local nh = #r.c -- (los de hoy: de hoy0 a total)
		local vw, vh, k = vista.vw, vista.vh, a.k
		local mx, my = vw / 2, vh / 2 -- el margen: media vista alrededor
		local cr, cg, cb = acento()
		local px = M.Marcas and M.Marcas.AlPixel or function(v) return v end
		local ox, oy = px(a.ox), px(a.oy)
		moverCapa(ox, oy)
		hecho.k, hecho.vw, hecho.vh, hecho.ox, hecho.oy, hecho.r, hecho.g, hecho.b = k, vw, vh, a.ox, a.oy, cr, cg, cb
		local lx, ly
		local function uno(i)
			local cx, cy = lienzoX[i], lienzoY[i]
			if not cx then return end
			local x, y = cx * k, cy * k -- desde la esquina del lienzo
			local vx, vy = x + a.ox, y + a.oy
			if vx < -mx or vy < -my or vx > vw + mx or vy > vh + my then return end
			if i ~= hoy0 and lx and (vx - lx) ^ 2 + (vy - ly) ^ 2 < SEPARA * SEPARA then return end
			lx, ly = vx, vy
			n = n + 1
			local dia = sd[i]
			if dia ~= 0 then
				-- (1.8.6: un día de antes: sin huella, más tenue cuanto más viejo)
				pintar(punto(n), false, ALFA_ANTES[dia] or 0.1, px(x), px(y), cr, cg, cb)
				return
			end
			local j = i - hoy0 + 1 -- el n.º dentro de hoy
			local edad = nh > 1 and (j - 1) / (nh - 1) or 1 -- 0 el primero, 1 el último
			if j == 1 then
				pintar(punto(n), true, 0.95, px(x), px(y), cr, cg, cb)
			else
				pintar(punto(n), false, floor((ALFA_VIEJO + (ALFA_NUEVO - ALFA_VIEJO) * edad) * 50 + 0.5) / 50, px(x), px(y), cr, cg, cb)
			end
		end
		-- Del más nuevo al más viejo: si hay que cortar, se queda lo reciente;
		-- donde empezaste el día (la huella, el punto 1) sale siempre.
		for i = total, hoy0 + 1, -1 do
			if n >= MAX_DIBUJO - 1 then break end
			uno(i)
		end
		-- 1.8.6: después, los días de antes (del más nuevo al más viejo), con lo que sobre del tope
		lx = nil
		for i = hoy0 - 1, 1, -1 do
			if n >= MAX_DIBUJO - 1 then break end
			uno(i)
		end
		if nh >= 1 then uno(hoy0) end
	end
	for i = n + 1, usados do esconder(puntos[i]) end
	usados = n
end

-- 1.5.1 (basura): el color de lo dibujado, sin armar una tabla y un texto en cada movimiento.
local function mismoColor()
	local r, g, b = acento()
	return r == hecho.r and g == hecho.g and b == hecho.b
end

-- Tras mover la vista: si solo se arrastró (mismo zoom, mismo tamaño, sin
-- puntos nuevos) y no se salió del margen, basta con mover la capa.
local function alMover()
	if not raiz then return end
	local a = M.Lienzo and M.Lienzo.Ahora and M.Lienzo.Ahora()
	if dibujada == revision and lienzoRev == revision and a and a.ox and hecho.k == a.k
		and hecho.vw == vista.vw and hecho.vh == vista.vh and prendido() and not (N.Oculto and N.Oculto())
		and mismoColor()
		and math.abs(a.ox - hecho.ox) < vista.vw / 2 and math.abs(a.oy - hecho.oy) < vista.vh / 2 then
		local px = M.Marcas and M.Marcas.AlPixel or function(v) return v end
		moverCapa(px(a.ox), px(a.oy))
		return
	end
	dibujar()
end

function Ra.Crear(padre)
	if raiz then return raiz end
	raiz = CreateFrame("Frame", nil, padre)
	raiz:SetAllPoints(padre)
	raiz:EnableMouse(false)
	capa = CreateFrame("Frame", nil, raiz)
	capa:SetPoint("TOPLEFT", raiz, "TOPLEFT", 0, 0)
	capa:SetSize(1, 1)
	capa:EnableMouse(false)
	-- Sobre el arte, junto a la ruta (Trayecto: NIVELES + 4) y debajo de los pines.
	raiz:SetFrameLevel(padre:GetFrameLevel() + (M.Lienzo and M.Lienzo.NIVELES or 30) + 3)
	capa:SetFrameLevel(raiz:GetFrameLevel())
	return raiz
end

function Ra.Colocar(cu, cv, k, vw, vh, z)
	vista.vw, vista.vh, vista.z = vw, vh, z
	alMover()
end

-- Con el mapa quieto: solo si llegaron puntos nuevos.
function Ra.Latido()
	if raiz and vista.vw and dibujada ~= revision then dibujar() end
end

function Ra.Dibujados() return usados end

N.Escuchar("SETTING_CHANGED", function(path)
	if path == "mundo.rastro" or path == "" then
		revision = revision + 1
		Ra.Latido()
	end
	if path == "mundo.caidas" or path == "" or path == "mundo" then Ra.PublicarCaidas() end
end)
