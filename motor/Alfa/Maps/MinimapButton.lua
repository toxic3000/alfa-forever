-- Alfa (docs/INTERFAZ.md): el clic izquierdo abre o cierra la ventana
-- principal de Alfa (y trae de vuelta un Alfa oculto); ocultar Alfa queda en
-- el menu del clic derecho, que conserva los accesos a cada modulo. El resto
-- es el de Polestar:
--
-- A Polestar button on the edge of the minimap (setting maps.minimapButton,
-- on by default): click hides or shows everything Polestar shows
-- (Polestar.ToggleHidden; docs/ARCHITECTURE.md, "Hiding Polestar"), and
-- while Polestar is hidden the button stays, its logo greyed and dimmed, as
-- the way back; right-click opens Polestar's menu (the guide window, the
-- arrow, hiding, the guides, Lookup, the settings, a report), drag moves it
-- around the edge. Where it sits is
-- maps.minimapButtonAngle, in degrees (0 = east, counter-clockwise); on a
-- square minimap (GetMinimapShape, set by minimap addons) it rides the
-- square's edge instead of the circle.
--
-- Minimap button collectors (a flyout or a row of buttons gathered from
-- the minimap's named children) take it as they take any addon's button:
-- it is a Button named PolestarMinimapButton, a child of Minimap, with its
-- icon at button.Icon. Once one has moved it (into its own panel, or onto
-- its own row), the button is theirs to place: a drag or a resized
-- minimap no longer pulls it back to the edge, and click and right-click
-- work as before.
--
-- The game's addon compartment (the minimap's addon list, on clients that
-- have one: AddonCompartmentFrame) does the same through the globals the
-- .toc names: Polestar_OnAddonCompartmentClick / OnEnter / OnLeave.
--
-- Cost: nothing for a player who turned it off (no frame exists until the
-- setting is first on).

local ADDON, ns = ...
local B = AlfaBase
local Maps = ns.Maps
local L = ns.L

local abs, floor, max = math.abs, math.floor, math.max
local cos, sin, atan2, rad, deg = math.cos, math.sin, math.atan2, math.rad, math.deg

local SIZE = 32
local EDGE = 5 -- pixels past the minimap's edge, so the button sits on its border

local button
-- Where place() last put the button: "CENTER" of Minimap at these offsets.
local placedX, placedY

-- Whether the button still sits where place() put it (or nowhere yet). A
-- collector that reparented it or anchored it elsewhere owns its place.
local function ours()
	if button:GetParent() ~= Minimap then return false end
	if placedX == nil then return true end
	local point, rel, relPoint, x, y = button:GetPoint(1)
	if point == nil then return true end
	return point == "CENTER" and rel == Minimap and relPoint == "CENTER"
		and abs((x or 0) - placedX) < 0.5 and abs((y or 0) - placedY) < 0.5
end

local function angle()
	local a = tonumber(B.Ajuste("maps.minimapButtonAngle"))
	return a and a % 360 or 225
end

local function place(a)
	if not ours() then return end
	local x, y = cos(rad(a)), sin(rad(a))
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local m = max(abs(x), abs(y))
		x, y = x / m, y / m
	end
	placedX, placedY = x * (Minimap:GetWidth() / 2 + EDGE), y * (Minimap:GetHeight() / 2 + EDGE)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", placedX, placedY)
end

-- The cursor's angle around the minimap's centre, in whole degrees.
local function cursorAngle()
	local mx, my = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	return floor(deg(atan2(cy / scale - my, cx / scale - mx)) + 0.5) % 360
end

-- The tooltip of the minimap button, the floating button (UI/Launcher.lua)
-- and the compartment's row: what a click does now, the menu, then `drag`.
-- opens: the click opens Alfa's main window (the minimap button's, Alfa).
-- 1.4.8: el Kit de Alfa (carga después del motor; el botón sale al entrar).
local function kit()
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and rawget(Nu, "Kit")
	return type(K) == "table" and K or nil
end
local function acento()
	local K = kit()
	if K and K.Acento then return K.Acento() end
	return 0.545, 0.878, 0.306 -- el verde de La Jauría
end

