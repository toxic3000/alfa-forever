-- Alfa - Comodidades: el aviso de que se te acaba el aire (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Con qol.breathWarning (apagado de fábrica): bajo el agua, cuando al aire le
-- quedan 10 s, un borde rojo que late alrededor de la pantalla, el sonido de
-- alerta de banda y el parpadeo del juego en la barra de tareas; otra vez a
-- los 4 s. Mientras el aire se llena no pasa nada, y el borde se va en cuanto
-- el reloj del aire se detiene o vuelve a subir. Con Alfa oculto, nada.
--
-- Del juego: MIRROR_TIMER_START(reloj, valor, máximo, escala, ...),
-- MIRROR_TIMER_STOP(reloj), GetMirrorTimerProgress("BREATH") en milésimas.
-- Los dos eventos se oyen solo con el ajuste prendido.

local ADDON, M = ...
local N = M.N

local type, rawget = type, rawget

local Ai = {}
M.Aire = Ai

local PRIMERO, ULTIMO = 10, 4 -- segundos de aire
local MIRAR = 0.25

local borde, mirando
local dicho -- el último aviso: PRIMERO o ULTIMO

local function Ca() return M.Calidad end

local function armarBorde()
	if borde then return borde end
	local padre = type(N.Capa) == "table" and N.Capa or UIParent
	borde = CreateFrame("Frame", nil, padre)
	borde:SetAllPoints(UIParent)
	borde:SetFrameStrata("FULLSCREEN_DIALOG")
	borde:EnableMouse(false)
	local GROSOR = 18
	local lados = {
		{ "TOPLEFT", "BOTTOMLEFT", GROSOR, nil }, { "TOPRIGHT", "BOTTOMRIGHT", GROSOR, nil },
		{ "TOPLEFT", "TOPRIGHT", nil, GROSOR }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, GROSOR },
	}
	borde.lados = {}
	for _, l in ipairs(lados) do
		local t = borde:CreateTexture(nil, "OVERLAY")
		borde.lados[#borde.lados + 1] = t
		t:SetPoint(l[1])
		t:SetPoint(l[2])
		if l[3] then t:SetWidth(l[3]) end
		if l[4] then t:SetHeight(l[4]) end
	end
	local latido = borde:CreateAnimationGroup()
	latido:SetLooping("BOUNCE")
	local a = latido:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.3)
	a:SetDuration(0.5)
	borde.Latido = latido
	borde:Hide()
	return borde
end
Ai.Borde = function() return borde end
-- 1.9.0 (textos, 8): el rojo del borde es el de peligro del Kit (con «Colores para daltonismo», el bermellón de Okabe e Ito), y se
-- repinta cada vez que sale: antes era un 0,85-0,1-0,1 fijo que no seguía el modo. Además del color late, suena y parpadea el ícono.
function Ai.Pintar()
	if not borde then return end
	local K = N.Kit
	local ok, r, g, b = pcall(K.Color, "peligroRelleno")
	if not (ok and type(r) == "number") then r, g, b = 0.85, 0.1, 0.1 end
	for _, t in ipairs(borde.lados) do t:SetColorTexture(r, g, b, 0.45) end
end
Ai.Armar = armarBorde

local function oculto()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.Oculto
	return type(f) == "function" and f() == true
end

local function alarma()
	if oculto() then return end
	local S = rawget(_G, "SOUNDKIT")
	if type(S) == "table" and S.RAID_WARNING and PlaySound then PlaySound(S.RAID_WARNING, "Master") end
	if FlashClientIcon then FlashClientIcon() end
	local b = armarBorde()
	Ai.Pintar()
	b:Show()
	if not N.Ajuste("ui.reduceMotion") then b.Latido:Play() end
end

local function parar()
	if mirando then
		mirando:Cancel()
		mirando = nil
	end
	dicho = nil
	if borde then
		borde.Latido:Stop()
		borde:Hide()
	end
end
Ai.Parar = parar

function Ai.Queda()
	local f = rawget(_G, "GetMirrorTimerProgress")
	local ms = type(f) == "function" and M.Legible(f("BREATH")) or nil
	return type(ms) == "number" and ms / 1000 or nil
end

local function mirar()
	local q = Ai.Queda()
	if not q then return parar() end
	if q <= ULTIMO and dicho ~= ULTIMO then
		dicho = ULTIMO
		alarma()
	elseif q <= PRIMERO and not dicho then
		dicho = PRIMERO
		alarma()
	end
end
Ai.Mirar = mirar

local function alEmpezar(_, reloj, _, _, escala)
	if reloj ~= "BREATH" then return end
	if type(escala) == "number" and escala >= 0 then return parar() end -- el aire se llena
	if not mirando then mirando = N.Ticker("comodidades.aire", MIRAR, mirar) end
	mirar()
end
local function alParar(_, reloj) if reloj == "BREATH" then parar() end end

local oyendo = false
local function oir()
	local C = Ca()
	local si = C and C.Activa("breathWarning") or false
	if si == oyendo then return end
	oyendo = si
	if si then
		N.Evento("MIRROR_TIMER_START", alEmpezar)
		N.Evento("MIRROR_TIMER_STOP", alParar)
	else
		N.QuitarEvento("MIRROR_TIMER_START", alEmpezar)
		N.QuitarEvento("MIRROR_TIMER_STOP", alParar)
		parar()
	end
end
Ai.Oir = oir

N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.breathWarning" or ruta == "qol" or ruta == "" then oir() end
end)
N.AlConectar(oir)
