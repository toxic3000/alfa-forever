-- Alfa - Inicio: «¿Cuánto tiempo tienes?», el plan de tu rato de juego
-- (toxic3000 / La Jauría). GPL-3.0. -- 1.2.9
--
-- Lo de «Una hora de caza» (AlfaRuta.UnaHora, 1.2.7), pero para el tiempo
-- que tú digas (30 min, 1 h, 2 h u otro, inicio.horaMin): Alfa arma un plan
-- completo en pasos con sus minutos, por tu ritmo de verdad:
--   1. entregar las misiones listas (AlfaRuta.Listas);
--   2. cerrar las de tu zona (las de tu registro bajo el encabezado de tu zona);
--   3. una mazmorra para tu nivel si cabe (AlfaMazmorras.Recomendada);
--   4. un rato de recolección si tienes Minería, Herboristería o Desuello;
--   5. lo que sobre, tu guía (o recoger misiones nuevas);
--   6. y al final, entregar lo que terminaste.
-- El ritmo: los minutos por misión de tu diario (las sesiones con misiones
-- entregadas) y los minutos por paso de tu guía (AlfaRuta.Estimado); sin
-- datos, unos minutos por misión de siempre (MIN_MISION).
--
-- «Empezar» guarda el plan (por personaje, N.DatosPersonaje("inicio").hora)
-- y lleva la flecha al primer paso con la API de la ruta; «Siguiente» lo da
-- por hecho y lleva al que sigue. Un paso de entregar o de tu zona se da por
-- hecho solo cuando ya no queda nada (inicio.horaAuto): sale un aviso con
-- «Llévame» (la flecha la pone tu clic, nunca un avance solo).
--
--   M.Tiempo.Armar(minutos) -> plan { total, pasos = { { tipo, min, titulo, texto, icono, n, key } }, ritmo }
--   M.Tiempo.Empezar(plan), .Siguiente(), .Dejar(), .Actual() -> plan en curso | nil
--   M.Tiempo.Ir(paso)             la acción de un paso (la flecha)
--   M.Tiempo.MinPorMision() -> minutos, fuente ("diario" | "guia" | "normal")
--   mensaje INICIO_HORA cuando el plan cambia

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local num, texto = M.num, M.texto

local type, ipairs, pairs, pcall, tonumber, tostring, format = type, ipairs, pairs, pcall, tonumber, tostring, string.format
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local T = {}
M.Tiempo = T

T.MIN_MISION = 6    -- minutos por misión sin datos
T.FINAL = 5         -- minutos de la entrega del final
T.OPCIONES = { 30, 60, 120 }

local function on(clave) return N.Get("inicio", clave) and true or false end
local function combate() return InCombatLockdown and InCombatLockdown() and true or false end
local function nivel() return num(UnitLevel and UnitLevel("player")) or 1 end
local function ahora() return time() end
local function db() return N.DatosPersonaje("inicio") end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
	N.Error(a)
	return nil
end

local function deRuta(nombre)
	local R0 = rawget(_G, "AlfaRuta")
	local fn = type(R0) == "table" and R0[nombre]
	return type(fn) == "function" and fn or nil
end

local function mazmorras()
	local Mz = rawget(_G, "AlfaMazmorras")
	return type(Mz) == "table" and Mz or nil
end

-- "45 min", "1 h", "1 h 30 min"
-- 1.3.7: el mismo formato que todo Alfa (N.Duracion, 101).
function T.Minutos(m)
	m = floor((tonumber(m) or 0) + 0.5)
	return N.Duracion(m * 60, true)
end

---------------------------------------------------------------------------
-- Tu ritmo
---------------------------------------------------------------------------

