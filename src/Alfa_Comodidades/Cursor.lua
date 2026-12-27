-- Alfa - Comodidades: el círculo del cursor (1.9.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Un aro alrededor del cursor para no perderlo en plena pelea. Por dentro, un
-- aro que se vacía con la recarga global; por fuera, uno que se llena con lo
-- que lanzas (y se vacía con lo que canalizas).
--
-- Ajustes comodidades.cursor* (de fábrica, apagado: la página lo ofrece). Se ve
-- siempre, solo peleando o solo en mazmorras y bandas (cursorCuando).
--
-- Ligero: el OnUpdate solo corre mientras se ve y solo mueve el marco si el
-- cursor cambió de lugar; los aros los anima el juego (marcos Cooldown). Apagado
-- no escucha nada. Nunca toma el ratón (K.SinRaton).
--
-- Cliente: GetCursorPosition (InputDocumentation), UnitCastingInfo y
-- UnitChannelInfo (UnitDocumentation: inicio y fin en milisegundos), C_Spell.
-- GetSpellCooldown (SpellSharedDocumentation: isOnGCD nunca es secreto). Si los
-- tiempos llegan secretos, el objeto de duración del cliente, sin leerlo.

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit
local ID = M.ID

local C = {}
M.Cursor = C

local type, pcall, ipairs, tonumber, max, min = type, pcall, ipairs, tonumber, math.max, math.min

local TEXTURA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\cursor-aro"
local ARO, GLOBAL, LANZAR = 36, 26, 48 -- el diámetro de cada aro
local TOPE_GLOBAL = 1.6 -- la recarga global dura 1.5 s o menos
-- El hechizo del juego que solo tiene la recarga global (el número cambia según el cliente).
local SOLO_GLOBAL = { 61304, 29515 }
local RECIENTES = 4 -- si ninguno sirve, se mira en lo último que lanzaste

local marco
local peleando = false
local recientes = {}
local puestoInicio, puestoDura

local legible = M.Legible

local function secreto(v) return issecretvalue and issecretvalue(v) and true or false end

---------------------------------------------------------------------------
-- Los aros
---------------------------------------------------------------------------
local function quitar(cd)
	if cd and cd.alfaPuesto then
		cd.alfaPuesto = nil
		pcall(cd.Clear, cd)
	end
end

local function poner(cd, inicio, dura)
	cd.alfaPuesto = pcall(cd.SetCooldown, cd, inicio, dura) or nil
end

-- Con el objeto de duración del cliente (tiempos secretos: ni se leen ni se comparan). -> puesto
local function ponerObjeto(cd, fn, ...)
	if not (type(fn) == "function" and cd.SetCooldownFromDurationObject) then return false end
	local ok, dur = pcall(fn, ...)
	if not ok or not (secreto(dur) or type(dur) == "table" or type(dur) == "userdata") then return false end
	if not pcall(cd.SetCooldownFromDurationObject, cd, dur, true) then return false end
	cd.alfaPuesto = true
	return true
end

-- -> inicio, duración legibles | nil, true (corre, con tiempos secretos) | nil
local function globalDe(id, solo)
	local fn = C_Spell and C_Spell.GetSpellCooldown
	if not fn then
		local s, d = N.Cliente.RecargaHechizo(id)
		if d > 0 and d <= TOPE_GLOBAL then return s, d end
		return nil
	end
	local ok, info = pcall(fn, id)
	if not ok or secreto(info) or type(info) ~= "table" then return nil end
	local s, d = legible(info.startTime), legible(info.duration)
	if type(s) == "number" and type(d) == "number" then
		if d > 0 and d <= TOPE_GLOBAL then return s, d end
		return nil
	end
	if legible(info.isOnGCD) == true or (solo and legible(info.isActive) == true) then return nil, true end
	return nil
end

function C.LeerGlobal()
	if not (marco and marco:IsShown()) then return end
	local cd = marco.Global
	if not M.Get("cursorGlobal") then return quitar(cd) end
	for i = 1, #SOLO_GLOBAL + #recientes do
		local id = SOLO_GLOBAL[i] or recientes[i - #SOLO_GLOBAL]
		local s, d = globalDe(id, i <= #SOLO_GLOBAL)
		if s then
			if not cd.alfaPuesto or s ~= puestoInicio or d ~= puestoDura then
				puestoInicio, puestoDura = s, d
				poner(cd, s, d)
			end
			return
		end
		if d and ponerObjeto(cd, C_Spell.GetSpellCooldownDuration, id, false) then
			puestoInicio, puestoDura = nil, nil
			return
		end
	end
	quitar(cd)
end

-- Lo que devuelve UnitCastingInfo o UnitChannelInfo: 1.º el nombre, 4.º y 5.º inicio y fin (ms).
local function lanzando(cd, info, objeto, canaliza)
	if type(info) ~= "function" then return false end
	local ok, nombre, _, _, inicio, fin = pcall(info, "player")
	if not ok then return false end
	if not secreto(nombre) and nombre == nil then return false end
	pcall(cd.SetReverse, cd, not canaliza) -- lo que lanzas se llena; lo que canalizas se vacía
	inicio, fin = legible(inicio), legible(fin)
	if type(inicio) == "number" and type(fin) == "number" then
		if fin <= inicio then return false end
		poner(cd, inicio / 1000, (fin - inicio) / 1000)
		return true
	end
	return ponerObjeto(cd, objeto, "player")
end

function C.LeerLanzar()
	if not (marco and marco:IsShown()) then return end
	local cd = marco.Lanzar
	if M.Get("cursorLanzar") then
		if lanzando(cd, UnitCastingInfo, UnitCastingDuration, false) then return end
		if lanzando(cd, UnitChannelInfo, UnitChannelDuration, true) then return end
	end
	quitar(cd)
end

---------------------------------------------------------------------------
-- El marco
---------------------------------------------------------------------------
local vistoX, vistoY

local function seguir(self)
	local x, y = GetCursorPosition()
	if x == vistoX and y == vistoY then return end
	vistoX, vistoY = x, y
	local ux, uy = K.CursorEnUI()
	local mia = K.num(self:GetEffectiveScale(), 1)
	local razon = mia > 0 and K.num(UIParent:GetEffectiveScale(), 1) / mia or 1
	self:ClearAllPoints()
	self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", ux * razon, uy * razon)
end
C.Seguir = seguir -- (para el banco)

local function aro(nivel)
	local ok, cd = pcall(CreateFrame, "Cooldown", nil, marco, "CooldownFrameTemplate")
	if not ok or type(cd) ~= "table" then cd = CreateFrame("Cooldown", nil, marco) end
	cd:ClearAllPoints()
	cd:SetPoint("CENTER", marco, "CENTER", 0, 0)
	cd:SetFrameLevel(K.num(marco:GetFrameLevel(), 1) + nivel)
	pcall(cd.SetDrawEdge, cd, false)
	pcall(cd.SetDrawBling, cd, false)
	pcall(cd.SetHideCountdownNumbers, cd, true)
	pcall(cd.SetSwipeTexture, cd, TEXTURA)
	cd.noCooldownCount = true -- (los contadores de otros no escriben encima)
	K.SinRaton(cd, "comodidades.cursor.aro")
	return cd
end

local function pintar()
	local r, g, b = K.Color("acento")
	marco.Aro:SetVertexColor(r, g, b, 1)
	pcall(marco.Lanzar.SetSwipeColor, marco.Lanzar, r, g, b, 1)
	r, g, b = K.Color("texto")
	pcall(marco.Global.SetSwipeColor, marco.Global, r, g, b, 1)
end

local function armar()
	if marco then return marco end
	marco = CreateFrame("Frame", "AlfaCursor", type(N.Capa) == "table" and N.Capa or UIParent)
	marco:SetFrameStrata("TOOLTIP")
	marco:Hide()
	K.SinRaton(marco, "comodidades.cursor")
	marco.Aro = marco:CreateTexture(nil, "ARTWORK")
	marco.Aro:SetAllPoints(marco)
	marco.Aro:SetTexture(TEXTURA)
	marco.Global = aro(1)
	marco.Lanzar = aro(1)
	K.Pintar(marco, pintar)
	N.Script(marco, "OnUpdate", seguir, "OnUpdate Comodidades: círculo del cursor")
	return marco
end
C.Marco = function() return marco end

local function medidas()
	local t = max(0.5, min(2, tonumber(N.Get(ID, "cursorTam")) or 1))
	marco:SetSize(ARO * t, ARO * t)
	marco.Global:SetSize(GLOBAL * t, GLOBAL * t)
	marco.Lanzar:SetSize(LANZAR * t, LANZAR * t)
	marco:SetAlpha(max(0.2, min(1, tonumber(N.Get(ID, "cursorOpacidad")) or 0.8)))
end

---------------------------------------------------------------------------
-- Cuándo se ve
---------------------------------------------------------------------------
function C.Toca()
	if not M.Get("cursor") then return false end
	local cuando = N.Get(ID, "cursorCuando")
	if cuando == "pelea" then return peleando end
	if cuando == "mazmorra" then
		-- (un campo de batalla también es una instancia; sin poder leer el tipo, se muestra)
		local dentro, tipo = N.Cliente.EnInstancia()
		return dentro and (tipo == nil or tipo == "party" or tipo == "raid") or false
	end
	return true
end

local oye = CreateFrame("Frame")
local MIOS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_FAILED",
	"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP" }
local LANZASTE = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_SUCCEEDED = true, UNIT_SPELLCAST_CHANNEL_START = true }

local function anotar(id)
	id = legible(id)
	if type(id) ~= "number" then return end
	for i = #recientes, 1, -1 do if recientes[i] == id then table.remove(recientes, i) end end
	table.insert(recientes, 1, id)
	recientes[RECIENTES + 1] = nil
end

-- Lo que hace falta oír según lo que se ve (nada si está apagado).
local function escuchar(viendo)
	oye:UnregisterAllEvents()
	if not M.Get("cursor") then return end
	oye:RegisterEvent("PLAYER_REGEN_DISABLED")
	oye:RegisterEvent("PLAYER_REGEN_ENABLED")
	oye:RegisterEvent("PLAYER_ENTERING_WORLD")
	if not viendo then return end
	local global, lanzar = M.Get("cursorGlobal"), M.Get("cursorLanzar")
	if global then oye:RegisterEvent("SPELL_UPDATE_COOLDOWN") end
	if global or lanzar then
		for _, ev in ipairs(MIOS) do oye:RegisterUnitEvent(ev, "player") end
	end
end

function C.Revisar()
	local ver = C.Toca()
	if not ver then
		if marco then
			marco:Hide()
			quitar(marco.Global)
			quitar(marco.Lanzar)
		end
		return escuchar(false)
	end
	armar()
	medidas()
	vistoX, vistoY = nil, nil
	marco:Show()
	seguir(marco)
	escuchar(true)
	C.LeerGlobal()
	C.LeerLanzar()
end

local function alOir(ev, _, _, id)
	if ev == "PLAYER_REGEN_DISABLED" or ev == "PLAYER_REGEN_ENABLED" then
		peleando = ev == "PLAYER_REGEN_DISABLED"
		if N.Get(ID, "cursorCuando") == "pelea" then C.Revisar() end
	elseif ev == "PLAYER_ENTERING_WORLD" then
		peleando = InCombatLockdown and InCombatLockdown() and true or false
		C.Revisar()
	elseif ev == "SPELL_UPDATE_COOLDOWN" then
		C.LeerGlobal()
	else
		if LANZASTE[ev] then
			anotar(id)
			C.LeerGlobal()
		end
		C.LeerLanzar()
	end
end
N.Script(oye, "OnEvent", function(_, ev, ...) M.Seguro(alOir, ev, ...) end, "OnEvent Comodidades: círculo del cursor")
C.AlOir = alOir -- (para el banco)

function C.Cuandos()
	return { { valor = "siempre", texto = L["Siempre"] }, { valor = "pelea", texto = L["Solo peleando"] },
		{ valor = "mazmorra", texto = L["Solo en mazmorras y bandas"] } }
end

M.AlCambiar({ "cursor", "cursorCuando", "cursorTam", "cursorOpacidad", "cursorGlobal", "cursorLanzar" }, function()
	peleando = InCombatLockdown and InCombatLockdown() and true or false
	C.Revisar()
end)
