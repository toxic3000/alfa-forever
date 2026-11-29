-- Alfa - Núcleo: el olfato de raros y tesoros de Alfa (1.5.0, oleada 3).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que el juego deja saber de un raro o un tesoro cerca (su viñeta en el
-- minimapa, una placa de nombre, tu objetivo, lo que está bajo el ratón) pasa
-- por aquí: se decide si se avisa, se anota en el historial de la cuenta (por
-- reino) y, si toca, sale la tarjeta o el anuncio (motor/Alfa/Rares/Toast.lua,
-- que escucha RARE_SPOTTED). Escrito de cero para dejar el módulo de raros del
-- motor: mismos ajustes (rares.*), mismos mensajes y la misma forma de aviso.
--
-- Mientras el motor siga cargado con su propio módulo de raros, este calla
-- (nada sale dos veces); AlfaBase.MotorTiene("Rares") lo dice. Sin el motor,
-- corre solo.
--
--   AlfaRaros = N.Raros = R
--   R.Activo() -> bool                     ¿Alfa olfatea ya por su cuenta?
--   R.Clave(tipo, id, nombre) -> "rare:61" | "treasure:2843" | "name:<nombre>" | nil
--   R.Decidir(v, ctx) -> accion, motivo    (pura) accion: "alert" | "hold" | "record" | "skip"
--       v   = { source = "vignette"|"nameplate"|"target"|"mouseover", kind = "rare"|"treasure",
--               id, name, classification, dead, player, level, guid, vignette }
--       ctx = { get = fn(clave sin «rares.»), now, history, inCombat, inInstance, known = fn(tipo, id) }
--   R.Historial() -> { [clave] = { kind, id, name, level, first, t, n, src, dead, map, x, y, alerted } }
--       (este reino; con el motor cargado, la tabla que él escribe)
--   R.Anotar(v, donde, ahora, avisado) -> entrada
--   R.Ignorar(clave, si)   R.Ignorado(clave) -> bool
--   R.Cerca() -> { nombre, ... }           los raros a la vista ahora (lo lee el botón de raros)
--   R.Avistar(v, donde) -> accion, motivo  el camino de cada avistamiento
--   R.AvistarFundador(unidad, fuente, guid) -> accion, motivo
--   R.Soltar() -> bool                     al terminar la pelea, el aviso que esperaba
--   R.Muestra()                            un aviso de prueba (/alfa rares test)
--   R.Borrar()                             olvida el historial de este reino
--   R.Unidad(unidad, fuente)  R.Vineta(guid)  R.Barrer() -> cuántas viñetas
--   R.Conectar()                           pone o quita los oídos según los ajustes
--   R.TraerDelMotor(db) -> raros, vuelos   copia lo que guardó el motor (migración 7)
--   R.FUNDADOR                             «Toxic Darunia»
-- Mensajes: RARE_SPOTTED(aviso), RARES_HISTORY(clave), RARE_NEARBY.
-- Guardado: AlfaNucleoDB.raros = { historial = { [reino] = {...} }, fundadorEn = time() }.
-- Los tiempos de vuelo que guardó el motor se copian a
-- AlfaNucleoCharDB.vuelos = { tiempos = { ["de>a"] = s }, ahora = { from, to, fromName, toName, started } }.
--
-- Costo: solo lo que traen los eventos. Cada unidad se mira una vez cada
-- pocos segundos por GUID; el barrido de viñetas, como mucho cada 2 s y nunca
-- en combate. Los datos de Alfa (AlfaDatos) solo se leen si ya están cargados.

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pairs, ipairs, pcall, tostring, tonumber, next = type, pairs, ipairs, pcall, tostring, tonumber, next
local floor, sqrt, format, sort = math.floor, math.sqrt, string.format, table.sort

local R = {}
AlfaRaros = R
N.Raros = R

R.FUNDADOR = "Toxic Darunia"

local TOPE_HISTORIAL = 400
local REPASO = 3            -- s: la misma unidad (o viñeta) no se vuelve a mirar antes
local CADA_BARRIDO = 2      -- s entre barridos de viñetas
local A_LA_VISTA = 45       -- s que un raro avistado se queda en «cerca» sin volver a verlo
local ESPERA_PELEA = 60     -- s que vale un aviso guardado durante una pelea
local FUNDADOR_CADA = 86400 -- s: el aviso del fundador, una vez al día por cuenta
local RARO = { rare = true, rareelite = true }

R.SONIDOS = {
	{ value = "raid", kit = "RAID_WARNING", id = 8959 },
	{ value = "ready", kit = "READY_CHECK", id = 8960 },
	{ value = "whisper", kit = "UI_RAID_BOSS_WHISPER_WARNING", id = 37666 },
}

