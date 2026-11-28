-- Alfa - Mazmorras: el mapa y la brújula de la mazmorra (1.4.3). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «quiero ver las mazmorras como un mapa, como en Zelda
-- Ocarina of Time: un mapa y una brújula a la vez, que te diga dónde estás,
-- dónde están los jefes y el camino por el que hay que ir». Idea propia de
-- Alfa (nada de código, arte ni datos de otros addons).
--
-- Lo que el juego da (referencia/, EncounterJournalDocumentation.lua):
--   * C_EncounterJournal.GetEncountersOnMap(uiMapID) -> { encounterID, mapX,
--     mapY }: dónde va cada jefe en el plano de ese piso (lo mismo que el
--     mapa del juego). Los jefes de Alfa traen su encuentro (D.Jefes: j.encuentro),
--     así que cada pin sabe su orden y si ya cayó.
--   * Dentro de las mazmorras el juego casi nunca da tu posición. Alfa no la
--     inventa; la acerca así, de lo más seguro a lo menos:
--       1. tu posición, si el juego la da («tú»);
--       2. la sala en la que estás (GetSubZoneText), si Alfa ya sabe dónde
--          queda: se aprende sola al empezar una pelea contra un jefe (el
--          jefe está en esa sala) o cuando el juego da tu posición («sala»);
--       3. el tramo del camino entre el último jefe que cayó y el siguiente
--          («camino»).
--   * La brújula: una placa chica con el siguiente jefe, cuántos van, la sala
--     y una flecha. Con tu posición y tu rumbo la flecha apunta de verdad
--     hacia él; si no, apunta en el plano (con el norte arriba) desde donde
--     Alfa cree que vas. Un clic abre el mapa. Se mueve con «Acomodar».
--   * La tecla del mapa (M) dentro de una mazmorra abre el mapa de Alfa
--     (ajuste mazmorras.mapaConM); Alt + esa tecla abre el del juego. Las
--     teclas se ponen y se quitan solo fuera de combate.
--   Bj.Pines(mapa, key) ; Bj.Donde(s, pines) ; Bj.Rumbo(desde, hacia) ;
--   Bj.Sala() ; Bj.Pintar() ; Bj.Visible()

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format = type, ipairs, pairs, pcall, tonumber, string.format
local floor, max, min, sqrt, pi = math.floor, math.max, math.min, math.sqrt, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local ESP = K.ESP

local Bj = {}
M.Brujula = Bj

local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function opt(k) return N.Get(D.ID, k) ~= false end

---------------------------------------------------------------------------
-- Los jefes en el plano
---------------------------------------------------------------------------
local function nombreEncuentro(id)
	local f = rawget(_G, "EJ_GetEncounterInfo")
	if type(f) ~= "function" or type(id) ~= "number" then return nil end
	local ok, nombre = pcall(f, id)
	if not ok or type(nombre) ~= "string" or secreto(nombre) or nombre == "" then return nil end
	return nombre
end

-- 1.4.4 (revisión): el número del diario NO es el del encuentro
-- (ENCOUNTER_START y los jefes de Alfa usan este): va 7.º en EJ_GetEncounterInfo.
local function deEncuentro(id)
	local f = rawget(_G, "EJ_GetEncounterInfo")
	if type(f) ~= "function" or type(id) ~= "number" then return nil end
	local ok, _, _, _, _, _, _, dId = pcall(f, id)
	if not ok then return nil end
	return N.LeerNumero(dId)
end

