-- Alfa - Rutas: vuelo listo (toxic3000 / La Jauría). GPL-3.0.
-- 1.2.9
--
-- Con el mapa de vuelos abierto (TAXIMAP_OPENED), si la ruta del motor no
-- marcó ya un vuelo (QoL.Flight.node: el vuelo de la ruta o el del paso), Alfa
-- marca el destino al que puedes volar que queda más cerca de tu paso de
-- ahora (la flecha), con una huella que late y «Más cerca de tu paso». Solo
-- si volar ahí te deja bastante más cerca que donde estás. Solo se mira:
-- nada toma el ratón ni vuela por ti. Ajuste rutas.vueloListo.
--
--   Vuelo.Mejor() -> { slot, nombre, yardas } | nil, motivo
--   Vuelo.Marcar() -> slot | nil, motivo     marca el destino en el mapa abierto
--   Vuelo.Quitar()

local ADDON, M = ...
local A, L, K, N = M.A, M.L, M.K, M.N
local Vu = {}
M.Vuelo = Vu

N.Fabrica(M.ID, { vueloListo = true })

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local sqrt = math.sqrt

local MIN_YARDAS = 400  -- más cerca que esto de tu paso, a pie
local MEJORA = 0.6      -- el vuelo te deja a menos del 60 % de lo que estás ahora

local function CP() return N.Cliente end
local function encendido() return N.Ajuste(M.ID .. ".vueloListo") ~= false end

local function mundo(p)
	local Cp = CP()
	if not (p and p.map and p.x and p.y and Cp and Cp.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cp.MapaAMundo, p.map, p.x, p.y, p.f)
	if ok and c and type(wx) == "number" and type(wy) == "number" then return c, wx, wy end
	return nil
end

-- 1.5.0: a dónde va la guía (AlfaGuia.Destino), como un destino de la flecha.
local function guiaDestino()
	local G = M.Guia
	if not (G and G.Destino) then return nil end
	local mapa, x, y, etiqueta = G.Destino()
	if not mapa then return nil end
	return { map = mapa, x = x, y = y, label = etiqueta }
end

local function destinoDelPaso()
	-- 1.3.8: «Toma el grifo» puso la flecha en el maestro de vuelo: el paso es tu destino de antes.
	local v = M.Grifo and M.Grifo.Vuelta and M.Grifo.Vuelta()
	if type(v) == "table" and v.map then return v end
	if type(v) == "table" and v.guia then
		local w = guiaDestino()
		if w then return w end
	end
	local Nav = N.Viaje
	local t = Nav and Nav.DestinoActual and Nav.DestinoActual()
	if not t then t = guiaDestino() end
	return type(t) == "table" and t or nil
end

-- slot -> lo que el cliente dice de cada vuelo (C_TaxiMap): { id, map, x, y }.
local function idsDeVuelo()
	local out = {}
	local mapa = GetTaxiMapID and select(2, pcall(GetTaxiMapID))
	local C = C_TaxiMap
	if mapa and C and type(C.GetAllTaxiNodes) == "function" then
		local ok, lista = pcall(C.GetAllTaxiNodes, mapa)
		for _, info in ipairs(ok and type(lista) == "table" and lista or {}) do
			if type(info) == "table" and info.slotIndex and info.nodeID then
				local pos = info.position
				local x, y
				if type(pos) == "table" then
					if pos.GetXY then x, y = pos:GetXY() else x, y = pos.x, pos.y end
				end
				out[info.slotIndex] = { id = info.nodeID, map = mapa, x = type(x) == "number" and x * 100 or nil,
					y = type(y) == "number" and y * 100 or nil }
			end
		end
	end
	return out
end

-- 1.4.9: dónde queda el vuelo de esa ranura: el nodo de la red propia
-- (N.Viaje.Nodo) y, si no lo trae (los de Forever), su lugar en el mapa de vuelos.
local function nodoDe(slot, ids)
	local V, i = N.Viaje, ids[slot]
	if not i then return nil end
	local n = V and V.Nodo and V.Nodo(i.id)
	if type(n) == "table" and n.c and n.wx and n.wy then return n end
	if i.map and i.x and i.y then
		local c, wx, wy = mundo(i)
		if c then return { id = i.id, c = c, wx = wx, wy = wy } end
	end
	return nil
end


local function nombreCorto(slot)
	local ok, nombre = pcall(TaxiNodeName, slot)
	nombre = ok and type(nombre) == "string" and nombre or ""
	return nombre:match("^([^,]+),") or nombre
end