---------------------------------------------------------------------------
-- Ajustes (los de siempre: solo se registran los que nadie registró)
---------------------------------------------------------------------------
local FABRICA = {
	enabled = true, vignettes = true, nameplates = true, target = true, mouseover = true,
	alerts = true, founder = true, treasureAlerts = true, sound = true, soundKit = "raid",
	cooldown = 10, toastSeconds = 20, combatAlerts = false, toastPoint = false, ignored = false,
	worldRares = false, worldTreasures = false, minimapRares = false, minimapTreasures = false, hideGrey = false,
}
do
	local falta = {}
	for k, v in pairs(FABRICA) do
		if N.AjusteDeFabrica == nil or N.AjusteDeFabrica("rares." .. k) == nil then falta[k] = v end
	end
	if next(falta) and N.Fabrica then N.Fabrica("rares", falta) end
end

local function ajuste(clave) return N.Ajuste("rares." .. clave) end
R.Ajuste = ajuste

local function secreto(v) return N.Secreto(v) end
local function leer(v) return N.Leer(v) end
local function reloj() return GetTime and GetTime() or 0 end
local function Cl() return N.Cliente or {} end
local function ahora()
	local f = Cl().Ahora
	if f then return f() end
	return time and time() or 0
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function enInstancia()
	local f = Cl().EnInstancia
	if f then return f() and true or false end
	local ok, si = pcall(IsInInstance)
	return ok and N.Si(si) or false
end

function R.Activo()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	if type(f) == "function" and f("Rares") then return false end
	return true
end

---------------------------------------------------------------------------
-- La decisión
---------------------------------------------------------------------------
function R.Clave(tipo, id, nombre)
	if id then return (tipo == "treasure" and "treasure:" or "rare:") .. tostring(id) end
	if type(nombre) == "string" and nombre ~= "" and not secreto(nombre) then return "name:" .. nombre end
	return nil
end

local CAMINO = { vignette = "vignettes", nameplate = "nameplates", target = "target", mouseover = "mouseover" }

function R.Decidir(v, ctx)
	if type(v) ~= "table" or type(ctx) ~= "table" then return "skip", "invalid" end
	local cfg = ctx.get
	if not cfg("enabled") then return "skip", "off" end
	if ctx.inInstance then return "skip", "instance" end
	local camino = CAMINO[v.source] or v.source
	if camino and cfg(camino) == false then return "skip", "source" end
	if v.player then return "skip", "player" end
	local tipo = v.kind == "treasure" and "treasure" or "rare"
	-- Una viñeta de criatura ya es un raro (lo dice el juego); una unidad
	-- tiene que decirlo ella (su clasificación) o estar en los datos de Alfa.
	if tipo == "rare" and v.source ~= "vignette" and not RARO[v.classification or ""]
		and not (v.id and ctx.known and ctx.known("rare", v.id)) then
		return "skip", "notRare"
	end
	local clave = R.Clave(tipo, v.id, v.name)
	if not clave then return "skip", "unknown" end
	local ign = cfg("ignored")
	if type(ign) == "table" and ign[clave] then return "skip", "ignored" end
	if v.dead then return "record", "dead" end
	if not cfg("alerts") then return "record", "alertsOff" end
	if tipo == "treasure" and not cfg("treasureAlerts") then return "record", "treasuresOff" end
	local e = ctx.history and ctx.history[clave]
	local espera = (tonumber(cfg("cooldown")) or 0) * 60
	if e and e.alerted and (ctx.now or 0) - e.alerted < espera then return "record", "cooldown" end
	if ctx.inCombat and not cfg("combatAlerts") then return "hold", "combat" end
	return "alert", nil
end

---------------------------------------------------------------------------
-- El historial (de la cuenta, por reino)
---------------------------------------------------------------------------
local function reino()
	local r = GetRealmName and GetRealmName()
	if type(r) ~= "string" or r == "" or secreto(r) then return "?" end
	return r
end
R.Reino = reino

local function raiz()
	local d = N.Datos("raros")
	if type(d.historial) ~= "table" then d.historial = {} end
	return d
end

-- Lo que el motor guarda (AlfaDB.rares), solo para leer o copiar.
local function delMotor(crear)
	local db = rawget(_G, "AlfaDB")
	if type(db) ~= "table" then return nil end
	local r = rawget(db, "rares")
	if type(r) ~= "table" then
		if not crear then return nil end
		r = {}
		db.rares = r
	end
	return r
