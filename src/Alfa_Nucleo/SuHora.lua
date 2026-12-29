-- Alfa - Núcleo: «Su hora», lo que mejor te funciona (1.8.2, mejora 7). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 18/12: 18 577 de experiencia por hora con una sola misión; el 13/12, 3 295. Alfa guardaba el total del
-- día (Inicio/Sesion.lua) y el ritmo de los últimos 15 min (N.Experiencia), pero no QUÉ hacías para lograrlo.
-- Esta es la ÚNICA cuenta de experiencia y oro por actividad y por zona (regla de la 1.8.1: nada repetido). La
-- leen «Para ti» (Alfa_Rutas/ParaTi.lua) y, en la 1.8.3, el oro, Planes y Lya: nadie lleva la suya.
--
-- Qué escucha (no lee el juego dos veces: lo ganado ya lo cuentan N.Experiencia y N.Oro):
--   * ALFA_XP(d)            la experiencia ganada (Experiencia.lua: UnitXP, con las subidas de nivel dentro);
--   * ALFA_ORO(d, origen)   el dinero; cuenta solo lo «ganado» de N.Oro.Que (el correo y la subasta ya eran tuyos;
--                           lo gastado no resta). Lo que vendes al comerciante va a lo último que hiciste que no sea
--                           viaje (vender lo cazado es parte de cazar), si fue hace menos de Sh.TRAS segundos;
--   * las señas de lo que haces: misiones (tomar, entregar, un objetivo que avanza: N.AlDiario), caza (una pelea),
--     oficio (subir una habilidad, la ventana de un oficio abierta, pescar o recoger de un objeto del mundo).
--
-- Cómo reparte el tiempo: cada Sh.CADA segundos (un «rato») mira qué haces:
--   mazmorra   dentro de una mazmorra o banda (todo lo de adentro: las mezclas, como una misión dentro de una
--              mazmorra, cuentan como mazmorra);
--   viaje      en vuelo (grifo, murciélago) o caminando sin otra seña en los últimos Sh.SENAL segundos;
--   misiones > caza > oficio   la seña más fuerte de los últimos Sh.SENAL segundos (matar para una misión es
--              misión: la pelea da «caza» y el objetivo que avanza, «misiones»; desollar lo que cazaste es caza);
--   (nada)     QUIETO: Sh.QUIETO segundos sin moverte, sin pelear, sin ganar y sin seña; ausente (/afk), en la
--              subasta o en un campo de batalla. Ese tiempo no cuenta en ninguna.
-- Lo ganado en un rato va a la actividad de ese rato (sin actividad, a la última que hubo). Un rato más largo que
-- Sh.TOPE_RATO (una pantalla de carga, el juego minimizado) cuenta solo Sh.TOPE_RATO.
--
-- Lo guardado (por personaje, chico y con tope), N.DatosPersonaje("suhora"):
--   { v = 1, dias = { ["aaaammdd"] = { [actividad] = { s, x, c } } },     los últimos Sh.DIAS días
--            zonas = { [zona] = { t, [actividad] = { s, x, c } } } }      las Sh.ZONAS zonas más recientes
--   s = segundos, x = experiencia, c = cobre; zona = el uiMapID ("1436") o "i<id de instancia>" dentro.
--   1.9.9 (7): cada zona lleva además n = { ["aaaammdd"] = { s, x, nv } }: misiones y caza de ese día, sin lo del descanso, y el
--     nivel que tenías; los Sh.RINDE_GUARDA días más nuevos. Lo medido Sh.RINDE_NIVELES niveles atrás ya no cuenta.
--   1.9.4 (8): solo en los días, y solo lo que se vio desde la 1.9.4 (lo de antes se queda como está, sin repartir):
--     viaje: vu, pi, ci = de esos segundos, los de vuelo, los de camino y los de caminar por una ciudad o posada (donde
--            descansas); s - vu - pi - ci es lo de antes, sin separar.
--     todas: xm = la experiencia de la que se sabe si traía descanso; d = de esa, lo que puso el descanso.
--   1.9.8 (5): oro = { ["aaaammdd"] = { [clave] = { s, m, b } } }, el oro estimado con lo que recoges, aparte de lo de arriba y
--     solo desde la 1.9.8: s = segundos; m = monedas (cuerpos, misiones), sin lo que le vendes al comerciante; b = lo que vale
--     lo recogido, que dice Alfa_Comercio/OroHora.lua con cada mensaje del botín (aquí no se escucha otra vez). Lo que vendes
--     después ya entró al recogerlo: por eso la venta no va en m. Las claves son las actividades, con el oficio partido en
--     «juntar» (minar, hierbas) y «pescar»; «oficio» es lo demás (fabricar).
--
--   Sh.ACTIVIDADES = { "misiones", "mazmorra", "caza", "oficio", "viaje" }
--   Sh.Ritmo(actividad[, zona]) -> r | nil
--       r = { seg, xp, cobre, xpHora, oroHora (cobre por hora), medido }   de los últimos Sh.DIAS días (o de esa
--       zona); medido = true con Sh.MIN_MEDIDA segundos o más: antes es un dato, no un ritmo (no lo digas como tal).
--   Sh.Ritmos([zona]) -> { [actividad] = r }
--   Sh.Veces(a, b[, campo]) -> n | nil    cuántas veces más por hora haces en `a` que en `b` (campo "xp" de fábrica
--       | "oro"); nil si alguna no está medida o `b` es 0. «En mazmorras haces 4 veces más»: Sh.Veces("mazmorra", "misiones").
--   Sh.Mejor([campo[, sinViaje]]) -> actividad, r | nil    la de más por hora (solo medidas)
--   Sh.Zonas(actividad[, campo]) -> { { zona, r }, ... }     sus zonas medidas, la mejor primero
--   Sh.Rinde(mapa) -> { porHora, factor, otra = { mapa, porHora } } | nil   (1.9.9) lo que haces en esa zona con misiones y caza, sin lo que
--       puso el descanso, contra tu promedio de las zonas medidas. nil sin muestra: Sh.RINDE_MIN segundos en Sh.RINDE_DIAS días
--       distintos, ahí y en otra zona por lo menos. factor: de 1 - Sh.RINDE_TOPE a 1 + Sh.RINDE_TOPE (un mal rato no la veta)
--   Sh.Reciente() -> r | nil              (1.9.1) tus últimos Sh.RECIENTE segundos activos (en memoria: con un /reload
--       empieza otra vez); nil mientras no los juntas
--   Sh.Viaje() -> { seg, vuelo, camino, ciudad, sinSeparar } (segundos) | nil   (1.9.4) en qué se fue el viaje de tus Sh.DIAS días
--   Sh.Descanso() -> { xp, conDescanso, sinDescanso } | nil   (1.9.4) de la experiencia medida, la que puso el descanso
--   Sh.Hora() -> { seg, pelea, comer, camino, muerto, ciudad, otro, medido, falta } (segundos) | nil   (1.9.7) en qué se fue tu
--       tiempo de los últimos Sh.HORA_DIAS días de juego, fuera de mazmorras; medido desde Sh.HORA_MIN; falta: lo que falta para eso
--   Sh.Exceso(h) -> "muerto" | "comer" | "camino" | "ciudad" | nil, %   (1.9.7) lo que más se pasa de lo normal
--   Sh.Botin(cobre, tipo)                 (1.9.8) lo que vale algo que acabas de recoger (tipo de OroHora: "pesca" | ...)
--   Sh.OroEstimado([clave]) -> { seg, monedas, botin, porHora (cobre), medido, falta (s) } | nil   (1.9.8) monedas y botín por
--       hora, estimado; sin clave, todo junto con el viaje. medido desde Sh.ORO_MIN: antes no se dice
--   Sh.MejorOro() -> clave, r | nil       (1.9.8) la que más deja, si hay por lo menos dos medidas para comparar (el viaje no)
--   Sh.Ahora() -> actividad | nil         lo que haces ahora (nil: quieto o en pausa)
--   Sh.Senal(actividad[, parte])          una seña a mano (un módulo que sabe algo que aquí no se ve); parte: "juntar" | "pescar"
--   Sh.Tic()                              anota el rato (lo llama su reloj, «nucleo.suhora»; sirve al banco)
--   Sh.Olvidar()                          borra todo (el banco)
--   Mensaje ALFA_SU_HORA(actividad, zona) cada rato anotado.
-- No dice frases: cada quien arma la suya con estos números (Para ti, Lya), en su idioma.