-- Los encuentros del juego en ese plano -> { { encuentro (diario), dungeon (encuentro), x, y } }
function Bj.DelJuego(mapa)
	local out = {}
	local EJ = rawget(_G, "C_EncounterJournal")
	if not (type(mapa) == "number" and type(EJ) == "table" and type(EJ.GetEncountersOnMap) == "function") then return out end
	local ok, lista = pcall(EJ.GetEncountersOnMap, mapa)
	if not ok or type(lista) ~= "table" then return out end
	for _, e in ipairs(lista) do
		if type(e) == "table" then
			local id, x, y = N.LeerNumero(e.encounterID), N.LeerNumero(e.mapX), N.LeerNumero(e.mapY)
			if id and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then out[#out + 1] = { encuentro = id, dungeon = deEncuentro(id), x = x, y = y } end
		end
	end
	return out
end

local function bajo(s) return type(s) == "string" and s:lower() or "" end

-- Los pines de un piso, en orden -> { { nombre, x, y, orden, vencido, siguiente, final, aprendido } }
-- 1.4.4: se arman una vez por cuadro y por mazmorra (arrastrar el mapa repinta en cada cuadro).
local cache = { t = nil, por = {} }
local armarPines
function Bj.Pines(mapa, key)
	local ahora = GetTime and GetTime() or 0
	local v = type(key) == "string" and D.Cuenta(key) or 0
	if cache.t ~= ahora then cache.t, cache.por = ahora, {} end
	local k = tostring(mapa) .. "|" .. tostring(key) .. "|" .. tostring(v) .. "|" .. tostring(D.Historia and D.Historia())
	local c = cache.por[k]
	if not c then c = armarPines(mapa, key) cache.por[k] = c end
	return c
end
function Bj.OlvidarPines() cache.t, cache.por = nil, {} end

armarPines = function(mapa, key)
	local out = {}
	if type(mapa) ~= "number" then return out end
	local jefes = type(key) == "string" and D.Jefes(key) or {}
	local porEnc, porNombre = {}, {}
	local final, ultimoOrden = nil, 0
	for i, j in ipairs(jefes) do
		if not j.rol then
			if type(j.encuentro) == "number" then porEnc[j.encuentro] = j end
			if type(j.nombre) == "string" then porNombre[bajo(j.nombre)] = j end
			local o = tonumber(j.orden) or i
			if o >= ultimoOrden then ultimoOrden, final = o, j end
		end
	end
	local sig = M.V and M.V.SiguienteJefe and key and M.V.SiguienteJefe(key) or nil
	local vistos = {}
	local function poner(j, nombre, x, y, i, aprendido)
		local p = { nombre = (j and j.nombre) or nombre or "?", x = x, y = y, aprendido = aprendido or nil }
		p.orden = j and (tonumber(j.orden) or j.indice) or (100 + i)
		vistos[bajo(p.nombre)] = true
		-- En modo historia el nombre de un jefe que aún no vences no se adelanta
		-- (igual que el camino de jefes de abajo: «Jefe 2»).
		if j and key and D.Descubierto and not D.Descubierto(key, j) then p.nombre = format(L["Jefe %d"], j.indice or p.orden) p.oculto = true end
		p.vencido = j and key and D.Vencido(key, j.id) ~= nil or false
		p.siguiente = j ~= nil and sig ~= nil and j.id == sig.id or false
		p.final = j ~= nil and final ~= nil and j.id == final.id or false
		p.jefe = j
		out[#out + 1] = p
	end
	for i, e in ipairs(Bj.DelJuego(mapa)) do
		local nombre = nombreEncuentro(e.encuentro)
		local j = (e.dungeon and porEnc[e.dungeon]) or porEnc[e.encuentro] or (nombre and porNombre[bajo(nombre)])
		poner(j, nombre, e.x, e.y, i)
	end
	-- Los que Alfa aprendió al pelear (1.4.0) y el juego no marca.
	local Md = M.MapaDentro
	for i, a in ipairs(Md and Md.Jefes and Md.Jefes(mapa) or {}) do
		if not vistos[bajo(a.nombre)] then poner(porNombre[bajo(a.nombre)], a.nombre, a.x, a.y, 50 + i, true) end
	end
	table.sort(out, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.nombre < b.nombre end)
	return out
end

---------------------------------------------------------------------------
-- Las salas: dónde quedan (se aprende solo)
---------------------------------------------------------------------------
local TOPE_SALAS = 40

function Bj.Sala()
	local f = rawget(_G, "GetSubZoneText")
	if type(f) ~= "function" then return nil end
	local ok, s = pcall(f)
	if not ok or type(s) ~= "string" or secreto(s) or s == "" then return nil end
	return s
end

local function salas(mapa)
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.salas) ~= "table" then d.salas = {} end
	if type(mapa) ~= "number" then return nil end
	if type(d.salas[mapa]) ~= "table" then d.salas[mapa] = {} end
	return d.salas[mapa]
end

function Bj.AprenderSala(mapa, sala, x, y)
	if type(sala) ~= "string" or sala == "" or type(x) ~= "number" or type(y) ~= "number" then return false end
	local t = salas(mapa)
	if not t then return false end
	if not t[sala] then
		local n = 0
		for _ in pairs(t) do n = n + 1 end
		if n >= TOPE_SALAS then return false end
	end
	t[sala] = { x = floor(x * 1000 + 0.5) / 1000, y = floor(y * 1000 + 0.5) / 1000 }
	return true
end

function Bj.LugarSala(mapa, sala)
	local t = type(sala) == "string" and salas(mapa)
	local p = t and t[sala]
	if type(p) == "table" and tonumber(p.x) and tonumber(p.y) then return tonumber(p.x), tonumber(p.y) end
	return nil
end

---------------------------------------------------------------------------
-- Dónde vas y hacia dónde
---------------------------------------------------------------------------
-- s = Md.Leer() ; pines = Bj.Pines(s.ver, s.key)
-- -> { x, y, fuente = "tu" | "sala" | "camino" } | nil
function Bj.Donde(s, pines)
	if not (s and s.ver) then return nil end
	if s.x and s.y and s.ver == s.mapa then return { x = s.x, y = s.y, fuente = "tu" } end
	if s.ver == s.mapa then
		local x, y = Bj.LugarSala(s.mapa, Bj.Sala())
		if x then return { x = x, y = y, fuente = "sala" } end
	end
	-- 1.4.4 (revisión): en un piso donde no estás, no se inventa por dónde vas.
	if s.mapa and s.ver ~= s.mapa then return nil end
	-- Entre el último que cayó y el siguiente (en este piso).
	local antes, despues
	for _, p in ipairs(pines or {}) do
		if p.vencido then antes = p end
		if p.siguiente then despues = p end
	end
	if antes and despues then return { x = (antes.x + despues.x) / 2, y = (antes.y + despues.y) / 2, fuente = "camino" } end
	if antes and not despues then return { x = antes.x, y = antes.y, fuente = "camino" } end
	return nil
end

-- El rumbo en el plano (el norte arriba): ángulo para SetRotation (0 = arriba,
-- crece al girar a la izquierda, como GetPlayerFacing) y su nombre.
local RUMBOS = { "al norte", "al noroeste", "al oeste", "al suroeste", "al sur", "al sureste", "al este", "al noreste" }
function Bj.Rumbo(desde, hacia)
	if not (desde and hacia) then return nil end
	local dx, dy = hacia.x - desde.x, hacia.y - desde.y
	if dx * dx + dy * dy < 0.0004 then return nil, L["aquí mismo"], 0 end
	local ang = atan2(-dx, -dy)
	if ang < 0 then ang = ang + 2 * pi end
	local i = floor((ang + pi / 8) / (pi / 4)) % 8 + 1
	return ang, L[RUMBOS[i]], sqrt(dx * dx + dy * dy)
end

local function rumboJugador()
	local f = rawget(_G, "GetPlayerFacing")
	if type(f) ~= "function" then return nil end
	local ok, r = pcall(f)
	if not ok then return nil end
	return N.LeerNumero(r)
end

-- El siguiente jefe en cualquier piso -> pin, piso (nombre) | nil
local function siguienteEn(s)
	for _, p in ipairs(s.pisos or {}) do
		for _, pin in ipairs(Bj.Pines(p.mapa, s.key)) do
			if pin.siguiente then return pin, p end
		end
	end
	return nil
end

-- Todo lo que dice la brújula -> { nombre, cuenta, total, sala, texto, flecha (ángulo) | nil, real }
function Bj.Leer(s)
	s = s or (M.MapaDentro and M.MapaDentro.Leer())
	local r = {}
	if not (s and s.dentro and s.key) then return nil end
	r.vencidos, r.total = D.Cuenta(s.key)
	r.sala = Bj.Sala()
	local sig = M.V and M.V.SiguienteJefe and M.V.SiguienteJefe(s.key)
	r.nombre = sig and sig.nombre or nil
	if sig and D.Descubierto and not D.Descubierto(s.key, sig) then r.nombre = format(L["Jefe %d"], sig.indice or 1) end
	if not sig then
		r.texto = L["¡Ya cayeron todos los jefes!"]
		return r
	end
	local pin, piso = siguienteEn(s)
	if not pin then
		r.texto = L["El juego no marca a este jefe en el plano: sigue el camino de jefes."]
		return r
	end
	if s.mapa and piso and piso.mapa ~= s.mapa then
		r.texto = format(L["Está en otro piso: %s."], piso.nombre or "?")
		return r
	end
	local pines = Bj.Pines(s.mapa, s.key)
	local donde = Bj.Donde({ ver = s.mapa, mapa = s.mapa, x = s.x, y = s.y }, pines)
	if not donde then
		r.texto = L["Ve hacia la marca del siguiente jefe en el mapa."]
		return r
	end
	local ang, nombre = Bj.Rumbo(donde, pin)
	if not ang then
		r.texto = L["Lo tienes muy cerca."]
		return r
	end
	local cara = donde.fuente == "tu" and rumboJugador() or nil
	if cara then
		r.flecha, r.real = ang - cara, true
		r.texto = format(L["Sigue la flecha: está %s."], nombre)
	else
		r.flecha = ang
		r.texto = donde.fuente == "camino" and format(L["Desde el último jefe, el siguiente queda %s."], nombre)
			or format(L["En el mapa, queda %s de esta sala."], nombre)
	end
	return r
end

---------------------------------------------------------------------------
-- La placa de la brújula
---------------------------------------------------------------------------
local placa
local ANCHO, ALTO = 290, 62

local function armar()
	placa = CreateFrame("Button", "AlfaBrujula", K.Raiz and K.Raiz() or UIParent)
	placa:SetSize(ANCHO, ALTO)
	placa:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -240, -200)
	placa:SetFrameStrata("MEDIUM")
	placa.caja = K.Caja(placa, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	placa.Aro = K.Icono(placa, "ic-mazmorra", 40, "textoTenue")
	placa.Aro:SetPoint("LEFT", placa, "LEFT", ESP.s, 0)
	placa.Aro:SetAlpha(0.35)
	placa.Flecha = K.Icono(placa, "ic-flecha", 26, "acento", "OVERLAY")
	placa.Flecha:SetPoint("CENTER", placa.Aro, "CENTER", 0, 0)
	placa.Titulo = K.Texto(placa, "etiqueta", "texto")
	placa.Titulo:SetPoint("TOPLEFT", placa, "TOPLEFT", 40 + 2 * ESP.s, -ESP.s)
	placa.Titulo:SetPoint("RIGHT", placa, "RIGHT", -ESP.s, 0)
	placa.Titulo:SetJustifyH("LEFT")
	placa.Titulo:SetWordWrap(false)
	placa.Texto = K.Texto(placa, "pequeno", "textoSuave")
	placa.Texto:SetPoint("TOPLEFT", placa.Titulo, "BOTTOMLEFT", 0, -2)
	placa.Texto:SetJustifyH("LEFT")
	placa:SetScript("OnClick", function()
		if M.MapaDentro and M.MapaDentro.Abrir then M.MapaDentro.Abrir() end
	end)
	if K.ConInfo then K.ConInfo(placa, L["Brújula de la mazmorra"], L["El siguiente jefe y hacia dónde queda. Un clic abre el mapa de la mazmorra."]) end
	placa:RegisterForClicks("LeftButtonUp")
	-- 1.4.1: los scripts de ratón ya puestos; en combate no toma clics.
	placa:EnableMouse(not enCombate())
	if K.Movible then pcall(K.Movible, placa, "mazmorras.brujula", { nombre = L["Brújula de la mazmorra"], orden = 70 }) end
	placa:Hide()
end

local function debeVerse(s)
	return opt("brujula") and s and s.dentro and s.key ~= nil and not (N.Permitido and not N.Permitido())
end

function Bj.Pintar()
	local s = M.MapaDentro and M.MapaDentro.Leer()
	if not debeVerse(s) then
		if placa then placa:Hide() end
		N.Quitar("mazmorras.brujula")
		return
	end
	if not placa then armar() end
	local r = Bj.Leer(s)
	if not r then placa:Hide() return end
	local cuenta = r.total and r.total > 0 and format(L["%d de %d"], r.vencidos or 0, r.total) or nil
	local titulo = r.nombre and (cuenta and format("%s  ·  %s", r.nombre, cuenta) or r.nombre) or (cuenta or L["Brújula de la mazmorra"])
	K.Escribir(placa.Titulo, titulo)
	if K.Encajar then pcall(K.Encajar, placa.Titulo, ANCHO - 40 - 3 * ESP.s, { "etiqueta", "pequeno", "nota" }) end
	local texto = r.texto or ""
	if r.sala then texto = format(L["Estás en: %s."], r.sala) .. " " .. texto end
	K.Escribir(placa.Texto, texto)
	-- La placa crece con su texto (hasta 3 renglones): nada se sale de su caja.
	local hT = K.Parrafo(placa.Texto, ANCHO - 40 - 3 * ESP.s, 3)
	local hTi = K.num(K.AltoTexto and K.AltoTexto(placa.Titulo), 14)
	placa:SetHeight(max(ALTO, floor(ESP.s * 2 + hTi + 2 + hT + 0.5)))
	if r.flecha and placa.Flecha.SetRotation then
		placa.Flecha:SetRotation(r.flecha)
		placa.Flecha:Show()
		K.SetIcono(placa.Flecha, "ic-flecha", r.real and "acento" or "aviso")
	else
		placa.Flecha:Hide()
	end
	placa:Show()
	-- Con tu posición real la flecha gira contigo; si no, basta con los cambios.
	if r.real then N.Cada("mazmorras.brujula", 0.2, Bj.Pintar) else N.Quitar("mazmorras.brujula") end
end

function Bj.Visible() return placa ~= nil and placa:IsShown() end
function Bj.Placa() return placa end

local function luego() N.Una("mazmorras.brujulaCambio", 0.5, Bj.Pintar) end
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "BOSS_KILL" }) do
	pcall(A.RegisterEvent, ev, luego)