function Vu.Mejor()
	if not encendido() then return nil, "apagado" end
	if not (NumTaxiNodes and TaxiNodeGetType and TaxiNodeName) then return nil, "sinMapa" end
	local tc, twx, twy = mundo(destinoDelPaso())
	if not tc then return nil, "sinPaso" end
	local yc, ywx, ywy = mundo(M.Aqui())
	local apie
	if yc == tc then
		local dx, dy = ywx - twx, ywy - twy
		apie = sqrt(dx * dx + dy * dy)
		if apie < MIN_YARDAS then return nil, "cerca" end
	end
	local ids = idsDeVuelo()
	local mejor, yardas
	local ok, n = pcall(NumTaxiNodes)
	for slot = 1, ok and tonumber(n) or 0 do
		if TaxiNodeGetType(slot) == "REACHABLE" then
			local nodo = nodoDe(slot, ids)
			if nodo and nodo.c == tc then
				local dx, dy = nodo.wx - twx, nodo.wy - twy
				local d = sqrt(dx * dx + dy * dy)
				if not yardas or d < yardas then mejor, yardas = slot, d end
			end
		end
	end
	if not mejor then return nil, "sinVuelo" end
	if apie and yardas > apie * MEJORA then return nil, "noConviene" end
	return { slot = mejor, nombre = nombreCorto(mejor), yardas = math.floor(yardas + 0.5) }
end

---------------------------------------------------------------------------
-- La marca en el mapa de vuelos (solo se ve: no toma el ratón)
---------------------------------------------------------------------------

local marca

local function armar()
	if marca then return marca end
	local m = CreateFrame("Frame", nil, UIParent)
	m:SetSize(34, 34)
	m:EnableMouse(false)
	m.Halo = m:CreateTexture(nil, "BACKGROUND")
	m.Halo:SetTexture(K.Ruta("ic-huella"))
	m.Halo:SetPoint("CENTER")
	m.Halo:SetSize(30, 30)
	m.Halo:SetBlendMode("ADD")
	m.Huella = K.Icono(m, "ic-huella", 18, "acento", "OVERLAY")
	m.Huella:SetPoint("BOTTOM", m, "CENTER", 0, 10)
	m.Texto = K.Texto(m, "pequeno", "acento")
	m.Texto:SetPoint("BOTTOM", m.Huella, "TOP", 0, 2)
	m.Texto:SetJustifyH("CENTER")
	local ag = m.Huella:CreateAnimationGroup()
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.45)
	a:SetDuration(0.9)
	a:SetSmoothing("IN_OUT")
	ag:SetLooping("BOUNCE")
	m.Late = ag
	m:Hide()
	marca = m
	Vu.marca = m
	return m
end

local function botonDe(slot)
	if TaxiFrame and TaxiFrame.IsShown and TaxiFrame:IsShown() then
		local b = _G["TaxiButton" .. slot]
		if b and b:IsShown() then return b end
	end
	local fm = rawget(_G, "FlightMapFrame")
	if fm and fm.IsShown and fm:IsShown() and fm.EnumeratePinsByTemplate then
		for pin in fm:EnumeratePinsByTemplate("FlightMap_FlightPointPinTemplate") do
			if pin.taxiNodeData and pin.taxiNodeData.slotIndex == slot then return pin end
		end
	end
	return nil
end

function Vu.Quitar()
	if marca then
		marca.Late:Stop()
		marca:Hide()
		marca:SetParent(UIParent)
	end
	Vu.marcado = nil
end

function Vu.Marcar()
	Vu.Quitar()
	-- (la ruta ya marcó su vuelo: 1.5.0, lo dice Comodidades, AlfaComodidades.Vuelo;
	-- mientras el motor siga cargado, también su marca)
	local C = rawget(_G, "AlfaComodidades")
	if type(C) == "table" and type(C.Vuelo) == "function" and C.Vuelo() then return nil, "motor" end
	local Fl = A.QoL and A.QoL.Flight
	if Fl and Fl.node then return nil, "motor" end
	local d, motivo = Vu.Mejor()
	if not d then return nil, motivo end
	local b = botonDe(d.slot)
	if not b then return nil, "sinBoton" end
	local m = armar()
	m:SetParent(b)
	m:ClearAllPoints()
	m:SetPoint("CENTER", b, "CENTER", 0, 0)
	m:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
	m.Halo:SetVertexColor(K.ConAlfa("acento", 0.35))
	K.Escribir(m.Texto, L["Más cerca de tu paso"])
	m:Show()
	m.Late:Play()
	Vu.marcado = d.slot
	return d.slot
end

N.Evento("TAXIMAP_OPENED", function()
	-- Después del motor (marca su vuelo en el mismo evento, con After 0).
	N.Despues(0.1, function() pcall(Vu.Marcar) end)
end)
N.Evento("TAXIMAP_CLOSED", function() Vu.Quitar() end)
