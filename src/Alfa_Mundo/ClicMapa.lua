-- Alfa - Mundo: ir a cualquier lugar con un clic en el mapa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- nav.mapPlan (de fábrica, sí), escrito de cero para dejar el del motor:
--   * Mayús+clic en un lugar vacío del mapa del juego o del minimapa: la flecha
--     te lleva ahí (N.Viaje.Destino, con la zona y sus coordenadas de nombre).
--   * Alt+clic en el mapa del juego, también sobre sus íconos: igual, con el
--     nombre del ícono (un maestro de vuelo, una entrada). Los pines de Alfa
--     que tienen su propio clic se quedan con él.
--   * Mayús o Alt+clic otra vez en el lugar que pusiste lo suelta: la flecha
--     vuelve a la guía.
-- Con el chat abierto, Mayús+clic es del juego (pone enlaces). Con la interfaz
-- de mando no se toca el mapa del juego (como Mapa del juego, MapaJuego.lua).
-- En el minimapa, el clic del juego sigue (el aviso a tu grupo, «ping»).
-- Mientras el motor siga con los suyos, estos no se enganchan.
--
--   Cm.EnMapa(mapa, x, y, nombre) -> bool   (x, y en 0-100)
--   Cm.EnMinimapa(norte, oeste, radio) -> bool   (yardas desde ti)
--   Cm.PuntoDeZona(mapa, x, y) -> mapa, x, y | nil
--   Cm.Cursor() -> norte, oeste | nil    (el cursor sobre el minimapa, en yardas)

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, ipairs, pcall, tonumber, abs, floor, sin, cos = type, ipairs, pcall, tonumber, math.abs, math.floor, math.sin, math.cos
local format = string.format

local Cm = {}
M.ClicMapa = Cm

local CONTINENTE = 2
local OTRA_VEZ = 0.015       -- del ancho del mapa: un clic así de cerca suelta lo puesto
local OTRA_VEZ_MINI = 0.08   -- del radio del minimapa

function Cm.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Nav") and true or false
end

local function num(v) return N.LeerNumero(v) end
local function planeando() return N.Ajuste("nav.mapPlan") ~= false and not Cm.HayMotor() end
local function mando() return type(N.MandoActivo) == "function" and N.MandoActivo() end

local function chatAbierto()
	local f = (rawget(_G, "ChatFrameUtil") and ChatFrameUtil.GetActiveWindow) or rawget(_G, "ChatEdit_GetActiveWindow")
	if type(f) ~= "function" then return false end
	local ok, w = pcall(f)
	return ok and w ~= nil
end

local function aMundo(mapa, x, y)
	local Cl = N.Cliente
	if not (Cl and Cl.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cl.MapaAMundo, mapa, x, y)
	if not ok then return nil end
	return num(c), num(wx), num(wy)
end

local function aMapa(c, wx, wy, mapa)
	local Cl = N.Cliente
	if not (Cl and Cl.MundoAMapa) then return nil end
	local ok, x, y = pcall(Cl.MundoAMapa, c, wx, wy, mapa)
	if not ok then return nil end
	return num(x), num(y)
end

local function nombreLugar(mapa, x, y)
	local nombre = M.Geo and M.Geo.Nombre(mapa)
	if not nombre then return nil end
	return format(L["%s %d, %d"], nombre, floor(x + 0.5), floor(y + 0.5))
end

-- El lugar sobre la zona que lo tiene (en un continente, la zona bajo el punto).
function Cm.PuntoDeZona(mapa, x, y)
	local c, wx, wy = aMundo(mapa, x, y)
	if not c then return nil end
	local info = M.Geo and M.Geo.Info(mapa)
	if not (info and info.mapType and info.mapType <= CONTINENTE) then return mapa, x, y end
	local CM = rawget(_G, "C_Map")
	if not (CM and CM.GetMapInfoAtPosition) then return nil end
	local ok, hijo = pcall(CM.GetMapInfoAtPosition, mapa, x / 100, y / 100)
	local id = ok and type(hijo) == "table" and num(hijo.mapID)
	if not (id and id ~= mapa and (num(hijo.mapType) or CONTINENTE + 1) > CONTINENTE) then return nil end
	local zx, zy = aMapa(c, wx, wy, id)
	if not (zx and zx >= 0 and zx <= 100 and zy >= 0 and zy <= 100) then return nil end
	return id, zx, zy
