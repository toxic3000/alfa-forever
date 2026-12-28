-- Alfa - Inicio: la sesión actual y el diario de sesiones (toxic3000 / La Jauría). GPL-3.0.
--
-- Una sesión va desde que entras con el personaje hasta que sales: un /reload
-- no la corta (PLAYER_ENTERING_WORLD dice si es la primera entrada o una
-- recarga; si el cliente no lo dice, una sesión vista hace menos de
-- S.SEGUIR segundos sigue). Todo se guarda por personaje en
-- N.DatosPersonaje("inicio"):
--   actual   = { inicio, visto, nivel0, nivel, xp, bono, oro0, oro, ganado,
--                gastado, correo, misiones, niveles, muertes }
--   sesiones = { { inicio, fin, dur, xp, bono, oro, ganado, gastado, misiones,
--                  niveles, muertes, nivel0, nivel }, ... }  (la más nueva al final)
--
-- La XP ganada sale del contador del motor (Alfa.QoL.XP: sessionXP, que ya
-- separa las subidas de nivel) sumado a lo que la sesión traía antes de la
-- recarga; la XP por hora y el tiempo para subir son los del motor (ritmo de
-- los últimos 15 minutos). Sin el motor, se cuenta con UnitXP.
--
-- 1.4.8 (C35): el bono de descanso, aparte (a.bono): lo que baja tu XP
-- descansada al ganar experiencia, hasta la mitad de lo ganado (el descanso
-- duplica lo de cazar). Estado() da e.descansoXP y e.ritmoBase (el ritmo sin
-- el bono: con él cuenta Subir.lua lo que te falta).
-- 1.4.8 (C36): el ritmo lo mide Alfa en los últimos 15 min de juego activo
-- (sin ausencias, subasta ni vuelo) y solo cerca de tu nivel: lo de dos niveles
-- abajo ya no cuenta (cada nivel da y pide otra experiencia). e.medido = true
-- cuando el ritmo es una medida (sale con «≈», S.Aprox).
-- 1.5.7 (P2): esa medida vive ahora en el Núcleo (N.Experiencia, la única
-- XP por hora de Alfa: la barra, /alfa xp, Hoy y Rutas dicen lo mismo). Aquí
-- queda lo del diario (lo ganado en la sesión, guardado entre recargas).
--
--   M.Sesion.Estado() -> tabla reutilizada (léela, no la guardes)
--   M.Sesion.Sesiones() -> la lista del diario
--   M.Sesion.Texto(s) -> "1 h 20 min · +12,340 XP · 8 misiones · ..."
--   M.Sesion.Cuando(ts) -> "hoy a las 18:30" / "ayer a las 22:10" / "el 12/11 a las 21:00"
--   mensaje INICIO_DIARIO cuando el diario cambia

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, tonumber, floor, max, min, format = type, tonumber, math.floor, math.max, math.min, string.format

local S = {}
M.Sesion = S

S.MIN_GUARDAR = 120 -- segundos: una sesión más corta y sin nada ganado no se guarda
S.SEGUIR = 600      -- sin datos del cliente, una sesión vista hace menos que esto sigue
S.VISTO_CADA = 30   -- cada cuánto se anota que la sesión sigue viva

-- Un número del cliente: nil si es secreto o no es número.
local function num(v)
	-- 1.3.7b: primero si es secreto (un secreto no se compara ni con nil).
	if N.Secreto(v) or type(v) == "nil" then return nil end
	return tonumber(v)
end
M.num = num

-- Un texto del cliente: nil si es secreto o no es texto.
local function texto(v)
	if N.Secreto(v) then return nil end
	return type(v) == "string" and v or nil
end
M.texto = texto

-- 1234567 -> "1,234,567"
local function miles(n)
	n = floor((tonumber(n) or 0) + 0.5)
	local signo = n < 0 and "-" or ""
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return signo .. out
end
M.miles = miles