function T.MinPorMision()
	local S = M.Sesion
	local dur, mis = 0, 0
	if S then
		local lista = S.Sesiones()
		for k = #lista, max(1, #lista - 9), -1 do
			local s = lista[k]
			local m = tonumber(s.misiones) or 0
			if m > 0 then
				-- 1.3.7: sin el rato en la subasta, en mazmorras, ausente o en vuelo (119).
				dur, mis = dur + max(0, (tonumber(s.dur) or 0) - (tonumber(s.pausa) or 0)), mis + m
			end
		end
		local e = S.Estado()
		if (e.misiones or 0) > 0 then dur, mis = dur + max(0, (e.dur or 0) - (e.pausa or 0)), mis + e.misiones end
	end
	if mis >= 5 and dur > 0 then
		return max(2, min(20, dur / 60 / mis)), "diario"
	end
	-- Los pasos de tu guía: unos 3 pasos por misión (tomar, hacer, entregar).
	-- (1.5.5: una guía de oficio no tiene misiones: su tiempo —AlfaRuta.Estimado, de F1— es de
	-- fabricar y juntar; dividirlo entre sus pasos no dice nada de tus misiones. Con ella, de siempre.)
	local oficio = deRuta("PorcentajeOficio")
	if oficio and llamar(oficio) ~= nil then return T.MIN_MISION, "normal" end
	local est = deRuta("Estimado")
	-- 1.5.6 (G4, pedido del equipo 5): el 2.º valor son los minutos de caza («Llega a nivel N»,
	-- sin misión): se restan, o inflaban los minutos por misión. (Nada de `x and f()`: deja un solo valor.)
	local m, caza
	if est then m, caza = llamar(est) end
	m, caza = tonumber(m), tonumber(caza) or 0
	if m and caza > 0 then m = m - caza end
	local Gu = N.Guia -- 1.5.0: del motor de guías propio
	if m and m > 0 and Gu then
		local hechos, todos = Gu.Avance()
		local quedan = todos - hechos
		if quedan > 0 then return max(2, min(20, m / quedan * 3)), "guia" end
	end
	return T.MIN_MISION, "normal"
end

---------------------------------------------------------------------------
-- Qué hay
---------------------------------------------------------------------------

local function listas()
	local f = deRuta("Listas")
	return f and num((llamar(f))) or 0
end
T.Listas = listas

local function zonaActual()
	for _, fn in ipairs({ rawget(_G, "GetRealZoneText"), rawget(_G, "GetZoneText") }) do
		if type(fn) == "function" then
			local ok, z = pcall(fn)
			z = ok and texto(z) or nil
			if z and z ~= "" then return z end
		end
	end
	return nil
end

T.ZonaActual = zonaActual

-- Las de tu registro sin terminar bajo el encabezado de una zona (sin zona: la
-- tuya de ahora). 1.3.1: el paso «Cierra misiones de esta zona» guarda la suya
-- (p.zona), así que contar las de otra zona ya no lo da por hecho.
function T.EnZona(zona)
	local QL = C_QuestLog
	local Cp = N.Cliente
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return 0 end
	zona = zona or zonaActual()
	if not zona then return 0 end
	local ok, n = pcall(QL.GetNumQuestLogEntries)
	n = ok and num(n) or 0
	local enZona, cuenta = false, 0
	-- 1.4.7 (C25): la zona de cada misión la dicen los datos de Alfa
	-- (AlfaRuta.MisionEnZona: su área o dónde anda lo que pide); el encabezado
	-- del registro solo vale para las que Alfa no conoce.
	local R = rawget(_G, "AlfaRuta")
	local deZona = type(R) == "table" and type(R.MisionEnZona) == "function" and R.MisionEnZona or nil
	for i = 1, n do
		local okI, info = pcall(QL.GetInfo, i)
		if okI and type(info) == "table" then
			if info.isHeader then
				enZona = texto(info.title) == zona
			elseif not info.isHidden then
				local q = num(info.questID)
				local dentro = enZona
				if q and deZona then
					local okZ, s = pcall(deZona, q, zona)
					if okZ and s ~= nil then dentro = s end
				end
				local lista = dentro and q and type(Cp) == "table" and type(Cp.ListaParaEntregar) == "function" and Cp.ListaParaEntregar(q)
				if dentro and q and q > 0 and not lista then cuenta = cuenta + 1 end
			end
		end
	end
	return cuenta
