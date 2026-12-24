-- Alfa - Mundo: lo que Alfa agrega al mapa del juego y al minimapa (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Escrito de cero para dejar las piezas del motor (Maps/WorldMap, Maps/Reveal,
-- Maps/Coords), con los mismos ajustes:
--   * maps.zoneLevels: en un mapa de continente, el nombre y el rango de niveles
--     de cada zona sobre ella (con el color para tu nivel); en la barra de abajo,
--     el rango de la zona a la vista o de la que está bajo el cursor.
--   * maps.coords: tu posición y la del cursor en la barra de abajo (AlfaMapInfo).
--   * maps.reveal ("off" | "on" | "tint"): las piezas del mapa que este personaje
--     aún no descubre (Exploracion.lua; 1.7.2: de todas las zonas), sobre el arte de la
--     zona y debajo de lo que ya exploraste; con "tint", en el tono frío de lo no
--     explorado. Unas pocas texturas por cuadro (PIEZAS_CUADRO; en combate, menos).
--   * maps.minimapCoords: tu posición abajo en el minimapa (AlfaMinimapCoords).
-- La barra se repinta diez veces por segundo con el mapa abierto, y solo si un
-- número cambió; las etiquetas y las piezas, al abrir el mapa, cambiar de mapa o
-- de tamaño. Mientras el motor siga con las suyas, estas no se arman.
--
--   Im.Barra() -> marco | nil     Im.Etiquetas() -> { marco, ... }, usadas
--   Im.Piezas() -> usadas, cuántas faltan por poner   Im.Coordenadas() -> marco | nil
--   Im.TextoCoords(x, y) -> «12.3, 45.6»   Im.Refrescar()

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local Geo = M.Geo

local type, ipairs, pairs, pcall, tonumber, tostring, format, floor, max = type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.floor, math.max

local Im = {}
M.InfoMapa = Im

local CONTINENTE, ZONA = 2, 3 -- Enum.UIMapType
local TICK, TICK_MINI = 0.1, 0.2
local PIEZAS_CUADRO, PIEZAS_PELEA = 12, 4 -- archivos de piezas que se ponen por cuadro (y en combate)

function Im.HayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and B.MotorTiene
	return type(f) == "function" and f("Maps") and true or false
end

local function num(v) return N.LeerNumero(v) end
local function decima(v) return v and floor(v * 10 + 0.5) or nil end

function Im.TextoCoords(x, y)
	if not (type(x) == "number" and type(y) == "number") then return "—" end
	return format("%.1f, %.1f", floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10)
end

local function info(id)
	return Geo.Info(id)
end

local function niveles(zona)
	local lo, hi = Geo.Niveles(zona)
	if not lo then return nil end
	local texto, color = Geo.TextoNiveles(lo, hi)
	return texto, color
end

-- Tu posición en el mapa a la vista (0-100) | nil.
local function tuPosicion(mapa)
	local Cl = N.Cliente
	if not (Cl and Cl.PosicionJugador and Cl.MundoAMapa) then return nil end
	local c, wx, wy = Cl.PosicionJugador()
	c, wx, wy = num(c), num(wx), num(wy)
	if not (c and wx and wy) then return nil end
	local ok, x, y = pcall(Cl.MundoAMapa, c, wx, wy, mapa)
	x, y = ok and num(x), ok and num(y)
	if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then return x, y end
	return nil
end

---------------------------------------------------------------------------
-- La vista del mapa del juego
---------------------------------------------------------------------------
local vista, mapa
local etiquetas, usadas = {}, 0
local piezas = { tex = {}, usadas = 0, conImagen = 0 }
local barra

local function etiqueta(i)
	local f = etiquetas[i]
	if f then return f end
	f = N.MarcoBajo("Frame", nil, vista.frame)
	f:SetSize(120, 30)
	f:EnableMouse(false)
	f.nombre = K.Texto(f, "pequeno", "textDim")
	f.nombre:SetPoint("BOTTOM", f, "CENTER", 0, 0)
	f.nombre:SetJustifyH("CENTER")
	f.rango = K.Texto(f, "numero", "quest")
	f.rango:SetPoint("TOP", f, "CENTER", 0, -1)
	f.rango:SetJustifyH("CENTER")
	if K.Contorno then K.Contorno(f.nombre, true) K.Contorno(f.rango, true) end
	etiquetas[i] = f
	return f
end

local function ocultarEtiquetas(desde)
	for i = desde, #etiquetas do etiquetas[i]:Hide() end
end

local function colocarEtiquetas()
	if not vista then return end
	local inv = 1 / ((vista.scale and vista.scale > 0) and vista.scale or 1)
	local w, h = vista.width or 0, vista.height or 0
	for i = 1, usadas do
		local f = etiquetas[i]
		f:SetScale(inv)
		f:ClearAllPoints()
		f:SetPoint("CENTER", vista.canvas, "TOPLEFT", f.nx * w / inv, -f.ny * h / inv)
	end
end

local function armarEtiquetas()
	usadas = 0
	local id = vista and vista.mapID
	local i = info(id)
	local CM = rawget(_G, "C_Map")
	if Im.HayMotor() or N.Oculto() or not (i and i.mapType == CONTINENTE and N.Ajuste("maps.zoneLevels") and CM and CM.GetMapRectOnMap) then
		ocultarEtiquetas(1)
		return
	end
	for _, z in ipairs(Geo.Zonas(id) or {}) do
		local zid = type(z) == "table" and (z.mapID or z.id) or z
		local texto, color = niveles(zid)
		local ok, x1, x2, y1, y2 = pcall(CM.GetMapRectOnMap, zid, id)
		x1, x2, y1, y2 = ok and num(x1), ok and num(x2), ok and num(y1), ok and num(y2)
		if texto and x1 and x2 and y1 and y2 and x2 > x1 then
			usadas = usadas + 1
			local f = etiqueta(usadas)
			f.nx, f.ny = (x1 + x2) / 2, (y1 + y2) / 2
			f.nombre:SetText(Geo.Nombre(zid) or "")
			f.rango:SetText(texto)
			K.Colorear(f.rango, color or "quest")
			f:Show()
		end
	end
	ocultarEtiquetas(usadas + 1)
	colocarEtiquetas()
end

-- Las piezas que te faltan (maps.reveal).
local function ponerPieza(z, archivo, x, y, w, h, derecha, abajo)
	piezas.usadas = piezas.usadas + 1
	local t = piezas.tex[piezas.usadas]
	if not t then
		t = piezas.marco:CreateTexture(nil, "ARTWORK")
		piezas.tex[piezas.usadas] = t
	end
	if piezas.usadas > piezas.conImagen then piezas.conImagen = piezas.usadas end
	t:SetDrawLayer("ARTWORK", z.arriba and 1 or 0)
	t:SetTexture(archivo, nil, nil, "TRILINEAR") -- (como las del juego: lejos no se ve con grano)
	t:SetTexCoord(0, derecha or 1, 0, abajo or 1)
	t:SetSize(w * z.ex, h * z.ey)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", piezas.marco, "TOPLEFT", x * z.ex, -y * z.ey)
	if z.tinte then t:SetVertexColor(z.tinte[1], z.tinte[2], z.tinte[3], 1) else t:SetVertexColor(1, 1, 1, 1) end
	t:Show()
end

local function tono()
	local ok, r, g, b = pcall(K.Color, "mapUnexplored")
	if ok and type(r) == "number" then return { r, g, b } end
	return { 0.6, 0.66, 0.9 }
end

-- Lo que sobra de la vez pasada: se esconde y suelta su imagen.
local function guardarSobrantes()
	for i = piezas.usadas + 1, piezas.conImagen do
		local t = piezas.tex[i]
		t:Hide()
		t:SetTexture(nil)
	end
	piezas.conImagen = piezas.usadas
end

-- 1.7.2: con todas las zonas reveladas, una puede traer 47 archivos: se ponen unos cuantos por
-- cuadro (antes, todos en el mismo en que se abría el mapa).
local function seguirPiezas()
	if piezas.recien then piezas.recien = nil return end -- (el cuadro en que se armó ya puso las suyas)
	local lista, z = piezas.lista, piezas.z
	if not lista then piezas.motor:Hide() return end
	local tope = piezas.usadas + ((InCombatLockdown and InCombatLockdown()) and PIEZAS_PELEA or PIEZAS_CUADRO)
	while lista[piezas.i] and piezas.usadas < tope do
		local p = lista[piezas.i]
		piezas.i = piezas.i + 1
		z.arriba = p.arriba
		M.Exploracion.Mosaicos(z.tw, z.th, p, ponerPieza, z)
	end
	if lista[piezas.i] then
		piezas.motor:Show()
	else
		piezas.motor:Hide()
		guardarSobrantes()
	end
end

-- ¿Lo puesto es justo lo que toca? (Abrir otra vez el mismo mapa no vuelve a poner nada.)
local function yaPuestas(lista, firma)
	local antes = piezas.lista
	if piezas.firma ~= firma or not antes or #antes ~= #lista then return false end
	for i = 1, #lista do if antes[i].clave ~= lista[i].clave then return false end end
	return true
end

local function armarPiezas()
	if not piezas.marco then return end
	local modo = N.Ajuste("maps.reveal")
	local Ex = M.Exploracion
	local id = vista and vista.mapID
	local lista, z, firma
	if Ex and id and not Im.HayMotor() and not N.Oculto() and (modo == "on" or modo == "tint") and (vista.width or 0) > 0 then
		local capa = Geo.Capa(id)
		local ok, faltan = pcall(Ex.Faltan, id)
		if capa and ok and faltan[1] then
			lista = faltan
			z = { ex = vista.width / capa.layerWidth, ey = vista.height / capa.layerHeight, tw = capa.tileWidth, th = capa.tileHeight,
				tinte = modo == "tint" and tono() or nil }
			local c = z.tinte
			firma = format("%d|%.3f|%.3f|%s", id, z.ex, z.ey, c and format("%.3f,%.3f,%.3f", c[1], c[2], c[3]) or "")
			if yaPuestas(lista, firma) then return end
		end
	end
	-- Otro mapa: lo del anterior no se queda a la vista mientras llega lo nuevo.
	if piezas.mapa ~= id then for i = 1, piezas.conImagen do piezas.tex[i]:Hide() end end
	piezas.lista, piezas.z, piezas.firma, piezas.mapa, piezas.i, piezas.usadas = lista, z, firma, id, 1, 0
	piezas.recien = nil
	if lista then
		seguirPiezas()
		piezas.recien = piezas.motor:IsShown() or nil
	else
		piezas.motor:Hide()
		guardarSobrantes()
	end
end

-- La barra de abajo: el rango de la zona y las coordenadas.
local mostrado = {}
local function zonaDe(id, i, cx, cy)
	if not i then return nil end
	if i.mapType == ZONA then return id end
	local CM = rawget(_G, "C_Map")
	if i.mapType == CONTINENTE and cx and CM and CM.GetMapInfoAtPosition then
		local ok, en = pcall(CM.GetMapInfoAtPosition, id, cx / 100, cy / 100)
		local zid = ok and type(en) == "table" and num(en.mapID)
		return zid and zid ~= id and zid or nil
	end
	return nil
end

-- 1.9.1: la barra mide lo que dice y va a la derecha. De lado a lado tapaba el botón del juego que abre el registro de
-- misiones (abajo a la derecha, 32) y sus coordenadas (abajo a la izquierda).
local BOTON, SUYAS = 36, 180
local function medirBarra()
	local base = mapa.ScrollContainer or mapa
	local tope = (tonumber(base:GetWidth()) or 0) - BOTON - SUYAS
	barra.zona:SetWidth(0)
	local z, c = barra.zona:GetStringWidth() or 0, barra.coords:GetStringWidth() or 0
	if tope > 100 and z > 0 and z + c + 40 > tope then
		z = math.max(1, tope - c - 40)
		barra.zona:SetWidth(z)
	end
	local ancho = 20 + z + c + ((z > 0 and c > 0) and 20 or 0)
	barra:SetWidth(math.ceil(ancho / 16) * 16) -- (de 16 en 16: no baila con cada número)
	barra:SetAlpha((z > 0 or c > 0) and 1 or 0)
end

local function pintarBarra(forzar)
	if not (barra and vista) then return end
	local id = vista.mapID
	local conCoords, conNiveles = N.Ajuste("maps.coords"), N.Ajuste("maps.zoneLevels")
	local cx, cy
	if mapa.GetNormalizedCursorPosition and (not mapa.IsCanvasMouseFocus or mapa:IsCanvasMouseFocus()) then
		local ok, nx, ny = pcall(mapa.GetNormalizedCursorPosition, mapa)
		nx, ny = ok and num(nx), ok and num(ny)
		if nx and ny and nx >= 0 and nx <= 1 and ny >= 0 and ny <= 1 then cx, cy = nx * 100, ny * 100 end
	end
	local px, py
	if conCoords then px, py = tuPosicion(id) end
	local dcx, dcy, dpx, dpy = decima(cx), decima(cy), decima(px), decima(py)
	local m = mostrado
	local zona
	if conNiveles then
		if forzar or dcx ~= m.cx or dcy ~= m.cy or id ~= m.id then zona = zonaDe(id, info(id), cx, cy) else zona = m.zona end
	end
	if not forzar and zona == m.zona and id == m.id and dpx == m.px and dpy == m.py and ((dcx == m.cx and dcy == m.cy) or not conCoords) then
		return
	end
	m.zona, m.id, m.px, m.py, m.cx, m.cy = zona, id, dpx, dpy, dcx, dcy
	local texto, color = niveles(zona)
	if texto then
		barra.zona:SetText((Geo.Nombre(zona) or "") .. "  " .. texto)
		K.Colorear(barra.zona, color or "quest")
	else
		barra.zona:SetText("")
	end
	if conCoords then
		local t = L["Tú"] .. " " .. Im.TextoCoords(dpx and dpx / 10, dpy and dpy / 10)
		if dcx then t = t .. "     " .. L["Cursor"] .. " " .. Im.TextoCoords(dcx / 10, dcy / 10) end
		barra.coords:SetText(t)
	else
		barra.coords:SetText("")
	end
	medirBarra()
end

local function armarBarra()
	if barra then return end
	local base = mapa.ScrollContainer or mapa
	barra = N.MarcoBajo("Frame", "AlfaMapInfo", mapa)
	barra:SetHeight(22)
	barra:SetPoint("BOTTOMRIGHT", base, "BOTTOMRIGHT", -BOTON, 0)
	barra:SetFrameLevel((base:GetFrameLevel() or 1) + 20)
	barra:EnableMouse(false)
	local fondo = K.Plano(barra, "bg", "BACKGROUND")
	fondo:SetAllPoints(barra)
	K.Colorear(fondo, "bg", 0.82)
	local raya = K.Linea(barra)
	raya:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, 0)
	raya:SetPoint("TOPRIGHT", barra, "TOPRIGHT", 0, 0)
	barra.zona = K.Texto(barra, "pequeno", "quest")
	barra.zona:SetPoint("LEFT", barra, "LEFT", 10, 0)
	barra.zona:SetWordWrap(false)
	barra.coords = K.Texto(barra, "pequeno", "textDim")
	barra.coords:SetPoint("RIGHT", barra, "RIGHT", -10, 0)
	barra.coords:SetJustifyH("RIGHT")
	local acc = 0
	barra:SetScript("OnUpdate", N.Protegido(function(_, t)
		acc = acc + (t or 0)
		if acc < TICK then return end
		acc = 0
		pintarBarra(false)
	end))
	barra:Hide()
