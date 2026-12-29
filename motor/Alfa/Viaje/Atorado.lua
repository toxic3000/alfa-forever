-- Alfa - Viaje: atorado, otro camino (1.8.0). toxic3000 / La Jauría. GPL-3.0.
--
-- El mapa a pie de Alfa no ve postes, cercas ni puertas de menos de 8 yd: el camino puede pasar por donde
-- tu personaje no cabe. Aquí la flecha aprende de eso, para ti y un rato:
--   * si caminas hacia la flecha ATORADO s sin avanzar por el camino, el tramo de adelante se cierra
--     (Se.Cerrar, CIERRE s) y la flecha busca otro camino desde donde estás;
--   * si mueres siguiéndola, se cierra donde caíste;
--   * «Por aquí no» (el menú de la flecha, src/Alfa_Rutas/Flecha.lua) cierra el tramo de adelante a mano.
-- Solo cuenta si de veras caminas: en pelea, escribiendo en el chat, en un grifo o un vehículo, quieto o mirando
-- a otro lado, no corre el reloj. Lo cerrado no es un muro (Senderos.lua, CIERRE_YD): si no hay otro paso, se usa.
--
-- Y las medidas de la flecha para tu juego (1.8.0, punto 11): cuántos caminos pide y cuánto tarda en hallarlos,
-- cuántas veces vuelve a buscar, cuántas te atoras. Se cuentan al cambiar de estado, nunca en cada cuadro;
-- Alfa_Nucleo/Medidas.lua las guarda al salir y tools/leer_juego.py las enseña en «La flecha».
--
-- API:
--   V.MedidasFlecha() -> { buscas, rebuscas, caminos, sinCamino, hallados, tiempoSuma, tiempoMax, atorado,
--                          atorado20, atoradoMax, cierres, otroPiso, muertes, porAquiNo, celdas,
--                          datosSuma, peleaSuma, buscaSuma, buscaMax, peorDatos, peorPelea, peorBusca }  (la tabla viva: cópiala)
--     1.8.1 (punto 15): el tiempo de hallar un camino, en tres partes: esperando el mapa a pie (datos), en pelea y
--     buscando de verdad; la suma de cada una, la búsqueda más larga y las tres partes del peor.
--     1.8.2 (33): por qué volvió a buscar. `rebuscas` = reSalio (te saliste del camino) + reFallo (no había camino y te
--     moviste) + reSenal (no había camino y algo cambió sin moverte: techo, piso, un rato) + reAtorado (atorado, al morir,
--     «Por aquí no», otro piso); reVacias = de esas, las que no buscaron nada (el buscador ya tenía ese camino, o lo
--     estaba rehaciendo). Aparte: reTarde (el camino llegó tarde y ya no estabas en él: lo rehízo el buscador solo) y
--     reDestino (el plan se rehízo y la flecha pidió otra vez un destino que el buscador ya tenía: va en `buscas`).
--   V.PorAquiNo() -> celdas cerradas | false, motivo   («Por aquí no»: otro camino)
--   V.PuedePorAquiNo() -> bool                          (hay un camino a pie que cerrar)
-- 1.8.6 (flecha, 1): «Por aquí no» se enseña UNA vez, cuando hace falta: si pasas otra vez (minutos después) por donde
-- te atoraste, sale el mensaje ALFA_VIAJE_ATORO_REPETIDO (una vez por sesión; quien lo dice y lo guarda por cuenta es
-- Alfa_Rutas/PorAquiNo.lua). Nada por cuadro: las marcas son 6 como mucho y se miran en cada muestra de la flecha.
-- 1.8.6 (flecha, 3): los lugares sin camino se anotan para revisarlos con las herramientas:
--   V.SinCaminoLista() -> { { c, x, y, tx, ty, motivo, n }, ... }   (12 como mucho, los distintos; n = las veces)
local V, B = AlfaViaje, AlfaBase
local P = V._p

local type, rawget, pcall, floor, sqrt, abs, min, max, huge = type, rawget, pcall, math.floor, math.sqrt, math.abs,
	math.min, math.max, math.huge
local atan2, pi = math.atan2 or math.atan, math.pi

