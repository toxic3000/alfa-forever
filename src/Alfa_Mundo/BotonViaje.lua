-- Alfa - Mundo: el botón del hechizo de viaje bajo la flecha (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- nav.castPrompt (de fábrica, sí), escrito de cero para dejar el del motor:
-- mientras el tramo de ahora de la ruta (N.Viaje.Tramos) es un hechizo de viaje
-- de tu clase (kind "teleport", leg.spell) y lo conoces, un botón seguro bajo la
-- flecha lo lanza con un clic (AlfaTravelButton, el mismo nombre de siempre:
-- su tecla `CLICK AlfaTravelButton:LeftButton` sirve igual). La piedra de hogar
-- no va aquí: ese tramo ya lo toma el botón de la piedra de Alfa_Comodidades.
-- El botón se crea, se llena, se mueve y se muestra solo fuera de combate: lo
-- que cambie en una pelea espera a que termine (gana lo último pedido) y el
-- botón sigue haciendo lo que hacía. El ícono y la recarga se repintan siempre.
-- Con la flecha oculta, se oculta. Mientras el motor siga con el suyo, este no
-- se crea.
--
--   Bv.Querido() -> id del hechizo | nil     Bv.Boton() -> marco | nil
--   Bv.Refrescar()

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, tonumber, pcall = type, tonumber, pcall

local Bv = {}
M.BotonViaje = Bv

local NOMBRE = "AlfaTravelButton"
local TAM, HUECO, ABAJO = 36, 6, -262

function Bv.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Nav") and true or false
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function tramoDeAhora()
	local V = N.Viaje
	if not (V and V.Tramos) then return nil end
	local ok, tramos, i = pcall(V.Tramos)
	if not (ok and type(tramos) == "table" and i) then return nil end
	return tramos[i]
end

local function conoce(id)
	local Cl = N.Cliente
	if Cl and Cl.ConoceHechizo then return Cl.ConoceHechizo(id) and true or false end
	return IsPlayerSpell and IsPlayerSpell(id) and true or false
end

function Bv.Querido()
	if Bv.HayMotor() or N.Ajuste("nav.castPrompt") == false then return nil end
	if N.FlechaOculta and N.FlechaOculta() then return nil end
	local t = tramoDeAhora()
	local id = type(t) == "table" and t.kind == "teleport" and tonumber(t.spell) or nil
	if id and conoce(id) then return id end
	return nil
end

local boton, puesto
local function nombreHechizo(id)
	local C = rawget(_G, "C_Spell")
	local ok, n = false, nil
	if C and C.GetSpellName then ok, n = pcall(C.GetSpellName, id) end
	if ok and type(n) == "string" and not (issecretvalue and issecretvalue(n)) then return n end
	return nil
end

local function pintar()
	if not (boton and puesto) then return end
	local Cl = N.Cliente
	local icono = Cl and Cl.IconoHechizo and Cl.IconoHechizo(puesto) or 134400
	boton.icono:SetTexture(icono)
	local inicio, dura
	if Cl and Cl.RecargaHechizo then inicio, dura = Cl.RecargaHechizo(puesto) end
	inicio, dura = N.LeerNumero(inicio), N.LeerNumero(dura)
	local cd = boton.recarga
	if inicio and dura and dura > 1.5 then
		if cd.SetCooldown then cd:SetCooldown(inicio, dura) end
	elseif cd.Clear then
		cd:Clear()
	elseif cd.SetCooldown then
		cd:SetCooldown(0, 0)
	end
end

local function crear()
	if boton then return boton end
	if enCombate() then return nil end
	-- (de UIParent, como los botones de Comodidades: la capa de Alfa se oculta en
	-- cualquier momento y un botón seguro no puede esconderse en combate)
	local b = CreateFrame("Button", NOMBRE, UIParent, "SecureActionButtonTemplate")
	b:SetSize(TAM, TAM)
	b:SetFrameStrata("MEDIUM")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("type", "spell")
	b.fondo = K.Plano(b, "panel", "BACKGROUND")
	b.fondo:SetAllPoints(b)
	b.icono = b:CreateTexture(nil, "ARTWORK")
	b.icono:SetPoint("TOPLEFT", 2, -2)
	b.icono:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local luz = b:CreateTexture(nil, "HIGHLIGHT")
	luz:SetColorTexture(1, 1, 1, 0.08)
	luz:SetAllPoints(b.icono)
	b.recarga = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.recarga:SetAllPoints(b.icono)
	K.LetraRecarga(b.recarga, TAM)
	b:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if puesto and GameTooltip.SetSpellByID then
			pcall(GameTooltip.SetSpellByID, GameTooltip, puesto)
		else
			GameTooltip:SetText(L["Hechizo de viaje"])
		end
		GameTooltip:AddLine(L["Clic: lánzalo para el siguiente tramo del viaje"], 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self) if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end end)
	b:Hide()
	boton = b
	return b
end

local function colocar(b)
	b:ClearAllPoints()
	local flecha = rawget(_G, "AlfaNavArrow")
	if flecha and flecha.IsShown and flecha:IsShown() then
		b:SetPoint("TOP", flecha, "BOTTOM", 0, -HUECO)
	else
		b:SetPoint("CENTER", UIParent, "CENTER", 0, ABAJO)
	end
end

function Bv.Refrescar()
	local id = Bv.Querido()
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("mundo.botonViaje", Bv.Refrescar) end
		pintar()
		return
	end
	if not id then
		if boton then boton:Hide() end
		puesto = nil
		return
	end
	local b = crear()
	if not b then return end
	if puesto ~= id then
		b:SetAttribute("spell", nombreHechizo(id) or id)
		puesto = id
	end
	colocar(b)
	b:Show()
	pintar()
end

function Bv.Boton() return boton end

N.Escuchar("ALFA_VIAJE_RUTA", Bv.Refrescar)
N.Escuchar("WAYPOINT_CHANGED", Bv.Refrescar)
N.Escuchar("ALFA_HIDDEN", Bv.Refrescar)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "nav.castPrompt" or ruta == "nav" or ruta == "" then Bv.Refrescar() end
end)
N.Evento("SPELL_UPDATE_COOLDOWN", pintar)
N.Evento("SPELLS_CHANGED", Bv.Refrescar)
-- El botón existe desde que entras (escondido), así su tecla
-- `CLICK AlfaTravelButton:LeftButton` siempre tiene a quién llamar.
N.AlConectar(function()
	if not enCombate() and not Bv.HayMotor() then
		local b = crear()
		if b and not puesto then b:Hide() end
	end
	N.Despues(1, Bv.Refrescar)
end)