end

-- La mazmorra para tu nivel y cuánto dura: { key, nombre, min }, o nil.
function T.Mazmorra()
	-- Los datos de las mazmorras vienen del Codex: nunca se piden peleando.
	if combate() then return nil end
	local Mz = mazmorras()
	if not (Mz and type(Mz.Recomendada) == "function") then return nil end
	local d = llamar(Mz.Recomendada)
	if type(d) ~= "table" or type(d.key) ~= "string" or d.modo == "pronto" then return nil end
	local jefes
	-- 1.5.0: la lista de mazmorras de Alfa (N.Mazmorras), sin el diario del motor.
	for _, x in ipairs(N.Mazmorras and N.Mazmorras() or {}) do
		if x.key == d.key then jefes = tonumber(x.jefes) end
	end
	local m = jefes and max(45, min(120, 20 + jefes * 8)) or 60
	return { key = d.key, nombre = texto(d.nombre) or d.key, min = m }
end

-- Las de recolección que sabes: { nombre } o nil (la primera que sabes).
local RECOLECCION = {
	{ id = "mineria", nombre = L["Minería"], hechizos = { 2575, 2576, 3564, 10248, 2580 } },
	{ id = "hierbas", nombre = L["Herboristería"], hechizos = { 2366, 2368, 3570, 11993, 2383 } },
	{ id = "desuello", nombre = L["Desuello"], hechizos = { 8613, 8617, 8618, 10768 } },
}
T.RECOLECCION = RECOLECCION

function T.Recoleccion()
	local f = rawget(_G, "IsPlayerSpell") or rawget(_G, "IsSpellKnown")
	if type(f) ~= "function" then return nil end
	for _, r in ipairs(RECOLECCION) do
		for _, id in ipairs(r.hechizos) do
			local ok, si = pcall(f, id)
			if ok and si then return r end
		end
	end
	return nil
end

-- 1.5.0: del motor de guías propio. 1.5.6 (B8): con un paso para ti ahora (el
-- mismo que pinta la tarjeta de Hoy). Antes bastaba una guía abierta y Hoy se
-- contradecía: «Esta guía no tiene un paso para ti ahora» y justo debajo
-- «Sigue tu guía · 55 min». Sin paso, el plan dice «Recoge misiones nuevas».
local function hayGuia()
	local G = N.Guia
	if not (G and G.Hay and G.Hay()) then return false end
	if G.PasoVivo and G.PasoVivo() then return true end
	-- (sin paso vivo, la tarjeta enseña el que miras mientras no termines: igual aquí)
	local hechos, total = 0, 0
	if G.Avance then hechos, total = G.Avance() end
	if total > 0 and hechos >= total then return false end
	local i = G.Indice and G.Indice()
	return i ~= nil and G.Vista ~= nil and G.Vista(i) ~= nil
end
T.HayGuia = hayGuia

---------------------------------------------------------------------------
-- El plan
---------------------------------------------------------------------------

local ICONO = { entregar = "ic-exito", zona = "ic-misiones", mazmorra = "ic-mazmorra", recolectar = "ic-recoleccion",
	guia = "ic-ruta", recoger = "ic-misiones", final = "ic-exito" }

