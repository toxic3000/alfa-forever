-- Alfa - Curación: el maná de los curanderos del grupo (toxic3000 / La Jauría). GPL-3.0.
--
-- Una lista chica arriba de tus marcos con el maná de quienes curan (rol de
-- curandero; si nadie tiene rol, las clases que curan). Solo en grupo y con
-- otro curandero además de ti, o contigo si curas en banda. No atrapa clics.
--   * Fuera de combate el maná se lee y se colorea (rojo bajo 30 %, amarillo
--     bajo 60 %). En combate puede llegar secreto: el porcentaje va directo
--     al texto con UnitPowerPercent y una curva, sin compararse.
--   * Al terminar una pelea la lista se destaca unos segundos («Maná tras la
--     pelea»): es cuando el grupo decide si esperar a sus curanderos.
--   * 1.3.1: quiénes curan (nombre, color, si eres tú) se arma solo cuando
--     cambia el grupo (GROUP_ROSTER_UPDATE, PLAYER_ROLES_ASSIGNED,
--     UNIT_NAME_UPDATE, al entrar); el reloj de cada segundo solo repinta los
--     porcentajes, sin tablas nuevas.
--   M.Mana.Lista() ; M.Mana.Refrescar() ; M.Mana.Sucia()

local ADDON, M = ...
local N = AlfaNucleo
local T = N.Kit
local L = M.L
local ID = M.ID
local secreto = M.Secreto

local Mn = {}
M.Mana = Mn

local MAX_FILAS = 8
local FILA_H = 14
local ANCHO = 150
local DESTACAR = 12 -- segundos tras la pelea
local MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0
local CURAN = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true }

local function opt(k) return N.Get(ID, k) end

