-- Alfa - Comodidades: el mapa de vuelo, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
--   qol.flightAutoOpen   hablar con un maestro de vuelo abre el mapa (Dialogos.lua)
--   qol.flightHighlight  en el mapa abierto, una marca en el destino: el vuelo
--                        de la ruta de la flecha (N.Viaje.Tramos) o, si no, el
--                        objetivo «volar» del paso vivo (Paso.lua). En el
--                        mapa de siempre (TaxiFrame), las escalas de ese vuelo
--                        en el color de acento.
--   qol.flightAutoTake   (apagado) al abrirse el mapa se toma el vuelo marcado,
--                        salvo con Mayús al hablar o ahora.
-- Sin esos, el vuelo siempre es tu clic: en el mapa o con la tecla del paso
-- mientras el mapa está abierto (MV.Tomar). Nada más llama a TakeTaxiNode.
--
-- Cliente (referencia/: TaxiFrame.lua, TaxiMapDocumentation): GetTaxiMapID,
-- C_TaxiMap.GetAllTaxiNodes (nodeID, slotIndex), NumTaxiNodes, TaxiNodeName,
-- TaxiNodeGetType, TaxiNodeCost, GetNumRoutes, TaxiGetNodeSlot, DrawLine,
-- TaxiButton<i>, TaxiRouteMap, FlightMapFrame; TAXIMAP_OPENED / TAXIMAP_CLOSED.
--
--   MV.Destino() -> nombre | nil, nodo | nil      adonde quiere volar Alfa
--   MV.Marcado() -> casilla | nil                 la casilla marcada en el mapa abierto
--   MV.NodoParaTomar() -> casilla, costo | nil    lo que tomaría la tecla del paso
--   MV.Tomar() -> bool                            tomar el vuelo marcado (tu clic)
--   MV.Abierto() -> bool

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Pa = M.Calidad, M.Paso

local type, pcall, rawget, tonumber, ipairs, format, lower = type, pcall, rawget, tonumber, ipairs, string.format, string.lower

local MV = {}
M.MapaVuelo = MV

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local SALTO, SALTO_T, ONDA_T, ONDA = 5, 0.55, 1.6, 2.4

local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function llamar(n, ...)
	local f = juego(n)
	if not f then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
	return nil
end

local abierto, marcado, destino = false, nil, nil
local mayusAlHablar, intentado, dicho = false, false, false

function MV.Abierto() return abierto end
function MV.Marcado() return marcado end
function MV.MayusAlHablar(si) mayusAlHablar = si and true or false end

-- El vuelo de la ruta: el tramo de ahora (o el que sigue a la caminata al
-- maestro de vuelo), si no el siguiente vuelo de la ruta.
local function nodoDeTramo(t)
	if type(t) ~= "table" or not (t.kind == "fly" or t.tipo == "vuelo") then return nil end
	if type(t.nodos) == "table" and #t.nodos > 0 then return tonumber(t.nodos[#t.nodos]) end
	local a = t.to or t.hasta
	return type(a) == "table" and tonumber(a.id) or nil, type(a) == "table" and a.name or nil
end

function MV.Destino()
	local V = N.Viaje
	if V and V.Tramos then
		local ok, tramos, i = pcall(V.Tramos)
		if ok and type(tramos) == "table" then
			i = i or 1
			local t = tramos[i]
			if type(t) == "table" and (t.kind == "walk" or t.tipo == "pie") then t = tramos[i + 1] end
			local nodo, nombre = nodoDeTramo(t)
			if not nodo then
				for k = i, #tramos do
					nodo, nombre = nodoDeTramo(tramos[k])
					if nodo then break end
				end
			end
			if nodo then return nombre, nodo end
		end
	end
	local o = Pa.Hay("volar")
	if o then return type(o.nombre) == "string" and o.nombre or nil, tonumber(o.nodo) end
	return nil
end

