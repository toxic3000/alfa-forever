-- Alfa - Mazmorras: la vuelta, un solo registro para todo Alfa (1.5.7, P1/P4/P8).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Antes había cuatro «vueltas» con reglas distintas (la del cronómetro, la de
-- los intentos, la de lo aprendido y la corrida de Lya) y todo el seguimiento
-- contaba los jefes vencidos «alguna vez»: al repetir una mazmorra la brújula
-- decía «¡Ya cayeron todos los jefes!» desde la puerta. Ahora hay una sola:
--   * empieza al entrar (Cronometro.lua llama a Vu.Empezar) y sigue si sales a
--     reparar y vuelves antes de media hora, o tras un /reload;
--   * cuenta los jefes que caen EN ESTA VUELTA (Datos.lua, al vencerlos);
--   * se corta con una copia nueva de la instancia (la huella de Cr.Huella) o
--     con un reinicio visto, y se cierra siempre: «completa» (cae el jefe final,
--     o en una de Forever al salir sabiendo que cayeron todos), «a medias» (te
--     fuiste, o entraste a otra) o «sin final conocido» (una de Forever que Alfa
--     aún aprende). Toda vuelta cerrada queda en «Tus vueltas» (Resumen.lua).
-- Contrato completo en docs/notas-1.5.7/vuelta.md. Lo guardado:
--   N.DatosPersonaje("mazmorras").vuelta = { key, inicio, visto, n, h, vencidos = { [jid] = { t, i, enc, intento } },
--     jefes = { { nombre, intento } }, caidas = { [clave] = n }, muertes, wipes, objetos, botin, dano0, cura0, podio0, marcas }
--     1.9.6: y lo que rinde (Vu.MEDIDAS; lo anota Rendir.lua) y `pausa`, los segundos sin estar conectado.
--     y `afuera`, true si ya estuviste afuera desde que empezó (Vu.Renombrar).
--   .vueltaAntes = { [key] = la última de esa mazmorra que se cerró a medias, entera }: si vuelves a esa misma copia, sigue
--     (Vu.Copia). Por mazmorra: las partes del Monasterio comparten copia y vas de una a otra. Hasta Vu.ANTES.
--   N.Datos("mazmorras").sondaCopia[key] = { si, no, ultima }   (P8: lo que el juego dice de tu copia;
--     .sonda es la de la posición, Brujula.lua)
-- Nada secreto, nada en combate que no sea leer tablas, nada se manda a nadie.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, pairs, ipairs, tonumber, tostring, pcall, next = type, pairs, ipairs, tonumber, tostring, pcall, next
local max, min, floor = math.max, math.min, math.floor
local format = string.format

local Vu = {}
M.Vuelta = Vu

local ID = D.ID
Vu.FUERA = 1800   -- media hora afuera (sin verte dentro) y la vuelta se cierra
Vu.CERRADA = 120  -- lo que llega tarde (el intento del jefe final) aún entra a la vuelta recién cerrada
Vu.MINIMO = 180   -- una vuelta sin jefes vencidos y más corta que esto no se guarda en «Tus vueltas»

Vu.REJUNTA = 14400 -- 1.9.6: hasta 4 h después, la misma copia sigue siendo la misma vuelta
Vu.ANTES = 5       -- 1.9.6: cuántas a medias se guardan enteras (una por mazmorra)
-- 1.9.6: lo que se guarda de cada vuelta para saber qué rinde (Rendir.lua dice qué es cada una)
Vu.MEDIDAS = { "xp", "xm", "xe", "oro", "oe", "valor", "nivel" }

local function ahora() return D.Ahora() end
local function reloj() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function prog() return N.DatosPersonaje(ID) end
local function cuenta() return N.Datos(ID) end

local function emitir(que, key, motivo)
	D.Avisar("vuelta")
	if N.Emitir then pcall(N.Emitir, "ALFA_MAZMORRA_VUELTA", que, key, motivo) end
end

-- El registro guardado (sea o no el que cuenta).
local function registro()
	local v = prog().vuelta
	return type(v) == "table" and type(v.key) == "string" and v or nil
end
Vu.Registro = registro

-- ¿La vuelta guardada sigue contando? Menos de media hora sin verte dentro y sin un reinicio visto después.
local function sigue(v, t)
	if type(v) ~= "table" or type(v.key) ~= "string" then return false end
	t = t or ahora()
	local visto = tonumber(v.visto) or tonumber(v.inicio) or 0
	if t - visto >= Vu.FUERA then return false end
	-- (un reinicio en el mismo segundo en que saliste también cuenta: no se reinicia estando dentro)
	local reinicio = tonumber(cuenta().reinicio)
	if reinicio and reinicio >= visto then return false end
	return true
end
Vu.Sigue = sigue

-- 1.9.6: te vimos dentro. Lo que pasaste sin conexión (v.fuera, abajo) solo se descuenta si de verdad volviste.
local function visto(v, t)
	if v.fuera then v.pausa, v.fuera = (tonumber(v.pausa) or 0) + v.fuera, nil end
	v.visto = t or ahora()