local ATORADO = 8        -- s caminando hacia la flecha sin avanzar: se cierra lo de adelante
local AVANZA = 3         -- yd del camino que cuentan como avanzar
local CIERRE = 1800      -- s que dura cerrado (30 min: un camino bueno no se cierra para siempre)
local ADELANTE = 12      -- yd del camino que se cierran al atorarte (desde tu proyección)
local HACIA_MIRA = 10    -- yd hacia la mira que también se cierran
local A_MANO = 40        -- yd del camino que cierra «Por aquí no»
local MIRA_ANGULO = 75   -- grados: «caminas hacia la flecha» si miras a menos de esto de su mira
local OTRA_COSA = 5      -- s sin caminar hacia la flecha: el rato de atorado se olvida (hacías otra cosa)
local CADA = 0.25        -- s entre muestras (la flecha muestra en cada cuadro)
local MUERTE_RECIENTE = 15 -- s: moriste siguiéndola si caminabas con ella hace menos de esto
local EP_CUENTA, EP_LARGO = 10, 20 -- s: lo que cuenta como «atorado» y «atorado de más» en las medidas

local At = {}
P.Atorado = At

---------------------------------------------------------------------------
-- 1.8.6 (1): dónde te atoraste, para enseñarte «Por aquí no» si vuelves
---------------------------------------------------------------------------
local VUELVE_YD = 25      -- yd: «otra vez aquí»
local VUELVE_DESPUES = 60 -- s: lo que se tarda en volver para que cuente (no es el mismo atoro)
local VUELVE_HASTA = 10800 -- s: más tarde (3 h) ya no es «lo de hace un rato»
local MARCAS = 6
local marcas = {}
At.marcas = marcas