local _, N = ...

local type, pairs, ipairs, pcall, rawget, tostring, tonumber, select = type, pairs, ipairs, pcall, rawget, tostring, tonumber, select
local floor, max, min, sort = math.floor, math.max, math.min, table.sort

local Sh = {}
N.SuHora = Sh

Sh.ACTIVIDADES = { "misiones", "mazmorra", "caza", "oficio", "viaje" }
local ES = {}
for _, a in ipairs(Sh.ACTIVIDADES) do ES[a] = true end
Sh.CADA = 15          -- segundos entre rato y rato
Sh.SENAL = 90         -- lo que dura una seña: los ratos que siguen son de esa actividad
Sh.QUIETO = 60        -- sin moverte ni hacer nada esto, el tiempo ya no cuenta
Sh.QUIETO_DENTRO = 180 -- dentro de una mazmorra, donde el juego no dice tu lugar: sin pelear ni ganar esto
Sh.MOVER = 3          -- yardas: menos que esto entre rato y rato es no moverte
Sh.TOPE_RATO = 60     -- un rato no cuenta más que esto (pantalla de carga, el juego en pausa)
Sh.TRAS = 1800        -- lo que vendes al comerciante va a lo que hiciste hasta hace esto
Sh.DIAS = 14          -- días guardados
Sh.ZONAS = 40         -- zonas guardadas
Sh.RECIENTE = 1200    -- 1.9.1 (28): los 20 min activos de Sh.Reciente
Sh.RECIENTE_VALE = 2700 -- y no más viejos que esto (te fuiste a comer: se empieza de nuevo)
Sh.MIN_MEDIDA = 600   -- segundos de una actividad para decir su ritmo
Sh.ORO_MIN = 1800     -- 1.9.8 (5): y para decir su oro con botín (una sola pieza buena mueve mucho la cifra)
Sh.ORO_CLAVES = { "misiones", "mazmorra", "caza", "juntar", "pescar", "oficio", "viaje" }
Sh.RINDE_MIN, Sh.RINDE_DIAS, Sh.RINDE_TOPE = 2700, 2, 0.25 -- 1.9.9 (7): 45 min activos, en dos días; ±25 %
Sh.RINDE_GUARDA, Sh.RINDE_NIVELES = 7, 2
local PRIORIDAD = { "misiones", "caza", "oficio" }

local function ahora() return GetTime and GetTime() or 0 end
local function reloj() return time and time() or 0 end
local function hoy()
	local ok, d = pcall(date, "%Y%m%d")
	return ok and type(d) == "string" and d or "0"