end

local vacio = {}
function R.Historial()
	if not R.Activo() then
		local r = delMotor(false)
		local h = r and type(r.history) == "table" and r.history[reino()]
		if type(h) == "table" then return h end
		for k in pairs(vacio) do vacio[k] = nil end
		return vacio
	end
	local d = raiz()
	local k = reino()
	local h = d.historial[k]
	if type(h) ~= "table" then
		h = {}
		d.historial[k] = h
	end
	return h
end

local function podar(h)
	local n, viejo, cual = 0, nil, nil
	for k, e in pairs(h) do
		n = n + 1
		local t = type(e) == "table" and tonumber(e.t) or 0
		if not viejo or t < viejo then viejo, cual = t, k end
	end
	if n > TOPE_HISTORIAL and cual then h[cual] = nil end
end

function R.Anotar(v, donde, cuando, avisado)
	local tipo = v.kind == "treasure" and "treasure" or "rare"
	local clave = R.Clave(tipo, v.id, v.name)
	if not clave then return nil end
	local h = R.Historial()
	local e = h[clave]
	if type(e) ~= "table" then
		e = { kind = tipo, id = v.id, first = cuando, n = 0 }
		h[clave] = e
		podar(h)
	end
	if type(v.name) == "string" and not secreto(v.name) then e.name = v.name end
	if type(v.level) == "number" and v.level > 0 then e.level = v.level end
	e.t, e.n, e.src = cuando, (tonumber(e.n) or 0) + 1, v.source
	if v.dead then e.dead = cuando end
	if donde and donde.map then e.map, e.x, e.y = donde.map, donde.x, donde.y end
	if avisado then e.alerted = cuando end
	N.Emitir("RARES_HISTORY", clave)
	return e
end

function R.Ignorar(clave, si)
	if type(clave) ~= "string" then return end
	local t = {}
	local antes = ajuste("ignored")
	if type(antes) == "table" then for k, v in pairs(antes) do t[k] = v end end
	t[clave] = si and true or nil
	N.PonerAjuste("rares.ignored", next(t) and t or false)
end

function R.Ignorado(clave)
	local t = ajuste("ignored")
	return type(t) == "table" and t[clave] == true
end

function R.Borrar()
	if R.Activo() then
		raiz().historial[reino()] = nil
	end
	R._espera = nil
	N.Emitir("RARES_HISTORY", nil)
end

---------------------------------------------------------------------------
-- Lo que dicen los datos de Alfa (solo si ya están cargados)
---------------------------------------------------------------------------
local function datos()
	local D = rawget(_G, "AlfaDatos")
	if type(D) == "table" and D.Listo and D.Listo() then return D end
	return nil
end

local function conocido(tipo, id)
	if tipo ~= "rare" or not id then return false end
	local D = datos()
	local i = D and D.Info and D.Info(id)
	return i ~= nil and (i.rango == 2 or i.rango == 4)
end
R.Conocido = conocido

-- { nombre, nivel, nivelMax, elite, lugares } de los datos | nil
local function info(tipo, id)
	local D = datos()
	id = tonumber(id)
	if not (D and id) then return nil end
	local ref = tipo == "treasure" and -id or id
	local r = { lugares = D.Lugares and D.Lugares(ref) or nil }
	if D.Nombre then r.nombre = D.Nombre(tipo == "treasure" and "objeto_mundo" or "pnj", id) end
	if tipo ~= "treasure" and D.Info then
		local i = D.Info(id)
		if i then
			r.nivel, r.nivelMax, r.elite = tonumber(i.nivelMin), tonumber(i.nivelMax), i.rango == 2
			if r.nivelMax == r.nivel then r.nivelMax = nil end
		end
	end
	return r
end
R.Info = info

---------------------------------------------------------------------------
-- Lugares y distancias
---------------------------------------------------------------------------
local function aqui()
	local f = Cl().PosicionEnMapa
	if not f then return nil end
	local m, x, y = f()
	if not m then return nil end
	return { map = m, x = x, y = y }
end
R.Aqui = aqui

local function alMundo(p)
	if not p then return nil end
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	local f = Cl().MapaAMundo
	if not (f and p.map) then return nil end
	return f(p.map, p.x, p.y, p.f)
end

function R.Yardas(a, b)
	local c1, x1, y1 = alMundo(a)
	local c2, x2, y2 = alMundo(b)
	if not (c1 and c2) or c1 ~= c2 then return nil end
	local dx, dy = x2 - x1, y2 - y1
	return sqrt(dx * dx + dy * dy)
end