-- La casilla de un nodo en el mapa abierto; segundo valor: el juego dio la lista.
function MV.CasillaDe(nodo)
	local C = rawget(_G, "C_TaxiMap")
	local mapa = llamar("GetTaxiMapID")
	if not (nodo and mapa and type(C) == "table" and C.GetAllTaxiNodes) then return nil, false end
	local ok, lista = pcall(C.GetAllTaxiNodes, mapa)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil, false end
	local cuantos = tonumber(llamar("NumTaxiNodes")) or 0
	for _, n in ipairs(lista) do
		local s = N.LeerNumero(n.slotIndex)
		if N.LeerNumero(n.nodeID) == nodo and s and s >= 1 and s <= cuantos and s % 1 == 0 then
			local tipo = llamar("TaxiNodeGetType", s)
			if tipo == nil or tipo == "REACHABLE" then return s, true end
			return nil, true
		end
	end
	return nil, true
end

local function corto(s) return lower(s:match("^([^,]+),") or s) end
function MV.CasillaPorNombre(nombre)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	local quiero, quieroCorto = lower(nombre), corto(nombre)
	local otra
	for i = 1, tonumber(llamar("NumTaxiNodes")) or 0 do
		local n = N.Leer(llamar("TaxiNodeName", i))
		if type(n) == "string" then
			if lower(n) == quiero then return i end
			if not otra and corto(n) == quieroCorto then otra = i end
		end
	end
	return otra
end

local function etiqueta(i)
	local n = N.Leer(llamar("TaxiNodeName", i)) or destino or ""
	return type(n) == "string" and (n:match("^([^,]+),") or n) or ""
end

---------------------------------------------------------------------------
-- La marca: el nombre sobre una flecha que sube y baja, y un aro con su
-- onda. Animaciones del juego (AnimationGroup): ningún OnUpdate nuestro; con
-- ui.reduceMotion se quedan quietas.
---------------------------------------------------------------------------
local marca
local function armarMarca()
	if marca then return marca end
	local K = N.Kit
	marca = CreateFrame("Frame", nil, UIParent)
	marca:SetSize(40, 40)
	marca:Hide()
	if K.SinRaton then K.SinRaton(marca, "comodidades.marcaVuelo") else marca:EnableMouse(false) end
	local sombra = marca:CreateTexture(nil, "BACKGROUND")
	sombra:SetAllPoints(marca)
	sombra:SetTexture(MEDIA .. "com-brillo")
	sombra:SetVertexColor(0, 0, 0, 0.3)
	local onda = marca:CreateTexture(nil, "BORDER")
	onda:SetSize(30, 30)
	onda:SetPoint("CENTER")
	onda:SetTexture(MEDIA .. "com-anillo")
	local aro = marca:CreateTexture(nil, "OVERLAY")
	aro:SetSize(30, 30)
	aro:SetPoint("CENTER")
	aro:SetTexture(MEDIA .. "com-anillo")
	local flecha = marca:CreateTexture(nil, "OVERLAY")
	flecha:SetSize(24, 24)
	flecha:SetPoint("BOTTOM", marca, "CENTER", 0, 14)
	flecha:SetTexture(MEDIA .. "com-bajar")
	local nombre = marca:CreateFontString(nil, "OVERLAY")
	K.Fuente(nombre, "cuerpo")
	if K.Contorno then K.Contorno(nombre, true) end
	nombre:SetPoint("BOTTOM", flecha, "TOP", 0, SALTO + 1)
	marca.Nombre, marca.Onda = nombre, onda
	local sube = flecha:CreateAnimationGroup()
	sube:SetLooping("BOUNCE")
	local t = sube:CreateAnimation("Translation")
	t:SetOffset(0, SALTO)
	t:SetDuration(SALTO_T)
	t:SetSmoothing("IN_OUT")
	marca.Sube = sube
	local ola = onda:CreateAnimationGroup()
	ola:SetLooping("REPEAT")
	local e = ola:CreateAnimation("Scale")
	if e.SetScaleFrom then e:SetScaleFrom(1, 1) e:SetScaleTo(ONDA, ONDA) else e:SetScale(ONDA, ONDA) end
	e:SetDuration(ONDA_T)
	e:SetSmoothing("OUT")
	local a = ola:CreateAnimation("Alpha")
	a:SetFromAlpha(0.9)
	a:SetToAlpha(0)
	a:SetDuration(ONDA_T)
	a:SetSmoothing("OUT")
	marca.Ola = ola
	K.Pintar(marca, function()
		local r, g, b = K.Acento()
		onda:SetVertexColor(r, g, b, 1)
		aro:SetVertexColor(r, g, b, 1)
		flecha:SetVertexColor(r, g, b, 1)
		nombre:SetTextColor(r, g, b, 1)
	end)
	return marca
