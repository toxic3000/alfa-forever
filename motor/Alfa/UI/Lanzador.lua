-- Alfa - el botón flotante (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (oleada 3, A): escrito de cero para Alfa. Un botón pequeño con el lobo
-- que el jugador pone donde quiera (ui.launcher, apagado de fábrica):
--   * clic: abre o cierra la ventana de Alfa (y trae de vuelta un Alfa oculto),
--     igual que el lobo del minimapa (AlfaBase.Minimapa.AbrirAlfa);
--   * clic derecho: el menú de Alfa;
--   * arrastrar: lo mueve (con «Fijar la flecha y los botones», ui.lockHud,
--     solo con Mayús); su lugar es ui.launcherPos, su centro desde la esquina
--     de abajo a la izquierda de la pantalla.
-- Sigue las reglas del rastreador: se esconde en combate con ui.combat «hide»
-- (con «fade», 1.5.1, se queda tenue y sin tomar el ratón)
-- y dentro de una mazmorra con ui.instance «hide» (hasta que abras la guía
-- ahí). Con Alfa oculto se queda, gris y tenue: es el camino de vuelta.
-- Se llama AlfaLauncher (lo mueve también /alfa acomodar). Sin el ajuste
-- prendido no se crea nada.
--   AlfaBase.Lanzador = La
--   La.Refrescar(), La.Quiere() -> bool, La.Boton()

local B = AlfaBase
local T = B.T
local floor, type, rawget = math.floor, type, rawget

local La = {}
B.Lanzador = La

local LADO = 32
-- De fábrica: arriba a la derecha, junto a donde empieza el rastreador.
local X0, Y0 = -440, -256
B.AjusteLibre("ui", "launcherPos")

local boton

local function Kit()
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and rawget(Nu, "Kit")
	return type(K) == "table" and K or nil
end

local function Mm() return B.Minimapa end

local function ponerEnSuLugar()
	boton:ClearAllPoints()
	local pos = B.Ajuste("ui.launcherPos")
	if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then
		boton:SetPoint("CENTER", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	else
		boton:SetPoint("CENTER", UIParent, "TOPRIGHT", X0, Y0)
	end
end

local function globo(self)
	local m = Mm()
	if not (m and m.Globo) then return end
	local mover = B.Ajuste("ui.lockHud") and T("Mayús y arrastrar: moverlo") or T("Arrastrar: moverlo")
	m.Globo(self, mover)
end

local function quitarGlobo(self)
	local K = Kit()
	local P = K and K.Piezas
	if P and P.OcultarGlobo then P.OcultarGlobo(self)
	elseif GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end

local function pintarOculto()
	local m = Mm()
	if boton and m and m.PintarOculto then m.PintarOculto(boton) end
end

local function crear()
	if boton then return boton end
	local K = Kit()
	if not (K and K.Pintar and K.Medio and K.Color and UIParent) then return nil end
	local b = CreateFrame("Button", "AlfaLauncher", UIParent)
	b:SetSize(LADO, LADO)
	b:SetFrameStrata("MEDIUM")
	b:SetMovable(true)
	b:SetClampedToScreen(true)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	local fondo = b:CreateTexture(nil, "BACKGROUND")
	fondo:SetTexture(K.Medio("circle"))
	fondo:SetAllPoints(b)
	K.Pintar(fondo, function(t) t:SetVertexColor(K.Color("panel")) end)
	local logo = b:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(K.Medio("logo"))
	logo:SetSize(LADO - 10, LADO - 10)
	logo:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = logo
	-- El brillo al pasar el ratón: el acento a un cuarto, también tras un SetAlpha ajeno.
	local brillo = b:CreateTexture(nil, "HIGHLIGHT")
	brillo:SetTexture(K.Medio("circle"))
	brillo:SetAllPoints(b)
	local function pintarBrillo(t)
		local r, g, bl, a = K.Color("acento")
		t:SetVertexColor(r, g, bl, (a or 1) * 0.25)
	end
	K.Pintar(brillo, pintarBrillo)
	if hooksecurefunc then hooksecurefunc(brillo, "SetAlpha", pintarBrillo) end
	b.Hover = brillo
	b:SetScript("OnClick", function(self, cual)
		local m = Mm()
		if cual == "RightButton" then
			quitarGlobo(self)
			if m and m.Menu then m.Menu(self) end
			return
		end
		if m and m.AbrirAlfa then m.AbrirAlfa("flotante") end
		if GameTooltip and GameTooltip:GetOwner() == self then globo(self) end
	end)
	b:SetScript("OnEnter", globo)
	b:SetScript("OnLeave", quitarGlobo)
	b:SetScript("OnDragStart", function(self)
		if B.ArrastreBloqueado() then return end
		quitarGlobo(self)
		self.psMoving = true
		self:StartMoving()
	end)
	b:SetScript("OnDragStop", function(self)
		if not self.psMoving then return end
		self.psMoving = nil
		self:StopMovingOrSizing()
		local x, y = self:GetCenter()
		if x and y then B.PonerAjuste("ui.launcherPos", { floor(x + 0.5), floor(y + 0.5) }) end
	end)
	b:Hide()
	boton = b
	return b
end

-- Las reglas del rastreador: combate con «hide», mazmorra con «hide» sin la guía abierta ahí.
function La.Quiere()
	if not B.Ajuste("ui.launcher") then return false end
	if InCombatLockdown and InCombatLockdown() and B.Ajuste("ui.combat") == "hide" then return false end
	local C = B.Cliente
	local dentro = type(C) == "table" and type(C.EnInstancia) == "function" and C.EnInstancia()
	if dentro and (B.Ajuste("ui.instance") or "hide") == "hide" then
		local Gi = B.Guia
		if not (Gi and Gi.Visible and Gi.Visible()) then return false end
	end
	return true
end

-- 1.5.1: «Atenuar» (ui.combat = "fade"): en combate se queda, tenue y sin tomar el
-- ratón (el clic pasa al mundo); al terminar la pelea vuelve.
local ATENUADO = 0.35
local function atenuar()
	if not boton then return end
	local si = InCombatLockdown and InCombatLockdown() and B.Ajuste("ui.combat") == "fade" or false
	boton:SetAlpha(si and ATENUADO or 1)
	boton:EnableMouse(not si)
end

function La.Refrescar()
	if La.Quiere() then
		if not crear() then return end
		ponerEnSuLugar()
		pintarOculto()
		boton:Show()
		atenuar()
	elseif boton then
		boton:Hide()
	end
end

function La.Boton() return boton end

local function pronto()
	if B.Conectado() and (boton or B.Ajuste("ui.launcher")) then B.Despues(0, La.Refrescar) end
end

B.Escuchar("ALFA_HIDDEN", pintarOculto)
B.Escuchar("SETTING_CHANGED", function(ruta)
	if not B.Conectado() then return end
	if ruta == "ui.launcher" or ruta == "ui.launcherPos" or ruta == "ui.combat" or ruta == "ui.instance"
		or ruta == "ui.shown" or ruta == "ui" or ruta == "" then pronto() end
end)
B.Evento("PLAYER_REGEN_DISABLED", pronto)
B.Evento("PLAYER_REGEN_ENABLED", pronto)
B.Evento("PLAYER_ENTERING_WORLD", pronto)
B.AlConectar(La.Refrescar)