-- El lugar más cercano a p (en tu continente) | nil
function R.MasCercano(lugares, p)
	if type(lugares) ~= "table" or not p then return nil end
	local mejor, d
	for i = 1, #lugares do
		local y = R.Yardas(p, lugares[i])
		if y and (not d or y < d) then mejor, d = lugares[i], y end
	end
	return mejor, d
end

local function nombreZona(mapa)
	local f = Cl().NombreMapa
	if not (f and mapa) then return nil end
	local ok, n = pcall(f, mapa)
	return ok and type(n) == "string" and n or nil
end

---------------------------------------------------------------------------
-- El aviso
---------------------------------------------------------------------------
local function pedirSonido()
	if not ajuste("sound") then return end
	local B = rawget(_G, "AlfaBase")
	local Tj = type(B) == "table" and B.Tarjeta
	if type(Tj) == "table" and type(Tj.PedirSonido) == "function" then Tj.PedirSonido() return end
	local cual = ajuste("soundKit")
	for _, s in ipairs(R.SONIDOS) do
		if s.value == cual then
			local id = (SOUNDKIT and SOUNDKIT[s.kit]) or s.id
			if N.Sonido then pcall(N.Sonido, id, "Master") end
			return
		end
	end
end

local function avisar(a)
	if a.source ~= "sample" and N.Oculto and N.Oculto() then return end
	pedirSonido()
	N.Emitir("RARE_SPOTTED", a)
end

-- La forma del aviso que lee la tarjeta: a dónde va la flecha y qué se dice.
--   viñeta con lugar: su lugar exacto y a cuántas yardas;
--   placa, objetivo o ratón: está a la vista (donde lo viste);
--   viñeta sin lugar: el lugar de aparición más cercano que conocen los datos.
local function armarAviso(v, donde, exacto)
	local tipo = v.kind == "treasure" and "treasure" or "rare"
	local i = v.id and info(tipo, v.id) or nil
	local nivel = type(v.level) == "number" and v.level ~= 0 and v.level or nil
	local nombre = (type(v.name) == "string" and not secreto(v.name) and v.name ~= "" and v.name)
		or (i and i.nombre) or L["Un raro sin nombre"]
	local a = {
		kind = tipo, id = v.id, key = R.Clave(tipo, v.id, v.name), source = v.source, name = nombre,
		level = nivel or (i and i.nivel), levelMax = (not nivel and i and i.nivelMax) or nil,
		elite = v.classification == "rareelite" or (i and i.elite) or false,
		vignette = v.vignette,
	}
	local yo = aqui()
	if exacto and donde and donde.map then
		a.map, a.x, a.y = donde.map, donde.x, donde.y
		a.yards = yo and R.Yardas(yo, donde) or nil
	elseif v.source == "nameplate" or v.source == "target" or v.source == "mouseover" then
		a.inSight = true
		local visto = donde or yo
		if visto and visto.map then a.map, a.x, a.y = visto.map, visto.x, visto.y end
	elseif i and yo then
		local l, d = R.MasCercano(i.lugares, yo)
		if l and d then
			a.map, a.x, a.y = l.map, l.x, l.y
			a.spawnYards = d
		end
	end
	a.zone = nombreZona((yo and yo.map) or a.map)
	return a
end
R.ArmarAviso = armarAviso

---------------------------------------------------------------------------
-- Cerca de ti (para el botón de raros)
---------------------------------------------------------------------------
local cerca, lista, revisando = {}, {}, false

local function esLaUnidad(u, guid)
	if not (UnitExists and N.Si(UnitExists(u))) then return false end
	if leer(UnitGUID(u)) ~= guid then return false end
	return not N.Si(UnitIsDead and UnitIsDead(u))
end

local function sigueAhi(e)
	local V = C_VignetteInfo
	if e.vignette and V and V.GetVignetteInfo then
		local ok, i = pcall(V.GetVignetteInfo, e.vignette)
		if ok and type(i) == "table" and not N.Si(i.isDead) then return true end
	end
	if not e.guid then return false end
	if esLaUnidad("target", e.guid) or esLaUnidad("mouseover", e.guid) then return true end
	for i = 1, 40 do
		if esLaUnidad("nameplate" .. i, e.guid) then return true end
	end
	return false
end