end

local function animar(m)
	-- 1.5.1: con «Menos movimiento», la marca quieta y sin la onda (K.Latir).
	local K = N.Kit
	local quieto = K.MenosMovimiento()
	m.Onda:SetShown(not quieto)
	K.Latir(m.Sube, not quieto)
	K.Latir(m.Ola, not quieto)
end

local function marcoDeNodo(i)
	local TF = rawget(_G, "TaxiFrame")
	if type(TF) == "table" and TF.IsShown and TF:IsShown() then
		local b = rawget(_G, "TaxiButton" .. i)
		if type(b) == "table" and b.IsShown and b:IsShown() then return b end
	end
	local FM = rawget(_G, "FlightMapFrame")
	if type(FM) == "table" and FM.IsShown and FM:IsShown() and FM.EnumeratePinsByTemplate then
		for pin in FM:EnumeratePinsByTemplate("FlightMap_FlightPointPinTemplate") do
			if pin.taxiNodeData and pin.taxiNodeData.slotIndex == i then return pin end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Las escalas en el TaxiFrame: líneas propias (la textura de línea del juego,
-- teñida) entre los botones a la vista. Las del juego y su clic no se tocan.
---------------------------------------------------------------------------
local lineas, enganchados, dibujada = {}, {}, nil
local function ocultarLineas() for i = 1, #lineas do lineas[i]:Hide() end end

local function anclaDe(s)
	local b = s and rawget(_G, "TaxiButton" .. s)
	if type(b) ~= "table" or not b.GetPoint then return nil end
	local p, _, rp, x, y = b:GetPoint(1)
	if p == "CENTER" and rp == "BOTTOMLEFT" then return x, y end
	return nil
end

function MV.Escalas(s)
	ocultarLineas()
	dibujada = nil
	local mapa, TF = rawget(_G, "TaxiRouteMap"), rawget(_G, "TaxiFrame")
	local dibujar = juego("DrawLine")
	if (N.MandoActivo and N.MandoActivo()) or not (s and mapa and TF and TF:IsShown() and dibujar and juego("GetNumRoutes") and juego("TaxiGetNodeSlot")) then return 0 end
	local saltos = tonumber(llamar("GetNumRoutes", s)) or 0
	local antes
	for k = 1, saltos do
		local de, a = llamar("TaxiGetNodeSlot", s, k, true), llamar("TaxiGetNodeSlot", s, k, false)
		local x1, y1 = anclaDe(de)
		local x2, y2 = anclaDe(a)
		if not (x1 and x2) or (antes and de ~= antes) then ocultarLineas() return 0 end
		antes = a
		local l = lineas[k]
		if not l then
			l = mapa:CreateTexture(nil, "ARTWORK")
			l:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Line")
			lineas[k] = l
		end
		l:SetVertexColor(N.Kit.Acento())
		pcall(dibujar, l, "TaxiRouteMap", x1, y1, x2, y2, 32, rawget(_G, "TAXIROUTE_LINEFACTOR"))
		l:Show()
	end
	if antes ~= s then ocultarLineas() return 0 end
	dibujada = s
	return saltos
end
function MV.Dibujada() return dibujada end