end

local function barraQuerida()
	return not Im.HayMotor() and not N.Oculto() and (N.Ajuste("maps.coords") or N.Ajuste("maps.zoneLevels")) and true or false
end

local function refrescarBarra()
	if not barra then return end
	if barraQuerida() and vista and vista.shown then
		barra:Show()
		pintarBarra(true)
	else
		barra:Hide()
	end
end

local function alVer(v, que)
	if que == "show" or que == "map" then
		armarEtiquetas()
		armarPiezas()
		refrescarBarra()
	elseif que == "size" then
		colocarEtiquetas()
		armarPiezas()
	elseif que == "scale" then
		colocarEtiquetas()
	elseif que == "hide" then
		if barra then barra:Hide() end
	end
end

local function instalar(m)
	if vista then return true end
	m = m or rawget(_G, "WorldMapFrame")
	local Pn = N.Pines
	if not (m and Pn and Pn.Vista) then return false end
	local v = Pn.Vista(m, alVer)
	if not v then return false end
	vista, mapa = v, m
	-- Las piezas, sobre el arte y debajo de lo explorado del juego (1.7.2: cada pieza trae un trozo de
	-- las vecinas; encima, el tono frío se comía la orilla de lo que ya conoces).
	piezas.marco = N.MarcoBajo("Frame", nil, v.canvas)
	piezas.marco:SetAllPoints(v.canvas)
	piezas.marco:EnableMouse(false)
	piezas.marco:SetFrameLevel(max(1, v:Level("PIN_FRAME_LEVEL_MAP_EXPLORATION") - 1))
	piezas.tex, piezas.usadas, piezas.conImagen, piezas.lista, piezas.firma, piezas.mapa = {}, 0, 0, nil, nil, nil
	-- (hijo del lienzo: con el mapa cerrado no corre)
	piezas.motor = N.MarcoBajo("Frame", nil, piezas.marco)
	piezas.motor:Hide()
	piezas.motor:SetScript("OnUpdate", N.Protegido(seguirPiezas))
	armarBarra()
	return true