end

function Vu.Actual()
	local v = registro()
	if v and sigue(v) then return v end
	return nil
end

-- La vuelta que se cerró completa estando dentro: mientras sigas en esa misma copia (sin reinicio,
-- sin otra copia, menos de media hora afuera) cuenta como «cayeron todos», y un /reload o salir y
-- volver no empiezan otra. N.DatosPersonaje("mazmorras").vueltaCerrada = { key, t, visto, h, vencidos, total }
local function cerradaAqui(key)
	local c = prog().vueltaCerrada
	if type(c) ~= "table" or c.key ~= key then return nil end
	return sigue(c) and c or nil
end
Vu.CerradaAqui = cerradaAqui

-- (dentro de una mazmorra sin registro todavía: una vuelta vacía; solo para leer)
local VACIA = setmetatable({ vencidos = {}, jefes = {}, caidas = {}, vacia = true }, { __newindex = function() end })

function Vu.De(key)
	if type(key) ~= "string" then return nil end
	local v = registro()
	if v and v.key == key and sigue(v) then return v end
	if D.MazmorraActual() == key then return cerradaAqui(key) or VACIA end
	return nil
end

-- Te vimos dentro (Cronometro.lua cada minuto, al salir y al entrar): la vuelta sigue contando.
-- dentro: true si quien llama sabe que estabas dentro (al salir ya no se puede preguntar).
function Vu.Visto(dentro)
	local t = ahora()
	local v = registro()
	if v then visto(v, t) end
	local c = prog().vueltaCerrada
	if type(c) == "table" and (dentro or D.MazmorraActual() == c.key) then c.visto = t end
end

---------------------------------------------------------------------------
-- Empezar y cerrar
---------------------------------------------------------------------------
local cerrada -- { key, vuelta, t (GetTime) }

-- Cuántos jefes cayeron en una vuelta y cuántos tiene la mazmorra (total nil: no se sabe).
local function contar(key, v)
	local vs = type(v) == "table" and type(v.vencidos) == "table" and v.vencidos or {}
	local jefes = D.Jefes(key) or {}
	local n, conocidos, aprendidos, todos = 0, 0, 0, true
	local en = {}
	for _, j in ipairs(jefes) do
		if not j.rol then
			conocidos = conocidos + 1
			en[j.id] = true
			if j.aprendido then aprendidos = aprendidos + 1 else todos = false end
			if vs[j.id] then n = n + 1 end
		end
	end
	-- (lo que cayó y aún no está en la lista: un jefe que se aprende justo ahora)
	for jid in pairs(vs) do if not en[jid] then n = n + 1 end end
	local total, aprendiendo
	if conocidos == 0 or todos then
		local sabido = D.TotalAprendido and D.TotalAprendido(key, true) or nil
		if sabido then
			total = max(sabido, conocidos)
			aprendiendo = conocidos < sabido
		else
			total, aprendiendo = nil, true
		end
	else
		total = conocidos
		if aprendidos > 0 and D.TotalAprendido then total = max(total, D.TotalAprendido(key) or 0) end
		aprendiendo = false
	end
	return n, total, aprendiendo
end

local function numeroDe(key)
	local hs = prog().vueltas
	local h = type(hs) == "table" and hs[key]
	local n = type(h) == "table" and tonumber(h.n) or nil
	if not n then
		local c = M.Crono and M.Crono.Datos and M.Crono.Datos(key)
		n = c and tonumber(c.veces) or 0
	end
	return n + 1
end

-- Empieza (o sigue) la vuelta de key. La de otra mazmorra, o la que ya no cuenta, se cierra antes.
-- inicio: desde cuándo cuenta (de fábrica, ahora). En la copia donde la vuelta ya se completó, no
-- empieza otra (-> nil) hasta un reinicio, otra copia o media hora afuera; forzar: empieza igual.
function Vu.Empezar(key, inicio, forzar)
	if type(key) ~= "string" then return nil end
	local t = ahora()
	local v = registro()
	if v and v.key == key and sigue(v, t) then
		visto(v, t)
		return v
	end
	if v then pcall(Vu.Cerrar, v.key) end
	local c = not forzar and cerradaAqui(key)
	if c then c.visto = t return nil end
	local d = prog()
	d.vueltaCerrada = nil
	d.vuelta = { key = key, inicio = inicio or t, visto = t, n = numeroDe(key), vencidos = {}, jefes = {}, caidas = {},
		xp = 0, xm = 0, oro = 0, valor = 0, nivel = D.Nivel() }
	emitir("empieza", key)
	return d.vuelta
end

local seguirAntes -- (abajo)