end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end

local senal = {}          -- actividad -> GetTime() de su última seña
local ultimoTic           -- GetTime() del último rato
local ultimoHecho         -- la última vez que te moviste, peleaste, ganaste o hubo una seña
local lugar = {}          -- { c, x, y } del último rato
local enPelea, enOficio = false, false
local inst = { dentro = false, pvp = false, id = nil } -- lo que dijo la última pantalla de carga
local pendiente = { x = 0, c = 0, venta = 0, d = 0, b = 0 } -- lo ganado desde el último rato (d: de la experiencia, lo del descanso; b: lo que vale el botín)
local recoge = { t = -1e9 }   -- 1.9.8 (5): lo último que sacaste del mundo { que = "juntar" | "pescar", t }
local recientes = {}      -- { { t, s, x, c } } los ratos activos de los últimos Sh.RECIENTE segundos
local ultimo = {}         -- { act, zona, t } el último rato con actividad; ultimo.noViaje: el último que no fue viaje

---------------------------------------------------------------------------
-- Lo guardado
---------------------------------------------------------------------------
local function db()
	local d = N.DatosPersonaje("suhora")
	if d.v ~= 1 then
		for k in pairs(d) do d[k] = nil end
		d.v = 1
	end
	if type(d.dias) ~= "table" then d.dias = {} end
	if type(d.zonas) ~= "table" then d.zonas = {} end
	return d
end

