-- Alfa - Comodidades: el clic en la flecha también selecciona (1.7.1). toxic3000 / La Jauría. GPL-3.0.
--
-- El clic en la flecha va al bicho u objeto más cercano de lo que te falta (AlfaGuia.OtroPunto, Rutas/MotorFlecha.lua).
-- Seleccionar a alguien solo lo puede hacer un botón seguro del juego, así que, cuando ya estás cerca, encima de la
-- flecha (o de su placa de llegada) hay uno: no se dibuja, porque lo que ves es la flecha, y le pasa a la flecha todo lo
-- que le hacen con el ratón: arrastrarla, su globo, su clic derecho. Su macro es la de siempre (Bt.Macro, /targetexact),
-- con el más cercano primero.
--
-- Nunca queda solo: existe mientras la flecha se ve y toma el clic, y cabe justo en ella. En combate se quita (el juego
-- no dejaría moverlo): ahí el clic nada más mueve la flecha, y seleccionar es de la tecla del paso o del recuadro.
--
--   BF.Repasar()      lo pone, lo mueve o lo quita según cómo estén la flecha y la meta
--   BF.Boton()        el botón | nil (para el banco)

local ADDON, M = ...
local N, L = M.N, M.L
local Bt, Pa = M.Botones, M.Paso

local type, ipairs, rawget, format, abs, min = type, ipairs, rawget, string.format, math.abs, math.min

local BF = {}
M.BlancoFlecha = BF

local ALCANCE = { mob = 150, npc = 60 } -- yardas: más lejos no hay a quién seleccionar, y el clic solo mueve la flecha
local CADA = 0.5
local RAPIDO, ESPERA = 60, 5 -- yd/s (lo más que te mueves), s: de lejos no se vuelve a mirar hasta que puedas haber llegado

local boton, dice, arrastrando = nil, nil, false

local function flecha()
	local V = N.Viaje
	local Fl = V and type(V.Flecha) == "function" and V.Flecha() or nil
	return Fl and Fl.ZonaClic and Fl.Raton and Fl or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end

-- -> la macro y el nombre del primero | nil
local nombres = {}
local luego = 0 -- antes de esta hora no hay a quién
local function aQuien()
	local G = rawget(_G, "AlfaGuia")
	if not (type(G) == "table" and G.PnjCerca) then return nil end
	local ids, yardas, tipo = G.PnjCerca()
	local lejos = yardas and yardas - (ALCANCE[tipo] or 0) or RAPIDO * 2
	if lejos > 0 then
		luego = GetTime() + min(ESPERA, lejos / RAPIDO)
		return nil
	end
	for i = #nombres, 1, -1 do nombres[i] = nil end
	for _, id in ipairs(ids) do
		local n = Bt.NombrePnj(id)
		if n then nombres[#nombres + 1] = n end
	end
	return Bt.Macro(nombres, 1, Bt.LineaMarca(tipo)), nombres[1]
end

local function pasar(script, ...)
	local Fl = flecha()
	if Fl then Fl.Raton[script](boton, ...) end
	return Fl
end

local function armar()
	boton = CreateFrame("Button", "AlfaFlechaBlanco", UIParent, "SecureActionButtonTemplate")
	boton:RegisterForClicks("LeftButtonUp")
	boton:RegisterForDrag("LeftButton")
	boton:SetAttribute("useOnKeyDown", false) -- (al soltar: así arrastrar la flecha no selecciona a nadie)
	boton:SetAttribute("type1", "macro")
	boton.alfaSobre = true -- (no se dibuja: siempre está encima de algo de Alfa que sí se ve; lo revisa el banco)
	boton:Hide()
	boton:SetScript("OnMouseDown", function(_, b) pasar("OnMouseDown", b) end)
	boton:SetScript("OnMouseUp", function(_, b)
		pasar("OnMouseUp", b)
		local R = rawget(_G, "AlfaRuta")
		if b == "RightButton" then
			if type(R) == "table" and R.FlechaMenu then R.FlechaMenu() end
		else
			BF.Repasar() -- (la flecha ya va a otro: el clic, que llega enseguida, selecciona a ese)
		end
	end)
	boton:SetScript("OnDragStart", function() arrastrando = true pasar("OnDragStart") end)
	boton:SetScript("OnDragStop", function() arrastrando = false pasar("OnDragStop") BF.Repasar() end)
	boton:SetScript("OnEnter", function()
		local Fl = pasar("OnEnter")
		local T = rawget(_G, "GameTooltip")
		if Fl and T and dice then T:AddLine(format(L["Y selecciona a: %s"], dice), Fl.RGB("text")) T:Show() end
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and R.FlechaGlobo then R.FlechaGlobo() end
	end)
	boton:SetScript("OnLeave", function() pasar("OnLeave") end)
end

local puesto = {}
local function quitar()
	if boton and boton:IsShown() and not enCombate() then boton:Hide() end
end

function BF.Repasar()
	if enCombate() or arrastrando then return end
	local Fl = flecha()
	local f = Fl and Fl.ZonaClic()
	local macro, nombre
	if f then macro, nombre = aQuien() end
	if not macro then dice = nil return quitar() end
	if not boton then armar() end
	dice = nombre
	if puesto.macro ~= macro then
		puesto.macro = macro
		boton:SetAttribute("macrotext1", macro)
	end
	-- Su lugar, en la pantalla y sin anclarlo a la flecha: lo que sostiene un marco seguro se vuelve protegido.
	local l, b, w, h = f:GetRect()
	if not (l and w and w > 0) then return quitar() end
	local e = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	l, b, w, h = l * e - (UIParent:GetLeft() or 0), b * e - (UIParent:GetBottom() or 0), w * e, h * e
	local p = puesto
	if not (p.l and abs(p.l - l) < 0.5 and abs(p.b - b) < 0.5 and abs(p.w - w) < 0.5 and abs(p.h - h) < 0.5) then
		p.l, p.b, p.w, p.h = l, b, w, h
		boton:ClearAllPoints()
		boton:SetSize(w, h)
		boton:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
	end
	local capa, nivel = f:GetFrameStrata(), f:GetFrameLevel() + 30
	if p.capa ~= capa or p.nivel ~= nivel then
		p.capa, p.nivel = capa, nivel
		boton:SetFrameStrata(capa)
		boton:SetFrameLevel(nivel)
	end
	if not boton:IsShown() then boton:Show() end
end

function BF.Boton() return boton end

-- Se mira dos veces por segundo, solo con una meta de las que se seleccionan y fuera de combate.
local function vigilar()
	local i = Pa.Actual()
	if i and not enCombate() then
		N.Cada("comodidades.flecha", CADA, function() if GetTime() >= luego then BF.Repasar() end end)
	else
		N.Quitar("comodidades.flecha")
		quitar()
	end
end
BF.Vigilar = vigilar
Pa.AlCambiar(function() vigilar() BF.Repasar() end)
N.Escuchar("WAYPOINT_CHANGED", function() if boton then BF.Repasar() end end)

local enganchada = false
N.AlConectar(function()
	local f = rawget(_G, "AlfaNavArrow")
	if f and not enganchada then
		enganchada = true
		f:HookScript("OnHide", quitar)
	end
	N.Despues(2, vigilar) -- (no en el cuadro de la entrada: preguntar por el paso calcula tu guía)
end)
-- (llega justo antes del candado: aún se puede esconder)
N.Evento("PLAYER_REGEN_DISABLED", function()
	arrastrando = false
	if boton then boton:Hide() end
	N.Quitar("comodidades.flecha")
end)
N.Evento("PLAYER_REGEN_ENABLED", vigilar)