-- 1.9.6: ya se sabe en qué parte estás (Partes.lua): la vuelta abierta con la mazmorra entera, o con la parte equivocada,
-- es de esta, si lo que llevas vencido es suyo. Si no, se queda: la de la otra parte se cierra al empezar esta. Igual la de la
-- mazmorra entera sin jefes vencidos si ya saliste desde que empezó: pudo ser otra parte.
function Vu.Renombrar(de, a)
	local d = prog()
	local suyos = {}
	for _, npc in ipairs(M.Partes.De(a) and M.Partes.De(a).jefes or {}) do suyos[tostring(npc)] = true end
	for _, campo in ipairs({ "vuelta", "vueltaCerrada" }) do
		local v = d[campo]
		if type(v) == "table" and v.key == de then
			local vencidos = type(v.vencidos) == "table" and v.vencidos or {}
			local si = next(vencidos) ~= nil or not (v.afuera and M.Partes.Madre(a) == de)
			for jid in pairs(vencidos) do if not suyos[jid] then si = false end end
			if si then
				v.key = a
				if campo == "vuelta" then
					v.n = numeroDe(a)
					-- (al volver sin saberse la parte, la de esta parte se cerró a medias: es la misma)
					if not (v.h and seguirAntes(a, v.h, v)) then emitir("sigue", a) end
				end
			end
		end
	end
end

-- La vuelta de key para escribir en ella (estando dentro, se abre si no la hay). -> v | nil
-- (nil en la copia donde ya se completó: lo que llega tarde va a Vu.Cerrada())
function Vu.Abierta(key)
	key = key or D.MazmorraActual()
	if type(key) ~= "string" then return nil end
	local v = registro()
	if v and v.key == key and sigue(v) then return v end
	if D.MazmorraActual() == key then return Vu.Empezar(key) end
	return nil
end

-- El motivo de cerrar, si no se da: todos sus jefes cayeron (completa), o se sabe cuál es el
-- último y no cayó (a medias), o Alfa aún no sabe cuál es (sin final conocido).
local function motivoDe(key, v)
	local n, total = contar(key, v)
	if total and total > 0 and n >= total then return "completa" end
	local finalSabido = false
	for _, j in ipairs(D.Jefes(key) or {}) do if j.final then finalSabido = true break end end
	return finalSabido and "aMedias" or "sinFinal"
end

-- Lo que se cerró a medias, entero, por si vuelves a esa copia. v nil: ya no hay nada que seguir.
local function guardarAntes(key, v)
	local d = prog()
	if type(d.vueltaAntes) ~= "table" then d.vueltaAntes = {} end
	local de = d.vueltaAntes
	de[key] = v
	local n, vieja, cuando = 0, nil, nil
	for k, a in pairs(de) do
		local t = tonumber(a.visto) or 0
		n = n + 1
		if k ~= key and (not cuando or t < cuando) then vieja, cuando = k, t end
	end
	if n > Vu.ANTES and vieja then de[vieja] = nil end
end

-- -> { seg, motivo, record, antes, primera, vuelta } | nil
function Vu.Cerrar(key, motivo)
	local v = registro()
	if not (v and v.key == key) then return nil end
	local t = ahora()
	local solo = motivo == nil
	motivo = motivo or motivoDe(key, v)
	local vencidos, total = contar(key, v)
	-- (cerrada sola con todos sus jefes vencidos: también cuenta como hecha)
	if solo and motivo == "completa" then D.MarcarHecha(key, "jefe", true) end
	-- Estando dentro (en la vuelta que sigue contando) se cierra ahora; si no, cuando te vimos dentro
	-- por última vez (volver a la misma mazmorra una hora después no suma esa hora).
	local dentro = D.MazmorraActual() == key and sigue(v, t)
	local fin = dentro and t or (tonumber(v.visto) or t)
	local seg = max(1, fin - (tonumber(v.inicio) or fin) - (tonumber(v.pausa) or 0))
	local d = prog()
	guardarAntes(key, motivo ~= "completa" and v.h and v or nil)
	d.vuelta = nil
	-- (completa estando dentro: esa copia sigue «con todos vencidos» mientras sigas en ella)
	d.vueltaCerrada = (motivo == "completa" and dentro) and { key = key, t = t, visto = t, h = v.h, vencidos = v.vencidos,
		total = total, inicio = v.inicio } or nil
	local r = { seg = seg, motivo = motivo }
	if motivo == "completa" then
		if type(d.crono) ~= "table" then d.crono = {} end
		local c = d.crono[key]
		if type(c) ~= "table" then c = { veces = 0 } d.crono[key] = c end
		local antes = c.mejor
		c.veces = (c.veces or 0) + 1
		c.ultima = seg
		local record = not antes or seg < antes
		if record then c.mejor = seg end
		r.record, r.antes, r.primera = record and antes ~= nil, antes, antes == nil
	end
	v.jefes = type(v.jefes) == "table" and v.jefes or {}
	local copia = { key = key, inicio = v.inicio, seg = seg, motivo = motivo, vencidos = vencidos, total = total, n = v.n,
		dano0 = v.dano0, cura0 = v.cura0, podio0 = v.podio0, botin = v.botin, objetos = v.objetos,
		muertes = v.muertes, wipes = v.wipes, jefes = v.jefes, qs = M.Rendir and M.Rendir.PorEntregar(v) or nil }
	for _, k in ipairs(Vu.MEDIDAS) do copia[k] = v[k] end
	r.vuelta = copia
	cerrada = { key = key, vuelta = copia, t = reloj() }
	-- «Tus vueltas»: toda vuelta con algo que contar (Resumen.lua).
	if motivo == "completa" or vencidos > 0 or seg >= Vu.MINIMO then
		local Rs = M.ResumenVuelta
		if Rs and Rs.Guardar then pcall(Rs.Guardar, key, r) end
	end
	D.Avisar("crono")
	emitir("cierra", key, motivo)
	return r