end
A.RegisterEvent("PLAYER_REGEN_DISABLED", function() if placa then placa:EnableMouse(false) end end)
A.RegisterEvent("PLAYER_REGEN_ENABLED", function() if placa then placa:EnableMouse(true) end luego() end)
A.On("SETTING_CHANGED", function(path) if type(path) == "string" and path:find("^" .. (D.ID or "mazmorras") .. "%.") then luego() end end)

-- Al empezar la pelea contra un jefe: la sala en la que estás queda en su pin.
A.RegisterEvent("ENCOUNTER_START", function(_, encuentro)
	encuentro = N.LeerNumero(encuentro)
	if not encuentro then return end
	local mapa = C_Map and C_Map.GetBestMapForUnit and N.LeerNumero((select(2, pcall(C_Map.GetBestMapForUnit, "player"))))
	if not mapa then return end
	for _, e in ipairs(Bj.DelJuego(mapa)) do
		if e.dungeon == encuentro or e.encuentro == encuentro then Bj.AprenderSala(mapa, Bj.Sala(), e.x, e.y) return end
	end
end)

---------------------------------------------------------------------------
-- La tecla del mapa dentro de la mazmorra
---------------------------------------------------------------------------
local dueno = CreateFrame("Frame")
local botonTecla = CreateFrame("Button", "AlfaMazmorraMapaTecla", UIParent)
botonTecla:SetScript("OnClick", function() if M.MapaDentro then M.MapaDentro.Alternar() end end)
botonTecla:EnableMouse(false)
botonTecla:Hide()
local puestas = false