end

function Im.Refrescar()
	if vista and vista.shown then
		armarEtiquetas()
		armarPiezas()
		refrescarBarra()
	elseif barra and not barraQuerida() then
		barra:Hide()
	end
	Im.RefrescarMinimapa()
end

---------------------------------------------------------------------------
-- Las coordenadas en el minimapa
---------------------------------------------------------------------------
local mini, miniX, miniY
function Im.RefrescarMinimapa()
	local quiere = not Im.HayMotor() and N.Ajuste("maps.minimapCoords") and not N.Oculto()
	local mm = rawget(_G, "Minimap")
	if not quiere then
		if mini then mini:Hide() end
		return
	end
	if not mini then
		if not mm then return end
		mini = N.MarcoBajo("Frame", "AlfaMinimapCoords", mm)
		mini:SetSize(72, 14)
		mini:SetPoint("BOTTOM", mm, "BOTTOM", 0, 10)
		mini:SetFrameLevel((mm:GetFrameLevel() or 1) + 5)
		mini:EnableMouse(false)
		mini.texto = K.Texto(mini, "numero", "text")
		mini.texto:SetPoint("CENTER", mini, "CENTER", 0, 0)
		mini.texto:SetJustifyH("CENTER")
		if K.Contorno then K.Contorno(mini.texto, true) end
		local acc = 0
		mini:SetScript("OnUpdate", N.Protegido(function(_, t)
			acc = acc + (t or 0)
			if acc < TICK_MINI then return end
			acc = 0
			Im.PintarMinimapa(false)
		end))
	end
	mini:Show()
	Im.PintarMinimapa(true)
