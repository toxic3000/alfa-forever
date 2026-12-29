-- Alfa - Inicio: «¿Cuánto tiempo tienes?», el plan de tu rato de juego
-- (toxic3000 / La Jauría). GPL-3.0. -- 1.2.9
--
-- Alfa arma un plan en pasos con sus minutos para el tiempo que tú digas (30 min, 1 h, 2 h u otro, inicio.horaMin):
--   1. entregar las misiones listas (AlfaRuta.Listas);
--   2. tu tanda, del tamaño del rato que queda (AlfaRuta.Tanda);
--   3. una mazmorra para tu nivel si cabe (AlfaMazmorras.Recomendada);
--   4. un rato de recolección si tienes Minería, Herboristería o Desuello;
--   5. si hubo mazmorra, entregar lo que terminaste.
--
-- 1.9.5 (5): un solo plan. Este llevaba su propia cuenta de las misiones de tu zona y de los minutos por misión, y la
-- tanda, otra: con el mismo rato decían cosas distintas. Ahora las misiones, su orden y sus minutos los pone la tanda; aquí
-- queda lo que ella no hace: la mazmorra, la recolección, llevar la cuenta del rato y lo que sigue. Donde no se puede armar
-- una (nivel más alto, adentro, o no hay nada a la mano), van tu guía, las de tu registro o misiones nuevas, como antes.
-- Aquí no se piensa nada al pintar: la tanda se arma en el fondo, y mientras el paso dice qué va a hacer.
--
-- «Empezar» guarda el plan (por personaje, N.DatosPersonaje("inicio").hora) y lleva la flecha al primer paso;
-- «Siguiente» lo da por hecho y lleva al que sigue. Entregar se da por hecho solo cuando ya no queda nada
-- (inicio.horaAuto): sale un aviso con «Llévame» (la flecha la pone tu clic, nunca un avance solo). La tanda, al acabarla:
-- su propio aviso dice lo que sigue (T.TrasTanda).
--
--   M.Tiempo.Armar(minutos) -> plan { total, usado, pasos = { { tipo, min, icono, n, key } } }
--   M.Tiempo.Empezar(plan), .Siguiente(), .Dejar(), .Actual() -> plan en curso | nil
--   M.Tiempo.Ir(paso)             la acción de un paso (la flecha)
--   M.Tiempo.Pensar(plan)         pide la tanda de ese plan en el fondo (si «Para ti» ya está al día; si no, espera tu clic)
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

T.FINAL = 5         -- minutos de la entrega del final
T.OPCIONES = { 30, 60, 120 }

local function on(clave) return N.Get("inicio", clave) and true or false end
local function combate() return InCombatLockdown and InCombatLockdown() and true or false end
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
-- Qué hay
---------------------------------------------------------------------------

local function listas()
	local f = deRuta("Listas")
	return f and num((llamar(f))) or 0
end
T.Listas = listas

-- La tanda, si aquí se puede armar una.
local function tanda()
	local R0 = rawget(_G, "AlfaRuta")
	local Ta = type(R0) == "table" and R0.Tanda
	return type(Ta) == "table" and Ta.Puede and Ta.Puede() and Ta or nil
end

-- Las de tu registro sin terminar.
local function porTerminar()
	local Cp = N.Cliente
	local n = Cp and Cp.MisionesDelDiario and #Cp.MisionesDelDiario() or 0
	return max(0, n - listas())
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

local ICONO = { entregar = "ic-exito", tanda = "ic-ruta", registro = "ic-misiones", mazmorra = "ic-mazmorra", recolectar = "ic-recoleccion",
	guia = "ic-ruta", recoger = "ic-misiones", final = "ic-exito" }

-- Los textos de un paso (se arman al mostrarlo: así salen en el idioma de ahora).
function T.Textos(p)
	local t, n = p.tipo, p.n or 0
	if t == "entregar" then
		return L["Entrega tus misiones listas"], n == 1 and L["1 lista: la flecha te lleva"] or format(L["%d listas: la flecha te lleva por el camino más corto"], n)
	elseif t == "tanda" then
		-- (ya pensada, lo que trae; con misiones listas antes, la de después de entregarlas aún no se sabe)
		local Ta = not p.luego and tanda()
		local e = Ta and Ta.Estado(p.min, p.sigue)
		return L["Tu tanda de misiones"], e and e.estado == "lista" and e.corto or e and e.estado == "marcha" and e.texto
			or L["Las que más te rinden en ese rato, en orden, y acabas entregándolas"]
	elseif t == "registro" then
		return L["Termina tus misiones"], n == 1 and L["1 de tu registro"] or format(L["%d de tu registro"], n)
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

-- (1.7.9, 19: «Cómo voy» arma el plan de tu hora y, en el mismo cuadro, «Para ti» el de 30 min: la mazmorra de tu nivel es
-- la misma. Se guarda unos segundos.)
local memoArmar = { t = -1e9 }
local function mazmorraDeAhora()
	local reloj = GetTime and GetTime() or 0
	if reloj - memoArmar.t < 3 and reloj >= memoArmar.t then return memoArmar.mz end
	N.OtroCuadro() -- (la mazmorra de tu nivel recorre la lista de mazmorras: en un cuadro propio)
	local mz = T.Mazmorra()
	N.Respiro()
	memoArmar = { t = reloj, mz = mz }
	return mz
