-- Alfa - el lobo del minimapa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo para Alfa (paquete 2), con el mismo aspecto y lo
-- mismo al usarlo:
--   * clic: abre o cierra la ventana de Alfa (y trae de vuelta un Alfa oculto);
--   * clic derecho: el menú de Alfa (el mismo de todas las entradas);
--   * arrastrar: lo mueve por la orilla del minimapa (maps.minimapButtonAngle,
--     en grados: 0 = este, contra el reloj; en un minimapa cuadrado va por la
--     orilla del cuadrado);
--   * con Alfa oculto se queda, gris y tenue: es el camino de vuelta.
-- Se llama AlfaMinimapButton (su ícono, AlfaMinimapButtonIcon) y es hijo de
-- Minimap: los addons que juntan botones del minimapa lo toman como a
-- cualquiera, y si uno lo movió a su panel, el lugar es suyo (arrastrar o
-- un minimapa de otro tamaño ya no lo regresan a la orilla).
-- La lista de addons del juego hace lo mismo con Alfa_OnAddonCompartment*.
-- Con maps.minimapButton apagado no se crea nada.
--
--   AlfaBase.Minimapa = Mm
--   Mm.Globo(dueno, arrastre, abre)   el cuadro del ratón (también el del botón flotante y el del Esc)
--   Mm.PintarOculto(boton)            gris y tenue mientras Alfa está oculto
--   Mm.Menu(ancla)                    el menú de Alfa junto a `ancla`
--   Mm.AbrirAlfa()                    el clic de todas las entradas
--   Mm.Refrescar()                    lo pone, lo quita o lo acomoda según los ajustes
--   Mm.Boton()                        el botón (nil si nunca se creó)

local _, ns = ...
local B = AlfaBase
local T = B.T

local abs, floor, max, cos, sin, atan2, rad, deg = math.abs, math.floor, math.max, math.cos, math.sin, math.atan2, math.rad, math.deg

local Mm = {}
B.Minimapa = Mm

local LADO = 32 -- el botón
local FUERA = 5 -- cuánto sale de la orilla del minimapa (queda sobre su borde)
local VERDE = { 0.545, 0.878, 0.306 } -- el acento de La Jauría, sin el Kit

local boton
local puestoX, puestoY -- donde lo dejó acomodar(): el centro del minimapa más esto

local function Kit()
	local Nu = rawget(_G, "AlfaNucleo")
	local K = type(Nu) == "table" and rawget(Nu, "Kit")
	return type(K) == "table" and K or nil
end

local function acento()
	local K = Kit()
	if K and K.Acento then return K.Acento() end
	return VERDE[1], VERDE[2], VERDE[3]
end

local function globo() local K = Kit() return K and K.Piezas end

-- Sigue donde lo pusimos (o en ningún lado aún): si otro addon lo cambió de
-- padre o de ancla, el lugar es de ese addon.
local function esNuestro()
	if boton:GetParent() ~= Minimap then return false end
	if puestoX == nil then return true end
	local p, rel, relP, x, y = boton:GetPoint(1)
	if p == nil then return true end
	return p == "CENTER" and rel == Minimap and relP == "CENTER"
		and abs((x or 0) - puestoX) < 0.5 and abs((y or 0) - puestoY) < 0.5
end

local function anguloGuardado()
	local a = tonumber(B.Ajuste("maps.minimapButtonAngle"))
	if not a then return 225 end
	return a % 360
end

local function acomodar(angulo)
	if not esNuestro() then return end
	local dx, dy = cos(rad(angulo)), sin(rad(angulo))
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local m = max(abs(dx), abs(dy))
		dx, dy = dx / m, dy / m
	end
	puestoX = dx * (Minimap:GetWidth() / 2 + FUERA)
	puestoY = dy * (Minimap:GetHeight() / 2 + FUERA)
	boton:ClearAllPoints()
	boton:SetPoint("CENTER", Minimap, "CENTER", puestoX, puestoY)
end

-- El ángulo del cursor alrededor del centro del minimapa, en grados enteros.
local function anguloCursor()
	local cx, cy = Minimap:GetCenter()
	local s = Minimap:GetEffectiveScale()
	local x, y = GetCursorPosition()
	return floor(deg(atan2(y / s - cy, x / s - cx)) + 0.5) % 360
end