local function teclasMapa()
	local f = rawget(_G, "GetBindingKey")
	if type(f) ~= "function" then return {} end
	local ok, a, b = pcall(f, "TOGGLEWORLDMAP")
	if not ok then return {} end
	local t = {}
	if type(a) == "string" and a ~= "" then t[#t + 1] = a end
	if type(b) == "string" and b ~= "" then t[#t + 1] = b end
	return t
end

function Bj.Teclas()
	if enCombate() then N.FueraDeCombate("mazmorras.teclaMapa", Bj.Teclas) return end
	local limpiar, clic, poner = rawget(_G, "ClearOverrideBindings"), rawget(_G, "SetOverrideBindingClick"), rawget(_G, "SetOverrideBinding")
	if type(limpiar) ~= "function" or type(clic) ~= "function" then return end
	local s = M.MapaDentro and M.MapaDentro.Leer()
	local quiere = opt("mapaConM") and s and s.dentro and s.key ~= nil
	if puestas then pcall(limpiar, dueno) puestas = false end
	if not quiere then return end
	for _, tecla in ipairs(teclasMapa()) do
		pcall(clic, dueno, false, tecla, "AlfaMazmorraMapaTecla")
		-- Alt + la tecla: el mapa del juego, como siempre.
		-- (1.4.4: solo si esa tecla está libre: nunca se pisa lo que el jugador tenga ahí.)
		local accion = rawget(_G, "GetBindingAction")
		local libre = type(accion) ~= "function" or (select(2, pcall(accion, "ALT-" .. tecla)) or "") == ""
		if type(poner) == "function" and libre and not tecla:find("ALT%-") then pcall(poner, dueno, false, "ALT-" .. tecla, "TOGGLEWORLDMAP") end
		puestas = true
	end
end
function Bj.TeclasPuestas() return puestas end

-- (UPDATE_BINDINGS no: poner las teclas lo dispara y daría vueltas sin fin.)
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
	pcall(A.RegisterEvent, ev, function() N.Una("mazmorras.teclaMapa", 1, Bj.Teclas) end)
end
A.On("SETTING_CHANGED", function(path) if path == (D.ID or "mazmorras") .. ".mapaConM" then Bj.Teclas() end end)

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Brujula = function() return Bj.Leer() end