end

function Vu.Cerrada()
	if cerrada and reloj() - cerrada.t < Vu.CERRADA then return cerrada.vuelta, cerrada.key end
	return nil
end

-- Una vuelta guardada que ya no cuenta (estás afuera hace más de media hora, o hubo un reinicio) se cierra.
function Vu.Revisar()
	local c = prog().vueltaCerrada
	if type(c) == "table" and not sigue(c) then prog().vueltaCerrada = nil end
	local v = registro()
	if not v or D.MazmorraActual() == v.key or sigue(v) then return false end
	Vu.Cerrar(v.key)
	return true
end

---------------------------------------------------------------------------
-- Los jefes de esta vuelta
---------------------------------------------------------------------------
local function idDe(key, jefe)
	if type(jefe) == "table" then return jefe.id and tostring(jefe.id) or nil end
	if type(jefe) == "number" then
		local js = D.Jefes(key) or {}
		if jefe >= 1 and jefe <= #js and jefe == floor(jefe) then return js[jefe].id end
	end
	if jefe == nil then return nil end
	return tostring(jefe)
end

local function jefeDe(key, jid)
	for i, j in ipairs(D.Jefes(key) or {}) do
		if j.id == jid then return j, i end
	end
	return nil
end

function Vu.Vencido(key, jefe)
	local v = Vu.De(key)
	if not v then return nil end
	local id = idDe(key, jefe)
	local r = id and type(v.vencidos) == "table" and v.vencidos[id]
	return type(r) == "table" and r or nil
end

-- Cayó un jefe estando dentro: cuenta en esta vuelta. -> true si es nuevo en la vuelta
function Vu.Vencer(key, jefe, enc)
	local id = idDe(key, jefe)
	if not id then return false end
	local v = Vu.Abierta(key)
	-- (en la copia donde ya completaste, un jefe que te saltaste y cae después también cuenta)
	if not v and D.MazmorraActual() == key then v = cerradaAqui(key) end
	if not v then return false end
	if type(v.vencidos) ~= "table" then v.vencidos = {} end
	if v.vencidos[id] then return false end
	local j, i = type(jefe) == "table" and jefe or nil, nil
	if not j then j, i = jefeDe(key, id) end
	v.vencidos[id] = { t = ahora(), i = (j and (j.indice or j.orden)) or i, enc = tonumber(enc) or (j and tonumber(j.encuentro)) or nil }
	-- P8: si al entrar el juego dijo que este jefe ya había caído en tu copia y lo acabas de vencer,
	-- el juego se equivocó (dice lo de otra copia): no se le cree.
	local so = Vu.SondaDe and Vu.SondaDe(key)
	local en = so and so.entrada
	if en and type(en.juego) == "table" and en.juego[id] == 1 and (tonumber(en.t) or 0) >= (tonumber(v.inicio) or 0) - 60 then
		so.no = (tonumber(so.no) or 0) + 1
	end
	visto(v)
	emitir("jefe", key, id) -- (1.9.9: cuál, para los intentos de Perseguir.lua)
	-- P8: lo que el juego dice de tu copia, ya fuera de combate.
	if N.Una then N.Una("mazmorras.sondaJefe", 2, function() N.FueraDeCombate("mazmorras.sondaJefe", function() pcall(Vu.Sonda, key, "jefe") end) end) end
	return true
end

function Vu.Cuenta(key)
	if type(key) ~= "string" then return 0, nil, false end
	return contar(key, Vu.De(key))
end

function Vu.Siguiente(key)
	local v = Vu.De(key)
	local vs = v and type(v.vencidos) == "table" and v.vencidos or {}
	for i, j in ipairs(D.Jefes(key) or {}) do
		if not j.rol and not vs[j.id] then return j, i end
	end
	return nil
end

function Vu.Tiempo()
	local v = Vu.Actual()
	if not v then return nil end
	local fin = (D.MazmorraActual() == v.key) and ahora() or (tonumber(v.visto) or ahora())
	return max(0, fin - (tonumber(v.inicio) or fin) - (tonumber(v.pausa) or 0))
end

function Vu.Record(key)
	local Cr = M.Crono
	return Cr and Cr.Record and Cr.Record(key) or nil
end

function Vu.Misiones(key)
	local Ev = M.EnVivo
	local ms = Ev and Ev.Misiones and Ev.Misiones(key) or {}
	local listas = 0
	for _, m in ipairs(ms) do if m.lista then listas = listas + 1 end end
	return listas, #ms