-- El cuadro del ratón: qué hace el clic ahora, el menú, los avisos sin ver
-- (la cuenta de la campanita) y, si se puede, cómo moverlo.
function Mm.Globo(dueno, arrastre)
	local lineas = {}
	if B.Oculto() then
		local r, g, b = acento()
		lineas[1] = { T("Alfa está oculto: clic para mostrarlo y abrir su ventana"), r, g, b }
	else
		lineas[1] = T("Clic: abrir o cerrar la ventana de Alfa")
	end
	lineas[2] = T("Clic derecho: menú")
	local Nu = rawget(_G, "AlfaNucleo")
	local n = type(Nu) == "table" and type(Nu.AvisosSinVer) == "function" and Nu.AvisosSinVer() or 0
	if n > 0 and type(Nu.TextoSinVer) == "function" then
		local r, g, b = acento()
		lineas[#lineas + 1] = { Nu.TextoSinVer(n) .. ": " .. T("clic en el número rojo para verlos"), r, g, b }
	end
	if arrastre then lineas[#lineas + 1] = arrastre end
	local P = globo()
	if P and P.Globo then P.Globo(dueno, "ANCHOR_LEFT", "Alfa", lineas) end
end

local function quitarGlobo(dueno)
	local P = globo()
	if P and P.OcultarGlobo then P.OcultarGlobo(dueno)
	elseif GameTooltip and GameTooltip:GetOwner() == dueno then GameTooltip:Hide() end
end

local function globoPropio(self)
	Mm.Globo(self, self == boton and T("Arrastrar: moverlo alrededor del minimapa") or nil)
end

function Mm.PintarOculto(b)
	local icono = b and b.Icon
	if not icono then return end
	local oculto = B.Oculto() and true or false
	icono:SetDesaturated(oculto)
	icono:SetAlpha(oculto and 0.4 or 1)
end

function Mm.Menu(ancla)
	local V = B.Ventana -- la ventana de Alfa (UI/Options.lua)
	if V and V.MenuAlfa then return V.MenuAlfa(ancla) end
end

function Mm.AbrirAlfa()
	if B.Oculto() then
		B.Ocultar(false)
		B.Emitir("SHOW_OPTIONS")
	else
		B.Emitir("TOGGLE_OPTIONS")
	end
end

-- La lista de addons del juego (el .toc nombra estas funciones).
function Alfa_OnAddonCompartmentClick(_, cual, fila)
	if cual == "RightButton" then Mm.Menu(fila or UIParent) else Mm.AbrirAlfa() end
end
function Alfa_OnAddonCompartmentEnter(_, fila)
	if fila then globoPropio(fila) end
end
function Alfa_OnAddonCompartmentLeave(_, fila)
	quitarGlobo(fila)
end

local function crear()
	if boton then return boton end
	local K = Kit()
	if not (K and K.Pintar and K.Medio and K.Color and Minimap) then return nil end
	local b = B.MarcoBajo("Button", "AlfaMinimapButton", Minimap)
	b:SetSize(LADO, LADO)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	local fondo = b:CreateTexture(nil, "BACKGROUND")
	fondo:SetTexture(K.Medio("circle"))
	fondo:SetAllPoints(b)
	K.Pintar(fondo, function(t) t:SetVertexColor(K.Color("panel")) end)
	-- Con nombre: los que ordenan el minimapa toman el ícono de _G[nombre .. "Icon"].
	local logo = b:CreateTexture("AlfaMinimapButtonIcon", "ARTWORK")
	logo:SetTexture(K.Medio("logo"))
	logo:SetSize(LADO - 10, LADO - 10)
	logo:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = logo
	-- El brillo al pasar el ratón: el acento a un cuarto. Una barra de botones
	-- que le pone SetAlpha(1) a nuestras texturas lo volvía un disco opaco
	-- sobre el logo: tras cada SetAlpha se vuelve a pintar.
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
		if cual == "RightButton" then
			quitarGlobo(self)
			Mm.Menu(self)
			return
		end
		Mm.AbrirAlfa()
		-- El cuadro bajo el cursor dice ya lo que hace el siguiente clic.
		if GameTooltip and GameTooltip:GetOwner() == self then globoPropio(self) end
	end)
	b:SetScript("OnEnter", globoPropio)
	b:SetScript("OnLeave", quitarGlobo)
	b:SetScript("OnDragStart", function(self)
		quitarGlobo(self)
		if not esNuestro() then return end
		self:SetScript("OnUpdate", B.Protegido(function() acomodar(anguloCursor()) end))
	end)
	b:SetScript("OnDragStop", function(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		B.PonerAjuste("maps.minimapButtonAngle", anguloCursor())
	end)
	-- Un minimapa de otro tamaño (modo de edición, addons) mueve su orilla.
	Minimap:HookScript("OnSizeChanged", function()
		if b:IsShown() then acomodar(anguloGuardado()) end
	end)
	b:Hide()
	boton = b
	return b
end

function Mm.Refrescar()
	if not B.Ajuste("maps.minimapButton") then
		if boton then boton:Hide() end
		return
	end
	if not crear() then return end
	acomodar(anguloGuardado())
	Mm.PintarOculto(boton)
	boton:Show()
end

function Mm.Boton() return boton end

B.Escuchar("ALFA_HIDDEN", function() if boton then Mm.PintarOculto(boton) end end)
B.Escuchar("SETTING_CHANGED", function(ruta)
	if not B.Conectado() then return end
	if ruta == "maps.minimapButton" or ruta == "maps.minimapButtonAngle" or ruta == "maps" or ruta == "" then Mm.Refrescar() end
end)
B.AlConectar(Mm.Refrescar)

---------------------------------------------------------------------------
-- COMPATIBILIDAD CON EL MOTOR (1.5.0): el botón flotante (UI/Launcher.lua y su
-- parche), la ventana de Alfa (UI/Options.lua), Alfa_Comodidades/Minimapa.lua y
-- las pruebas todavía lo piden con los nombres del motor. Se va con él.
---------------------------------------------------------------------------
if type(ns.Maps) == "table" then
	ns.Maps.ButtonTip, ns.Maps.PaintHidden, ns.Maps.ShowMenu = Mm.Globo, Mm.PintarOculto, Mm.Menu
	ns.Maps.OpenAlfa, ns.Maps.RefreshMinimapButton = Mm.AbrirAlfa, Mm.Refrescar
end