end

local function noSePuede()
	if N.Imprimir then N.Imprimir(L["No hay ruta hasta ese lugar."]) end
	return false
end

local function poner(mapa, x, y, nombre)
	local V = N.Viaje
	if not (V and V.Destino) then return false end
	local zm, zx, zy = Cm.PuntoDeZona(mapa, x, y)
	if not zm then return noSePuede() end
	return V.Destino(zm, zx, zy, nombre or nombreLugar(zm, zx, zy)) and true or false
end

-- Lo que pusiste a mano, si está a menos de `yardas` de (c, wx, wy): se suelta.
local function soltarCerca(c, wx, wy, yardas)
	local V = N.Viaje
	if not (V and V.DestinoPropio and V.DestinoPropio() and c) then return false end
	local tc, tx, ty = V.MundoDestino()
	if tc ~= c or not tx or (tx - wx) ^ 2 + (ty - wy) ^ 2 > yardas * yardas then return false end
	V.Soltar()
	return true
end

function Cm.EnMapa(mapa, x, y, nombre)
	local c, wx, wy = aMundo(mapa, x, y)
	local c1, arriba, izq = aMundo(mapa, 0, 0)
	local c2, abajo, der = aMundo(mapa, 100, 100)
	if c and c1 and c1 == c2 then
		local lado = abs(der - izq)
		if abs(abajo - arriba) > lado then lado = abs(abajo - arriba) end
		if soltarCerca(c, wx, wy, lado * OTRA_VEZ) then return true end
	end
	return poner(mapa, x, y, nombre)
end

function Cm.EnMinimapa(norte, oeste, radio)
	local Cl = N.Cliente
	local c, px, py
	if Cl and Cl.PosicionJugador then c, px, py = Cl.PosicionJugador() end
	c, px, py = num(c), num(px), num(py)
	local mapa
	if Cl and Cl.PosicionEnMapa then mapa = num((Cl.PosicionEnMapa())) end
	if not (c and px and mapa and norte) then return noSePuede() end
	local wx, wy = px + norte, py + oeste
	if soltarCerca(c, wx, wy, (radio or 0) * OTRA_VEZ_MINI) then return true end
	local x, y = aMapa(c, wx, wy, mapa)
	if not x then return noSePuede() end
	return poner(mapa, x, y)
end

-- El cursor sobre el minimapa, en yardas desde ti (norte, oeste) | nil.
function Cm.Cursor()
	local mm = rawget(_G, "Minimap")
	local Pn = N.Pines
	if not (mm and Pn and Pn.VistaMinimapa and GetCursorPosition) then return nil end
	local cx, cy = GetCursorPosition()
	local s = mm:GetEffectiveScale() or 1
	local mx, my = mm:GetCenter()
	if not (cx and mx) then return nil end
	local x, y = cx / s - mx, cy / s - my
	local radio, giro = Pn.VistaMinimapa()
	local mitad = (mm:GetWidth() or 140) / 2
	if giro then
		local c, si = cos(giro), sin(giro)
		x, y = x * c - y * si, y * c + x * si
	end
	local k = mitad / radio
	return y / k, -x / k, radio
end

---------------------------------------------------------------------------
-- Los clics
---------------------------------------------------------------------------
local function enfocados()
	if GetMouseFoci then return GetMouseFoci() end
	return { GetMouseFocus and GetMouseFocus() }
end

-- El ícono bajo el cursor: "alfa" si es un pin de Alfa con su propio clic; si no, su nombre y lugar (0-1).
local function iconoBajo(mapa)
	for _, f in ipairs(enfocados() or {}) do
		if type(f) == "table" then
			local p = f.amPin
			if type(p) == "table" then
				if p.onClick then return "alfa" end
				return type(p.tooltip) == "string" and p.tooltip or p.label, nil, nil
			end
			if f.pinTemplate and f.GetMap and f:GetMap() == mapa then
				local d = f.poiInfo or f.taxiNodeData
				local nombre = d and type(d.name) == "string" and d.name or (type(f.name) == "string" and f.name) or nil
				local x, y
				if f.GetPosition then x, y = f:GetPosition() end
				return nombre, num(x), num(y)
			end
		end
	end
end