-- Solo los Sh.DIAS días más nuevos (las claves «aaaammdd» se ordenan como texto).
local function podarDias(dias)
	local k = {}
	for dia in pairs(dias) do k[#k + 1] = tostring(dia) end
	if #k <= Sh.DIAS then return end
	sort(k, function(a, b) return a > b end)
	for i = Sh.DIAS + 1, #k do dias[k[i]] = nil end
end

-- Solo las Sh.ZONAS zonas tocadas más recientemente (nunca la de `menos`, la que se acaba de tocar).
local function podarZonas(d, menos)
	local n = 0
	for _ in pairs(d.zonas) do n = n + 1 end
	while n > Sh.ZONAS do
		local vieja, t
		for z, x in pairs(d.zonas) do
			local tz = type(x) == "table" and tonumber(x.t) or -1
			if z ~= menos and (not t or tz < t) then vieja, t = z, tz end
		end
		if not vieja then return end
		d.zonas[vieja] = nil
		n = n - 1
	end
end

local PARTE_VIAJE = { vuelo = "vu", camino = "pi", ciudad = "ci" }
local function sumar(b, s, x, c)
	b.s = (tonumber(b.s) or 0) + (s or 0)
	b.x = (tonumber(b.x) or 0) + (x or 0)
	b.c = (tonumber(b.c) or 0) + (c or 0)
end

-- 1.9.9 (7): lo que rinde la zona. Solo misiones y caza: volar o cruzarla de paso no dice nada de ella.
local RINDE = { misiones = true, caza = true }
local rindeVer = 0 -- sube con cada cosa anotada (Sh.Rinde recuerda su cuenta)
local function anotarRinde(z, k, s, x)
	local nv = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if not nv or (s <= 0 and x <= 0) then return end
	if type(z.n) ~= "table" then z.n = {} end
	local dia = z.n[k]
	if type(dia) ~= "table" then
		dia = {}
		z.n[k] = dia
		local l = {}
		for d in pairs(z.n) do l[#l + 1] = tostring(d) end
		sort(l, function(a, b) return a > b end)
		for i = Sh.RINDE_GUARDA + 1, #l do z.n[l[i]] = nil end
	end
	dia.s, dia.x, dia.nv = (tonumber(dia.s) or 0) + s, (tonumber(dia.x) or 0) + x, nv
	rindeVer = rindeVer + 1
end

-- d: de esa experiencia, lo del descanso; parte: "vuelo" | "camino" | "ciudad" (solo el viaje)
local function anotar(act, zona, s, x, c, d, parte)
	local ds, k2 = d or 0, act == "viaje" and PARTE_VIAJE[parte] or nil
	if N.MedidaVersion then N.MedidaVersion.Actividad(act, s, x, c, ds, k2) end
	local d = db()
	local k = hoy()
	local dia = d.dias[k]
	if type(dia) ~= "table" then
		dia = {}
		d.dias[k] = dia
		podarDias(d.dias)
	end
	if type(dia[act]) ~= "table" then dia[act] = {} end
	local b = dia[act]
	sumar(b, s, x, c)
	if x > 0 then
		b.xm = (tonumber(b.xm) or 0) + x
		b.d = (tonumber(b.d) or 0) + min(x, ds)
	end
	if k2 and s > 0 then b[k2] = (tonumber(b[k2]) or 0) + s end
	if zona then
		local z = d.zonas[zona]
		if type(z) ~= "table" then
			z = {}
			d.zonas[zona] = z
		end
		z.t = reloj()
		if type(z[act]) ~= "table" then z[act] = {} end
		sumar(z[act], s, x, c)
		if RINDE[act] then anotarRinde(z, k, s, max(0, x - ds)) end
		podarZonas(d, zona)
	end
end

-- 1.9.8 (5): el oro con botín, en su tabla aparte.
local function anotarOro(clave, s, m, b)
	if s <= 0 and m <= 0 and b <= 0 then return end
	local d = db()
	if type(d.oro) ~= "table" then d.oro = {} end
	local k = hoy()
	if type(d.oro[k]) ~= "table" then
		d.oro[k] = {}
		podarDias(d.oro)
	end
	local dia = d.oro[k]
	if type(dia[clave]) ~= "table" then dia[clave] = {} end
	local x = dia[clave]
	x.s = (tonumber(x.s) or 0) + s
	x.m = (tonumber(x.m) or 0) + m
	x.b = (tonumber(x.b) or 0) + b
end

---------------------------------------------------------------------------
-- Qué haces
---------------------------------------------------------------------------
function Sh.Senal(act, parte)
	if not ES[act] then return end
	local t = ahora()
	senal[act] = t
	if act == "oficio" and (parte == "juntar" or parte == "pescar") then recoge.que, recoge.t = parte, t end
	ultimoHecho = t
end

-- Dentro de una instancia solo se cambia con una pantalla de carga: se lee ahí (y en cada rato, si se deja leer).
local function leerInstancia()
	local f = juego("IsInInstance")
	if not f then return end
	local ok, dentro, tipo = pcall(f)
	if not ok or N.Secreto(dentro) or N.Secreto(tipo) then return end
	inst.dentro = dentro and (tipo == "party" or tipo == "raid") or false
	inst.pvp = dentro and (tipo == "pvp" or tipo == "arena") or false
	inst.id = nil
	if inst.dentro then
		local g = juego("GetInstanceInfo")
		if g then
			local ok2, id = pcall(function() return (select(8, g())) end)
			inst.id = ok2 and N.LeerNumero(id) or nil
		end
	end
end

local function zonaAhora()
	if inst.dentro then return inst.id and ("i" .. floor(inst.id)) or nil end
	local m = N.MiPosicion and N.LeerNumero((N.MiPosicion())) or nil
	return m and tostring(floor(m)) or nil
end

-- -> true si te moviste desde el rato anterior (la primera lectura tras una pantalla de carga no es moverse)
local function moverse(t)
	local c, x, y
	if N.MiPosicionMundo then c, x, y = N.MiPosicionMundo() end
	c, x, y = N.LeerNumero(c), N.LeerNumero(x), N.LeerNumero(y)
	if not (x and y) then return false end
	local movido = false
	if lugar.x and lugar.c == c then
		local dx, dy = x - lugar.x, y - lugar.y
		movido = dx * dx + dy * dy >= Sh.MOVER * Sh.MOVER
	elseif lugar.x then
		movido = true
	end
	if movido then ultimoHecho = t end
	lugar.c, lugar.x, lugar.y = c, x, y
	return movido
end

local function pausa()
	local X = N.Experiencia
	if type(X) ~= "table" or type(X.Pausado) ~= "function" then return false end
	local p, motivo = X.Pausado()
	return p and motivo ~= "vuelo" -- (el vuelo es viaje: sí cuenta)
end

-- -> actividad | nil (quieto o en pausa). Una pausa corta (leer una misión, esperar a que salga un enemigo: menos
-- de Sh.QUIETO) es de lo que hacías; caminar sin otra seña, viaje.
local function actividad(t, movido)
	if inst.pvp then return nil end
	if inst.dentro then
		if pausa() then return nil end
		local tope = lugar.x and Sh.QUIETO or Sh.QUIETO_DENTRO
		if not enPelea and t - (ultimoHecho or -1e9) > tope then return nil end
		return "mazmorra"
	end
	if N.SiJuego(juego("UnitOnTaxi"), "player") then return "viaje" end
	if pausa() then return nil end
	for _, a in ipairs(PRIORIDAD) do
		if t - (senal[a] or -1e9) <= Sh.SENAL then return a end
	end
	if enPelea then return "caza" end
	if t - (ultimoHecho or -1e9) > Sh.QUIETO then return nil end
	if movido then return "viaje" end
	return ultimo.act
end

function Sh.Ahora() return actividad(ahora()) end

-- 1.9.8 (5): de qué es el oro de este rato. Quien pelea junto a la veta y luego la mina, está minando: entre cazar y juntar
-- manda lo último que hiciste.
local function claveOro(act, t)
	local fresca = recoge.que and t - recoge.t <= Sh.SENAL
	if act == "oficio" then
		if fresca then return recoge.que end
		return t - (senal.oficio or -1e9) > Sh.SENAL and ultimo.clave or "oficio"
	end
	if act == "caza" and fresca and not enPelea and recoge.t > (senal.caza or -1e9) then return recoge.que end
	return act
end

-- 1.9.4 (8): de qué fue este rato de viaje. Descansar (IsResting) es estar en una ciudad o en una posada.
local function parteViaje()
	if N.SiJuego(juego("UnitOnTaxi"), "player") then return "vuelo" end
	if N.SiJuego(juego("IsResting")) then return "ciudad" end
	return "camino"
end

---------------------------------------------------------------------------
-- 1.9.7 (9): dónde se va tu hora
---------------------------------------------------------------------------
-- El mismo rato, repartido de otro modo: no por lo que haces (misiones, caza…) sino por cómo se te va. Pelear se cuenta al
-- segundo (entrar y salir de pelea); lo demás es lo que se ve al cerrar cada rato de Sh.CADA s, así que es un estimado.
-- Se guarda aparte de los días (d.horas): quien recorre d.dias espera solo actividades.
Sh.HORA_DIAS, Sh.HORA_MIN = 7, 3600
Sh.PARTES = { "pelea", "comer", "camino", "muerto", "ciudad", "otro" }
Sh.HORA_QUIETO = 300 -- s muerto sin moverte: te fuiste, ya no cuenta
-- Desde cuánto (en %) vale la pena decirlo.
Sh.NORMAL = { muerto = 10, comer = 20, camino = 40, ciudad = 25 }
local peleaDesde, peleaSeg = nil, 0

local function comiendo(movido)
	if movido then return false end
	-- La comida (433) y la bebida (430) ponen un beneficio con su nombre; si el juego no lo da, se ve que la vida sube quieto.
	local U, E = rawget(_G, "C_UnitAuras"), rawget(_G, "C_Spell")
	if type(U) == "table" and type(E) == "table" and U.GetAuraDataBySpellName and E.GetSpellName then
		for _, id in ipairs({ 433, 430 }) do
			local nombre = N.Leer(E.GetSpellName(id))
			if type(nombre) == "string" and N.SiJuego(U.GetAuraDataBySpellName, "player", nombre, "HELPFUL") then return true end
		end
	end
	local v, m = juego("UnitHealth"), juego("UnitHealthMax")
	v, m = v and N.LeerNumero(v("player")), m and N.LeerNumero(m("player"))
	return v ~= nil and m ~= nil and m > 0 and v < m * 0.95
end

local function repartir(t, dt, movido)
	local pe = peleaSeg
	if peleaDesde then pe = pe + t - peleaDesde peleaDesde = t end
	peleaSeg = 0
	if dt <= 0 or inst.dentro or inst.pvp then return end
	if N.SiJuego(juego("UnitIsAFK"), "player") then return end
	local quieto = t - (ultimoHecho or -1e9)
	pe = min(dt, floor(pe + 0.5))
	local que
	if N.SiJuego(juego("UnitIsDeadOrGhost"), "player") then que = quieto <= Sh.HORA_QUIETO and "muerto" or nil
	elseif N.SiJuego(juego("UnitOnTaxi"), "player") then que = "camino"
	elseif movido then que = N.SiJuego(juego("IsResting")) and "ciudad" or "camino"
	elseif not enPelea and comiendo(movido) then que = "comer"
	elseif quieto <= Sh.QUIETO then que = N.SiJuego(juego("IsResting")) and "ciudad" or "otro" end
	if pe == 0 and not que then return end
	local d = db()
	if type(d.horas) ~= "table" then d.horas = {} end
	local k = hoy()
	if type(d.horas[k]) ~= "table" then
		d.horas[k] = {}
		local l = {}
		for dia in pairs(d.horas) do l[#l + 1] = tostring(dia) end
		sort(l, function(a, b) return a > b end)
		for i = Sh.HORA_DIAS + 1, #l do d.horas[l[i]] = nil end
	end
	local h = d.horas[k]
	if pe > 0 then h.pelea = (tonumber(h.pelea) or 0) + pe end
	if que and dt > pe then h[que] = (tonumber(h[que]) or 0) + dt - pe end
end

function Sh.Hora()
	local r = { seg = 0 }
	for _, p in ipairs(Sh.PARTES) do r[p] = 0 end
	local horas = db().horas
	for _, h in pairs(type(horas) == "table" and horas or {}) do
		for _, p in ipairs(Sh.PARTES) do
			local s = type(h) == "table" and tonumber(h[p]) or 0
			r[p], r.seg = r[p] + s, r.seg + s
		end
	end
	if r.seg <= 0 then return nil end
	r.medido = r.seg >= Sh.HORA_MIN
	r.falta = max(0, Sh.HORA_MIN - r.seg)
	return r
end

function Sh.Exceso(h)
	if type(h) ~= "table" or not h.medido then return nil end
	local que, veces, pct
	for _, p in ipairs(Sh.PARTES) do
		local n = Sh.NORMAL[p]
		local x = h[p] / h.seg * 100
		if n and x >= n and (not veces or x / n > veces) then que, veces, pct = p, x / n, x end
	end
	return que, pct and floor(pct + 0.5)
end

---------------------------------------------------------------------------
-- El rato
---------------------------------------------------------------------------
-- 1.9.9: la suma de los ratos recientes se lleva al día (antes se volvía a sumar todo en cada rato, dos veces)
local sumaR = { s = 0, x = 0, c = 0 }
local function podarRecientes(t, sobra)
	while recientes[1] and (t - recientes[1].t > Sh.RECIENTE_VALE or sobra and sumaR.s - recientes[1].s >= Sh.RECIENTE) do
		local r = table.remove(recientes, 1)
		sumar(sumaR, -r.s, -r.x, -r.c)
	end
end

function Sh.Tic()
	local t = ahora()
	leerInstancia()
	local movido = moverse(t)
	if enOficio then Sh.Senal("oficio") end
	if enPelea then
		ultimoHecho = t
		if not inst.dentro then senal.caza = t end
	end
	local antes = ultimoTic
	ultimoTic = t
	if not antes or t <= antes then return nil end
	local dt = floor(min(t - antes, Sh.TOPE_RATO) + 0.5)
	repartir(t, dt, movido) -- (1.9.7, 9)
	local act = actividad(t, movido)
	local zona = zonaAhora()
	local x, c, venta, desc = pendiente.x, pendiente.c, pendiente.venta, pendiente.d
	pendiente.x, pendiente.c, pendiente.venta, pendiente.d = 0, 0, 0, 0
	local botin, clave = pendiente.b, act and claveOro(act, t)
	pendiente.b = 0
	if act and dt > 0 then
		anotar(act, zona, dt, 0, 0, 0, act == "viaje" and parteViaje() or nil)
		anotarOro(clave, dt, 0, 0)
	end
	if act or x > 0 or c + venta > 0 then
		recientes[#recientes + 1] = { t = t, s = act and dt or 0, x = x, c = c + venta }
		sumar(sumaR, recientes[#recientes].s, x, c + venta)
		podarRecientes(t, true)
	end
	-- lo ganado: con lo de este rato; sin actividad (quieto en el pueblo), con lo último que hubo
	local reciente = ultimo.act and t - (ultimo.t or -1e9) <= Sh.TRAS
	local para, paraZona = act, zona
	if not para and reciente then para, paraZona = ultimo.act, ultimo.zona end
	if para and (x > 0 or c > 0) then anotar(para, paraZona, 0, x, c, desc) end
	if para then anotarOro(clave or ultimo.clave or para, 0, c, botin) end -- (la venta no: ya contó al recogerlo)
	if venta > 0 then
		local v = ultimo.noViaje
		if v and t - (v.t or -1e9) <= Sh.TRAS then anotar(v.act, v.zona, 0, 0, venta)
		elseif para then anotar(para, paraZona, 0, 0, venta) end
	end
	if act then
		ultimo.act, ultimo.zona, ultimo.t, ultimo.clave = act, zona, t, clave
		if act ~= "viaje" then
			ultimo.noViaje = ultimo.noViaje or {}
			ultimo.noViaje.act, ultimo.noViaje.zona, ultimo.noViaje.t = act, zona, t
		end
		if N.Emitir then N.Emitir("ALFA_SU_HORA", act, zona) end
	end
	return act
end

---------------------------------------------------------------------------
-- Lo que leen los demás
---------------------------------------------------------------------------
local function ritmoDe(b)
	if type(b) ~= "table" then return nil end
	local s = tonumber(b.s) or 0
	if s <= 0 then return nil end
	local r = { seg = s, xp = tonumber(b.x) or 0, cobre = tonumber(b.c) or 0 }
	r.xpHora = r.xp / s * 3600
	r.oroHora = r.cobre / s * 3600
	r.medido = s >= Sh.MIN_MEDIDA
	return r
end

function Sh.Ritmo(act, zona)
	if not ES[act] then return nil end
	local d = db()
	if zona ~= nil then
		local z = d.zonas[tostring(zona)]
		return ritmoDe(type(z) == "table" and z[act] or nil)
	end
	local suma = { s = 0, x = 0, c = 0 }
	for _, dia in pairs(d.dias) do
		local b = type(dia) == "table" and dia[act] or nil
		if type(b) == "table" then sumar(suma, tonumber(b.s), tonumber(b.x), tonumber(b.c)) end
	end
	return ritmoDe(suma)
end

function Sh.Ritmos(zona)
	local out = {}
	for _, a in ipairs(Sh.ACTIVIDADES) do out[a] = Sh.Ritmo(a, zona) end
	return out
end

local function campoDe(campo) return campo == "oro" and "oroHora" or "xpHora" end

function Sh.Veces(a, b, campo)
	local ra, rb = Sh.Ritmo(a), Sh.Ritmo(b)
	if not (ra and rb and ra.medido and rb.medido) then return nil end
	local k = campoDe(campo)
	if (rb[k] or 0) <= 0 then return nil end
	return ra[k] / rb[k]
end

-- 1.8.3 (46): tu ritmo de todo junto (las cinco actividades de los últimos Sh.DIAS días, el viaje también: es lo que de
-- verdad ganas por hora de juego). Lo lee Planes para «≈ 2 h a tu ritmo»; nadie suma por su cuenta.
--   Sh.RitmoTotal() -> r | nil      r = { seg, xp, cobre, xpHora, oroHora, medido }
function Sh.RitmoTotal()
	local suma = { s = 0, x = 0, c = 0 }
	for _, a in ipairs(Sh.ACTIVIDADES) do
		local r = Sh.Ritmo(a)
		if r then sumar(suma, r.seg, r.xp, r.cobre) end
	end
	return ritmoDe(suma)
end

-- 1.9.8 (5)
function Sh.Botin(cobre, tipo)
	cobre = tonumber(cobre)
	if tipo == "pesca" and ahora() - recoge.t < 5 then recoge.que = "pescar" end -- (el corcho también es un objeto del mundo)
	if not cobre or cobre <= 0 then return end
	pendiente.b = pendiente.b + cobre
	ultimoHecho = ahora()
end

function Sh.OroEstimado(clave)
	local r = { seg = 0, monedas = 0, botin = 0 }
	for _, dia in pairs(type(db().oro) == "table" and db().oro or {}) do
		for _, k in ipairs(Sh.ORO_CLAVES) do
			local x = (clave == nil or k == clave) and type(dia) == "table" and dia[k]
			if type(x) == "table" then
				r.seg = r.seg + (tonumber(x.s) or 0)
				r.monedas = r.monedas + (tonumber(x.m) or 0)
				r.botin = r.botin + (tonumber(x.b) or 0)
			end
		end
	end
	if r.seg <= 0 then return nil end
	r.porHora = (r.monedas + r.botin) / r.seg * 3600
	r.medido = r.seg >= Sh.ORO_MIN
	r.falta = max(0, Sh.ORO_MIN - r.seg)
	return r
end

function Sh.MejorOro()
	local mejor, r, n = nil, nil, 0
	for _, k in ipairs(Sh.ORO_CLAVES) do
		local x = k ~= "viaje" and Sh.OroEstimado(k)
		if x and x.medido then
			n = n + 1
			if x.porHora > 0 and (not r or x.porHora > r.porHora) then mejor, r = k, x end
		end
	end
	if n < 2 then return nil end
	return mejor, r
end

-- 1.9.4 (8): en qué se fue el viaje y cuánta experiencia puso el descanso (de los días guardados).
function Sh.Viaje()
	local r = { seg = 0, vuelo = 0, camino = 0, ciudad = 0 }
	for _, dia in pairs(db().dias) do
		local b = type(dia) == "table" and dia.viaje
		if type(b) == "table" then
			r.seg = r.seg + (tonumber(b.s) or 0)
			for nombre, k in pairs(PARTE_VIAJE) do r[nombre] = r[nombre] + (tonumber(b[k]) or 0) end
		end
	end
	if r.seg <= 0 then return nil end
	r.sinSeparar = max(0, r.seg - r.vuelo - r.camino - r.ciudad)
	return r
end

function Sh.Descanso()
	local xp, d = 0, 0
	for _, dia in pairs(db().dias) do
		for _, a in ipairs(Sh.ACTIVIDADES) do
			local b = type(dia) == "table" and dia[a]
			if type(b) == "table" then xp, d = xp + (tonumber(b.xm) or 0), d + (tonumber(b.d) or 0) end
		end
	end
	if xp <= 0 then return nil end
	d = min(xp, d)
	return { xp = xp, conDescanso = d, sinDescanso = xp - d }
end

-- 1.9.1 (28): cómo te va ahora mismo.
function Sh.Reciente()
	podarRecientes(ahora())
	if sumaR.s < Sh.RECIENTE then return nil end
	return ritmoDe(sumaR)
end

function Sh.Mejor(campo, sinViaje)
	local k = campoDe(campo)
	local mejor, r
	for _, a in ipairs(Sh.ACTIVIDADES) do
		if not (sinViaje and a == "viaje") then
			local x = Sh.Ritmo(a)
			if x and x.medido and x[k] > 0 and (not r or x[k] > r[k]) then mejor, r = a, x end
		end
	end
	return mejor, r
end

function Sh.Zonas(act, campo)
	if not ES[act] then return {} end
	local k = campoDe(campo)
	local out = {}
	for z, x in pairs(db().zonas) do
		local r = type(x) == "table" and ritmoDe(x[act]) or nil
		if r and r.medido then out[#out + 1] = { zona = z, r = r } end
	end
	sort(out, function(a, b)
		if a.r[k] ~= b.r[k] then return a.r[k] > b.r[k] end
		return tostring(a.zona) < tostring(b.zona)
	end)
	return out
end

-- 1.9.9 (7): lo que rinde cada zona, contra tu promedio (la firma, arriba).
local rinde = {}
local function rindeZonas(nivel)
	if rinde.ver == rindeVer and rinde.nivel == nivel then return rinde end
	local de, n, s, x = {}, 0, 0, 0
	for zona, z in pairs(db().zonas) do
		local seg, xp, dias = 0, 0, 0
		for _, dia in pairs(type(z) == "table" and type(z.n) == "table" and z.n or {}) do
			local nv = type(dia) == "table" and tonumber(dia.nv)
			if nv and nivel - nv < Sh.RINDE_NIVELES then
				seg, xp = seg + (tonumber(dia.s) or 0), xp + (tonumber(dia.x) or 0)
				if (tonumber(dia.s) or 0) > 0 then dias = dias + 1 end
			end
		end
		if seg >= Sh.RINDE_MIN and dias >= Sh.RINDE_DIAS then
			de[tostring(zona)], n, s, x = xp / seg * 3600, n + 1, s + seg, x + xp
		end
	end
	rinde = { ver = rindeVer, nivel = nivel, de = de, n = n, prom = s > 0 and x / s * 3600 or 0 }
	return rinde
end

function Sh.Rinde(mapa)
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	if not (mapa and nivel) then return nil end
	local t, k = rindeZonas(nivel), tostring(mapa)
	local r = t.de[k]
	if not r or t.n < 2 or t.prom <= 0 then return nil end
	-- (para decirlo: contra la que más se le aleja)
	local otra, lejos
	for z, v in pairs(t.de) do
		local d = z ~= k and (v > r and v - r or r - v)
		if d and (not lejos or d > lejos or d == lejos and z < otra) then otra, lejos = z, d end
	end
	return { porHora = r, factor = max(1 - Sh.RINDE_TOPE, min(1 + Sh.RINDE_TOPE, r / t.prom)), otra = { mapa = tonumber(otra), porHora = t.de[otra] } }
end

-- 1.8.3 (26): el último día anterior a hoy en que jugaste lo bastante para medirse (la frase de Lya al entrar).
--   Sh.UltimoDia() -> { dia = "aaaammdd", ayer = bool, seg, xp, cobre, xpHora, mejor = bool } | nil
--   `mejor`: su ritmo de experiencia superó al de todos los demás días medidos que se guardan.
local function totalDia(dia)
	local t = { s = 0, x = 0, c = 0 }
	if type(dia) == "table" then
		for _, a in ipairs(Sh.ACTIVIDADES) do
			local b = dia[a]
			if type(b) == "table" then sumar(t, tonumber(b.s), tonumber(b.x), tonumber(b.c)) end
		end
	end
	return t
end

function Sh.UltimoDia()
	local d = db()
	local k = hoy()
	local claves = {}
	for dia, v in pairs(d.dias) do
		dia = tostring(dia)
		if dia < k and type(v) == "table" then claves[#claves + 1] = dia end
	end
	sort(claves, function(a, b) return a > b end)
	local out
	local ritmos = {}
	for _, dia in ipairs(claves) do
		local t = totalDia(d.dias[dia])
		if t.s >= Sh.MIN_MEDIDA and t.x > 0 then
			local r = t.x / t.s * 3600
			if not out then
				out = { dia = dia, seg = t.s, xp = t.x, cobre = t.c, xpHora = r }
			else
				ritmos[#ritmos + 1] = r
			end
		end
	end
	if not out then return nil end
	out.mejor = #ritmos > 0
	for _, r in ipairs(ritmos) do
		if r >= out.xpHora then out.mejor = false end
	end
	local ok, ayer = pcall(date, "%Y%m%d", (time and time() or 0) - 86400)
	out.ayer = ok and ayer == out.dia
	return out
end

function Sh.Olvidar()
	local d = N.DatosPersonaje("suhora")
	for k in pairs(d) do d[k] = nil end
	for k in pairs(senal) do senal[k] = nil end
	for k in pairs(ultimo) do ultimo[k] = nil end
	for k in pairs(recientes) do recientes[k] = nil end
	sumaR.s, sumaR.x, sumaR.c = 0, 0, 0
	rindeVer = rindeVer + 1
	ultimoTic, ultimoHecho, enPelea, enOficio = nil, nil, false, false
	peleaDesde, peleaSeg = nil, 0
	lugar.c, lugar.x, lugar.y = nil, nil, nil
	pendiente.x, pendiente.c, pendiente.venta, pendiente.d, pendiente.b = 0, 0, 0, 0, 0
	recoge.que, recoge.t = nil, -1e9
	leerInstancia()
end

-- (para el banco)
Sh._ = { pendiente = pendiente, inst = inst, actividad = actividad }

---------------------------------------------------------------------------
-- Lo que escucha
---------------------------------------------------------------------------
N.Escuchar("ALFA_XP", function(d, bono)
	d = tonumber(d)
	if not d or d <= 0 then return end
	pendiente.x = pendiente.x + d
	pendiente.d = pendiente.d + (tonumber(bono) or 0)
	ultimoHecho = ahora()
end)
-- (el juego a veces baja tu descanso un momento después de darte la experiencia: Experiencia.lua lo dice aparte)
N.Escuchar("ALFA_XP_DESCANSO", function(extra)
	if pendiente.x > 0 then pendiente.d = min(pendiente.x, pendiente.d + (tonumber(extra) or 0)) end
end)
N.Escuchar("ALFA_ORO", function(d, origen)
	d = tonumber(d)
	local O = N.Oro
	if not d or not (O and O.Que) or O.Que(d, origen) ~= "ganado" then return end
	if origen == "comerciante" then pendiente.venta = pendiente.venta + d else pendiente.c = pendiente.c + d end
	ultimoHecho = ahora()
end)

local function deMision() Sh.Senal("misiones") end
N.Evento("QUEST_ACCEPTED", deMision)
N.Evento("QUEST_TURNED_IN", deMision)
-- (el registro avisa también al entrar: eso no es hacer misiones; desde la segunda lectura, sí)
local genVisto
if N.AlDiario then
	N.AlDiario("nucleo.suhora", function(gen)
		if genVisto then deMision() end
		genVisto = gen
	end)
end

N.Evento("PLAYER_REGEN_DISABLED", function()
	enPelea = true
	peleaDesde = peleaDesde or ahora()
	ultimoHecho = ahora()
	if not inst.dentro then senal.caza = ahora() end
end)
N.Evento("PLAYER_REGEN_ENABLED", function()
	enPelea = false
	if peleaDesde then peleaSeg, peleaDesde = peleaSeg + ahora() - peleaDesde, nil end
	ultimoHecho = ahora()
end)

local function deOficio() Sh.Senal("oficio") end
N.Evento("CHAT_MSG_SKILL", deOficio)
N.Evento("TRADE_SKILL_SHOW", function() enOficio = true deOficio() end)
N.Evento("TRADE_SKILL_CLOSE", function() enOficio = false end)
-- Pescar o recoger de un objeto del mundo (una planta, una veta): oficio. Del cuerpo de lo que cazaste, no.
-- (1.9.8, 10: también en LOOT_READY: con «Botín rápido», en LOOT_OPENED ya no hay de quién leerlo)
local function alBotin()
	local pesca = juego("IsFishingLoot")
	if pesca and N.SiJuego(pesca) then return Sh.Senal("oficio", "pescar") end
	local fuente = juego("GetLootSourceInfo")
	if not fuente then return end
	local ok, guid = pcall(fuente, 1)
	if ok and type(guid) == "string" and not N.Secreto(guid) and guid:find("^GameObject") then Sh.Senal("oficio", "juntar") end
end
N.Evento("LOOT_OPENED", alBotin)
N.Evento("LOOT_READY", alBotin)

N.Evento("PLAYER_ENTERING_WORLD", function()
	-- (una pantalla de carga corta el rato: lo de la carga no cuenta)
	leerInstancia()
	ultimoTic = ahora()
	peleaSeg, peleaDesde = 0, enPelea and ahora() or nil
	lugar.c, lugar.x, lugar.y = nil, nil, nil
	if N.Cada then N.Cada("nucleo.suhora", Sh.CADA, function() N.Intentar("nucleo.suhora", Sh.Tic) end) end
end)
N.Evento("PLAYER_LOGOUT", function() pcall(Sh.Tic) end)