end

function T.Armar(total)
	total = max(15, floor(tonumber(total) or tonumber(N.Get("inicio", "horaMin")) or 60))
	local pasos, resto = {}, total
	local function agregar(p)
		p.min = max(1, floor(p.min + 0.5))
		p.icono = ICONO[p.tipo]
		pasos[#pasos + 1] = p
		resto = resto - p.min
	end
	-- 1. Lo que ya está listo: entregarlo primero.
	local nl = listas()
	N.Respiro()
	if nl > 0 then agregar({ tipo = "entregar", n = nl, min = min(resto, max(3, ceil(nl * 1.5) + 2)) }) end
	-- 2. Una mazmorra, si cabe y deja un buen rato para tus misiones; y uno de recolección.
	local Ta = tanda()
	local mz = mazmorraDeAhora()
	if mz and mz.min > (Ta and resto * 0.65 or resto - T.FINAL) then mz = nil end
	local final = mz and T.FINAL or 0
	local rec = T.Recoleccion()
	local quedan = resto - (mz and mz.min or 0) - final
	local recMin = rec and quedan >= 45 and (quedan >= 90 and 20 or 15) or 0
	quedan = quedan - recMin
	-- 3. El rato de misiones: tu tanda (si ya se sabe que aquí no hay, lo de siempre).
	local sigue = mz ~= nil or recMin > 0 or nil
	local e = Ta and nl == 0 and quedan >= 8 and Ta.Estado(quedan, sigue)
	if quedan >= 8 then
		if Ta and not (e and e.estado == "nada") then
			agregar({ tipo = "tanda", min = quedan, sigue = sigue, luego = nl > 0 or nil })
		elseif hayGuia() then
			agregar({ tipo = "guia", min = quedan })
		elseif porTerminar() > 0 then
			agregar({ tipo = "registro", n = porTerminar(), min = quedan })
		else
			agregar({ tipo = "recoger", min = quedan })
		end
	end
	if mz then agregar({ tipo = "mazmorra", key = mz.key, nombre = mz.nombre, min = mz.min }) end
	if recMin > 0 then agregar({ tipo = "recolectar", prof = rec.id, nombre = rec.nombre, min = recMin }) end
	if final > 0 then agregar({ tipo = "final", min = max(final, resto) }) end
	local usado = 0
	for _, p in ipairs(pasos) do usado = usado + p.min end
	return { total = total, usado = usado, pasos = pasos }
end

function T.Pensar(plan)
	local Ta = tanda()
	for _, p in ipairs(Ta and type(plan) == "table" and plan.pasos or {}) do
		if p.tipo == "tanda" and not p.luego then llamar(Ta.Pedir, p.min, p.sigue) end
	end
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
	-- (1.9.5: un plan empezado con la 1.9.4 traía «Cierra misiones de esta zona»: ahora es la tanda)
	for _, p in ipairs(h.pasos) do if p.tipo == "zona" then p.tipo, p.n, p.zona = "tanda", nil, nil end end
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
	elseif t == "tanda" then
		local Ta = tanda()
		if Ta then llamar(Ta.Empezar, p.min, p.sigue)
		else
			local f = deRuta("Liberar")
			if f then llamar(f) end
		end
	elseif t == "registro" then
		local f = deRuta("Liberar")
		if f then llamar(f) end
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
		copia.pasos[i] = { tipo = p.tipo, min = p.min, n = p.n, key = p.key, nombre = p.nombre, prof = p.prof, sigue = p.sigue }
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

local function terminar(h, callado)
	local S = M.Sesion
	local mis = S and max(0, (num(S.Actual().misiones) or 0) - (h.misiones0 or 0)) or 0
	db().hora = nil
	avisarCambio()
	local txt = format(L["Cumpliste tu plan en %s."], T.Minutos(T.Llevas(h)))
	if mis > 0 then txt = txt .. " " .. (mis == 1 and L["Entregaste 1 misión."] or format(L["Entregaste %d misiones."], mis)) end
	if not callado then K.Aviso({ titulo = L["¡Plan cumplido!"], lobo = "aullando", tono = "exito", texto = txt, duracion = 8, detalle = true }) end
	return txt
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

-- 1.9.5: acabaste la tanda del plan: ese paso queda hecho y su aviso (Tanda.lua) dice lo que sigue. -> { texto, alClic } | nil
function T.TrasTanda()
	local h = T.Actual()
	local p = h and h.pasos[h.i]
	if not p or p.tipo ~= "tanda" then return nil end
	if h.i >= #h.pasos then
		p.hecho = true
		return { texto = terminar(h, true) }
	end
	T.Siguiente(false)
	local q = h.pasos[h.i]
	return { texto = format(L["Sigue en tu plan: %s"], (T.Textos(q))), alClic = function() T.Ir(q) end }
end

-- Un paso que se cumple solo (ya no quedan listas): un aviso con el que sigue; la flecha la pone el clic.
local function revisarSolo()
	local h = T.Actual()
	if not h or not on("horaAuto") then return end
	local p = h.pasos[h.i]
	if not ((p.tipo == "entregar" or p.tipo == "final") and listas() == 0) then return end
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