-- Los textos de un paso (se arman al mostrarlo: así salen en el idioma de ahora).
function T.Textos(p)
	local t, n = p.tipo, p.n or 0
	if t == "entregar" then
		return L["Entrega tus misiones listas"], n == 1 and L["1 lista: la flecha te lleva"] or format(L["%d listas: la flecha te lleva por el camino más corto"], n)
	elseif t == "zona" then
		-- 1.3.2: con el nombre de su zona (el paso lo guarda desde la 1.3.1).
		local titulo = p.zona and format(L["Cierra misiones de %s"], p.zona) or L["Cierra misiones de esta zona"]
		return titulo, n == 1 and L["1 de tu registro aquí cerca"] or format(L["%d de tu registro aquí cerca"], n)
	elseif t == "mazmorra" then
		return format(L["Mazmorra: %s"], p.nombre or "?"), L["La de tu nivel. Antes, revisa que lleves todo."]
	elseif t == "recolectar" then
		return format(L["Recolecta: %s"], p.nombre or ""), L["Una vuelta de recolección en tu zona"]
	elseif t == "guia" then
		return L["Sigue tu guía"], n > 0 and format(L["Unos %d pasos a tu ritmo"], n) or L["Avanza en tu guía con la flecha"]
	elseif t == "recoger" then
		return L["Recoge misiones nuevas"], L["Las de tu ruta que tienes cerca"]
	elseif t == "final" then
		return L["Entrega lo que terminaste"], L["Para cerrar tu rato con todo cobrado"]
	end
	return tostring(t), nil
end

