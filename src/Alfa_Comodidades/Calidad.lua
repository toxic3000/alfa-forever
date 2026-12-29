-- Alfa - Comodidades: las comodidades del juego, con código propio (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
-- Las comodidades de siempre (vender lo gris, reparar, las marcas de basura y
-- de guardar, las peticiones de otros jugadores, el texto instantáneo, el
-- botín rápido, callar los errores del combate...) hechas por Alfa, escritas
-- de cero contra la documentación del juego (referencia/). Usan los MISMOS
-- ajustes que el motor («qol.<clave>», con los mismos valores de fábrica) y
-- lo guardado de siempre (AlfaCharDB.qol: las marcas, el texto instantáneo que
-- tenías): quien ya las tenía puestas las sigue teniendo igual.
--
-- Quién las hace (Ca.Manda): mientras el motor siga cargado, cada comodidad
-- la hace uno solo. Alfa la hace cuando el puente se la cede (AlfaBase.
-- ComodidadesCedidas = true, o una tabla { clave = true }): entonces el motor
-- deja de hacerla (docs/notas-1.4.8/e.md, «Para el puente»). Sin eso, Alfa no
-- hace nada y el motor sigue como antes: nunca se hacen dos veces.
--
-- Lo que dejan para los demás módulos (sin pasar por el motor):
--   AlfaComodidades.On(clave) -> bool        el ajuste «qol.<clave>» (lo haga quien lo haga)
--   AlfaComodidades.Manda(clave) -> bool     Alfa (y no el motor) hace esa comodidad
--   AlfaComodidades.Mayus() -> bool          Mayús apretada (deja todo en tus manos)
--   AlfaComodidades.Libres() -> libres, total   las casillas de las bolsas normales
--   AlfaComodidades.Marca(id) -> "junk" | "keep" | nil     AlfaComodidades.PonerMarca(id, marca)
--   AlfaComodidades.Protegido(id) -> bool    marcado para guardar o protegido por alguien
--   AlfaComodidades.EsBasura(id) -> bool     marcado como basura y nada lo protege
--   AlfaComodidades.BasuraEn(bolsa, ranura) -> id, cantidad, precio | nil   lo que se vende ahí
--   AlfaComodidades.Proteger(nombre, fn(id) -> motivo | nil)   otro módulo protege objetos
--                                            (la guía: lo que pide un paso de más adelante)
--   AlfaComodidades.PROPIAS = { clave = true }   las que Alfa sabe hacer

local ADDON, M = ...
local N, L = M.N, M.L

local type, pairs, ipairs, pcall, rawget, tonumber = type, pairs, ipairs, pcall, rawget, tonumber

local Ca = {}
M.Calidad = Ca

---------------------------------------------------------------------------
-- Los ajustes: los del motor, con sus valores de fábrica exactos
-- (tools/banco/referencia/fabrica.json). Solo se registran si el motor no
-- los registró (con el motor cargado, los suyos ya están y son los mismos).
---------------------------------------------------------------------------
Ca.FABRICA = {
	sellJunk = true, autoRepair = true, repairGuild = false,
	itemMarks = true, bagSpace = true, -- 1.5.7 (P1): sin bagsLow (el umbral es bolsas.avisoLibres)
	instantQuestText = true, fastLoot = true, hideErrors = false,
	autoReleasePvP = false, hideQuestTracker = false,
	declineDuels = false, declineGuildInvites = false, declinePartyStrangers = false,
	acceptPartyFriends = false, acceptSummon = false, acceptResurrect = false,
	-- 1.5.0: las que iban con la guía y el equipo (Paso.lua, Botones.lua,
	-- Dialogos.lua, MapaVuelo.lua, Compras.lua, Recompensas.lua, Mejoras.lua,
	-- Fantasma.lua, Experiencia.lua), con los valores de siempre.
	itemButton = true, targetButton = true, targetPlate = true, targetAnnounce = false,
	rareButton = true, hearthButton = true, markTarget = false, pingTarget = false,
	healButton = true, -- 1.8.2 (37): un botón para curarte (la mejor poción o venda que llevas)
	readyButton = true, -- 1.9.7 (10): un botón para la comida y el filo que llevas y no traes puestos
	markMob = "8", markNpc = "1", buttonScale = 1, buttonTextSide = "right",
	buttonDock = true, -- 1.7.0: los botones del paso, dentro del recuadro de tu guía
	xpTracker = true, xpTargetMark = true, boostedRest = true,
	buyGoals = false, restock = true,
	rewardHighlight = true, rewardAutoPick = false, rewardEquip = false, wearOffer = true,
	flightAutoOpen = true, flightHighlight = true, flightAutoTake = false,
	stepGossip = true, skipGossip = true, autoBind = false, deathHelper = true,
	-- 1.5.0 (oleada 3): las que quedaban en el motor (VueloReloj, Montar,
	-- MisionesMazmorra, Aire, EspacioBolsas, Empieza, TeclaPaso; Alfa_Builds/Hechizos).
	questLoot = true, bagGlow = true, stepInteract = false, ridingReminder = true, breathWarning = false,
	instanceTrack = true, levelUpSpells = true, oldRanks = true,
}

-- Con estos addons prendidos para el personaje, la comodidad que ellos ya
-- hacen viene apagada de fábrica (igual que en el motor); quien juega la
-- puede prender.
local CUBIERTAS = {
	sellJunk = "EllesmereUIQoL", autoRepair = "EllesmereUIQoL", repairGuild = "EllesmereUIQoL",
	fastLoot = "EllesmereUIQoL", hideErrors = "EllesmereUIQoL", acceptPartyFriends = "EllesmereUIFriends",
	skipGossip = "EllesmereUIQoL",
}

local function hayAddon(nombre)
	local Cl = N.Cliente
	if not (Cl and Cl.HayAddon) then return false end
	local ok, si = pcall(Cl.HayAddon, nombre)
	return ok and si == true
end

do
	local faltan = {}
	for clave, v in pairs(Ca.FABRICA) do
		if N.AjusteDeFabrica("qol." .. clave) == nil then
			if v == true and CUBIERTAS[clave] and hayAddon(CUBIERTAS[clave]) then v = false end
			faltan[clave] = v
		end
	end
	if next(faltan) ~= nil then N.Fabrica("qol", faltan) end
end

-- Las que Alfa sabe hacer (las demás de «qol.*» siguen con el motor: van con
-- la guía o con el equipo, ver docs/notas-1.4.8/e.md).
Ca.PROPIAS = {
	sellJunk = true, autoRepair = true, repairGuild = true, itemMarks = true,
	instantQuestText = true, fastLoot = true, hideErrors = true, autoReleasePvP = true, hideQuestTracker = true,
	declineDuels = true, declineGuildInvites = true, declinePartyStrangers = true,
	acceptPartyFriends = true, acceptSummon = true, acceptResurrect = true,
	-- 1.5.0
	itemButton = true, targetButton = true, targetPlate = true, targetAnnounce = true,
	rareButton = true, hearthButton = true, markTarget = true, pingTarget = true,
	healButton = true, readyButton = true,
	markMob = true, markNpc = true, buttonScale = true, buttonTextSide = true, buttonDock = true,
	xpTargetMark = true, boostedRest = true,
	buyGoals = true, restock = true,
	rewardHighlight = true, rewardAutoPick = true, rewardEquip = true, wearOffer = true,
	flightAutoOpen = true, flightHighlight = true, flightAutoTake = true,
	stepGossip = true, skipGossip = true, autoBind = true, deathHelper = true,
	-- 1.5.0 (oleada 3): el motor las mira con su QoL.On: cedidas, callan allá.
	questLoot = true, bagSpace = true, stepInteract = true, ridingReminder = true,
	breathWarning = true, instanceTrack = true, levelUpSpells = true, oldRanks = true,
}

-- Lo que el motor hace aunque su ajuste esté apagado para él (no pasa por su
-- QoL.On): la cuenta de la experiencia, las líneas de equipo del globo y las
-- flechas de las bolsas. Alfa las hace solo sin el motor, o cuando el puente
-- se las apagó al motor (AlfaBase.ComodidadesApagadas = { clave = true }):
-- nunca dos que escriben lo mismo.
-- 1.5.0 (oleada 3): bagGlow también (el motor brilla en las bolsas del juego;
-- Alfa en las suyas, sin el motor).
Ca.SIN_PUERTA = { xpTracker = true, equipo = true, bagGlow = true }

-- ¿Sigue cargado el motor? (el puente lo sabe por su nombre; sin puente o en
-- el banco «sin motor», no)
function Ca.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and rawget(B, "NavDelMotor")
	if type(f) ~= "function" then return false end
	local ok, nav = pcall(f)
	return ok and nav ~= nil
end

local rutas = {}
function Ca.On(clave)
	local r = rutas[clave]
	if not r then
		r = "qol." .. tostring(clave)
		rutas[clave] = r
	end
	return N.Ajuste(r) and true or false
end

-- Alfa hace esta comodidad: el puente se la cedió.
function Ca.Manda(clave)
	local B = rawget(_G, "AlfaBase")
	if Ca.SIN_PUERTA[clave] then
		local ap = type(B) == "table" and rawget(B, "ComodidadesApagadas") or nil
		if type(ap) == "table" and ap[clave] == true then return true end
		return not Ca.HayMotor()
	end
	if not Ca.PROPIAS[clave] then return false end
	-- 1.5.0 (oleada 3): sin el motor (el armado sin Polestar no carga el
	-- puente que las cedía) todas las propias son de Alfa.
	if not Ca.HayMotor() then return true end
	local c = type(B) == "table" and rawget(B, "ComodidadesCedidas") or nil
	if c == true then return true end
	return type(c) == "table" and c[clave] == true or false
end

-- Prendida y de Alfa.
function Ca.Activa(clave) return Ca.Manda(clave) and Ca.On(clave) end

function Ca.Mayus() return M.Shift() end

-- Lo guardado por personaje (AlfaCharDB.qol: el mismo lugar de siempre).
function Ca.Estado()
	local s = rawget(_G, "AlfaCharDB")
	if type(s) ~= "table" then
		s = {}
		AlfaCharDB = s
	end
	local q = s.qol
	if type(q) ~= "table" then
		q = {}
		s.qol = q
	end
	return q
end

---------------------------------------------------------------------------
-- Un evento del juego solo mientras haga falta: registrado cuando una de sus
-- comodidades está prendida (y es de Alfa), quitado cuando no. Apagada, no
-- cuesta nada.
---------------------------------------------------------------------------
local oido = CreateFrame("Frame")
local vigilas = {}       -- { claves, evento, fn, vivo }
local porEvento = {}     -- evento -> { vigila, ... } vivas
local conectado = false

local function quiere(v)
	for i = 1, #v.claves do
		if Ca.Activa(v.claves[i]) then return true end
	end
	return false
end

local function reunir(evento)
	local vivas = porEvento[evento]
	if not vivas then
		vivas = {}
		porEvento[evento] = vivas
	end
	for i = #vivas, 1, -1 do vivas[i] = nil end
	for _, v in ipairs(vigilas) do
		if v.evento == evento and v.vivo then vivas[#vivas + 1] = v end
	end
	if #vivas > 0 then pcall(oido.RegisterEvent, oido, evento) else pcall(oido.UnregisterEvent, oido, evento) end
end

function Ca.Sincronizar()
	if not conectado then return end
	local tocados = {}
	for _, v in ipairs(vigilas) do
		local si = quiere(v)
		if si ~= v.vivo then
			v.vivo = si
			tocados[v.evento] = true
		end
	end
	for evento in pairs(tocados) do reunir(evento) end
end

function Ca.MientrasOn(claves, evento, fn)
	local v = { claves = type(claves) == "table" and claves or { claves }, evento = evento, fn = fn, vivo = false }
	vigilas[#vigilas + 1] = v
	if conectado then Ca.Sincronizar() end
	return v
end

-- ¿Alfa escucha ese evento ahora? (para las pruebas y /alfa comodidades estado)
function Ca.Escuchando(evento)
	local vivas = porEvento[evento]
	return vivas ~= nil and #vivas > 0
end

oido:SetScript("OnEvent", function(_, evento, ...)
	local vivas = porEvento[evento]
	if not vivas then return end
	for i = 1, #vivas do
		local ok, err = pcall(vivas[i].fn, evento, ...)
		if not ok and N.AnotarError then N.AnotarError(err) end
	end
end)

N.AlConectar(function()
	conectado = true
	Ca.Sincronizar()
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "" or ruta == "qol" or (type(ruta) == "string" and ruta:sub(1, 4) == "qol.") then Ca.Sincronizar() end
end)

---------------------------------------------------------------------------
-- Los cuadros del juego: contestar por la API deja el cuadro a la vista; se
-- cierra en el cuadro siguiente (después de que el juego lo mostró). `marca`
-- es el campo que su OnHide lee para saber que ya se contestó. Con la
-- interfaz de mando los cuadros son del mando: se dejan.
---------------------------------------------------------------------------
function Ca.CerrarCuadro(cual, marca)
	N.Despues(0, function()
		if N.MandoActivo and N.MandoActivo() then return end
		local ocultar = rawget(_G, "StaticPopup_Hide")
		if type(ocultar) ~= "function" then return end
		local buscar = rawget(_G, "StaticPopup_FindVisible")
		if marca and type(buscar) == "function" then
			local ok, cuadro = pcall(buscar, cual)
			if ok and type(cuadro) == "table" then cuadro[marca] = 1 end
		end
		pcall(ocultar, cual)
	end)
end

---------------------------------------------------------------------------
-- Las bolsas
---------------------------------------------------------------------------
local function cont() local C = rawget(_G, "C_Container") return type(C) == "table" and C or nil end
local function num(v) return N.LeerNumero(v) end

-- El número de la bolsa de componentes (no cuenta como espacio), o nil.
local function bolsaComponentes()
	local E = rawget(_G, "Enum")
	local B = type(E) == "table" and E.BagIndex
	local n = type(B) == "table" and tonumber(B.ReagentBag) or nil
	return n and n > 0 and n or nil -- (la mochila es la 0: nunca es la de componentes)
end

-- Las bolsas que se leen al vender: las normales y la de componentes.
function Ca.UltimaBolsa()
	local n = tonumber(rawget(_G, "NUM_TOTAL_EQUIPPED_BAG_SLOTS")) or tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4
	return n
end

-- Casillas libres y totales de las bolsas que aceptan cualquier cosa (ni
-- carcajes, ni bolsas de oficio, ni la de componentes).
function Ca.Libres()
	local C = cont()
	if not (C and C.GetContainerNumFreeSlots and C.GetContainerNumSlots) then return nil end
	local componentes = bolsaComponentes()
	local libres, total = 0, 0
	for bolsa = 0, tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4 do
		if bolsa ~= componentes then
			local ok, n, familia = pcall(C.GetContainerNumFreeSlots, bolsa)
			n, familia = ok and num(n) or nil, ok and num(familia) or nil
			if n and (not familia or familia == 0) then
				local okT, t = pcall(C.GetContainerNumSlots, bolsa)
				libres = libres + n
				total = total + (okT and num(t) or 0)
			end
		end
	end
	return libres, total
end

---------------------------------------------------------------------------
-- Las marcas (Marcas.lua las pone con Ctrl+Alt+clic): "junk" (basura) o
-- "keep" (guardar), por personaje y por objeto, en AlfaCharDB.qol.marks.
---------------------------------------------------------------------------
local function marcas(crear)
	local q = Ca.Estado()
	local m = q.marks
	if type(m) ~= "table" then
		if not crear then return nil end
		m = {}
		q.marks = m
	end
	return m
end

function Ca.Marca(id)
	local m = marcas(false)
	return m and type(id) == "number" and m[id] or nil
end

function Ca.PonerMarca(id, marca)
	if type(id) ~= "number" then return false end
	if marca ~= "junk" and marca ~= "keep" then marca = nil end
	local m = marcas(true)
	if m[id] == marca then return false end
	m[id] = marca
	N.Emitir("ITEM_MARKS", id, marca)
	return true
end

local protectores = {} -- { { nombre, fn } }
function Ca.Proteger(nombre, fn)
	if nombre == nil then return false end
	for i = 1, #protectores do
		if protectores[i].nombre == nombre then
			if type(fn) == "function" then protectores[i].fn = fn else table.remove(protectores, i) end
			return true
		end
	end
	if type(fn) ~= "function" then return false end
	protectores[#protectores + 1] = { nombre = nombre, fn = fn }
	return true
end

-- -> motivo | nil: por qué nunca se vende ni se tira. salvo: el nombre de un
-- protector que no se pregunta (1.5.0: la sugerencia de Bolsas, sin «mision»).
function Ca.PorQueProtegido(id, salvo)
	if type(id) ~= "number" then return nil end
	if Ca.Marca(id) == "keep" then return "marca" end
	for i = 1, #protectores do
		local ok, motivo = false, nil
		if protectores[i].nombre ~= salvo then ok, motivo = pcall(protectores[i].fn, id) end
		if ok and motivo then return protectores[i].nombre end
	end
	return nil
end

function Ca.Protegido(id) return Ca.PorQueProtegido(id) ~= nil end

-- ¿Lo protege ese protector en particular? (1.5.0: «guia», «candado», «mision»)
function Ca.LoProtege(nombre, id)
	if type(id) ~= "number" then return false end
	for i = 1, #protectores do
		if protectores[i].nombre == nombre then
			local ok, motivo = pcall(protectores[i].fn, id)
			return ok and motivo and true or false
		end
	end
	return false
end

function Ca.EsBasura(id) return Ca.Marca(id) == "junk" and not Ca.Protegido(id) end

---------------------------------------------------------------------------
-- Para los demás módulos
---------------------------------------------------------------------------
AlfaComodidades = {
	PROPIAS = Ca.PROPIAS,
	On = Ca.On, Manda = Ca.Manda, Mayus = Ca.Mayus, Libres = Ca.Libres,
	Marca = Ca.Marca, PonerMarca = Ca.PonerMarca, Protegido = Ca.Protegido, EsBasura = Ca.EsBasura,
	Proteger = Ca.Proteger, ProtegidoPor = Ca.PorQueProtegido, LoProtege = Ca.LoProtege,
	-- (nunca «Me and Me.Basura(...)»: el «and» deja solo el primer valor)
	BasuraEn = function(bolsa, ranura)
		local Me = M.Mercader
		if not Me then return nil end
		return Me.Basura(bolsa, ranura)
	end,
}