local function leer(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if not ok or secreto(v) then return nil end
	return v
end

local curva
do
	local CU = C_CurveUtil
	if CU and CU.CreateCurve then
		local ok, c = pcall(CU.CreateCurve)
		if ok and c and pcall(function() c:AddPoint(0, 0); c:AddPoint(1, 100) end) then curva = c end
	end
end

-- Las unidades del grupo: "player", "party1".. o "raid1"..
local function unidades()
	local t = {}
	if IsInRaid and IsInRaid() then
		local n = leer(GetNumGroupMembers) or 0
		for i = 1, math.min(40, n) do t[#t + 1] = "raid" .. i end
	elseif IsInGroup and IsInGroup() then
		t[1] = "player"
		for i = 1, 4 do t[#t + 1] = "party" .. i end
	end
	return t
end

-- 1.3.3: sin roles en el grupo, solo quienes Alfa vio lanzar una cura (por
-- nombre, esta sesión): un druida feral o un paladín de reprensión no salen.
local curaron = {}
Mn.curaron = curaron
local nombreDe = {} -- unidad -> su nombre la última vez (un nombre que llega tarde conserva su cura)

-- Los curanderos del grupo -> { { unidad, nombre, clase } }, y si salió de
-- quienes curaron (sin roles).
function Mn.Lista()
	local lista, porRol, porClase = {}, {}, {}
	local hayRoles = false
	for _, u in ipairs(unidades()) do
		local existe = leer(UnitExists, u)
		if existe then
			local rol = leer(UnitGroupRolesAssigned, u)
			if type(rol) == "string" and rol ~= "NONE" then hayRoles = true end
			local _, clase = nil, nil
			local okC, _n, c = pcall(UnitClass, u)
			if okC and not secreto(c) then clase = c end
			local nombre = leer(UnitName, u)
			if type(nombre) == "string" then nombreDe[u] = nombre end
			local d = { unidad = u, nombre = type(nombre) == "string" and nombre or u, clase = clase }
			if rol == "HEALER" then porRol[#porRol + 1] = d end
			if clase and CURAN[clase] and type(nombre) == "string" and curaron[nombre] then porClase[#porClase + 1] = d end
		end
	end
	local fuente = hayRoles and porRol or porClase
	for i = 1, math.min(MAX_FILAS, #fuente) do lista[i] = fuente[i] end
	return lista, not hayRoles
end

-- ¿Una cura? (las de Hechizos.lua: categoría «cura»)
local function esCura(id)
	if secreto(id) or type(id) ~= "number" then return false end
	local k = M.ClaveDe and M.ClaveDe(id)
	return k ~= nil and M.CATEGORIA and M.CATEGORIA[k] == "cura"
end

local function delGrupo(u)
	return type(u) == "string" and (u == "player" or u:find("^party%d") ~= nil or u:find("^raid%d") ~= nil)
end

---------------------------------------------------------------------------
-- El marco (no seguro, sin ratón)
---------------------------------------------------------------------------

local marco
local destacarHasta = 0

local function texto(padre, rol)
	local fs = padre:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	if T and T.Letra then T.Letra(fs, rol) end
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetWordWrap(false)
	return fs
end

local function crear()
	if marco or not M.ancla then return marco end
	marco = CreateFrame("Frame", "AlfaCuracionMana", M.ancla)
	marco:SetSize(ANCHO, 20)
	marco:SetPoint("BOTTOMLEFT", M.ancla, "TOPLEFT", 0, 30)
	if marco.EnableMouse then marco:EnableMouse(false) end
	marco.fondo = marco:CreateTexture(nil, "BACKGROUND")
	marco.fondo:SetTexture("Interface\\Buttons\\WHITE8x8")
	marco.fondo:SetAllPoints(marco)
	-- 1.5.1: el fondo del Kit con la opacidad de lo que va sobre el mundo.
	T.Pintar(marco.fondo, function(t) local r, g, b = T.Color("fondo") t:SetVertexColor(r, g, b, T.OPACIDAD.hud) end)
	marco.titulo = texto(marco, "caption")
	marco.titulo:SetJustifyH("LEFT")
	marco.titulo:SetPoint("TOPLEFT", marco, "TOPLEFT", 6, -3)
	marco.titulo:SetWidth(ANCHO - 12)
	marco.filas = {}
	for i = 1, MAX_FILAS do
		local f = {}
		f.nombre = texto(marco, "caption")
		f.nombre:SetJustifyH("LEFT")
		f.nombre:SetPoint("TOPLEFT", marco, "TOPLEFT", 6, -3 - i * FILA_H)
		f.nombre:SetWidth(ANCHO - 54)
		f.valor = texto(marco, "caption")
		f.valor:SetJustifyH("RIGHT")
		f.valor:SetPoint("TOPRIGHT", marco, "TOPRIGHT", -6, -3 - i * FILA_H)
		f.valor:SetWidth(44)
		marco.filas[i] = f
	end
	marco:Hide()
	return marco
end

-- Pinta el porcentaje de una fila: legible (con color) o secreto (directo).
local function pintarValor(f, u)
	local v, mx = leer(UnitPower, u, MANA), leer(UnitPowerMax, u, MANA)
	if type(v) == "number" and type(mx) == "number" and mx > 0 then
		local p = v / mx
		f.valor:SetFormattedText("%d%%", math.floor(p * 100 + 0.5))
		-- 1.5.1: peligro, aviso e info del Kit (siguen el estilo y el daltonismo).
		f.valor:SetTextColor(T.Color(p < 0.3 and "peligro" or p < 0.6 and "aviso" or "info"))
		f.pct = p
		return true
	end
	f.pct = nil
	if curva and UnitPowerPercent then
		local ok, p = pcall(UnitPowerPercent, u, MANA, false, curva)
		-- 1.3.1: lo secreto primero (ni siquiera se compara con nil).
		if ok and (secreto(p) or type(p) == "number") then
			f.valor:SetTextColor(T.Color("info"))
			if pcall(f.valor.SetFormattedText, f.valor, "%.0f%%", p) then return true end
		end
	end
	return false
end

-- 1.3.1: los curanderos de ahora; se arman solo cuando cambia el grupo.
local lista, otros, sucia = {}, 0, true

function Mn.Sucia() sucia = true end

local porCura = false
local function armar()
	sucia = false
	lista, porCura = Mn.Lista()
	-- Contigo solo, no hace falta: la lista sirve cuando hay otro curandero.
	otros = 0
	for _, d in ipairs(lista) do
		d.yo = leer(UnitIsUnit, d.unidad, "player") and true or false
		if not d.yo then otros = otros + 1 end
		if d.clase and M.ColorDeClase then d.r, d.g, d.b = M.ColorDeClase(d.clase) end
	end
end

function Mn.Refrescar()
	if not crear() then return end
	local quiere = opt("activo") and opt("mana") and IsInGroup and IsInGroup()
	if not quiere then
		Mn.filas = 0
		return marco:Hide()
	end
	if sucia then armar() end
	if otros == 0 then
		Mn.filas = 0
		return marco:Hide()
	end
	-- 1.3.7: con el asa para mover a la vista, el cuadro sube encima de ella
	-- (antes la tapaba y no se podía arrastrar).
	local conAsa = M.asa and M.asa:IsShown() and true or false
	if marco.alfaConAsa ~= conAsa then
		marco.alfaConAsa = conAsa
		marco:ClearAllPoints()
		if conAsa then
			marco:SetPoint("BOTTOMLEFT", M.asa, "TOPLEFT", 0, 4)
		else
			marco:SetPoint("BOTTOMLEFT", M.ancla, "TOPLEFT", 0, 30)
		end
	end
	local n = 0
	for i, f in ipairs(marco.filas) do
		local d = lista[i]
		if d and pintarValor(f, d.unidad) then
			n = n + 1
			-- El nombre y su color, solo si la fila cambió de curandero.
			if f.alfaDato ~= d then
				f.alfaDato = d
				f.nombre:SetText(d.nombre)
				if d.r then f.nombre:SetTextColor(d.r, d.g, d.b, 1) else f.nombre:SetTextColor(1, 1, 1, 1) end
			end
			f.nombre:Show()
			f.valor:Show()
		else
			f.nombre:Hide()
			f.valor:Hide()
		end
	end
	Mn.filas = n
	local destacado = (GetTime and GetTime() or 0) < destacarHasta and not M.EnCombate()
	Mn.destacado = destacado
	-- 1.3.3: sin roles, el título dice que son quienes curaron.
	if porCura then
		marco.titulo:SetText(destacado and L["Tras la pelea: quienes curaron"] or L["Maná: quienes curaron"])
	else
		marco.titulo:SetText(destacado and L["Maná tras la pelea"] or L["Maná"])
	end
	marco.titulo:SetTextColor(T.Color(destacado and "acento" or "textoSuave")) -- 1.5.1: el acento de verdad
	marco:SetHeight(6 + (n + 1) * FILA_H)
	marco:SetAlpha(destacado and 1 or (M.EnCombate() and 0.6 or 0.8))
	marco:SetShown(n > 0)
end

---------------------------------------------------------------------------
-- 1.4.3 (43): «Poco maná»: al terminar una pelea en grupo, si un curandero
-- (que no eres tú) quedó bajo el 30 % de maná, un aviso corto para que el
-- grupo lo espere antes de jalar. Solo fuera de combate y con el maná
-- legible (secreto: no se compara, no se avisa). Una vez por curandero cada
-- Mn.ENTRE_AVISOS segundos. No necesita los marcos de Curación prendidos
-- (el que más lo usa es el tanque). Ajuste curacion.manaAviso (sí).
---------------------------------------------------------------------------
M.AJUSTES.manaAviso = true
Mn.BAJO = 0.3
Mn.ENTRE_AVISOS = 90
local avisadoA = {} -- nombre -> GetTime() del último aviso

-- -> { { nombre, pct } } de los curanderos (sin ti) bajo Mn.BAJO, legibles.
function Mn.Bajos()
	local out = {}
	if not (IsInGroup and IsInGroup()) then return out end
	local l = Mn.Lista()
	for _, d in ipairs(l) do
		if not leer(UnitIsUnit, d.unidad, "player") and leer(UnitIsDeadOrGhost, d.unidad) ~= true then
			local v, mx = leer(UnitPower, d.unidad, MANA), leer(UnitPowerMax, d.unidad, MANA)
			if type(v) == "number" and type(mx) == "number" and mx > 0 and v / mx < Mn.BAJO then
				out[#out + 1] = { nombre = d.nombre, pct = math.floor(v * 100 / mx + 0.5) }
			end
		end
	end
	return out
end

function Mn.AvisarBajo()
	if N.Get(ID, "manaAviso") == false or M.EnCombate() then return false end
	local ahora = GetTime and GetTime() or 0
	local nuevos = {}
	for _, b in ipairs(Mn.Bajos()) do
		local antes = avisadoA[b.nombre]
		if not antes or ahora - antes >= Mn.ENTRE_AVISOS then nuevos[#nuevos + 1] = b end
	end
	if #nuevos == 0 then return false end
	for _, b in ipairs(nuevos) do avisadoA[b.nombre] = ahora end
	local titulo
	if #nuevos == 1 then
		titulo = string.format(L["%s tiene poco maná (%d %%)"], nuevos[1].nombre, nuevos[1].pct)
	else
		local t = {}
		for i = 1, math.min(3, #nuevos) do t[i] = string.format("%s %d %%", nuevos[i].nombre, nuevos[i].pct) end
		titulo = string.format(L["Poco maná: %s"], table.concat(t, ", "))
	end
	N.Kit.Aviso({ id = "curacion.manaBajo", titulo = titulo, texto = L["Esperen a que beba antes de jalar a los siguientes."],
		icono = "ic-curacion", tono = "aviso", duracion = 10, prioridad = 3, agrupar = false })
	return true
end
Mn.OlvidarAvisos = function() avisadoA = {} end

N.Evento("PLAYER_REGEN_ENABLED", function()
	destacarHasta = (GetTime and GetTime() or 0) + DESTACAR
	Mn.Refrescar()
	if N.Get(ID, "manaAviso") ~= false and IsInGroup and IsInGroup() then
		N.Una("curacion.manaBajo", 2, function() N.FueraDeCombate("curacion.manaBajo", Mn.AvisarBajo) end)
	end
end)
-- Un reloj chico: el maná cambia muy seguido para ir por eventos de cada uno.
-- Solo repinta los porcentajes: la lista ya está armada. 1.3.2: solo corre en
-- grupo, con los marcos y el maná prendidos; si no, se quita (N.Quitar).
local function reloj()
	if marco and marco:IsShown() or (IsInGroup and IsInGroup() and opt("mana")) then Mn.Refrescar() end
end
function Mn.Reloj()
	local quiere = opt("activo") and opt("mana") and IsInGroup and IsInGroup() and true or false
	if quiere and not N.HayTarea("curacion.mana") then
		N.Cada("curacion.mana", 1, reloj)
	elseif not quiere and N.HayTarea("curacion.mana") then
		N.Quitar("curacion.mana")
	end
	return quiere
end
-- (Se decide al entrar al mundo: al cargar todavía no están tus ajustes.)

-- Cambió el grupo (quién está, sus roles o un nombre): la lista se vuelve a armar.
local function cambioGrupo() sucia = true Mn.Reloj() Mn.Refrescar() end
N.Evento("GROUP_ROSTER_UPDATE", cambioGrupo)
N.Evento("PLAYER_ROLES_ASSIGNED", cambioGrupo)
N.Evento("PLAYER_ENTERING_WORLD", cambioGrupo)
-- 1.3.3: alguien del grupo lanzó una cura: entra a la lista (si no estaba).
N.Evento("UNIT_SPELLCAST_SUCCEEDED", function(_, u, _, id)
	if not delGrupo(u) or not esCura(id) then return end
	local nombre = leer(UnitName, u)
	if type(nombre) ~= "string" or curaron[nombre] then return end
	curaron[nombre] = true
	cambioGrupo()
end)
N.Evento("UNIT_NAME_UPDATE", function(_, u)
	if not delGrupo(u) then return end
	-- 1.3.3: si quien curó cambió de nombre (llegó tarde), sigue contando.
	local antes, ahora = nombreDe[u], leer(UnitName, u)
	if antes and curaron[antes] and type(ahora) == "string" then curaron[ahora] = true end
	cambioGrupo()
end)
N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) == "string" and path:sub(1, #ID + 1) == ID .. "." then Mn.Reloj() Mn.Refrescar() end
end)