local orden = {}
function R.Cerca()
	local t = reloj()
	for k in pairs(orden) do orden[k] = nil end
	for clave, e in pairs(cerca) do
		if t - e.at >= A_LA_VISTA then
			if sigueAhi(e) then e.at = t else cerca[clave] = nil end
		end
		if cerca[clave] then orden[#orden + 1] = e end
	end
	sort(orden, function(a, b) return a.at > b.at end)
	for k in pairs(lista) do lista[k] = nil end
	for i = 1, #orden do lista[i] = orden[i].name end
	if #orden > 0 and not revisando then
		revisando = true
		N.Despues(A_LA_VISTA, function()
			revisando = false
			N.Emitir("RARE_NEARBY")
		end)
	end
	return lista
end

local function seguir(v)
	if v.kind == "treasure" or type(v.name) ~= "string" or v.name == "" then return end
	local clave = R.Clave("rare", v.id, v.name)
	if not clave then return end
	if v.dead then
		if cerca[clave] then
			cerca[clave] = nil
			N.Emitir("RARE_NEARBY")
		end
		return
	end
	local e = cerca[clave]
	if not e then e = {} cerca[clave] = e end
	e.name, e.guid, e.at = v.name, v.guid, reloj()
	e.vignette = v.vignette or e.vignette
	N.Emitir("RARE_NEARBY")
end

---------------------------------------------------------------------------
-- El camino de cada avistamiento
---------------------------------------------------------------------------
local function contexto()
	return { get = ajuste, now = ahora(), history = R.Historial(), inCombat = enCombate(),
		inInstance = enInstancia(), known = conocido }
end
R.Contexto = contexto

local VISTA = { nameplate = true, target = true, mouseover = true }

function R.Avistar(v, donde)
	if not R.Activo() then return "skip", "motor" end
	local ctx = contexto()
	local accion, motivo = R.Decidir(v, ctx)
	if accion == "skip" then return accion, motivo end
	-- Sin GUID no se sabe si el que cayó es el que esperaba.
	local esp = R._espera
	if v.dead and esp and v.guid and v.guid == esp.v.guid then R._espera = nil end
	seguir(v)
	local exacto = donde ~= nil
	if not donde and VISTA[v.source] then donde = aqui() end
	R.Anotar(v, donde, ctx.now, accion == "alert")
	if accion == "alert" then
		avisar(armarAviso(v, donde, exacto))
	elseif accion == "hold" then
		R._espera = { v = v, donde = donde, exacto = exacto, at = ctx.now }
	end
	return accion, motivo
end

function R.Soltar()
	local esp = R._espera
	R._espera = nil
	if not esp or ahora() - esp.at > ESPERA_PELEA then return false end
	local ctx = contexto()
	if R.Decidir(esp.v, ctx) ~= "alert" then return false end
	local clave = R.Clave(esp.v.kind, esp.v.id, esp.v.name)
	local e = clave and ctx.history[clave]
	if e then e.alerted = ctx.now end
	avisar(armarAviso(esp.v, esp.donde, esp.exacto))
	return true
end

---------------------------------------------------------------------------
-- El fundador (rares.founder)
---------------------------------------------------------------------------
local fundadorVisto, fundadorRevisa = nil, false

function R.EsFundador(nombre)
	if type(nombre) ~= "string" or secreto(nombre) then return false end
	return nombre == R.FUNDADOR or nombre:match("^(.-)%-") == R.FUNDADOR
end

local function fundadorUltimo()
	local t = N.Datos("raros").fundadorEn
	return type(t) == "number" and t or nil
end

-- (pura) ctx = { get, now (GetTime), inCombat, inInstance, self, alerted, present, last, time }
-- Por qué no avisar, en orden: la primera que se cumple gana.
local CALLAR_FUNDADOR = {
	{ "off", function(c) return not (c.get("enabled") and c.get("founder")) end },
	{ "self", function(c) return c.self end },
	{ "instance", function(c) return c.inInstance end },
	{ "combat", function(c) return c.inCombat end },
	-- ya avisado: mientras siga a la vista, y luego hasta que pase FUNDADOR_CADA
	{ "stillHere", function(c) return c.alerted and c.present end },
	{ "cooldown", function(c) return c.alerted and (c.now - c.alerted) < FUNDADOR_CADA end },
	-- el último aviso guardado (un reloj que se fue al futuro no lo calla para siempre)
	{ "cooldown", function(c)
		local hace = c.last and c.time and (c.time - c.last)
		return hace and hace >= 0 and hace < FUNDADOR_CADA
	end },
}
function R.DecidirFundador(ctx)
	for _, regla in ipairs(CALLAR_FUNDADOR) do
		if regla[2](ctx) then return "skip", regla[1] end
	end
	return "alert", nil
end

local function revisarFundador()
	fundadorRevisa = false
	local e = cerca.founder
	if not e then return end
	if sigueAhi(e) then
		e.at = reloj()
		fundadorRevisa = true
		N.Despues(A_LA_VISTA, revisarFundador)
	else
		cerca.founder = nil
		N.Emitir("RARE_NEARBY")
	end
end

local function seguirFundador(nombre, guid)
	local e = cerca.founder
	if not e then e = {} cerca.founder = e end
	e.name, e.guid, e.at = nombre, guid, reloj()
	if not fundadorRevisa then
		fundadorRevisa = true
		N.Despues(A_LA_VISTA, revisarFundador)
	end
	N.Emitir("RARE_NEARBY")
end

function R.AvistarFundador(unidad, fuente, guid)
	if not R.Activo() then return "skip", "motor" end
	local nombreDe = Cl().NombreCompleto
	local nombre = nombreDe and nombreDe(unidad) or nil
	if not R.EsFundador(nombre) or not N.Si(UnitIsPlayer and UnitIsPlayer(unidad)) then return "skip", "notFounder" end
	local t = reloj()
	local yo = nombreDe and nombreDe("player") or nil
	local accion, motivo = R.DecidirFundador({
		get = ajuste, now = t, inCombat = enCombate(), inInstance = enInstancia(), alerted = fundadorVisto,
		last = fundadorUltimo(), time = time and time() or nil, present = cerca.founder ~= nil,
		self = R.EsFundador(yo) or N.Si(UnitIsUnit and UnitIsUnit(unidad, "player")),
	})
	if accion == "alert" and N.Oculto and N.Oculto() then accion, motivo = "skip", "hidden" end
	if accion == "alert" or motivo == "stillHere" then seguirFundador(nombre, guid) end
	if accion ~= "alert" then return accion, motivo end
	fundadorVisto = t
	if time then N.Datos("raros").fundadorEn = time() end
	local mio = leer(UnitFactionGroup and UnitFactionGroup("player"))
	local suyo = leer(UnitFactionGroup and UnitFactionGroup(unidad))
	local p = aqui()
	avisar({
		kind = "founder", name = nombre, source = fuente, inSight = true,
		enemy = type(mio) == "string" and type(suyo) == "string" and mio ~= suyo or false,
		button = N.Ajuste("qol.rareButton") and true or false,
		zone = nombreZona(p and p.map),
	})
	return accion, motivo
end

---------------------------------------------------------------------------
-- Lo que ve el juego: unidades y viñetas
---------------------------------------------------------------------------
local mirado, muertoAl, nMirados = {}, {}, 0

-- ¿Toca mirarla? (una vez cada REPASO s; ver que murió siempre cuenta)
local function toca(guid, muerto)
	local t = reloj()
	local antes = mirado[guid]
	if antes and t - antes < REPASO and not (muerto == true and muertoAl[guid] == false) then return false end
	if not antes then
		nMirados = nMirados + 1
		if nMirados > 200 then
			for g, en in pairs(mirado) do
				if t - en >= REPASO then
					mirado[g], muertoAl[g] = nil, nil
					nMirados = nMirados - 1
				end
			end
		end
	end
	mirado[guid], muertoAl[guid] = t, muerto
	return true
end

-- "Creature-0-4372-0-17-61-0000123456" -> "Creature", 61
local function partes(guid)
	if type(guid) ~= "string" or secreto(guid) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", guid)
	return tipo, tonumber(id)
end
R.PartesGuid = partes

function R.Unidad(unidad, fuente, guid)
	if not R.Activo() then return nil end
	if not (UnitExists and N.Si(UnitExists(unidad))) then return nil end
	guid = guid or leer(UnitGUID and UnitGUID(unidad))
	if type(guid) ~= "string" then return nil end
	local tipo, id = partes(guid)
	if tipo == "Player" then
		if not toca(guid, false) then return nil end
		return R.AvistarFundador(unidad, fuente, guid)
	end
	if tipo ~= "Creature" and tipo ~= "Vehicle" then return nil end
	local muerto = N.Si(UnitIsDead and UnitIsDead(unidad))
	if not toca(guid, muerto) then return nil end
	if N.Si(UnitIsPlayer(unidad)) or N.Si(UnitPlayerControlled and UnitPlayerControlled(unidad)) then return nil end
	local clase = leer(UnitClassification and UnitClassification(unidad))
	if not RARO[clase or ""] and not conocido("rare", id) then return nil end
	local nivel = N.LeerNumero(UnitLevel and UnitLevel(unidad))
	local nombre = leer(UnitName and UnitName(unidad))
	return R.Avistar({
		source = fuente, kind = "rare", id = id, guid = guid, name = type(nombre) == "string" and nombre or nil,
		classification = clase, level = nivel, dead = muerto,
	})
end

local function lugarEn(vguid, mapa)
	local ok, pos = pcall(C_VignetteInfo.GetVignettePosition, vguid, mapa)
	if not ok or not pos then return nil end
	local x, y
	if type(pos.GetXY) == "function" then x, y = pos:GetXY() else x, y = pos.x, pos.y end
	x, y = N.LeerNumero(x), N.LeerNumero(y)
	if not (x and y) or (x == 0 and y == 0) then return nil end
	return { map = mapa, x = x * 100, y = y * 100 }
end

-- La viñeta en tu mapa o, si ahí no sale (una cueva), en el de arriba.
function R.LugarVineta(vguid)
	local V, M = C_VignetteInfo, C_Map
	if not (vguid and V and V.GetVignettePosition and M and M.GetBestMapForUnit) then return nil end
	local mapa = N.LeerNumero(M.GetBestMapForUnit("player"))
	for _ = 1, 4 do
		if not mapa or mapa == 0 then return nil end
		local l = lugarEn(vguid, mapa)
		if l then return l end
		local i = M.GetMapInfo and M.GetMapInfo(mapa)
		mapa = i and N.LeerNumero(i.parentMapID) or nil
	end
	return nil
end

function R.Vineta(vguid)
	if not R.Activo() then return nil end
	local V = C_VignetteInfo
	if not (vguid and V and V.GetVignetteInfo) then return nil end
	local ok, i = pcall(V.GetVignetteInfo, vguid)
	if not ok or type(i) ~= "table" then return nil end
	local objeto = leer(i.objectGUID)
	local tipo, id = partes(objeto)
	local que
	if tipo == "Creature" or tipo == "Vehicle" then
		que = "rare"
	elseif tipo == "GameObject" then
		que = "treasure"
	else
		return nil
	end
	local muerto = N.Si(i.isDead)
	if not toca(vguid, muerto) then return nil end
	local nombre = leer(i.name)
	return R.Avistar({
		source = "vignette", kind = que, id = id, guid = objeto, vignette = vguid,
		name = type(nombre) == "string" and nombre or nil, dead = muerto,
	}, R.LugarVineta(vguid))
end

local pendientePelea, enCola = false, false

function R.Barrer()
	enCola = false
	if not R.Activo() then return 0 end
	if enCombate() then pendientePelea = true return 0 end
	pendientePelea = false
	local V = C_VignetteInfo
	if not (V and V.GetVignettes and V.GetVignetteInfo) then return 0 end
	local ok, todas = pcall(V.GetVignettes)
	if not ok or type(todas) ~= "table" then return 0 end
	local n = 0
	for i = 1, #todas do
		local g = todas[i]
		local bien, inf = pcall(V.GetVignetteInfo, g)
		if bien and type(inf) == "table" and N.Si(inf.onMinimap) then
			n = n + 1
			R.Vineta(g)
		end
	end
	return n
end

local function barrerPronto()
	if enCola then return end
	enCola = true
	N.Despues(CADA_BARRIDO, R.Barrer)
end

---------------------------------------------------------------------------
-- Los oídos (uno por camino prendido)
---------------------------------------------------------------------------
local FUENTE = { placa = "nameplate", objetivo = "target", raton = "mouseover" }
local function alVerUnidad(unidad, fuente, guid)
	local f = FUENTE[fuente]
	if not f or not ajuste(CAMINO[f]) then return end
	R.Unidad(unidad, f, guid)
end
local function alVineta(_, vguid, enMinimapa) if enMinimapa then R.Vineta(vguid) end end
local function alSalirDePelea()
	R.Soltar()
	if pendientePelea then barrerPronto() end
end
local function alEntrarMundo() if ajuste("vignettes") and ajuste("enabled") then barrerPronto() end end

local puestos = {}
local function poner(clave, si, ev, fn)
	if si and not puestos[clave] then
		puestos[clave] = N.Evento(ev, fn) and true or "falta"
	elseif not si and puestos[clave] then
		N.QuitarEvento(ev, fn)
		puestos[clave] = nil
	end
end

function R.Conectar()
	local si = R.Activo() and ajuste("enabled") and true or false
	local unidades = si and (ajuste("nameplates") or ajuste("target") or ajuste("mouseover")) and true or false
	if N.AlVerUnidad then
		N.AlVerUnidad("nucleo.raros", unidades and alVerUnidad or nil, { enCombate = true })
	end
	local vin = si and ajuste("vignettes") and true or false
	poner("vin1", vin, "VIGNETTE_MINIMAP_UPDATED", alVineta)
	poner("vin2", vin, "VIGNETTES_UPDATED", barrerPronto)
	poner("pelea", si, "PLAYER_REGEN_ENABLED", alSalirDePelea)
	poner("mundo", vin, "PLAYER_ENTERING_WORLD", alEntrarMundo)
	if vin then barrerPronto() end
	if not si or not ajuste("founder") then
		if cerca.founder then
			cerca.founder = nil
			N.Emitir("RARE_NEARBY")
		end
	end
	return si
end

-- (para el banco) qué oídos hay puestos
function R.Oidos()
	local t = {}
	for k, v in pairs(puestos) do t[k] = v end
	return t
end

N.Escuchar("SETTING_CHANGED", function(ruta)
	if not (N.Conectado and N.Conectado()) then return end
	if ruta == "" or ruta == "rares" or (type(ruta) == "string" and ruta:find("^rares%.") and ruta ~= "rares.toastPoint") then
		R.Conectar()
	end
end)

---------------------------------------------------------------------------
-- Un aviso de prueba y el comando
---------------------------------------------------------------------------
function R.Muestra()
	local p = aqui()
	local nivel = UnitLevel and N.LeerNumero(UnitLevel("player")) or nil
	avisar({ kind = "rare", name = L["Un raro"], level = nivel, elite = false, inSight = true,
		zone = nombreZona(p and p.map), source = "sample" })
end

---------------------------------------------------------------------------
-- La mudanza (migración 7): lo que guardó el motor pasa a lo de Alfa.
-- Se copia, nunca se borra; lo de Alfa más nuevo no se pisa. Corre en la
-- migración (una vez por cuenta) y en cada entrada de un personaje sin el
-- motor (sus vuelos son de cada personaje y los raros pudieron seguir
-- anotándose en el motor hasta que se fue).
---------------------------------------------------------------------------
local function copia(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

local function traerRaros(db)
	db = type(db) == "table" and db or rawget(_G, "AlfaDB")
	local viejo = type(db) == "table" and rawget(db, "rares")
	if type(viejo) ~= "table" then return 0 end
	local d = raiz()
	local n = 0
	if type(viejo.history) == "table" then
		for r, h in pairs(viejo.history) do
			if type(r) == "string" and type(h) == "table" then
				local mio = d.historial[r]
				if type(mio) ~= "table" then mio = {} d.historial[r] = mio end
				for k, e in pairs(h) do
					if type(k) == "string" and type(e) == "table" then
						local ya = mio[k]
						if type(ya) ~= "table" or (tonumber(ya.t) or 0) < (tonumber(e.t) or 0) then
							mio[k] = copia(e)
							n = n + 1
						end
					end
				end
			end
		end
	end
	local f = tonumber(viejo.founderAt)
	if f and f > (tonumber(d.fundadorEn) or 0) then d.fundadorEn = f end
	return n
end

local function traerVuelos()
	local cdb = rawget(_G, "AlfaCharDB")
	if type(cdb) ~= "table" then return 0 end
	local tiempos, ahoraV = rawget(cdb, "flightTimes"), rawget(cdb, "flightNow")
	if type(tiempos) ~= "table" and type(ahoraV) ~= "table" then return 0 end
	local v = N.DatosPersonaje("vuelos")
	if type(v.tiempos) ~= "table" then v.tiempos = {} end
	local n = 0
	if type(tiempos) == "table" then
		for k, s in pairs(tiempos) do
			if type(k) == "string" and tonumber(s) and v.tiempos[k] == nil then
				v.tiempos[k] = tonumber(s)
				n = n + 1
			end
		end
	end
	if type(ahoraV) == "table" and v.ahora == nil then v.ahora = copia(ahoraV) end
	return n
end

function R.TraerDelMotor(db)
	return traerRaros(db), traerVuelos()
end

if N.Migracion then N.Migracion(7, function(db) R.TraerDelMotor(db) end) end

N.AlConectar(function()
	if R.Activo() then
		pcall(R.TraerDelMotor)
		if N.Comando then
			N.Comando("rares", function(arg)
				arg = type(arg) == "string" and arg:lower() or ""
				if arg == "test" or arg == "prueba" then R.Muestra() return end
				N.Emitir("SHOW_RARES")
			end, L["rares [prueba]: abre los raros o enseña un aviso de muestra"])
		end
		local C = rawget(_G, "AlfaComodidades")
		if type(C) == "table" and type(C.FuenteRaros) == "function" then C.FuenteRaros("alfa", R.Cerca) end
	end
	R.Conectar()
end)