local function alClicLienzo(lienzo, boton)
	if boton ~= "LeftButton" or not planeando() or not IsShiftKeyDown() or IsAltKeyDown()
		or IsControlKeyDown() or chatAbierto() then
		return false
	end
	local okM, mapa = pcall(lienzo.GetMapID, lienzo)
	local ok, x, y = pcall(lienzo.GetNormalizedCursorPosition, lienzo)
	mapa, x, y = okM and num(mapa), ok and num(x), ok and num(y)
	if not (mapa and x and y) then return false end
	Cm.EnMapa(mapa, x * 100, y * 100)
	return true
end

local function alPresionar(_, boton)
	if boton ~= "LeftButton" or not planeando() or not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() then return end
	local m = rawget(_G, "WorldMapFrame")
	if not (m and m:IsShown() and m.ScrollContainer and m.ScrollContainer:IsMouseOver()) then return end
	local mapa = num(m:GetMapID())
	local nombre, x, y = iconoBajo(m)
	if nombre == "alfa" then return end
	if not x then
		local ok, a, b = pcall(m.GetNormalizedCursorPosition, m)
		x, y = ok and num(a), ok and num(b)
	end
	if not (mapa and x and y) then return end
	Cm.EnMapa(mapa, x * 100, y * 100, nombre)
end

local function alSoltarMinimapa(_, boton)
	if boton ~= "LeftButton" or not planeando() or not IsShiftKeyDown() or chatAbierto() then return end
	local norte, oeste, radio = Cm.Cursor()
	if norte then Cm.EnMinimapa(norte, oeste, radio) end
end

local mapaListo, miniListo = false, false
local function engancharMapa()
	local m = rawget(_G, "WorldMapFrame")
	if mapaListo or mando() or not (m and m.AddCanvasClickHandler and m.GetNormalizedCursorPosition) then return mapaListo end
	m:AddCanvasClickHandler(alClicLienzo)
	mapaListo = true
	return true
end

local function engancharMinimapa()
	local mm = rawget(_G, "Minimap")
	if miniListo or not mm then return end
	-- (K.Enganchar no le prende el ratón a un marco del juego: el minimapa ya lo tiene)
	if K and K.Enganchar then K.Enganchar(mm, "OnMouseUp", alSoltarMinimapa) else mm:HookScript("OnMouseUp", alSoltarMinimapa) end
	miniListo = true
end

Cm._ClicLienzo, Cm._Presionar, Cm._SoltarMinimapa = alClicLienzo, alPresionar, alSoltarMinimapa

-- nav.nearbyMenu: en el menú de rastreo del mapa y del minimapa, «Buscar cerca»
-- con los lugares de AlfaCerca (Alfa_Rutas); cada uno pone la flecha en el más cercano.
local function menuCerca(_, raiz)
	local G = rawget(_G, "AlfaCerca")
	if Cm.HayMotor() or N.Ajuste("nav.nearbyMenu") == false or (N.Oculto and N.Oculto()) or mando() then return end
	if not (type(G) == "table" and G.Tipos and G.Ir and type(raiz) == "table" and type(raiz.CreateButton) == "function") then return end
	local ok, tipos = pcall(G.Tipos)
	if not (ok and type(tipos) == "table" and #tipos > 0) then return end
	if type(raiz.CreateDivider) == "function" then raiz:CreateDivider() end
	local sub = raiz:CreateButton(L["Buscar cerca"])
	for _, t in ipairs(tipos) do
		if type(t) == "table" and t.tipo and t.nombre and not t.pagina then
			sub:CreateButton(t.nombre, function() G.Ir(t.tipo) end)
		end
	end
	if G.Menu then sub:CreateButton(L["Más…"], function() G.Menu() end) end
end
Cm._MenuCerca = menuCerca

N.AlConectar(function()
	if Cm.HayMotor() then return end
	if not mando() and rawget(_G, "Menu") and type(Menu.ModifyMenu) == "function" then
		Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING", menuCerca)
		Menu.ModifyMenu("MENU_MINIMAP_TRACKING", menuCerca)
	end
	engancharMinimapa()
	N.Evento("GLOBAL_MOUSE_DOWN", alPresionar)
	if engancharMapa() then return end
	local function alCargar(_, nombre)
		if nombre == "Blizzard_WorldMap" and engancharMapa() then N.QuitarEvento("ADDON_LOADED", alCargar) end
	end
	N.Evento("ADDON_LOADED", alCargar)
end)
