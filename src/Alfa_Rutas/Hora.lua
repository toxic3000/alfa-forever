-- Alfa - Rutas: «Una hora de caza» y cuánto te falta (toxic3000 / La Jauría).
-- GPL-3.0. -- 1.2.7
--
--   Hora.UnaHora() -> "entregar" | "tanda" | "zona" | "recoger"
--       un plan corto con lo que más rinde cerca de ti: con 2 o más misiones
--       listas, entregarlas; si no, con misiones sin terminar en tu zona,
--       cerrarlas; si no, recoger misiones nuevas.
--   Hora.PendientesEnZona() -> n   misiones de tu registro sin terminar, bajo
--       el encabezado de tu zona (el registro del juego las agrupa por zona)
--   Hora.Estimado() -> minutos, deCaza | nil   lo que te falta de tu guía.
--       1.5.6 (G4): en una guía de nivel generada, los segundos que el generador
--       planeó para cada paso que falta (AlfaGuia.Segundos) por tu factor (lo que
--       tardas de verdad ÷ lo planeado, Hora.Factor); deCaza = cuánto de eso es
--       «Llega a nivel». En otra guía, los pasos que quedan por lo que tardas en
--       cada uno (nil con menos de 5 medidas).
--       1.7.0 (R7): en una ruta de Alfa, lo que dice la flecha hasta esta parada, lo que se hace ahí y
--       lo de las paradas que siguen (sus segundos: Cr.EnOrden); en una vuelta de oro, lo que queda del rato.
--   Hora.Factor() -> factor, medidas   (1 con menos de 5 medidas)
--   Hora.Muestra(segundos, planeados?)   una medida más del ritmo (lo usa el banco)
--
-- El ritmo se mide solo: cada vez que el paso vivo de tu guía avanza (no al
-- mirar otro paso ni al omitir uno), el tiempo desde el paso anterior. Más de
-- 15 minutos no cuenta (te fuiste a otra cosa). Es un promedio que se mueve,
-- por personaje (N.DatosPersonaje("rutas").ritmo = { prom, n }).

local ADDON, M = ...
local N = M.N
local H = {}
M.Hora = H

local type, tonumber, ipairs = type, tonumber, ipairs
local floor, max, min = math.floor, math.max, math.min

local AFK = 900       -- segundos: más que esto entre dos pasos no cuenta
local MIN_MEDIDAS = 5 -- con menos, no se estima
local MAX_SALTO = 3   -- un avance de más pasos de golpe no es un paso hecho
local PESO = 0.15     -- cuánto pesa una medida nueva (cuando ya hay varias)
local FACTOR_MIN, FACTOR_MAX = 0.5, 3 -- (1.5.6) tu ritmo contra el plan, entre estos

local function G() return M.Guia end
-- Los segundos planeados de una guía de nivel. 1.7.0: los de una ruta de Alfa no: son de tus misiones de hoy,
-- medidos a tu paso, y movían el factor con que se estima la guía de subir de nivel.
local function planeados(id)
	if M.Guias.EsNuestra(id) then return nil end
	return G().Segundos and G().Segundos(id) or nil
end

local function secreto(v) return issecretvalue and issecretvalue(v) or false end

---------------------------------------------------------------------------
-- ¿Qué hago con una hora?
---------------------------------------------------------------------------

local function zonaActual()
	for _, fn in ipairs({ rawget(_G, "GetRealZoneText"), rawget(_G, "GetZoneText") }) do
		if type(fn) == "function" then
			local ok, z = pcall(fn)
			if ok and type(z) == "string" and not secreto(z) and z ~= "" then return z end
		end
	end
	return nil
end

-- 1.3.7: los nombres con que el registro puede agrupar las misiones de aquí
-- (118). En una capital el encabezado no siempre es el texto de la zona
-- («Ciudad de Ventormenta» y «Ventormenta», o la zona que la rodea): vale el
-- texto de la zona, el del mapa y el del mapa de arriba si es una zona.
local function nombresDeAqui()
	local out = {}
	local function poner(z)
		if not secreto(z) and type(z) == "string" and z ~= "" then out[M.Plegar(z)] = true end
	end
	for _, n in ipairs({ "GetRealZoneText", "GetZoneText" }) do
		local fn = rawget(_G, n)
		if type(fn) == "function" then
			local ok, z = pcall(fn)
			if ok then poner(z) end
		end
	end
	local Mp = rawget(_G, "C_Map")
	if type(Mp) == "table" and type(Mp.GetBestMapForUnit) == "function" and type(Mp.GetMapInfo) == "function" then
		local ok, id = pcall(Mp.GetBestMapForUnit, "player")
		local info = ok and type(id) == "number" and select(2, pcall(Mp.GetMapInfo, id)) or nil
		if type(info) == "table" then
			poner(info.name)
			local ok2, padre = pcall(Mp.GetMapInfo, info.parentMapID or 0)
			-- El de arriba solo si es una zona (mapType 3), no el continente.
			if ok2 and type(padre) == "table" and padre.mapType == 3 then poner(padre.name) end
		end
	end
	return out