local function ahora() return time() end
local function db() return N.DatosPersonaje("inicio") end
local function nivel() return num(UnitLevel and UnitLevel("player")) end
local function dinero() return num(GetMoney and GetMoney()) end

local function nueva()
	local m = dinero() or 0
	local lv = nivel()
	return {
		inicio = ahora(), visto = ahora(), nivel0 = lv, nivel = lv, xp = 0, bono = 0,
		oro0 = m, oro = m, ganado = 0, gastado = 0, misiones = 0, niveles = 0, muertes = 0,
	}
end

function S.Actual()
	local d = db()
	if type(d.actual) ~= "table" then d.actual = nueva() end
	return d.actual
end

function S.Sesiones()
	local d = db()
	if type(d.sesiones) ~= "table" then d.sesiones = {} end
	return d.sesiones
end

function S.Borrar()
	db().sesiones = {}
	N.Emitir("INICIO_DIARIO")
end

---------------------------------------------------------------------------
-- XP: lo cuenta Alfa (1.5.0: sin el contador del motor), de UnitXP/UnitXPMax
---------------------------------------------------------------------------

local propio = {}   -- { nivel, xp, max } de la última lectura

---------------------------------------------------------------------------
-- 1.4.8 (C35): el bono de descanso de lo ganado
---------------------------------------------------------------------------
local descansoPrev  -- GetXPExhaustion() de la última lectura
local ultima = { t = -1000, d = 0, bono = 0 } -- la última ganancia (el juego puede bajar el descanso un poco después)

local function leerDescansoXP()
	local r = num(GetXPExhaustion and GetXPExhaustion())
	return r and max(0, r) or 0
end

-- Lo ganado d: cuánto fue del descanso (lo que bajó, hasta la mitad de d).
local function bonoDe(d)
	local r = leerDescansoXP()
	local bajo = descansoPrev and max(0, descansoPrev - r) or 0
	descansoPrev = r
	local bono = min(bajo, d / 2)
	ultima.t, ultima.d, ultima.bono = GetTime and GetTime() or 0, d, bono
	return bono
end

local function sumarBono(bono)
	if not (bono and bono > 0) then return end
	local a = S.Actual()
	a.bono = (num(a.bono) or 0) + bono
end
S.LeerDescansoXP = leerDescansoXP

-- El descanso bajó después de ganar (UPDATE_EXHAUSTION llega tarde): va a la
-- última ganancia, si fue hace nada. Si subió (posada), solo se anota.
local function alCambiarDescanso()
	local r = leerDescansoXP()
	local antes = descansoPrev
	descansoPrev = r
	if not antes or r >= antes then return end
	local t = GetTime and GetTime() or 0
	if t - ultima.t > 2 then return end
	local extra = min(antes - r, max(0, ultima.d / 2 - ultima.bono))
	if extra > 0 then
		ultima.bono = ultima.bono + extra
		sumarBono(extra)
	end
end

---------------------------------------------------------------------------
-- 1.4.8 (C36): el ritmo medido cerca de tu nivel
---------------------------------------------------------------------------
-- 1.5.7 (P2): la medida de N.Experiencia (lo de abajo queda para un Núcleo sin ella).
local function experiencia()
	local X = N.Experiencia
	return type(X) == "table" and type(X.Ritmo) == "function" and X or nil
end
S.VENTANA = 900      -- segundos de juego activo que se miden
S.MIN_MEDIDA = 120   -- con menos que esto no se dice un ritmo
local MAX_MUESTRAS = 100
local muestras = {}  -- { activo, xp, bono, nivel } (en memoria: tras /reload se mide de nuevo)

local function activoAhora(a)
	local t = ahora()
	return max(0, t - (num(a.inicio) or t) - (num(a.parado) or 0))
end