end

-- 1.7.9 (mejora 49): tus misiones de una mazmorra ANTES de entrar (las de tu registro que los
-- datos de Alfa ponen ahí), para el globo de su entrada. Barato: solo si los datos de Alfa ya
-- están cargados (nunca los carga desde un globo) y nada en pelea. -> { qid, ... } | nil (no se sabe)
function Vu.MisionesTuyas(key)
	if type(key) ~= "string" or (InCombatLockdown and InCombatLockdown()) then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Listo and AD.Listo() and type(AD.Mazmorra) == "function") then return nil end
	local mapa = D.MapaDe and D.MapaDe(key)
	if not mapa then return nil end
	local ok, m = pcall(D.MazmorraDe, AD, key) -- (1.9.6: de una parte, las suyas)
	if not (ok and type(m) == "table" and type(m.misiones) == "table") then return nil end
	local C = N.Cliente
	if not (C and type(C.EnMision) == "function") then return nil end
	local out = {}
	for _, qid in ipairs(m.misiones) do
		local ok2, si = pcall(C.EnMision, qid)
		if ok2 and si == true then out[#out + 1] = qid end
	end
	return out
end

function Vu.Numero(key)
	local v = Vu.De(key)
	if v and not v.vacia and tonumber(v.n) then return v.n end
	return numeroDe(key)
end

function Vu.Historial(key)
	local Rs = M.ResumenVuelta
	local h = Rs and Rs.Historial and Rs.Historial(key)
	return h and h.ultimas or {}
end

-- 1.9.6: volviste a la copia de la vuelta que se había cerrado a medias (te desconectaste o tardaste más de media hora y
-- tu grupo seguía adentro): es la misma. La nueva se junta con ella y su renglón de «Tus vueltas» se quita: ya no eran
-- dos mitades. -> true si la siguió
function seguirAntes(key, h, v)
	local d = prog()
	local a = type(d.vueltaAntes) == "table" and d.vueltaAntes[key]
	if type(a) ~= "table" or a.h ~= h or a == v then return false end
	local antes = tonumber(a.visto) or 0
	local reinicio = tonumber(cuenta().reinicio)
	if ahora() - antes > Vu.REJUNTA or (reinicio and reinicio >= antes) then return false end
	d.vueltaAntes[key] = nil
	local Rs = M.ResumenVuelta
	local u = Rs and Rs.Quitar and Rs.Quitar(key, a) or nil
	-- (lo que se sumó después de cerrarla: una entrega)
	for _, k in ipairs(Vu.MEDIDAS) do if u and u[k] ~= nil then a[k] = u[k] end end
	for _, k in ipairs({ "xp", "xm", "oro", "valor", "objetos", "muertes", "wipes" }) do
		if a[k] ~= nil or (v[k] or 0) ~= 0 then a[k] = (tonumber(a[k]) or 0) + (tonumber(v[k]) or 0) end
	end
	a.pausa = (tonumber(a.pausa) or 0) + (tonumber(v.pausa) or 0) + max(0, (tonumber(v.inicio) or antes) - antes)
	a.fuera, a.visto = nil, ahora()
	for id, x in pairs(v.vencidos or {}) do if not a.vencidos[id] then a.vencidos[id] = x end end
	for c, n in pairs(v.caidas or {}) do a.caidas[c] = (tonumber(a.caidas[c]) or 0) + n end
	a.jefes = type(a.jefes) == "table" and a.jefes or {}
	for _, j in ipairs(v.jefes or {}) do a.jefes[#a.jefes + 1] = j end
	for _, e in ipairs(v.botin or {}) do
		a.botin = a.botin or {}
		if #a.botin < 6 then a.botin[#a.botin + 1] = e end
	end
	d.vuelta = a
	emitir("sigue", key)
	return true
end

-- La huella de la copia (Cronometro.lua, Cr.Huella): otra copia de la misma mazmorra corta la vuelta.
-- desde: cuándo entraste a esta copia.
function Vu.Copia(h, desde)
	if type(h) ~= "string" then return false end
	local key = D.MazmorraActual()
	if not key then return false end
	local v = registro()
	if not (v and v.key == key) then
		-- (la copia donde ya completaste: si esta es otra, empieza una vuelta nueva)
		local c = cerradaAqui(key)
		if not c then return false end
		if not c.h then c.h = h return false end
		if c.h == h then return false end
		prog().vueltaCerrada = nil
		local nv = Vu.Empezar(key, desde)
		if nv then nv.h = h end
		return true
	end
	if not v.h then
		if seguirAntes(key, h, v) then return false end
		v.h = h
		return false
	end
	if v.h == h then return false end
	Vu.Cerrar(key)
	prog().vueltaCerrada = nil
	local nv = Vu.Empezar(key, desde)
	if nv then nv.h = h end
	return true
end

---------------------------------------------------------------------------
-- 1.5.7 (P4): una de Forever cuyo final aún no se sabía: al salir, si Alfa aprendió cuántos
-- jefes tiene y en esta vuelta cayeron todos, cuenta como completa (su tarjeta y su tiempo).
-- -> true si la cerró
---------------------------------------------------------------------------
function Vu.CerrarSiCompleta(key, aprendio)
	local v = registro()
	if not (v and v.key == key and sigue(v)) then return false end
	local n, total = contar(key, v)
	if not (total and total > 0 and n >= total) then return false end
	local primeraVez = D.MarcarHecha(key, "jefe", true)
	local h = D.Hecha(key)
	local Cr = M.Crono
	local r
	if Cr and Cr.Fin then
		local ok, x = pcall(Cr.Fin, key)
		if ok then r = x end
	end
	if not r then return false end
	if type(r.vuelta) == "table" and aprendio and aprendio > 0 then r.vuelta.aprendio = aprendio end
	if M.Anunciar then
		pcall(M.Anunciar, "hecha", key, (primeraVez or not h or (h.veces or 1) <= 1) and 1 or h.veces, r)
	end
	D.Avisar("progreso")
	return true
end

---------------------------------------------------------------------------
-- P8: la sonda del juego. ¿Sabe el juego qué jefes cayeron en tu copia? Solo se lee (pcall, nada
-- secreto, fuera de combate), al entrar y tras cada jefe, y se compara con la vuelta: si dice que
-- sí de jefes que de verdad cayeron (dos veces o más) y nunca se contradice, Alfa la usa al entrar
-- para completar la vuelta (tras un /reload, o si entras a una copia que tu grupo ya empezó).
-- /alfa mazmorras estado lo enseña; /alfa confirmar tiene su punto.
--   Vu.Sonda(key, motivo) -> r | nil    Vu.SondaDe(key) -> { si, no, ultima }    Vu.SondaConfiable() -> bool
---------------------------------------------------------------------------
Vu.SONDA_SI = 2

local function sondas()
	local d = cuenta()
	if type(d.sondaCopia) ~= "table" then d.sondaCopia = {} end
	return d.sondaCopia
end

function Vu.SondaDe(key)
	local s = sondas()[key]
	return type(s) == "table" and s or nil
end

-- (en todas las mazmorras: el juego responde igual en todas)
function Vu.SondaConfiable()
	local si, no = 0, 0
	for _, s in pairs(sondas()) do
		if type(s) == "table" then si, no = si + (tonumber(s.si) or 0), no + (tonumber(s.no) or 0) end
	end
	return si >= Vu.SONDA_SI and no == 0, si, no
end

local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local r = { pcall(f, ...) }
	if not r[1] then return nil end
	return unpack(r, 2, table.maxn(r))
end

function Vu.Sonda(key, motivo)
	if enCombate() then return nil end
	key = key or D.MazmorraActual()
	if type(key) ~= "string" or D.MazmorraActual() ~= key then return nil end
	local mapa = D.MapaDe(key)
	local r = { t = ahora(), motivo = motivo }
	-- El cierre de tu copia: cuánto le queda, cuántos jefes y cuántos vencidos.
	local f = rawget(_G, "GetInstanceLockTimeRemaining")
	if type(f) == "function" then
		local ok, queda, _, tot, hechos = pcall(f)
		if ok then
			r.cierre = { queda = N.LeerNumero(queda), total = N.LeerNumero(tot), vencidos = N.LeerNumero(hechos) }
			local g = rawget(_G, "GetInstanceLockTimeRemainingEncounter")
			local tt = r.cierre.total
			if type(g) == "function" and tt and tt > 0 then
				r.cierreJefes = {}
				for i = 1, min(tt, 40) do
					local _, _, muerto = llamar(g, i)
					if muerto ~= nil and not N.Secreto(muerto) then r.cierreJefes[i] = muerto and 1 or 0 end
				end
			end
		else
			r.cierre = false
		end
	end
	-- C_RaidLocks.IsEncounterComplete(mapa, encuentro): con los números del encuentro de cada jefe, los
	-- de las bases y los del juego de Forever (AlfaDatos.JefesMazmorra, equipo de datos: 2741…).
	local CR = rawget(_G, "C_RaidLocks")
	local jefes = D.Jefes(key) or {}
	if type(CR) == "table" and type(CR.IsEncounterComplete) == "function" and mapa then
		local delJuego = {}
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) == "table" and type(AD.JefesMazmorra) == "function" then
			local ok, jm = pcall(AD.JefesMazmorra, mapa)
			for _, x in ipairs(ok and type(jm) == "table" and jm or {}) do
				if type(x) == "table" and tonumber(x.encuentro) and type(x.juego) == "table" then delJuego[tonumber(x.encuentro)] = x.juego end
			end
		end
		r.juego = {}
		for _, j in ipairs(jefes) do
			local enc = tonumber(j.encuentro)
			if not j.rol and enc then
				local ids = { enc }
				for _, g in ipairs(delJuego[enc] or {}) do if tonumber(g) and tonumber(g) ~= enc then ids[#ids + 1] = tonumber(g) end end
				local alguno, cayo = false, false
				for _, e in ipairs(ids) do
					local si = llamar(CR.IsEncounterComplete, mapa, e)
					if si ~= nil and not N.Secreto(si) then alguno = true if si then cayo = true end end
				end
				if alguno then r.juego[j.id] = cayo and 1 or 0 end
			end
		end
		if not next(r.juego) then r.juego = nil end
	end
	-- C_EncounterJournal.IsEncounterComplete(diario): solo si el juego trae el diario de esta mazmorra.
	local CEJ = rawget(_G, "C_EncounterJournal")
	if type(CEJ) == "table" and type(CEJ.IsEncounterComplete) == "function" then
		local Bj = M.Brujula
		local pines = Bj and Bj.DelJuego and D.MapaUI and D.MapaUI() and Bj.DelJuego(D.MapaUI()) or {}
		for _, e in ipairs(pines) do
			local diario = N.LeerNumero(e.encuentro)
			if diario then
				local si = llamar(CEJ.IsEncounterComplete, diario)
				if si ~= nil and not N.Secreto(si) then
					r.diario = r.diario or {}
					r.diario[diario] = si and 1 or 0
				end
			end
		end
	end
	-- Lo que dice contra lo que de verdad cayó en esta vuelta.
	local s = Vu.SondaDe(key) or { si = 0, no = 0 }
	sondas()[key] = s
	local v = Vu.De(key)
	local vs = v and type(v.vencidos) == "table" and v.vencidos or {}
	for jid, x in pairs(r.juego or {}) do
		local cayo = vs[jid] ~= nil
		if x == 1 and cayo then s.si = (tonumber(s.si) or 0) + 1
		elseif (x == 1) ~= cayo and motivo == "jefe" then s.no = (tonumber(s.no) or 0) + 1 end
	end
	s.ultima = r
	if motivo == "entrar" then s.entrada = { t = r.t, juego = r.juego } end
	return r
end

-- Al entrar: la sonda; y si el juego ya demostró que sabe (y se prendió Vu.USAR_JUEGO), lo que dice
-- que cayó en tu copia cuenta en la vuelta. 1.5.7: apagado hasta que Toxic lo confirme en el juego
-- (/alfa confirmar): en una mazmorra sin cierre, el juego podría decir lo de otra copia.
Vu.USAR_JUEGO = false
function Vu.CompletarDelJuego(key)
	local r = Vu.Sonda(key, "entrar")
	if not (Vu.USAR_JUEGO and r and r.juego and Vu.SondaConfiable()) then return 0 end
	local n = 0
	for jid, x in pairs(r.juego) do
		if x == 1 and not Vu.Vencido(key, jid) then
			local v = Vu.Abierta(key)
			if v then
				local j, i = jefeDe(key, jid)
				v.vencidos[jid] = { t = ahora(), i = j and (j.indice or j.orden) or i, delJuego = true }
				n = n + 1
			end
		end
	end
	if n > 0 then emitir("jefe", key) end
	return n
end

-- /alfa mazmorras estado: tu vuelta y lo que dice el juego de tu copia. -> { línea, ... }
function Vu.Lineas()
	local out = {}
	local v = Vu.Actual()
	if v then
		local n, total = contar(v.key, v)
		local cuantos = total and format(L["%d de %d jefes"], n, total) or format(L["Alfa aprende sus jefes: llevas %d"], n)
		out[#out + 1] = format(L["Tu vuelta en %s: %s, %s."], D.Nombre(v.key) or v.key, N.Duracion(Vu.Tiempo() or 0), cuantos)
	else
		out[#out + 1] = L["No tienes ninguna vuelta abierta."]
	end
	local key = D.MazmorraActual() or (v and v.key)
	local s = key and Vu.SondaDe(key)
	local r = s and s.ultima
	if type(r) == "table" and (r.juego or r.cierre) then
		local si, total = 0, 0
		for _, x in pairs(r.juego or {}) do total = total + 1 if x == 1 then si = si + 1 end end
		local partes = {}
		if total > 0 then partes[#partes + 1] = format(L["%d de %d jefes"], si, total) end
		if type(r.cierre) == "table" and r.cierre.total and r.cierre.total > 0 then
			partes[#partes + 1] = format(L["su cierre cuenta %d de %d"], r.cierre.vencidos or 0, r.cierre.total)
		end
		out[#out + 1] = #partes > 0 and format(L["Lo que dice el juego de tu copia: %s."], table.concat(partes, ", "))
			or L["El juego responde, pero no dice nada de tus jefes aquí."]
	else
		out[#out + 1] = L["El juego aún no dice nada de tu copia aquí."]
	end
	local confia, si, no = Vu.SondaConfiable()
	out[#out + 1] = confia and format(L["Alfa ya confía en lo que dice el juego (%d aciertos)."], si)
		or format(L["Alfa aún comprueba lo que dice el juego (%d aciertos, %d fallos)."], si, no)
	return out
end

if N.Confirmar then
	N.Confirmar("mazmorras", {
		{ id = "vueltaRepetida", area = L["La vuelta"], titulo = L["Repetir una mazmorra cuenta desde cero"],
			texto = L["1. Termina una mazmorra (o vence a unos jefes), sal y reiníciala.\n2. Vuelve a entrar.\nFunciona si: la tarjeta de entrada, la brújula y Misiones dicen 0 vencidos y el primer jefe; al salir a la mitad, la vuelta queda en la página de la mazmorra, en «Tus vueltas»."] },
		{ id = "botinForever", area = L["La vuelta"], titulo = L["Tu botín de Forever en la tarjeta del final"],
			texto = L["1. Termina una mazmorra y recoge algo verde o mejor.\nFunciona si: la tarjeta del final enseña sus íconos y cuenta todo lo que recogiste; en Tu progreso, el botín del grupo no trae cosas grises."] },
		{ id = "sondaCopia", area = L["La vuelta"], titulo = L["¿El juego sabe qué jefes cayeron en tu copia?"],
			texto = L["1. Entra a una mazmorra y vence a dos jefes.\n2. Escribe /alfa mazmorras estado.\nFunciona si: dice lo que el juego sabe de tu copia (cuántos jefes cayeron) y, tras dos jefes, que Alfa ya confía en él. Si dice que el juego no dice nada, Alfa sigue contando solo."] },
	})
end

---------------------------------------------------------------------------
-- Para otros addons (Lya, Hoy): la vuelta abierta, o la recién cerrada (15 min).
---------------------------------------------------------------------------
local function mejorBotin(lista)
	local m
	for _, e in ipairs(type(lista) == "table" and lista or {}) do
		if type(e) == "table" and e.link and (not m or (tonumber(e.q) or 0) > (tonumber(m.q) or 0)) then m = e end
	end
	return m and { link = m.link, q = m.q, id = m.id } or nil
end

function Vu.Publica()
	local v = Vu.Actual()
	local abierta = v ~= nil
	if not v and cerrada and reloj() - cerrada.t < 900 then v = cerrada.vuelta end
	if not v then return nil end
	local key = v.key
	local n, total, aprendiendo
	if abierta then n, total, aprendiendo = contar(key, v) else n, total = v.vencidos, v.total end
	local seg = abierta and Vu.Tiempo() or v.seg
	return { key = key, nombre = D.Nombre(key), mapa = D.MapaDe(key), inicio = tonumber(v.inicio), seg = seg, vencidos = n, total = total,
		aprendiendo = aprendiendo or nil, muertes = tonumber(v.muertes) or 0, mejor = mejorBotin(v.botin),
		objetos = tonumber(v.objetos) or 0, abierta = abierta, motivo = (not abierta) and v.motivo or nil }
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
-- 1.9.6: lo que pasas sin estar conectado no es tiempo de la vuelta. Al salir del juego se anota cuándo; al volver a
-- entrar (inicial: no un /reload) se sabe cuánto fue. Si el juego se cerró de golpe, cuenta desde que te vio dentro.
N.Evento("PLAYER_LOGOUT", function()
	local v = registro()
	if v then v.salio = ahora() end
end)
N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial)
	local v = registro()
	if not v then return end
	if inicial == true then
		v.fuera = (tonumber(v.fuera) or 0) + max(0, ahora() - (tonumber(v.salio) or tonumber(v.visto) or ahora()))
	end
	v.salio = nil
	if not D.MazmorraActual() then v.afuera = true end
end)

-- Afuera: una vuelta que se quedó abierta se cierra a la media hora (o al entrar al juego, si ya pasó).
N.Evento("PLAYER_ENTERING_WORLD", function()
	if not N.Una then return end
	N.Una("mazmorras.vueltaRevisar", 6.5, function() -- (1.8.8: aparte del podio)
		N.FueraDeCombate("mazmorras.vueltaRevisar", function()
			if D.MazmorraActual() then return end
			pcall(Vu.Revisar)
			local v = registro()
			if v then
				local quedan = Vu.FUERA - (ahora() - (tonumber(v.visto) or ahora())) + 5
				N.Una("mazmorras.vueltaFuera", max(5, quedan), function()
					N.FueraDeCombate("mazmorras.vueltaFuera", function() pcall(Vu.Revisar) end)
				end)
			end
		end)
	end)
end)

-- (la vuelta de los intentos de antes ya vive en la vuelta)
if N.AlConectar then
	N.AlConectar(function()
		local p = prog()
		if p.vueltaIntentos ~= nil then p.vueltaIntentos = nil end
		local de = type(p.vueltaAntes) == "table" and p.vueltaAntes or {}
		for k, a in pairs(de) do
			if type(a) ~= "table" or a.key ~= k or ahora() - (tonumber(a.visto) or 0) > Vu.REJUNTA then de[k] = nil end
		end
		p.vueltaAntes = next(de) and de or nil
	end)
end