-- (1.7.9, 19: «Cómo voy» arma el plan de tu hora y, en el mismo cuadro, «Para ti» el de 30 min: las misiones de la zona
-- y la mazmorra de tu nivel son las mismas. Se guardan unos segundos.)
local memoArmar = { t = -1e9 }
function T.Armar(total)
	total = max(15, floor(tonumber(total) or tonumber(N.Get("inicio", "horaMin")) or 60))
	local mpm, fuente = T.MinPorMision()
	local pasos = {}
	local final = total >= 45 and T.FINAL or 0
	local resto = total - final
	local function agregar(p)
		p.min = max(1, floor(p.min + 0.5))
		p.icono = ICONO[p.tipo]
		pasos[#pasos + 1] = p
		resto = resto - p.min
	end
	-- 1. Lo que ya está listo: entregarlo primero.
	-- (1.7.9, 19: entre parte y parte, N.Respiro: la página «Cómo voy» que se arma de antemano a los 20 s hacía todo
	-- este plan de un jalón: 49-58 ms en el juego. Fuera de un trabajo por partes no hace nada.)
	local nl = listas()
	N.Respiro()
	if nl > 0 then agregar({ tipo = "entregar", n = nl, min = min(resto, max(3, ceil(nl * 1.5) + 2)) }) end
	-- 2. Lo de esta zona (con su nombre: el paso es de esta zona, no de la que pises luego).
	local zona = zonaActual()
	local ya = memoArmar
	local reloj = GetTime and GetTime() or 0
	local reciente = reloj - ya.t < 3 and reloj >= ya.t and ya.zona == zona
	local nz = reciente and ya.nz or (zona and T.EnZona(zona) or 0)
	N.Respiro()
	if nz > 0 and resto >= 5 then
		local cabe = max(1, floor(resto * 0.6 / mpm))
		local n = min(nz, cabe)
		agregar({ tipo = "zona", n = n, zona = zona, min = min(resto, max(5, n * mpm)) })
	end
	-- 3. Una mazmorra, si cabe.
	local mz
	if reciente then
		mz = ya.mz
	else
		N.OtroCuadro() -- (la mazmorra de tu nivel recorre la lista de mazmorras: en un cuadro propio)
		mz = T.Mazmorra()
		N.Respiro()
		memoArmar = { t = reloj, zona = zona, nz = nz, mz = mz }
	end
	if mz and resto >= mz.min then agregar({ tipo = "mazmorra", key = mz.key, nombre = mz.nombre, min = mz.min }) end
	-- 4. Un rato de recolección.
	local rec = T.Recoleccion()
	if rec and resto >= 25 then agregar({ tipo = "recolectar", prof = rec.id, nombre = rec.nombre, min = resto >= 50 and 20 or 15 }) end
	-- 5. Lo que sobra: tu guía, o recoger misiones nuevas.
	if resto >= 8 then
		if hayGuia() then
			agregar({ tipo = "guia", n = floor(resto / mpm * 3), min = resto })
		else
			agregar({ tipo = "recoger", min = resto })
		end
	end
	-- 6. Y al final, entregar lo que terminaste.
	if final > 0 then
		resto = resto + final
		agregar({ tipo = "final", min = resto })
	end
	local usado = 0
	for _, p in ipairs(pasos) do usado = usado + p.min end
	return { total = total, usado = usado, pasos = pasos, ritmo = mpm, fuente = fuente }
end

---------------------------------------------------------------------------
-- En marcha
---------------------------------------------------------------------------

local function avisarCambio()
	N.Emitir("INICIO_HORA")
	if M.Pagina and M.Pagina.Relayout then M.Pagina.Relayout() end
end

function T.Actual()
	local h = db().hora
	if type(h) ~= "table" or type(h.pasos) ~= "table" or #h.pasos == 0 then return nil end
	-- Un plan muy viejo (otro día, o el doble de su tiempo) ya no sigue.
	local t0 = tonumber(h.t0) or 0
	if ahora() - t0 > max(h.total * 2, h.total + 60) * 60 then
		-- 1.3.3: deja una nota en Hoy (antes se iba sin decir nada).
		db().horaVencida = { total = tonumber(h.total) or 60, hechos = max(0, (tonumber(h.i) or 1) - 1), pasos = #h.pasos, t = ahora() }
		db().hora = nil
		return nil
	end
	h.i = max(1, min(tonumber(h.i) or 1, #h.pasos))
	return h
end

-- Los minutos que llevas en el plan.
function T.Llevas(h)
	h = h or T.Actual()
	if not h then return 0 end
	return max(0, floor((ahora() - (tonumber(h.t0) or ahora())) / 60))
end

-- La acción de un paso: la flecha a donde toca (desde el clic del jugador).
function T.Ir(p)
	if type(p) ~= "table" then return end
	if combate() then
		N.FueraDeCombate("inicio.horaIr", function() T.Ir(p) end)
		return
	end
	local t = p.tipo
	if t == "entregar" or t == "final" then
		-- 1.3.7: la misma manera de entregar que en todo Alfa (AlfaRuta.Entregar, 86).
		local f = deRuta("Entregar") or deRuta("Liberar")
		if f then llamar(f, "listas") end
	elseif t == "zona" then
		-- 1.3.2: en otra zona, «Llévame» armaría las misiones de esa: primero hay que volver.
		local aqui = zonaActual()
		if p.zona and aqui and aqui ~= p.zona then
			K.Aviso({ titulo = format(L["Vuelve a %s"], p.zona), icono = "ic-misiones", tono = "aviso", duracion = 8,
				texto = format(L["Este paso es para cerrar tus misiones de %s. Cuando estés allá, «Llévame» te lleva a cada una."], p.zona) })
			return
		end
		local f = deRuta("Liberar")
		if f then llamar(f, "zona") end
	elseif t == "mazmorra" then
		local Mz = mazmorras()
		if Mz and type(Mz.Preparar) == "function" then llamar(Mz.Preparar, p.key)
		elseif Mz and type(Mz.Abrir) == "function" then llamar(Mz.Abrir, p.key) end
	elseif t == "recolectar" then
		if N.ModuloPorId("recoleccion") then N.Abrir("recoleccion") end
	elseif t == "guia" then
		if N.Ajuste("nav.arrow") == false then N.PonerAjuste("nav.arrow", true) end
		if N.EmpezarRuta then N.EmpezarRuta() else N.Emitir("SHOW_FRAME") end
	elseif t == "recoger" then
		local f = deRuta("Recoger")
		if f then llamar(f) end
	end
end

-- 1.3.3: el plan que venció sin terminar: -> { total, hechos, pasos, t } | nil
function T.Vencido()
	local v = db().horaVencida
	return type(v) == "table" and tonumber(v.pasos) and v or nil
end

-- «Tu plan de 1 h quedó sin terminar: llevabas 3 de 6 pasos.»
function T.TextoVencido(v)
	v = v or T.Vencido()
	if not v then return nil end
	return format(L["Tu plan de %s quedó sin terminar: llevabas %d de %d pasos."], T.Minutos(v.total), tonumber(v.hechos) or 0, tonumber(v.pasos) or 0)
end

function T.OlvidarVencido()
	db().horaVencida = nil
	avisarCambio()
end

function T.Empezar(plan)
	plan = plan or T.Armar()
	if type(plan) ~= "table" or #plan.pasos == 0 then return false end
	db().horaVencida = nil
	local S = M.Sesion
	local copia = { total = plan.total, t0 = ahora(), i = 1, pasos = {},
		misiones0 = S and (num(S.Actual().misiones) or 0) or 0, xp0 = S and (num(S.Actual().xp) or 0) or 0 }
	for i, p in ipairs(plan.pasos) do
		copia.pasos[i] = { tipo = p.tipo, min = p.min, n = p.n, key = p.key, nombre = p.nombre, prof = p.prof, zona = p.zona }
	end
	db().hora = copia
	avisarCambio()
	T.Ir(copia.pasos[1])
	return true
end

function T.Dejar()
	db().hora = nil
	avisarCambio()
end

local function terminar(h)
	local S = M.Sesion
	local mis = S and max(0, (num(S.Actual().misiones) or 0) - (h.misiones0 or 0)) or 0
	db().hora = nil
	avisarCambio()
	local txt = format(L["Cumpliste tu plan en %s."], T.Minutos(T.Llevas(h)))
	if mis > 0 then txt = txt .. " " .. (mis == 1 and L["Entregaste 1 misión."] or format(L["Entregaste %d misiones."], mis)) end
	K.Aviso({ titulo = L["¡Plan cumplido!"], lobo = "aullando", tono = "exito", texto = txt, duracion = 8, detalle = true })
end

-- El paso de ahora, hecho: al siguiente (con ir = true, la flecha va ahí).
function T.Siguiente(ir)
	local h = T.Actual()
	if not h then return false end
	h.pasos[h.i].hecho = true
	if h.i >= #h.pasos then
		terminar(h)
		return true
	end
	h.i = h.i + 1
	avisarCambio()
	if ir ~= false then T.Ir(h.pasos[h.i]) end
	return true
end

-- Un paso que se cumple solo (ya no quedan listas, o ya cerraste tu zona):
-- un aviso con el que sigue; la flecha la pone el clic.
local function revisarSolo()
	local h = T.Actual()
	if not h or not on("horaAuto") then return end
	local p = h.pasos[h.i]
	-- 1.3.1: el de tu zona solo se da por hecho estando en ella (antes, al ir a
	-- otra zona contaba las de la nueva, 0, y lo daba por hecho).
	if p.tipo == "zona" and p.zona and zonaActual() ~= p.zona then return end
	local hecho = ((p.tipo == "entregar" or p.tipo == "final") and listas() == 0) or (p.tipo == "zona" and T.EnZona(p.zona) == 0)
	if not hecho then return end
	local ultimo = h.i >= #h.pasos
	T.Siguiente(false)
	if ultimo then return end
	local sig = T.Actual()
	if not sig then return end
	local q = sig.pasos[sig.i]
	local titulo, txt = T.Textos(q)
	K.Aviso({ titulo = format(L["Listo. Ahora: %s"], titulo), texto = txt, icono = q.icono or ICONO[q.tipo] or "ic-reloj", duracion = 10,
		accion = { texto = L["Llévame"], alClic = function() T.Ir(q) end } })
end
T.RevisarSolo = revisarSolo

local pendiente = false
local function revisarPronto()
	if pendiente then return end
	pendiente = true
	N.Despues(1.5, function()
		pendiente = false
		N.FueraDeCombate("inicio.horaSolo", revisarSolo)
	end)
end

N.Evento("QUEST_TURNED_IN", revisarPronto)
N.Evento("QUEST_LOG_UPDATE", revisarPronto)