local function anotarMuestra()
	local a = S.Actual()
	local m = { activo = activoAhora(a), xp = num(a.xp) or 0, bono = num(a.bono) or 0, nivel = nivel() or 0 }
	-- Una muestra cada 15 s de juego activo a lo más: si la de antes de la
	-- última está más cerca, la última se pone al día (cazando rápido o sin
	-- tiempo activo nuevo). Así 100 muestras cubren más de 15 min.
	local prev = muestras[#muestras - 1]
	if prev and m.activo - prev.activo < 15 then
		muestras[#muestras] = m
	else
		muestras[#muestras + 1] = m
	end
	while #muestras > MAX_MUESTRAS do table.remove(muestras, 1) end
end
S.AnotarMuestra = function()
	anotarMuestra()
	local X = experiencia()
	if X and X.Tic then X.Tic() end
end

-- -> xp por hora, xp por hora sin el descanso | nil (sin medida suficiente)
function S.Medir()
	local X = experiencia()
	if X then
		local r, base, medido = X.Ritmo()
		if r and medido then return r, base end
		return nil
	end
	local n = #muestras
	if n < 2 then return nil end
	local u = muestras[n]
	local lv = u.nivel
	local base
	for i = n - 1, 1, -1 do
		local m = muestras[i]
		if u.activo - m.activo > S.VENTANA then break end
		if m.nivel < lv - 1 then break end -- cerca de tu nivel: el de antes sí, dos abajo no
		base = m
	end
	if not base then return nil end
	local seg = u.activo - base.activo
	local xp = u.xp - base.xp
	if seg < S.MIN_MEDIDA or xp <= 0 then return nil end
	local sinBono = max(0, xp - max(0, u.bono - base.bono))
	return xp / seg * 3600, sinBono / seg * 3600
end

function S.OlvidarMedida()
	wipe(muestras)
	local X = experiencia()
	if X and X.Olvidar then X.Olvidar() end
end

local function leerPropio()
	propio.nivel = nivel()
	propio.xp = num(UnitXP and UnitXP("player"))
	propio.max = num(UnitXPMax and UnitXPMax("player"))
end

local function sumarXP()
	local a = S.Actual()
	local lv = nivel()
	local xp = num(UnitXP and UnitXP("player"))
	local mx = num(UnitXPMax and UnitXPMax("player"))
	if not (lv and xp and mx) then return end
	if propio.nivel and propio.xp and propio.max then
		local d
		if lv > propio.nivel or xp < propio.xp then
			d = max(0, propio.max - propio.xp) + xp
		else
			d = xp - propio.xp
		end
		if d > 0 then
			a.xp = (num(a.xp) or 0) + d
			sumarBono(bonoDe(d))
			anotarMuestra()
		end
	end
	propio.nivel, propio.xp, propio.max = lv, xp, mx
end

---------------------------------------------------------------------------
-- Cerrar y empezar sesiones
---------------------------------------------------------------------------

-- 1.7.9 (7): una sesión vieja que sale del diario (solo se guardan S.Sesiones() las últimas 30: con ~6 entradas al
-- día, menos de una semana) no se tira: su oro, misiones, muertes y tiempo se suman a su día (Camino.lua). Antes, los
-- días viejos tenían su experiencia pero ni oro, ni misiones, ni muertes.
local function alDia(s)
	local Ca = M.Camino
	if type(s) == "table" and Ca and Ca.SumarSesion then N.Intentar("inicio.alDia", Ca.SumarSesion, s) end
end
S.AlDia = alDia

-- La sesión `a` al diario; nil si fue tan corta que no vale la pena.
local function cerrar(a)
	if type(a) ~= "table" or not num(a.inicio) then return nil end
	local fin = num(a.visto) or a.inicio
	local dur = max(0, fin - a.inicio)
	local xp, mis, nv = num(a.xp) or 0, num(a.misiones) or 0, num(a.niveles) or 0
	if dur < S.MIN_GUARDAR and xp == 0 and mis == 0 and nv == 0 then return nil end
	local s = {
		inicio = a.inicio, fin = fin, dur = dur, xp = xp, bono = min(xp, num(a.bono) or 0), -- 1.4.8 (C35)
		oro = (num(a.oro) or 0) - (num(a.oro0) or 0),
		ganado = num(a.ganado) or 0, gastado = num(a.gastado) or 0,
		correo = (num(a.correo) or 0) > 0 and num(a.correo) or nil, -- 1.7.0 (E2)
		subasta = (num(a.subasta) or 0) > 0 and num(a.subasta) or nil, -- 1.9.4 (3): lo cobrado de tus ventas
		gana = type(a.gana) == "table" and a.gana or nil, gasta = type(a.gasta) == "table" and a.gasta or nil, -- 1.8.3 (17)
		misiones = mis, niveles = nv, muertes = num(a.muertes) or 0,
		nivel0 = num(a.nivel0), nivel = num(a.nivel),
		pausa = min(dur, num(a.pausa) or 0), -- 1.3.7
	}
	local list = S.Sesiones()
	list[#list + 1] = s
	local keep = tonumber(N.Get("inicio", "diarioMax")) or 30
	while #list > keep do alDia(table.remove(list, 1)) end
	return s
end

-- Recorta el diario al tamaño elegido (al cambiar el ajuste).
function S.Recortar()
	local list = S.Sesiones()
	local keep = tonumber(N.Get("inicio", "diarioMax")) or 30
	local cut = false
	while #list > keep do
		alDia(table.remove(list, 1))
		cut = true
	end
	if cut then N.Emitir("INICIO_DIARIO") end
end

local empezado = false
local ticker

function S.Empezada() return empezado end

-- 1.8.3 (17): lo logrado y, debajo, de dónde vino tu oro (solo si cabe: un aviso no pasa de 200 letras)
function S.ConPartes(logros, s)
	local p = S.OroPartes(s)
	if not p then return logros end
	local junto = (logros and (logros .. "\n") or "") .. p
	return #junto <= 200 and junto or logros
end

local function mostrarResumen(s)
	local modo = N.Get("inicio", "resumen")
	if modo == "no" or N.Oculto() then return end
	local cuando = S.Cuando(s.inicio)
	local txt = S.Texto(s)
	if modo == "chat" or modo == "ambos" then
		N.Imprimir(format(L["Tu sesión anterior (%s): %s"], cuando, txt))
	end
	if (modo == "aviso" or modo == "ambos") and M.Aviso then
		M.Aviso.Mostrar({
			clave = "resumen", tipo = "info", lobo = "aullando",
			titulo = L["¡De vuelta con la manada!"],
			-- arriba cuándo y cuánto jugaste; abajo lo que lograste (el oro con sus monedas)
			linea = format(L["Tu última sesión: %s · %s"], cuando, N.Duracion(s.dur or 0)),
			texto = S.ConPartes(S.Logros(s), s) or L["Una sesión tranquila: nada nuevo que contar."], segundos = 14,
			botones = { { texto = L["Ver mi diario"], fn = function() N.Abrir("inicio") end } },
		})
	end
end

local function empezar(inicial, recarga)
	if empezado then return end
	empezado = true
	local d = db()
	local a = d.actual
	local seguir
	if recarga == true then
		seguir = type(a) == "table"
	elseif inicial == true then
		seguir = false
	else
		seguir = type(a) == "table" and num(a.visto) ~= nil and ahora() - a.visto < S.SEGUIR
	end
	local previa
	if not seguir then
		previa = cerrar(a)
		d.actual = nueva()
	end
	a = S.Actual()
	a.visto = ahora()
	if not num(a.oro) then a.oro = dinero() or 0 end
	if not num(a.oro0) then a.oro0 = a.oro end
	a.nivel = nivel() or a.nivel
	-- Desde aquí se cuenta.
	leerPropio()
	descansoPrev = leerDescansoXP()
	if not num(a.bono) then a.bono = 0 end
	wipe(muestras)
	anotarMuestra()
	if not ticker then
		ticker = N.Ticker("inicio.sesion", S.VISTO_CADA, function()
			if not empezado then return end
			local a2 = S.Actual()
			a2.visto = ahora()
			-- 1.3.7: el rato en la subasta, en una mazmorra, ausente o en
			-- vuelo no es de misiones (119): se aparta para el ritmo.
			local parado, motivo = S.Pausado()
			if parado then a2.pausa = (num(a2.pausa) or 0) + S.VISTO_CADA end
			-- 1.4.7 (C33): sin ganar nada (ausente, subasta, vuelo): fuera del promedio.
			if parado and motivo ~= "instancia" then a2.parado = (num(a2.parado) or 0) + S.VISTO_CADA end
			-- 1.4.8 (C36): el reloj de la medida avanza también sin ganar nada.
			anotarMuestra()
		end)
	end
	if previa then
		N.Emitir("INICIO_DIARIO")
		N.Despues(8, function() mostrarResumen(previa) end)
	end
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
	empezar(inicial, recarga)
end)

N.Evento("PLAYER_XP_UPDATE", function(_, unit)
	if empezado and (unit == nil or unit == "player") then sumarXP() end
end)

N.Evento("UPDATE_EXHAUSTION", function()
	if empezado then alCambiarDescanso() end
end)

-- 1.7.0 (E2): el cambio y de dónde vino, del único contador del oro (N.Oro,
-- ALFA_ORO), con su regla: el oro del buzón ya no es «ganado» (va en a.correo),
-- igual que en tus bolsas. Antes aquí se contaba aparte y salía otra cifra.
N.Escuchar("ALFA_ORO", function(d, origen, m, parteDada)
	if not empezado or type(d) ~= "number" then return end
	local a = S.Actual()
	local que = N.Oro.Que(d, origen)
	-- 1.8.3 (17): de dónde vino y a dónde se fue (N.Oro.Parte: una sola cuenta; todo cambio cae en una parte)
	local parte = que and (parteDada or (N.Oro.Parte and N.Oro.Parte(d, origen)))
	if parte then
		local t = d > 0 and "gana" or "gasta"
		if type(a[t]) ~= "table" then a[t] = {} end
		a[t][parte] = (num(a[t][parte]) or 0) + (d > 0 and d or -d)
	end
	if que == "ganado" then
		a.ganado = (num(a.ganado) or 0) + d
	elseif que == "subasta" then -- 1.9.4 (3): puja menos comisión; ni «ganado» (es de otro rato) ni «correo»
		a.subasta = (num(a.subasta) or 0) + d
	elseif que == "correo" then
		a.correo = (num(a.correo) or 0) + d
	elseif que == "gastado" then
		a.gastado = (num(a.gastado) or 0) - d
	end
	a.oro = num(m) or dinero() or a.oro
end)

N.Evento("QUEST_TURNED_IN", function()
	if not empezado then return end
	local a = S.Actual()
	a.misiones = (num(a.misiones) or 0) + 1
end)

N.Evento("PLAYER_LEVEL_UP", function(_, lv)
	if not empezado then return end
	local a = S.Actual()
	a.niveles = (num(a.niveles) or 0) + 1
	a.nivel = num(lv) or nivel() or a.nivel
	anotarMuestra()
end)

-- 1.3.7: ¿el rato de ahora no es de misiones? En la subasta, en una
-- instancia, ausente o en vuelo (119).
local enSubasta = false
N.Evento("AUCTION_HOUSE_SHOW", function() enSubasta = true end)
N.Evento("AUCTION_HOUSE_CLOSED", function() enSubasta = false end)
function S.Pausado()
	if enSubasta then return true, "subasta" end
	-- 1.3.7b: UnitIsAFK / UnitOnTaxi / IsInInstance pueden dar un valor secreto
	-- (en combate o en una mazmorra). Un secreto no se compara (== true) NI se
	-- prueba en un if: «attempt to compare a secret boolean value» venía de
	-- aquí (tarea inicio.sesion). Se pregunta con N.SiJuego / N.Leer primero;
	-- un secreto cuenta como «no sé» y la sesión no se pausa por él.
	if N.SiJuego(rawget(_G, "UnitIsAFK"), "player") then return true, "ausente" end
	if N.SiJuego(rawget(_G, "UnitOnTaxi"), "player") then return true, "vuelo" end
	local inst = rawget(_G, "IsInInstance")
	if type(inst) == "function" then
		local ok, si, tipo = pcall(inst)
		if ok and N.Si(si) then
			local t = texto(tipo)
			if t == "party" or t == "raid" then return true, "instancia" end
		end
	end
	return false
end

N.Evento("PLAYER_DEAD", function()
	if not empezado then return end
	local a = S.Actual()
	a.muertes = (num(a.muertes) or 0) + 1
end)

N.Evento("PLAYER_LOGOUT", function()
	if empezado then S.Actual().visto = ahora() end
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if path == "inicio.diarioMax" then S.Recortar() end
end)

---------------------------------------------------------------------------
-- Lo que muestran la página y el chat
---------------------------------------------------------------------------

local estado = {}

-- La sesión de ahora, con el ritmo del motor. Una tabla reutilizada.
function S.Estado()
	local a = S.Actual()
	local t = ahora()
	local e = estado
	e.inicio = num(a.inicio) or t
	e.dur = max(0, t - e.inicio)
	e.pausa = min(e.dur, num(a.pausa) or 0) -- 1.3.7
	e.xp = num(a.xp) or 0
	e.descansoXP = min(e.xp, num(a.bono) or 0) -- 1.4.8 (C35)
	-- 1.4.7 (C33): el promedio cuenta solo el rato en que puedes ganar algo
	-- (sin estar ausente, en la subasta ni en vuelo; en una mazmorra sí se gana).
	e.parado = min(e.dur, num(a.parado) or 0)
	e.activo = max(0, e.dur - e.parado)
	e.prom = e.activo >= 60 and e.xp / e.activo * 3600 or 0
	local m = dinero() or num(a.oro) or 0
	e.oro = m - (num(a.oro0) or m)
	e.ganado, e.gastado = num(a.ganado) or 0, num(a.gastado) or 0
	e.correo = num(a.correo) or 0 -- 1.7.0 (E2): lo del buzón, aparte
	e.subasta = num(a.subasta) or 0 -- 1.9.4 (3)
	e.gana, e.gasta = a.gana, a.gasta -- 1.8.3 (17): por partes
	e.misiones, e.niveles, e.muertes = num(a.misiones) or 0, num(a.niveles) or 0, num(a.muertes) or 0
	e.nivel0 = num(a.nivel0)

	local lv = nivel() or 1
	local xpNow = num(UnitXP and UnitXP("player")) or 0
	local xpMax = num(UnitXPMax and UnitXPMax("player")) or 0
	local rested = num(GetXPExhaustion and GetXPExhaustion()) or 0
	local maxLv = num(GetMaxPlayerLevel and GetMaxPlayerLevel())
	e.nivel, e.xpAhora, e.xpMax, e.descanso = lv, xpNow, xpMax, rested
	e.maximo = xpMax <= 0 or (maxLv ~= nil and lv >= maxLv)
	e.falta = e.maximo and 0 or max(0, xpMax - xpNow)
	e.ritmo, e.ritmoBase, e.subir, e.motor, e.medido = nil, nil, nil, false, nil
	-- 1.4.8 (C36): primero el ritmo de Alfa, medido cerca de tu nivel.
	-- 1.5.7 (P2): el de N.Experiencia (medido, o el promedio activo de la sesión).
	local X = experiencia()
	if X then
		local r, base = X.Ritmo()
		if r and r > 0 then e.ritmo, e.ritmoBase, e.medido = r, base, true end
	else
		local medido, medidoBase = S.Medir()
		if medido then
			e.ritmo, e.ritmoBase, e.medido = medido, medidoBase, true
		end
		if not e.ritmo and e.prom > 0 then e.ritmo, e.medido = e.prom, true end
	end
	-- 1.4.8 (C35): sin medida propia, el ritmo sin el descanso sale de la parte
	-- de la sesión que fue descanso.
	if e.ritmo and not e.ritmoBase then
		local parte = e.xp > 0 and e.descansoXP / e.xp or 0
		e.ritmoBase = e.ritmo * (1 - min(0.5, parte))
	end
	if not e.subir and not e.maximo and e.ritmo and e.ritmo > 0 then e.subir = e.falta / e.ritmo * 3600 end
	return e
end

-- Una sesión del diario (o la de ahora) en una línea corta.
-- Lo logrado en una sesión, sin la duración: "+9,546 XP · 8 misiones · +1 94 · 3 muertes"
-- (o nil si no hubo nada).
-- 1.4.8 (C35): «+12,340 XP (2,100 de tu descanso)».
local function textoXP(s)
	local xp = tonumber(s.xp) or 0
	if xp <= 0 then return nil end
	local bono = min(xp, tonumber(s.bono) or tonumber(s.descansoXP) or 0)
	if bono >= 1 then return format(L["+%s XP (%s de tu descanso)"], miles(xp), miles(bono)) end
	return "+" .. miles(xp) .. " XP"
end
S.TextoXP = textoXP

-- 1.8.3 (17): el oro explicado por partes. s = la sesión de ahora o una del diario. -> «Vino de: misiones 3 de plata,
-- subasta 1 de oro.», «Se fue en: reparar 20 de plata.» (nil: nada que decir). Las partes más grandes primero, hasta 3.
local NOMBRE_GANA = { mision = "misiones [oro]", botin = "botín [oro]", venta = "ventas al comerciante [oro]",
	subasta = "subasta [oro]", deposito = "depósito devuelto [oro]", correo = "correo [oro]", otro = "otros [oro]" }
local NOMBRE_GASTA = { reparar = "reparar [oro]", entrenar = "entrenar [oro]", vuelo = "vuelos [oro]", compra = "compras [oro]",
	subasta = "subasta [oro]", deposito = "depósito de la subasta [oro]", correo = "correo [oro]", otro = "otros [oro]" }
local function listaPartes(t, nombres)
	if type(t) ~= "table" then return nil, 0 end
	local l, total = {}, 0
	for k, v in pairs(t) do
		v = tonumber(v) or 0
		if v > 0 then l[#l + 1] = { k, v } total = total + v end
	end
	if #l == 0 then return nil, 0 end
	table.sort(l, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
	local out = {}
	for i = 1, math.min(3, #l) do out[i] = format("%s %s", L[nombres[l[i][1]] or "otros [oro]"], N.DineroTexto(l[i][2], true)) end
	return table.concat(out, ", "), total
end
function S.OroPartes(s)
	if type(s) ~= "table" then return nil end
	local vino = listaPartes(s.gana, NOMBRE_GANA)
	local fue = listaPartes(s.gasta, NOMBRE_GASTA)
	local a = vino and format(L["Vino de: %s."], vino) or nil
	local b = fue and format(L["Se fue en: %s."], fue) or nil
	if a and b then return a .. " " .. b, a, b end
	return a or b, a, b
end
-- (lo explicado: cuánto de lo que entró y salió tiene su parte; para el banco y la prueba de la mejora)
function S.OroExplicado(s)
	if type(s) ~= "table" then return 0, 0 end
	local suma = 0
	for _, t in ipairs({ s.gana, s.gasta }) do
		for k, v in pairs(type(t) == "table" and t or {}) do if k ~= "otro" then suma = suma + (tonumber(v) or 0) end end
	end
	local todo = 0
	for _, t in ipairs({ s.gana, s.gasta }) do
		for _, v in pairs(type(t) == "table" and t or {}) do todo = todo + (tonumber(v) or 0) end
	end
	return suma, todo
end

-- «≈ 12,340»: lo medido es una estimación.
function S.Aprox(s) return "\226\137\136 " .. tostring(s) end

function S.Logros(s)
	local parts = {}
	parts[#parts + 1] = textoXP(s)
	local nv = tonumber(s.niveles) or 0
	if nv > 0 then parts[#parts + 1] = nv == 1 and L["1 nivel"] or format(L["%d niveles"], nv) end
	local mis = tonumber(s.misiones) or 0
	if mis > 0 then parts[#parts + 1] = mis == 1 and L["1 misión"] or format(L["%d misiones"], mis) end
	local oro = tonumber(s.oro) or 0
	if oro ~= 0 then parts[#parts + 1] = (oro > 0 and "+" or "") .. N.Dinero(oro) end
	local mu = tonumber(s.muertes) or 0
	if mu > 0 then parts[#parts + 1] = mu == 1 and L["1 muerte"] or format(L["%d muertes"], mu) end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end

function S.Texto(s)
	local parts = { N.Duracion(s.dur or 0) }
	parts[#parts + 1] = textoXP(s)
	local nv = tonumber(s.niveles) or 0
	if nv > 0 then parts[#parts + 1] = nv == 1 and L["1 nivel"] or format(L["%d niveles"], nv) end
	local mis = tonumber(s.misiones) or 0
	if mis > 0 then parts[#parts + 1] = mis == 1 and L["1 misión"] or format(L["%d misiones"], mis) end
	local oro = tonumber(s.oro) or 0
	if oro ~= 0 then parts[#parts + 1] = (oro > 0 and "+" or "") .. N.Dinero(oro) end
	local mu = tonumber(s.muertes) or 0
	if mu > 0 then parts[#parts + 1] = mu == 1 and L["1 muerte"] or format(L["%d muertes"], mu) end
	return table.concat(parts, "  \194\183  ")
end

local function mismoDia(a, b) return a.year == b.year and a.yday == b.yday end

function S.Cuando(ts)
	ts = tonumber(ts) or ahora()
	local t = date("*t", ts)
	local hora = format("%02d:%02d", t.hour, t.min)
	if mismoDia(t, date("*t", ahora())) then return format(L["hoy a las %s"], hora) end
	if mismoDia(t, date("*t", ahora() - 86400)) then return format(L["ayer a las %s"], hora) end
	return format(L["el %s a las %s"], S.Fecha(t), hora)
end

-- El día y el mes en el orden de cada idioma ("14/11", "11/14", "11月14日"...):
-- el orden es parte de la traducción, porque format no deja reordenar huecos.
function S.Fecha(t)
	local s = L["{dia}/{mes}"]:gsub("{dia}", tostring(t.day)):gsub("{mes}", tostring(t.month))
	return s
end

-- "14/11" (o "Hoy") para las etiquetas de la gráfica.
function S.Dia(ts)
	ts = tonumber(ts) or ahora()
	local t = date("*t", ts)
	if mismoDia(t, date("*t", ahora())) then return L["Hoy"] end
	return S.Fecha(t)
end

-- /alfa sesion: la sesión de ahora en el chat.
N.Comando("sesion", function()
	local e = S.Estado()
	N.Imprimir(format(L["Esta sesión: %s"], S.Texto(e)))
	if e.ritmo and e.ritmo > 0 then
		local subir = e.subir and S.Aprox(N.Duracion(e.subir)) or "?"
		N.Imprimir(format(L["Ritmo: %s XP por hora; subes de nivel en %s."], S.Aprox(miles(e.ritmo)), subir))
	end
	local p = S.OroPartes(e) -- 1.8.3 (17)
	if p then N.Imprimir(p) end
end, L["tu sesión de ahora en el chat"], true)