local function marcar(c, x, y, ahora)
	for i = 1, #marcas do
		local m = marcas[i]
		if m.c == c and (m.x - x) ^ 2 + (m.y - y) ^ 2 < VUELVE_YD * VUELVE_YD then m.t = ahora return end
	end
	if #marcas >= MARCAS then table.remove(marcas, 1) end
	marcas[#marcas + 1] = { c = c, x = x, y = y, t = ahora }
end

-- ¿Pasas otra vez por donde te atoraste? -> true la primera vez de la sesión
local function vuelves(c, x, y, ahora)
	if At.ensenado or #marcas == 0 then return false end
	for i = 1, #marcas do
		local m = marcas[i]
		local edad = ahora - m.t
		if m.c == c and edad >= VUELVE_DESPUES and edad <= VUELVE_HASTA
			and (m.x - x) ^ 2 + (m.y - y) ^ 2 < VUELVE_YD * VUELVE_YD then
			At.ensenado = true
			return true
		end
	end
	return false
end
At.Vuelves = vuelves
function At.Marcar(c, x, y, ahora) marcar(c, x, y, ahora) end

---------------------------------------------------------------------------
-- 1.8.6 (3): lugares sin camino
---------------------------------------------------------------------------
local SIN_LISTA, SIN_JUNTO = 12, 40
local sinLista = {}
function V.SinCaminoLista() return sinLista end
function At.AnotarSin(c, x, y, tx, ty, motivo)
	if type(c) ~= "number" or type(x) ~= "number" or type(y) ~= "number" or type(tx) ~= "number" or type(ty) ~= "number" then return end
	motivo = type(motivo) == "string" and motivo or "?"
	for i = 1, #sinLista do
		local l = sinLista[i]
		if l.c == c and l.motivo == motivo and (l.x - x) ^ 2 + (l.y - y) ^ 2 < SIN_JUNTO ^ 2
			and (l.tx - tx) ^ 2 + (l.ty - ty) ^ 2 < SIN_JUNTO ^ 2 then
			l.n = l.n + 1
			return
		end
	end
	if #sinLista >= SIN_LISTA then return end
	sinLista[#sinLista + 1] = { c = c, x = floor(x + 0.5), y = floor(y + 0.5), tx = floor(tx + 0.5), ty = floor(ty + 0.5), motivo = motivo, n = 1 }
end

---------------------------------------------------------------------------
-- Medidas (solo al cambiar de estado)
---------------------------------------------------------------------------
local med = { buscas = 0, rebuscas = 0, caminos = 0, sinCamino = 0, hallados = 0, tiempoSuma = 0, tiempoMax = 0,
	atorado = 0, atorado20 = 0, atoradoMax = 0, cierres = 0, otroPiso = 0, muertes = 0, porAquiNo = 0, celdas = 0,
	datosSuma = 0, peleaSuma = 0, buscaSuma = 0, buscaMax = 0, peorDatos = 0, peorPelea = 0, peorBusca = 0,
	reSalio = 0, reFallo = 0, reSenal = 0, reAtorado = 0, reVacias = 0, reTarde = 0, reDestino = 0 }
function V.MedidasFlecha() return med end
function At.Contar(k, n) med[k] = (med[k] or 0) + (n or 1) end
-- El tiempo de pedir un camino a tenerlo (s) y sus partes (1.8.1): esperando el mapa a pie, en pelea y buscando.
local function parte(v) return type(v) == "number" and v > 0 and v or 0 end
function At.Hallado(seg, datos, pelea, busca)
	if type(seg) ~= "number" or seg < 0 then return end
	datos, pelea, busca = parte(datos), parte(pelea), parte(busca)
	med.hallados = med.hallados + 1
	med.tiempoSuma = med.tiempoSuma + seg
	med.datosSuma, med.peleaSuma, med.buscaSuma = med.datosSuma + datos, med.peleaSuma + pelea, med.buscaSuma + busca
	if busca > med.buscaMax then med.buscaMax = busca end
	if seg > med.tiempoMax then
		med.tiempoMax = seg
		med.peorDatos, med.peorPelea, med.peorBusca = datos, pelea, busca
	end
end

---------------------------------------------------------------------------
-- ¿Caminas de veras hacia la flecha?
---------------------------------------------------------------------------
local function llamar(nombre, ...)
	local f = rawget(_G, nombre)
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, ...)
	if not ok then return nil end
	return v
end

local function teMueves()
	local m = llamar("IsPlayerMoving")
	if m ~= nil and not (issecretvalue and issecretvalue(m)) then return m == true end
	local v = V.LeerRapidez and V.LeerRapidez() -- 1.8.4 (extra 6): la velocidad de este cuadro, leída una vez
	return v ~= nil and v > 0
end

local function enOtraCosa()
	if P.EnCombate() then return true end
	local Cl = P.Cl()
	if Cl and Cl.EnVuelo and Cl.EnVuelo() then return true end
	if llamar("UnitInVehicle", "player") == true then return true end
	-- (escribiendo en el chat: lo que camines no es seguir la flecha)
	if llamar("ChatEdit_GetActiveWindow") ~= nil then return true end
	local S = P.S
	return S ~= nil and S.abordo == true
end

local function haciaLaMira(px, py, mx, my)
	if not (mx and my) then return true end
	local dn, dw = mx - px, my - py
	if dn * dn + dw * dw < 1 then return true end
	local Cl = P.Cl()
	local f = Cl and Cl.Orientacion and Cl.Orientacion()
	if type(f) ~= "number" then return true end
	local a = (atan2(dw, dn) - f) % (2 * pi)
	if a > pi then a = 2 * pi - a end
	return a * 180 / pi <= MIRA_ANGULO
end

-- 1.9.1 (8): ¿caminas ahora hacia donde apunta la flecha (mx, my)? Quieto, o andando hacia otro lado, no.
function At.VaHacia(px, py, mx, my)
	return teMueves() and haciaLaMira(px, py, mx, my)
end

---------------------------------------------------------------------------
-- Las celdas de un tramo
---------------------------------------------------------------------------
-- El punto del camino a `s` yd de su principio
local function puntoEn(st, s)
	local pts, ac, n = st.pts, st.ac, st.n
	if s <= 0 or n < 2 then return pts[1], pts[2] end
	if s >= (ac[n] or 0) then return pts[2 * n - 1], pts[2 * n] end
	local j = max(1, min(st.k or 1, n - 1))
	while j > 1 and ac[j] > s do j = j - 1 end
	while j < n - 1 and ac[j + 1] < s do j = j + 1 end
	local l = ac[j + 1] - ac[j]
	local f = l > 0 and (s - ac[j]) / l or 0
	return pts[2 * j - 1] + (pts[2 * j + 1] - pts[2 * j - 1]) * f, pts[2 * j] + (pts[2 * j + 2] - pts[2 * j]) * f
end

-- Las celdas del camino desde tu proyección hasta `largo` yd más (y, si se da, la recta hacia la mira), sin la
-- tuya ni la de la llegada -> lista plana R, C, ...
local function celdasAdelante(ca, px, py, largo, mx, my)
	local Se = P.Senderos
	if not (Se and Se.Celda and ca and ca.sg) then return nil end
	local st = ca.sg
	local R0, C0 = Se.Celda(px, py)
	local n = st.n
	local Rg, Cg = Se.Celda(st.pts[2 * n - 1], st.pts[2 * n])
	local lista, visto = {}, {}
	local function anotar(x, y)
		local R, C = Se.Celda(x, y)
		local k = R * 4096 + C
		if visto[k] or (R == R0 and C == C0) or (R == Rg and C == Cg) then return end
		visto[k] = true
		lista[#lista + 1], lista[#lista + 2] = R, C
	end
	local s0 = st.s or 0
	for d = 0, largo, 2 do
		local x, y = puntoEn(st, s0 + d)
		anotar(x, y)
	end
	if mx and my then
		local dn, dw = mx - px, my - py
		local l = sqrt(dn * dn + dw * dw)
		if l > 0.5 then
			local hasta = min(l, HACIA_MIRA)
			for d = 2, hasta, 2 do anotar(px + dn / l * d, py + dw / l * d) end
		end
	end
	return lista
end

-- Cierra y pide otro camino desde aquí -> celdas cerradas
local function cerrarYOtro(ca, pc, lista, por)
	local Se = P.Senderos
	local n = (lista and #lista >= 2 and Se and Se.Cerrar) and Se.Cerrar(pc, lista, CIERRE) or 0
	if n > 0 then
		med[por] = med[por] + 1
		med.celdas = med.celdas + n
	end
	local S = P.S
	if S and S.camino == ca then
		if ca.r and V.SoltarCamino then B.Intentar("flecha.soltarCamino", V.SoltarCamino, ca.r) end
		S.camino, S.busca = nil, nil
		med.rebuscas, med.reAtorado = med.rebuscas + 1, med.reAtorado + 1
	end
	return n
end

-- 1.9.1 (2 y 3): lo que rodeas cambió: el camino de ahora se vuelve a pedir. bloques: { [clave] = true } | nil
function V.RodearZona(mapa, bloques)
	local Se = P.Senderos
	if not (Se and Se.EvitarBloques) then return false end
	Se.EvitarBloques(mapa, bloques)
	if V.SoltarTodos then V.SoltarTodos() end
	local S = P.S
	if S and S.camino then cerrarYOtro(S.camino, mapa, nil, "evitar") end
	return true
end
local firmaLugares = ""
function V.RodearLugares(porMapa, radio)
	local Se = P.Senderos
	if not (Se and Se.EvitarLugares) then return false end
	-- (se llama en cada publicación de las caídas: sin cambios, no se suelta nada)
	local f = {}
	for mapa, l in pairs(porMapa or {}) do
		for i = 1, #l - 1, 2 do f[#f + 1] = mapa .. ":" .. floor(l[i]) .. ":" .. floor(l[i + 1]) end
	end
	table.sort(f)
	f = table.concat(f, ";")
	if f == firmaLugares then return true end
	firmaLugares = f
	Se.EvitarLugares(porMapa, radio or 4)
	if V.SoltarTodos then V.SoltarTodos() end
	local S = P.S
	if S and S.camino then cerrarYOtro(S.camino, nil, nil, "evitar") end
	return true
end
-- El bloque de un punto del mundo (para armar los de una zona) y lo que mide de lado, en yd
function V.BloqueDe(x, y)
	local Se = P.Senderos
	local R, C = Se.Celda(x, y)
	return floor(R / Se.EVITA_B) * 256 + floor(C / Se.EVITA_B)
end

---------------------------------------------------------------------------
-- Cada muestra de la flecha con un camino a pie (Seguir.lua, porCamino)
---------------------------------------------------------------------------
-- ep: la caminata de ahora. mejor = lo que faltaba (yd) al avanzar por última vez con ESTE camino; quieto = s caminando
-- hacia la flecha sin avanzar desde el último cierre; sin = lo mismo desde que avanzaste (no se reinicia al cerrar:
-- es lo que miden las medidas); otra = s seguidos sin caminar hacia ella.
local ep = { ultimo = -huge, sin = 0, quieto = 0, otra = 0, andarEn = -huge, pisos = 0 }
local capas = {}
At.ep = ep

local function cerrarEpisodio()
	if ep.sin >= EP_CUENTA and ep.sin > med.atoradoMax then med.atoradoMax = floor(ep.sin * 10 + 0.5) / 10 end
	ep.sin, ep.quieto, ep.contado, ep.contado20, ep.celda, ep.pisos = 0, 0, nil, nil, nil, 0
end

function At.Paso(leg, ca, pc, px, py, mx, my, yd, fuera, ahora)
	local S = P.S
	local to = leg and leg.to
	if not (S and to and ca and ca.sg and type(yd) == "number") then return end
	-- (otra caminata: de cero)
	if ep.para ~= S.para or ep.tx ~= to.wx or ep.ty ~= to.wy or ep.c ~= pc then
		cerrarEpisodio()
		ep.para, ep.tx, ep.ty, ep.c, ep.ca, ep.mejor, ep.ultimo, ep.otra = S.para, to.wx, to.wy, pc, nil, nil, ahora, 0
	end
	local dt = ahora - ep.ultimo
	if dt < CADA then return end
	ep.ultimo = ahora
	if dt > 1 then dt = 1 end
	-- (caminas con la flecha puesta, avances o no, peleando o no: si mueres en los siguientes MUERTE_RECIENTE s, fue
	-- siguiéndola)
	if teMueves() then
		ep.andarEn = ahora
		-- 1.8.6 (1): otra vez por donde te atoraste, minutos después: «Por aquí no» se enseña ahora (una vez)
		if not enOtraCosa() and vuelves(pc, px, py, ahora) and B.Emitir then B.Intentar("flecha.atoroRepetido", B.Emitir, "ALFA_VIAJE_ATORO_REPETIDO") end
	end
	-- (un camino nuevo: lo que falta se vuelve a medir desde aquí; cambiar de camino no es avanzar)
	if ep.ca ~= ca then ep.ca, ep.mejor = ca, yd end
	if yd < ep.mejor - AVANZA then
		ep.mejor = yd
		cerrarEpisodio()
		ep.otra = 0
		return
	end
	-- (casi llegando, o fuera del camino: eso ya lo atiende el seguidor)
	if yd < AVANZA * 2 or (fuera or 0) > 25 then return end
	if enOtraCosa() or not teMueves() or not haciaLaMira(px, py, mx, my) then
		ep.otra = ep.otra + dt
		if ep.otra >= OTRA_COSA then cerrarEpisodio() end
		return
	end
	ep.otra = 0
	ep.quieto = ep.quieto + dt
	ep.sin = ep.sin + dt
	if ep.sin >= EP_CUENTA and not ep.contado then ep.contado = true med.atorado = med.atorado + 1 end
	if ep.sin >= EP_LARGO and not ep.contado20 then ep.contado20 = true med.atorado20 = med.atorado20 + 1 end
	if ep.sin > med.atoradoMax then med.atoradoMax = floor(ep.sin * 10 + 0.5) / 10 end
	if ep.quieto >= ATORADO then
		ep.quieto = 0
		-- (en una celda de varios pisos, primero los pisos: quizá la flecha te cree en otro (el juego no da tu altura).
		-- Cada vez el siguiente, sin cerrar nada, hasta volver al de antes; luego sí se cierra lo de adelante)
		local Pi, Se = P.Piso, P.Senderos
		local R, C = Se.Celda(px, py)
		marcar(pc, px, py, ahora) -- (1.8.6, 1)
		if ep.celda ~= R * 4096 + C then ep.celda, ep.pisos = R * 4096 + C, 0 end
		local n = Se.CapasDe(pc, R, C, capas) or 0
		if n >= 2 and ep.pisos < n and Pi and Pi.OtroPiso and Pi.OtroPiso() then
			ep.pisos = ep.pisos + 1
			med.otroPiso = med.otroPiso + 1
			cerrarYOtro(ca, pc, nil, "cierres")
		else
			local celdas = celdasAdelante(ca, px, py, ADELANTE, mx, my)
			cerrarYOtro(ca, pc, celdas, "cierres")
			if At.Recordar then At.Recordar(pc, px, py, celdas) end -- (2.0.0: Recuerda.lua)
		end
	end
end

---------------------------------------------------------------------------
-- «Por aquí no» (a mano)
---------------------------------------------------------------------------
local function caminoAPie()
	local S = P.S
	local ca = S and S.camino
	if not (ca and ca.sg and ca.pts and ca.c) then return nil end
	-- (la flecha lo sigue ahora, a pie: sin destino, S.camino y el tramo pueden quedar del de antes)
	if not (V.DestinoActual and V.DestinoActual()) then return nil end
	local leg = S.CurrentLeg and S.CurrentLeg()
	if not (leg and leg.kind == "walk") then return nil end
	local pc, px, py = P.Mundo(nil)
	if pc ~= ca.c or not (px and py) then return nil end
	return ca, pc, px, py
end

function V.PuedePorAquiNo() return caminoAPie() ~= nil end

function V.PorAquiNo()
	local ca, pc, px, py = caminoAPie()
	if not ca then return false, "sinCamino" end
	local n = cerrarYOtro(ca, pc, celdasAdelante(ca, px, py, A_MANO), "porAquiNo")
	if n == 0 then return false, "nada" end
	return n
end

---------------------------------------------------------------------------
-- Cerros y cuevas: el aviso ANTES (1.8.0, punto 13)
---------------------------------------------------------------------------
-- La entrada de la cueva (V.CuevaDe) y el principio de cada cuesta empinada (V.CerrosDe) se ubican una vez por
-- camino en sus yardas (st.ac del seguidor); en cada muestra solo se compara con tu proyección. -> "cueva" | "cerro" | nil
local ANTES = 35        -- yd antes: el aviso sale así de antes (y hasta 3 yd después)
local JUNTO = 12        -- yd: lo que queda más lejos del camino no es de este camino
local function ubicar(st, x, y)
	local pts, mejor, md = st.pts, nil, JUNTO * JUNTO
	for j = 1, st.n do
		local d = (pts[2 * j - 1] - x) ^ 2 + (pts[2 * j] - y) ^ 2
		if d < md then mejor, md = j, d end
	end
	return mejor and st.ac[mejor] or nil
end
function At.AvisoAdelante(ca)
	local st = ca and ca.sg
	if not (st and st.s) then return nil end
	local av = ca.avisos
	if av == nil then
		av = false
		local cv = V.CuevaDe and V.CuevaDe(ca.pts)
		if cv and not cv.dentro then
			local s = ubicar(st, cv.x, cv.y)
			if s then av = { s, "cueva" } end
		end
		local cs = V.CerrosDe and V.CerrosDe(ca.pts)
		for i = 1, cs and #cs or 0 do
			local s = ubicar(st, cs[i].x, cs[i].y)
			if s then
				av = av or {}
				av[#av + 1], av[#av + 2] = s, "cerro"
			end
		end
		ca.avisos = av
	end
	if not av then return nil end
	local s0, cual, dc = st.s, nil, huge
	for i = 1, #av - 1, 2 do
		local d = av[i] - s0
		-- (la cueva gana a una cuesta que empiece igual de cerca)
		if d >= -3 and d <= ANTES and (d < dc or (av[i + 1] == "cueva" and d <= dc + 5)) then cual, dc = av[i + 1], d end
	end
	return cual
end

---------------------------------------------------------------------------
-- Moriste siguiéndola: se cierra donde caíste
---------------------------------------------------------------------------
function At.AlMorir()
	local S = P.S
	if not (S and P.Ahora() - ep.andarEn <= MUERTE_RECIENTE) then return end
	local ca = S.camino
	local pc, px, py = P.Mundo(nil)
	local Se = P.Senderos
	if not (ca and ca.sg and pc == ca.c and px and py and Se and Se.Celda) then return end
	local R0, C0 = Se.Celda(px, py)
	local n = ca.sg.n
	local Rg, Cg = Se.Celda(ca.sg.pts[2 * n - 1], ca.sg.pts[2 * n])
	local lista = {}
	for R = R0 - 1, R0 + 1 do
		for C = C0 - 1, C0 + 1 do
			if not (R == Rg and C == Cg) then lista[#lista + 1], lista[#lista + 2] = R, C end
		end
	end
	cerrarYOtro(ca, pc, lista, "muertes")
	ep.andarEn = -huge
end

if B.Evento then
	B.Evento("PLAYER_DEAD", function() B.Intentar("flecha.alMorir", At.AlMorir) end)
end