end
H.NombresDeAqui = nombresDeAqui

---------------------------------------------------------------------------
-- 1.4.7 (C25): ¿esta misión es de esa zona? Por los datos de Alfa, no por el
-- encabezado del registro (que puede ser una clase, un oficio, «Mazmorra», un
-- festejo o la ciudad donde se entrega): primero el área de la misión
-- (AlfaDatos.Mision(q).area, con el nombre que le da el juego:
-- C_Map.GetAreaInfo) y, si no coincide o no trae, el mapa donde anda lo que
-- pide (y si no pide nada con lugar, quien la recibe).
--   H.MisionEnZona(qid, zona, nombres?) -> true | false | nil (no se sabe: vale el encabezado)
--   (zona: el texto de la zona; nombres: { [plegado] = true } con más nombres
--   que valen para «aquí», como los de nombresDeAqui)
---------------------------------------------------------------------------
local nombreMapa = {} -- uiMapID -> { plegado, plegado del de arriba } (no cambian en la sesión)

local function nombresDeMapa(map)
	local c = nombreMapa[map]
	if c then return c end
	c = {}
	local Mp = rawget(_G, "C_Map")
	if type(Mp) == "table" and type(Mp.GetMapInfo) == "function" then
		local ok, info = pcall(Mp.GetMapInfo, map)
		if ok and type(info) == "table" then
			if type(info.name) == "string" and not secreto(info.name) then c[#c + 1] = M.Plegar(info.name) end
			-- Un subzona o un rincón (mapType > 3) también vale por su zona.
			if type(info.mapType) == "number" and info.mapType > 3 and info.parentMapID then
				local ok2, padre = pcall(Mp.GetMapInfo, info.parentMapID)
				if ok2 and type(padre) == "table" and type(padre.name) == "string" and not secreto(padre.name) then
					c[#c + 1] = M.Plegar(padre.name)
				end
			end
		end
	end
	nombreMapa[map] = c
	return c
end

local function datosAlfa()
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Mision and D.Lugares) then return nil end
	if D.Listo and D.Listo() then return D end
	if D.Cargar and D.Cargar() then return D end
	return nil
end

-- Lo que pide (los que hay que matar, lo que hay que usar y de quién sale lo
-- que hay que juntar), o quien la recibe si eso no trae lugar.
local function refsDe(m, D)
	local refs = {}
	local ob = m.objetivos or {}
	for i = 1, #ob - 1, 3 do
		local tipo, id = ob[i], ob[i + 1]
		if type(id) == "number" and id > 0 then
			if tipo == 1 then refs[#refs + 1] = id
			elseif tipo == 3 then refs[#refs + 1] = -id
			elseif tipo == 2 and D.Fuentes then
				local f = D.Fuentes(id)
				if f and f.pnj and f.pnj[1] then refs[#refs + 1] = f.pnj[1].id end
				if f and f.obj and f.obj[1] then refs[#refs + 1] = -f.obj[1].id end
			end
		end
	end
	return refs
end

local function lugaresDe(refs, D)
	local mapas, hay = {}, false
	for _, ref in ipairs(refs) do
		for _, p in ipairs(D.Lugares(ref) or {}) do
			if p.map then mapas[p.map] = true hay = true end
		end
	end
	return hay and mapas or nil
end

function H.MisionEnZona(qid, zona, nombres)
	qid = tonumber(qid)
	if not qid or type(zona) ~= "string" or secreto(zona) or zona == "" then return nil end
	local D = datosAlfa()
	local m = D and D.Mision(qid)
	if not m then return nil end
	local vale = { [M.Plegar(zona)] = true }
	for k in pairs(type(nombres) == "table" and nombres or {}) do vale[k] = true end
	local porArea
	local Mp = rawget(_G, "C_Map")
	if type(m.area) == "number" and m.area > 0 and type(Mp) == "table" and type(Mp.GetAreaInfo) == "function" then
		local ok, n = pcall(Mp.GetAreaInfo, m.area)
		if ok and type(n) == "string" and not secreto(n) and n ~= "" then
			if vale[M.Plegar(n)] then return true end
			porArea = false
		end
	end
	local mapas = lugaresDe(refsDe(m, D), D) or lugaresDe(m.fin or {}, D)
	if mapas then
		for map in pairs(mapas) do
			for _, n in ipairs(nombresDeMapa(map)) do
				if vale[n] then return true end
			end
		end
		return false
	end
	return porArea
end

-- 1.4.2: con `lista` (una tabla), también deja ahí sus questID (Pendientes.lua).
-- 1.4.7 (C25): cuenta por la zona de cada misión (H.MisionEnZona) y, solo si
-- Alfa no sabe de ella, por el encabezado.
function H.PendientesEnZona(lista)
	local QL = C_QuestLog
	local Cp = N.Cliente
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo and Cp) then return 0 end
	local zona = zonaActual()
	if not zona then return 0 end
	local aqui = nombresDeAqui()
	local ok, n = pcall(QL.GetNumQuestLogEntries)
	n = ok and M.num(n, 0) or 0
	local enZona, cuenta = false, 0
	for i = 1, n do
		local okI, info = pcall(QL.GetInfo, i)
		if okI and type(info) == "table" then
			if info.isHeader then
				local t = info.title
				enZona = type(t) == "string" and not secreto(t) and (t == zona or aqui[M.Plegar(t)] == true)
			elseif not info.isHidden then
				-- (1.7.8: con un secreto, «Legible(x) or x» devolvía el secreto; N.LeerNumero da nil)
				local q = N.LeerNumero and N.LeerNumero(info.questID) or nil
				local dentro = enZona
				if type(q) == "number" and not secreto(q) then
					local s = H.MisionEnZona(q, zona, aqui)
					if s ~= nil then dentro = s end
				end
				if dentro and type(q) == "number" and q > 0 and not Cp.ListaParaEntregar(q) then -- (q ya pasó por N.LeerNumero)
					cuenta = cuenta + 1
					if type(lista) == "table" then lista[#lista + 1] = q end
				end
			end
		end
	end
	return cuenta
end

-- 1.9.5 (5): es la tanda de una hora (Tanda.lua): lo de tu zona o recoger, solo donde no se puede armar una.
function H.UnaHora()
	local Cr = M.Cerrar
	if (Cr.ListasAhora() or 0) >= M.Vuelta.MIN then
		M.EntregarListas()
		return "entregar"
	end
	if M.Tanda and M.Tanda.Puede() then
		M.Tanda.Empezar(60)
		return "tanda"
	end
	if H.PendientesEnZona() > 0 then
		Cr.Ahora("zona")
		return "zona"
	end
	M.Recoger.Ahora()
	return "recoger"
end

---------------------------------------------------------------------------
-- El ritmo: cuánto tardas por paso
---------------------------------------------------------------------------

local function ritmo()
	local d = M.Personaje()
	if type(d.ritmo) ~= "table" then d.ritmo = { prom = 0, n = 0 } end
	local r = d.ritmo
	r.prom, r.n = M.num(r.prom, 0), M.num(r.n, 0)
	return r
end
H.Ritmo = ritmo

local ultima -- la última medida, para quitarla si fue un paso omitido

-- (1.5.6, G4: con `plan`, los segundos que el generador planeó para ese paso: también
-- se mueve tu factor, lo real contra lo planeado)
function H.Muestra(seg, plan)
	seg = M.num(seg, nil)
	if not seg or seg < 0 or seg > AFK then return false end
	local r = ritmo()
	ultima = { t = GetTime(), prom = r.prom, n = r.n, sr = r.sr, sp = r.sp, fn = r.fn }
	-- Las primeras, un promedio simple; después, la nueva pesa poco.
	local peso = max(1 / (r.n + 1), PESO)
	r.prom = r.prom + (seg - r.prom) * peso
	r.n = min(r.n + 1, 9999)
	plan = M.num(plan, nil)
	if plan and plan > 0 then
		local fn = M.num(r.fn, 0)
		local pf = max(1 / (fn + 1), PESO)
		r.sr = M.num(r.sr, 0) + (seg - M.num(r.sr, 0)) * pf
		r.sp = M.num(r.sp, 0) + (plan - M.num(r.sp, 0)) * pf
		r.fn = min(fn + 1, 9999)
	end
	return true
end

-- 1.5.6 (G4): tu factor contra el plan (lo que tardas de verdad ÷ lo que el generador
-- planeó, en los pasos que ya mediste). -> factor, medidas (1 con menos de MIN_MEDIDAS)
function H.Factor()
	local r = ritmo()
	local n, sr, sp = M.num(r.fn, 0), M.num(r.sr, 0), M.num(r.sp, 0)
	if n < MIN_MEDIDAS or sp <= 0 or sr <= 0 then return 1, n end
	return max(FACTOR_MIN, min(FACTOR_MAX, sr / sp)), n
end

-- 1.3.7: el tiempo en vuelo (grifo, barco), ausente o en la subasta no es
-- tiempo de tu guía (120): se aparta de cada medida. H.Pausa() -> los
-- segundos apartados desde que cargó Alfa (solo crece).
local pausa = { suma = 0, desde = nil, taxi = false, afk = false, subasta = false }
local function pausado() return pausa.taxi or pausa.afk or pausa.subasta end
local function poner(clave, valor)
	local antes = pausado()
	pausa[clave] = valor and true or false
	local t = GetTime()
	if not antes and pausado() then pausa.desde = t
	elseif antes and not pausado() and pausa.desde then
		pausa.suma = pausa.suma + max(0, t - pausa.desde)
		pausa.desde = nil
	end
end
function H.Pausa()
	return pausa.suma + (pausa.desde and max(0, GetTime() - pausa.desde) or 0)
end
H.Poner = poner -- (para el banco)
local function revisarTaxi()
	-- 1.3.7: nunca `== true` con lo que da el juego (puede ser secreto).
	poner("taxi", N.SiJuego(rawget(_G, "UnitOnTaxi"), "player"))
end
N.Evento("PLAYER_CONTROL_LOST", function() N.Despues(0.5, revisarTaxi) end)
N.Evento("PLAYER_CONTROL_GAINED", revisarTaxi)
N.Evento("PLAYER_FLAGS_CHANGED", function()
	poner("afk", N.SiJuego(rawget(_G, "UnitIsAFK"), "player"))
end)
N.Evento("AUCTION_HOUSE_SHOW", function() poner("subasta", true) end)
N.Evento("AUCTION_HOUSE_CLOSED", function() poner("subasta", false) end)

local marca -- { guia, paso, t, p }: dónde y cuándo empezó el paso vivo (p: H.Pausa() de entonces)
local omitidoEn -- (1.5.0) cuándo omitiste un paso: ese avance no es un paso hecho

-- 1.5.5 (PL4): ¿es una guía de oficio? (sus pasos son «junta 41 peces» o «haz 41
-- recetas»: no se miden con el ritmo por paso de la guía de nivel ni lo ensucian)
local function deOficio(g)
	if type(g) ~= "table" then return false end
	if g.oficio or g.categoria == "oficio" then return true end
	local Of = M.OficiosGuia
	return Of and Of.LineaDe and Of.LineaDe(g.id) ~= nil or false
end
H.DeOficio = deOficio

local function alCambiarPaso()
	local okG, g = pcall(G().Actual)
	local okV, vivo = pcall(G().PasoVivo)
	local Ad = M.AlDia
	-- 1.5.9b: una guía que te sigue no va en orden: se mide el paso de antes, si quedó hecho
	local sigue = Ad and okG and type(g) == "table" and Ad.DeNivel(g.id) and Ad.Sigue(M.GuiaP.DeGuia(g.id))
	local id = okG and type(g) == "table" and g.id or nil
	vivo = okV and tonumber(vivo) or nil
	local ahora = GetTime()
	if not (id and vivo) or deOficio(g) then marca = nil return end
	if sigue and marca and marca.guia == id and vivo ~= marca.paso then
		if omitidoEn ~= ahora and G().EstadoPaso(marca.paso) == "hecho" then
			local seg = planeados(id)
			H.Muestra(max(0, ahora - marca.t - (H.Pausa() - (marca.p or H.Pausa()))), seg and seg[marca.paso] or nil)
		end
	elseif marca and marca.guia == id and vivo > marca.paso and omitidoEn ~= ahora then
		local pasos = vivo - marca.paso
		local fuera = H.Pausa() - (marca.p or H.Pausa())
		if pasos <= MAX_SALTO then
			-- 1.5.6 (G4): lo que el plan le daba a esos pasos (si la guía lo trae)
			local seg = planeados(id)
			local plan
			if seg then
				plan = 0
				for i = marca.paso, vivo - 1 do plan = plan + (seg[i] or 0) end
				plan = plan / pasos
			end
			H.Muestra(max(0, ahora - marca.t - fuera) / pasos, plan)
		end
	end
	if not marca or marca.guia ~= id or vivo ~= marca.paso then
		marca = { guia = id, paso = vivo, t = ahora, p = H.Pausa() }
	end
end
H.AlCambiarPaso = alCambiarPaso

N.Escuchar("ALFA_GUIA_PASO", alCambiarPaso)
N.Escuchar("ALFA_GUIA", function() marca = nil alCambiarPaso() end)
-- Un paso omitido no es un paso hecho. El motor propio avisa que omitiste
-- (ALFA_GUIA_OMITIDO) antes de mover el paso vivo: el avance de ese mismo
-- instante no se mide; y si ya se midió (otro orden), la medida se quita.
function H.AlOmitir()
	omitidoEn = GetTime()
	if ultima and ultima.t == omitidoEn then
		local r = ritmo()
		r.prom, r.n = ultima.prom, ultima.n
		r.sr, r.sp, r.fn = ultima.sr, ultima.sp, ultima.fn
	end
	ultima = nil
end
N.Escuchar("ALFA_GUIA_OMITIDO", function() H.AlOmitir() end)

-- 1.3.7: cuánto te tomaría una guía de `pasos` pasos a tu ritmo (la
-- Biblioteca, 96). -> minutos | nil (pocas medidas)
-- 1.5.5 (PL4): con `id` de una guía de oficio ya armada, lo que te falta de ella
-- (OficiosGuia.Estimado), no sus pasos por tu ritmo.
-- 1.5.6 (G4): con `id` de una guía de nivel generada, lo que el generador planeó para ella
-- (AlfaGuia.Ficha(id).minutos; si ya la empezaste, la parte de `pasos` de `total`) por tu
-- factor; antes, sus pasos por tu ritmo medio, que en 40-60 se quedaba 5-7 veces corto
-- (no contaba la caza).
function H.EstimadoPasos(pasos, id, total)
	local Of = M.OficiosGuia
	if id and Of and Of.LineaDe and Of.LineaDe(id) then return Of.Estimado and Of.Estimado(id) or nil end
	local f = id and G().Ficha and G().Ficha(id)
	local planeado = f and M.num(f.minutos, 0) or 0
	if planeado > 0 then
		pasos, total = M.num(pasos, 0), M.num(total, 0)
		if total > 0 and pasos > 0 and pasos < total then planeado = planeado * pasos / total end
		return max(1, floor(planeado * H.Factor() + 0.5))
	end
	local r = ritmo()
	pasos = M.num(pasos, 0)
	if r.n < MIN_MEDIDAS or r.prom <= 0 or pasos <= 0 then return nil end
	return max(1, floor(pasos * r.prom / 60 + 0.5))
end

-- 1.7.0 (R7): lo que falta de una ruta de Alfa -> minutos | nil (sin medir). El mismo tiempo que dice la flecha
-- hasta esta parada, más lo que se hace en ella y lo que sigue: antes, las paradas por tu ritmo medio, y arriba
-- decía 12 min con la primera a 20.
local function deRuta(g)
	local rato = M.Hacer and M.Hacer.FaltaRato and M.Hacer.FaltaRato()
	if rato then return max(1, floor(rato / 60 + 0.5)) end
	local seg = G().Segundos and G().Segundos(g.id)
	if not seg then return nil end
	local falta, hay = 0, false
	for i, paso in ipairs(g.pasos or {}) do
		local e = G().EstadoPaso(i)
		if e == "vivo" then
			local hace = paso.extra and tonumber(paso.extra.hace) or 0
			local V = N.Viaje
			local est, _, _, va = nil, nil, nil, nil
			if V and V.UltimaMuestra then est, _, _, va = V.UltimaMuestra() end
			if est and est ~= "travel" then va = 0 end -- (ya llegaste)
			falta, hay = falta + (tonumber(va) or max(0, (seg[i] or 0) - hace)) + hace, true
		elseif e == "pendiente" then
			falta, hay = falta + (seg[i] or 0), true
		end
	end
	return hay and max(1, floor(falta / 60 + 0.5)) or nil
end

-- 1.5.5 (PL4): en una guía de oficio, lo que te falta de verdad: la habilidad que te
-- falta por lo que tarda cada receta (o cada nodo) y lo que falta juntar, pescar,
-- comprar y los viajes por su ritmo (OficiosGuia.Estimado); no los pasos que quedan
-- por tu ritmo en la guía de nivel (un paso de oficio es «junta 41 peces»).
function H.Estimado()
	local g = G().Actual()
	if not g then return nil end
	if deOficio(g) then
		local Of = M.OficiosGuia
		return Of and Of.Estimado and Of.Estimado(g.id) or nil
	end
	if M.Guias.EsNuestra(g.id) then
		local m = deRuta(g)
		if m then return m end
		local va = M.Hacer and M.Hacer.Ruta and M.Hacer.Ruta()
		if va and va.oro then return nil end -- (se te acabó el rato: lo que falta es cerrar, sin reloj)
	end
	-- 1.5.6 (G4): lo planeado de cada paso que falta, por tu factor
	local seg = planeados(g.id)
	if seg then
		local falta, caza = H.Planeado(g, seg)
		if not falta or falta <= 0 then return nil end
		local f = H.Factor()
		return max(1, floor(falta * f / 60 + 0.5)), caza > 0 and max(1, floor(caza * f / 60 + 0.5)) or 0
	end
	local r = ritmo()
	if r.n < MIN_MEDIDAS or r.prom <= 0 then return nil end
	local ok, hechos, todos = pcall(G().Avance)
	if not ok then return nil end
	local quedan = M.num(todos, 0) - M.num(hechos, 0)
	if quedan <= 0 then return nil end
	return max(1, floor(quedan * r.prom / 60 + 0.5))
end

-- 1.5.6 (G4): los segundos planeados de los pasos que te faltan (el vivo y los
-- pendientes) y cuántos de ellos son de caza. Se guarda por evaluación de la guía.
-- (1.5.9b: en una guía que te sigue no cuenta lo que dejó atrás; el viaje cuenta si falta aquello a lo que lleva)
local planCache = { id = nil, gen = nil }
function H.Planeado(g, seg)
	local P = M.GuiaP
	local gen = P and P.ev and P.ev.gen
	if planCache.id == g.id and planCache.gen == gen and gen ~= nil then return planCache.falta, planCache.caza end
	local falta, caza = 0, 0
	local Gu = G()
	local Ad = M.AlDia
	local deNivel = Ad ~= nil and Ad.DeNivel(g.id)
	local sigue = deNivel and Ad.Sigue(P.DeGuia(g.id))
	local pasos = g.pasos or {}
	local despues = false -- (lo que sigue en la lista, ¿te falta?)
	for i = #pasos, 1, -1 do
		local paso = pasos[i]
		local e = Gu.EstadoPaso(i)
		local viaje = deNivel and P.SoloViaje(paso)
		local si = e == "vivo" or (e == "pendiente" and not (sigue and Ad.Atras(paso)))
		if viaje then si = despues and e ~= "omitido" else despues = si end
		if si then
			local s = seg[i] or 0
			falta = falta + s
			local o = paso.objetivos and paso.objetivos[1]
			if o and o.tipo == "subir" then caza = caza + s end
		end
	end
	planCache.id, planCache.gen, planCache.falta, planCache.caza = g.id, P and P.ev and P.ev.gen, falta, caza
	return falta, caza
end

-- 1.5.5 (PL4): el % de una guía de oficio, por tu habilidad (236 de 300 → 78 %), no por
-- pasos. -> 0-100 | nil (no es de oficio). Para el rastreador (Rs.AvanceTexto) y Hoy.
function H.Porcentaje()
	local g = G().Actual()
	if not deOficio(g) then return nil end
	local Of = M.OficiosGuia
	return Of and Of.Porcentaje and Of.Porcentaje(g.id) or nil
end

-- 1.4.7 (C25): para Hoy (Alfa_Inicio/Tiempo.lua, «Cierra misiones de esta zona»).
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.MisionEnZona = function(qid, zona) return H.MisionEnZona(qid, zona) end
-- 1.5.5 (PL4): el % de tu guía si es de oficio (por tu habilidad), o nil.
AlfaRuta.PorcentajeOficio = function() return H.Porcentaje() end