function Maps.ButtonTip(owner, drag, opens)
	local click
	if opens then
		click = B.Oculto() and { ns.T("Alfa está oculto: clic para mostrarlo y abrir su ventana"), acento() }
			or ns.T("Clic: abrir o cerrar la ventana de Alfa")
	else
		click = B.Oculto() and { L["Alfa is hidden: click to show"], acento() } or L["Click: hide Alfa"]
	end
	-- Alfa 1.3.7: el numerito rojo dice qué es (la misma cuenta que la campanita).
	local avisos
	local Nu = rawget(_G, "AlfaNucleo")
	local n = type(Nu) == "table" and type(Nu.AvisosSinVer) == "function" and Nu.AvisosSinVer() or 0
	if n > 0 and type(Nu.TextoSinVer) == "function" then
		avisos = { Nu.TextoSinVer(n) .. ": " .. ns.T("clic en el número rojo para verlos"), acento() }
	end
	local lines = { click, L["Right-click: menu"] }
	if avisos then lines[#lines + 1] = avisos end
	if drag then lines[#lines + 1] = drag end
	ns.Widgets.Tooltip(owner, "ANCHOR_LEFT", "Alfa", lines)
end

local function showTip(self)
	local own = self == button
	Maps.ButtonTip(self, own and L["Drag: move it around the minimap"] or nil, true)
end

-- The look of a way back (this button, the floating one) while Polestar is
-- hidden: its logo greyed and dimmed.
function Maps.PaintHidden(b)
	local icon = b and b.Icon
	if not icon then return end
	local hidden = B.Oculto()
	icon:SetDesaturated(hidden)
	icon:SetAlpha(hidden and 0.4 or 1)
end

-- Polestar's menu from the minimap button, the floating button or the
-- compartment, opening beside `anchor`: the guide window, the arrow
-- (nav.arrow), hiding Polestar and whether that keeps the arrow, then the
-- windows, which bring a hidden Polestar back first.
function Maps.ShowMenu(anchor)
	-- Alfa 1.3.2: el mismo menú de Alfa en todas partes (UI/Options.lua).
	local O = B.Ventana -- (N.Ventana: la ventana de Alfa, UI/Options.lua)
	if O and O.MenuAlfa then return O.MenuAlfa(anchor) end
end

-- Alfa 1.3.2: el clic de cualquier entrada (este botón, la lista de addons,
-- el botón del menú Esc) hace lo mismo: abre o cierra la ventana de Alfa,
-- trayendo de vuelta un Alfa oculto.
function Maps.OpenAlfa()
	if B.Oculto() then
		B.Ocultar(false)
		B.Emitir("SHOW_OPTIONS")
	else
		B.Emitir("TOGGLE_OPTIONS")
	end
end

-- The addon compartment's entry (Polestar.toc). The client passes the
-- addon's name, the mouse button and the compartment's row.
function Alfa_OnAddonCompartmentClick(_, which, row)
	if which == "RightButton" then
		Maps.ShowMenu(row or UIParent)
	else
		Maps.OpenAlfa()
	end
end

function Alfa_OnAddonCompartmentEnter(_, row)
	if row then showTip(row) end
end

function Alfa_OnAddonCompartmentLeave(_, row)
	if ns.Widgets then ns.Widgets.HideTooltip(row) end
end

local function build()
	if button then return button end
	local W = ns.Widgets
	local K = kit()
	if not (W and K and K.Pintar and Minimap) then return nil end
	button = B.MarcoBajo("Button", "AlfaMinimapButton", Minimap)
	button:SetSize(SIZE, SIZE)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	-- 1.4.8: el círculo y el brillo, del Kit (K.Medio, K.Color, K.Pintar).
	local back = button:CreateTexture(nil, "BACKGROUND")
	back:SetTexture(K.Medio("circle"))
	K.Pintar(back, function(tx) tx:SetVertexColor(K.Color("panel")) end)
	back:SetAllPoints(button)
	-- Named PolestarMinimapButtonIcon: minimap tidiers that stand a proxy in
	-- for the button (Leatrix Plus's Enhance minimap) take its icon from
	-- _G[name .. "Icon"]; without it they took the last small region, the
	-- hover's plain circle, and showed that as Polestar's icon.
	local logo = button:CreateTexture("AlfaMinimapButtonIcon", "ARTWORK")
	logo:SetTexture(K.Medio("logo"))
	logo:SetSize(SIZE - 10, SIZE - 10)
	logo:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.Icon = logo
	-- The hover: the accent at 25 %, the strength in its colour (kept through
	-- theme repaints) and put back after any SetAlpha: in the client a
	-- texture's SetAlpha sets that same alpha, so a button bar showing our
	-- regions again at full alpha turned it into an opaque disc over the logo.
	local hover = button:CreateTexture(nil, "HIGHLIGHT")
	hover:SetTexture(K.Medio("circle"))
	local function pintarBrillo(tx)
		local r, g, b, a = K.Color("acento")
		tx:SetVertexColor(r, g, b, (a or 1) * 0.25)
	end
	K.Pintar(hover, pintarBrillo)
	if hooksecurefunc then hooksecurefunc(hover, "SetAlpha", pintarBrillo) end
	hover:SetAllPoints(button)
	button.Hover = hover
	button:SetScript("OnClick", function(self, which)
		if which == "RightButton" then
			W.HideTooltip(self)
			Maps.ShowMenu(self)
		else
			-- Alfa: the left click opens or closes the main window, bringing a
			-- hidden Alfa back first (hiding it is in the menu).
			Maps.OpenAlfa()
			-- The tooltip under the cursor says what the next click does.
			if GameTooltip and GameTooltip:GetOwner() == self then showTip(self) end
		end
	end)
	button:SetScript("OnEnter", showTip)
	button:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	button:SetScript("OnDragStart", function(self)
		W.HideTooltip(self)
		if not ours() then return end
		self:SetScript("OnUpdate", B.Protegido(function() place(cursorAngle()) end))
	end)
	button:SetScript("OnDragStop", function(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		B.PonerAjuste("maps.minimapButtonAngle", cursorAngle())
	end)
	-- A resized minimap (Edit Mode, minimap addons) moves its edge.
	Minimap:HookScript("OnSizeChanged", function()
		if button:IsShown() then place(angle()) end
	end)
	button:Hide()
	return button
end

function Maps.RefreshMinimapButton()
	if B.Ajuste("maps.minimapButton") then
		if not build() then return end
		place(angle())
		Maps.PaintHidden(button)
		button:Show()
	elseif button then
		button:Hide()
	end
end

B.Escuchar("ALFA_HIDDEN", function()
	if button then Maps.PaintHidden(button) end
end)

B.Escuchar("SETTING_CHANGED", function(path)
	if not B.Conectado() then return end
	if path == "maps.minimapButton" or path == "maps.minimapButtonAngle" or path == "maps" or path == "" then
		Maps.RefreshMinimapButton()
	end
end)

B.AlConectar(Maps.RefreshMinimapButton)