-- Pasar sobre otro nodo: el juego dibuja el suyo; el nuestro vuelve después.
local function engancharBotones()
	if N.MandoActivo and N.MandoActivo() then return end
	local K = N.Kit
	for i = 1, tonumber(llamar("NumTaxiNodes")) or 0 do
		local b = rawget(_G, "TaxiButton" .. i)
		if type(b) == "table" and not enganchados[b] then
			enganchados[b] = true
			K.Enganchar(b, "OnEnter", function(self) if marcado and self:GetID() ~= marcado then ocultarLineas() end end)
			K.Enganchar(b, "OnLeave", function() if marcado and abierto then MV.Escalas(marcado) end end)
		end
	end
end

local function marcar()
	marcado, destino = nil, nil
	if marca then marca:Hide() end
	ocultarLineas()
	if not Ca.Activa("flightHighlight") then return end
	local nombre, nodo = MV.Destino()
	local i, lista
	if nodo then i, lista = MV.CasillaDe(nodo) end
	if not i and not lista then i = MV.CasillaPorNombre(nombre) end
	if not i then return end
	marcado, destino = i, nombre or N.Leer(llamar("TaxiNodeName", i))
	if N.Oculto() then return end
	local ancla = marcoDeNodo(i)
	if ancla then
		local m = armarMarca()
		m:SetParent(ancla)
		m:ClearAllPoints()
		m:SetPoint("CENTER", ancla, "CENTER", 0, 0)
		m:SetFrameLevel((ancla:GetFrameLevel() or 1) + 5)
		m.Nombre:SetText(etiqueta(i))
		m:Show()
		animar(m)
		engancharBotones()
		MV.Escalas(i)
	elseif not dicho then
		dicho = true
		N.Imprimir(format(L["Ruta: vuela a %s."], etiqueta(i)))
	end
end

function MV.Marcar()
	marcar()
	N.Emitir("FLIGHT_MARK_CHANGED", marcado)
end

function MV.NodoParaTomar()
	local s = marcado
	if not (s and abierto) then return nil end
	local tipo = llamar("TaxiNodeGetType", s)
	if tipo ~= nil and tipo ~= "REACHABLE" then return nil end
	return s, tonumber(llamar("TaxiNodeCost", s)) or 0
end

function MV.Tomar()
	local s, costo = MV.NodoParaTomar()
	if not s then return false end
	local dinero = (N.Cliente and N.Cliente.Dinero and N.Cliente.Dinero()) or 0
	if costo > dinero then
		N.Imprimir(format(L["No te alcanza para volar a %s: cuesta %s."], etiqueta(s), N.Dinero(costo)))
		return false
	end
	local tomar = juego("TakeTaxiNode")
	if not tomar then return false end
	tomar(s)
	return true
end

function MV.Automatico()
	if intentado or not Ca.Activa("flightAutoTake") or mayusAlHablar or Ca.Mayus() then return false end
	intentado = true
	return MV.Tomar()
end

local function alAbrir()
	MV.Marcar()
	MV.Automatico()
end

Ca.MientrasOn({ "flightHighlight", "flightAutoTake" }, "TAXIMAP_OPENED", function()
	dicho, abierto = false, true
	N.Despues(0, alAbrir) -- (el mapa acomoda sus nodos en el mismo evento)
end)
Ca.MientrasOn({ "flightHighlight", "flightAutoTake", "flightAutoOpen" }, "TAXIMAP_CLOSED", function()
	abierto, marcado, destino = false, nil, nil
	mayusAlHablar, intentado, dicho = false, false, false
	if marca then marca:Hide() end
	ocultarLineas()
	dibujada = nil
	N.Emitir("FLIGHT_MARK_CHANGED", nil)
end)
local function otraVez()
	local TF = rawget(_G, "TaxiFrame")
	if abierto or (type(TF) == "table" and TF.IsShown and TF:IsShown()) then MV.Marcar() end
end
N.Escuchar("ALFA_VIAJE_RUTA", otraVez)
N.Escuchar("ALFA_HIDDEN", otraVez)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if (ruta == "" or ruta == "ui" or ruta == "ui.reduceMotion") and marca and marca:IsShown() then animar(marca) end
end)