end

function Im.PintarMinimapa(forzar)
	if not mini then return end
	local Cl = N.Cliente
	local x, y
	if Cl and Cl.PosicionEnMapa then
		local _, a, b = Cl.PosicionEnMapa()
		x, y = num(a), num(b)
	end
	local dx, dy = decima(x), decima(y)
	if not forzar and dx == miniX and dy == miniY then return end
	miniX, miniY = dx, dy
	mini.texto:SetText(dx and Im.TextoCoords(dx / 10, dy / 10) or "")
end

function Im.Barra() return barra end
function Im.Etiquetas() return etiquetas, usadas end
function Im.Piezas() return piezas.usadas, piezas.lista and max(0, #piezas.lista - piezas.i + 1) or 0, piezas.tex end
function Im.Coordenadas() return mini end
function Im._Instalar(m) vista, mapa, barra = nil, nil, nil return instalar(m) end
function Im._PintarBarra() pintarBarra(true) end

N.AlConectar(function()
	if not instalar() then
		local function alCargar(_, nombre)
			if nombre == "Blizzard_WorldMap" and instalar() then N.QuitarEvento("ADDON_LOADED", alCargar) end
		end
		N.Evento("ADDON_LOADED", alCargar)
	end
	Im.RefrescarMinimapa()
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "maps.zoneLevels" or ruta == "maps.coords" or ruta == "maps.reveal" or ruta == "maps.minimapCoords"
		or ruta == "maps" or ruta == "" then Im.Refrescar() end
end)
N.Escuchar("ALFA_HIDDEN", function() Im.Refrescar() end)
N.Evento("PLAYER_LEVEL_UP", function() Im.Refrescar() end)
-- 1.7.2: al descubrir algo con el mapa abierto, esa pieza ya no es de las que faltan.
N.Evento("MAP_EXPLORATION_UPDATED", function() if vista and vista.shown then armarPiezas() end end)
