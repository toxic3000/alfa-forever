-- Alfa - Mundo: lo que se dibuja encima del mapa continuo (Toxic / La
-- Jauría). GPL-3.0.
--
-- Sobre el arte, en un marco sin escala (los íconos guardan su tamaño con
-- el zoom):
--   * nombres y niveles de cada zona (zonas.nombres, zonas.niveles);
--   * las capas de íconos de N.Pines (Pines.lua: misiones, raros, mazmorras,
--     vuelos, servicios, la guía...): las mismas que en el mapa del juego,
--     con su cuadro y su clic, encendidas o apagadas por sus propios ajustes
--     (Capas.lua);
--   * tus marcadores (Marcadores.lua), que llegan como una capa más;
--   * tu grupo (esencial.grupo) y tú.
-- Clic derecho en un pin que no es tuyo: seguirlo o guardarlo como marcador.
-- Cada capa entra a partir de un zoom (CAPAS_MOTOR) para no llenar el mundo
-- entero de íconos.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local Geo, Lz = M.Geo, M.Lienzo

local type, pairs, ipairs, pcall, tonumber, min, max, floor = type, pairs, ipairs, pcall, tonumber, math.min, math.max, math.floor
local format = string.format

local Mc = {}
M.Marcas = Mc

local MAPA = "Interface\\AddOns\\Alfa\\Media\\Map\\"
local NAV = "Interface\\AddOns\\Alfa\\Media\\Nav\\"
local FLECHA = "Interface\\Minimap\\MinimapArrow"

-- Las capas conocidas que se ven en el mapa de Alfa, de abajo arriba, con el
-- zoom desde el que entran (1.5.0: todas de N.Pines; los nombres son los de
-- siempre, así una capa que un módulo publica con ese nombre sale igual). Los puntos de vuelo (maps.taxi,
-- Maps/TravelPins.lua: los de tu facción y los neutrales, verdes si ya los
-- conoces y ámbar con "?" si no) entran con el continente entero.
local CAPAS_MOTOR = {
	-- 1.7.9 (mejora 43): dónde caíste hoy (Rastro.lua), tenue y debajo de todo, desde la zona
	{ "mundo.caidas", 2.5 },
	-- 1.8.6: las caídas de otros días, con los tramos que la flecha rodea (Rastro.lua, Cerrados.lua)
	{ "mundo.caidasSemana", 2.5 }, { "mundo.cerrados", 2.5 },
	{ "maps.services", 7 }, { "mundo.provisiones", 5 }, { "mundo.entrenadores", 5 }, { "quests.available", 4 }, { "quests.objectives", 3.5 }, { "quests.turnin", 3.5 },
	{ "mundo.salidas", 6 }, { "mundo.portales", 3 }, { "mundo.porDescubrir", 2.5 },
	{ "rares.treasure", 4 }, { "rares.rare", 3.5 }, { "mundo.raros", 3.5 }, { "mundo.peligros", 3 }, { "mundo.misionesColor", 3 }, { "maps.inns", 3.5 }, { "maps.docks", 2.2 }, { "maps.taxi", 1.5 }, { "mundo.vuelosFaltan", 1.5 },
	{ "maps.dungeons", 1.6 }, { "nav.upcoming", 1.6 }, { "nav.goals", 2.5 }, { "nav.spots", 3 }, { "nav.route", 1.4 },
	-- 1.5.1: las capas que otros módulos publican en N.Pines sin registrarlas aquí; antes salían
	-- en el mapa del juego y en el minimapa, pero no en el de Alfa (la manada, la ruta del grupo,
	-- tu cuerpo y el espíritu sanador). Cada una se prende y se apaga en su propia página.
	{ "manada.spots", 3 }, { "manada.notas", 3 }, { "manada.guaridasMapa", 2 }, { "rutas.rutaGrupo", 1.5 },
	-- 1.5.4: la vuelta de caza de Desuello (Alfa_Recoleccion/Desuello.lua), con sus líneas (enlaces)
	{ "recoleccion.vuelta", 0 },
	{ "comodidades.fantasma", 0 }, { "nav.target", 0 },
	-- 1.7.9 (mejora 47): la misión que pediste ver (Ventana.lua, V.VerMision), encima y siempre
	{ "quests.una", 0 },
}
local EN_MOTOR = {}
for _, def in ipairs(CAPAS_MOTOR) do EN_MOTOR[def[1]] = true end
local MAX_PINES = 320
local NOMBRES_PIN = 9 -- desde qué zoom se escribe el nombre de una salida o un portal (`etiqueta`)
local TAM = { lejos = 13, cerca = 17 } -- tamaño de un pin según el zoom (unidades de la vista)
local ETIQUETAS = { 1.55, 2.1, 22, 34 } -- entran entre [1] y [2], se van entre [3] y [4]
local JUNTO_YO = 36 -- unidades de la vista: un nombre de zona más cerca de tu marca se baja
Mc.JUNTO_YO = JUNTO_YO

local encima, vista
local vistaAhora -- { cu, cv, k, vw, vh, z }
local W, H = 1002, 668

local function rampa(v, a, b)
	if v <= a then return 0 end
	if v >= b then return 1 end
	local t = (v - a) / (b - a)
	return t * t * (3 - 2 * t)
end

local function color(nombre, alfa)
	local T = N.Kit
	if T and type(T.Color) == "function" then
		local ok, r, g, b = pcall(T.Color, nombre)
		if ok and type(r) == "number" then return r, g, b, alfa or 1 end
	end
	return 1, 1, 1, alfa or 1
end

-- Del mundo (0..1) a la vista (unidades desde su esquina arriba a la izquierda).
local function aVista(u, v)
	local o = vistaAhora
	-- Desde la esquina del lienzo, que cae en un píxel entero (Lz.Colocar).
	local a = Lz.Ahora and Lz.Ahora()
	if a and a.ox and a.k == o.k then return u * W * o.k + a.ox, v * H * o.k + a.oy end
	return (u - o.cu) * W * o.k + o.vw / 2, (v - o.cv) * H * o.k + o.vh / 2
end
Mc.AVista = aVista

-- Pines nítidos que no brincan contra el mapa (1.1.7): su centro en un píxel
-- entero de la pantalla y su lado en un número par de píxeles, así las
-- orillas también caen en píxeles enteros.
local function pixeles()
	local s = Lz.Pixeles and Lz.Pixeles() or 1
	return (type(s) == "number" and s > 0) and s or 1
end
local function alPixel(v)
	local s = pixeles()
	return floor(v * s + 0.5) / s
end
local function lado(v)
	local s = pixeles()
	return max(2, 2 * floor(v * s / 2 + 0.5)) / s
end
Mc.Lado, Mc.AlPixel = lado, alPixel

local function fijar(f, x, y)
	f:ClearAllPoints()
	f:SetPoint("CENTER", encima, "TOPLEFT", alPixel(x), -alPixel(y))
end

local function dentro(x, y, m)
	local o = vistaAhora
	m = m or 0
	return x >= -m and y >= -m and x <= o.vw + m and y <= o.vh + m
end

---------------------------------------------------------------------------
-- Pines: un grupo de botones reusados
---------------------------------------------------------------------------

local libres, usados = {}, {} -- usados: capa -> { índice -> pin }
local enUso = 0
local avisoPin = false -- un pin que no se pudo vestir ya se avisó (una vez por sesión)

local function alEntrar(self)
	local p = self.amPin
	if not (p and p.tooltip and GameTooltip) then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if type(p.tooltip) == "function" then
		-- (1.5.0: el pin va de segundo: un cuadro puede ser una función para todos)
		local ok, err = pcall(p.tooltip, GameTooltip, p)
		if not ok then N.Error(err) end
	else
		GameTooltip:SetText(tostring(p.tooltip))
	end
	GameTooltip:Show()
end

local function alSalir(self)
	if GameTooltip and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
end

-- La rueda sobre un pin acerca el mapa igual que sobre el arte.
local function ruedaAlMapa(_, delta)
	local V = M.Ventana
	if V and V.Rueda then V.Rueda(nil, delta) end
end

-- Un pin se queda el botón al presionarlo: el izquierdo se reenvía a la
-- vista para que arrastrar empezando sobre un pin (o su nombre) también
-- mueva el mapa. Al soltar, la vista solo actúa si el mapa se movió.
local function presionarAlMapa(_, boton)
	local V = M.Ventana
	if V and V.Presionar then V.Presionar(boton) end
end

local function soltarAlMapa(_, boton)
	local V = M.Ventana
	if V and V.SoltarArrastre then V.SoltarArrastre(boton) end
end

-- Tras arrastrar el mapa desde un pin, su clic no se dispara.
local function trasArrastre()
	local V = M.Ventana
	return V and V.RecienArrastrado and V.RecienArrastrado() or false
end

-- Clic derecho en cualquier pin que no sea uno de tus marcadores: el menú
-- para seguirlo (flecha y ruta) o guardarlo como marcador (Marcadores.lua).
-- Los pines del motor no usan el botón derecho (en el mapa del juego lo
-- dejan pasar al mapa). Un pin sin clic propio (vuelos, barcos, posadas,
-- servicios) abre ese mismo menú también con el clic izquierdo.
local function alClic(self, boton)
	local p = self.amPin
	if not p then return end
	if boton == "LeftButton" and trasArrastre() then return end
	if not p.amMarcador and (boton == "RightButton" or type(p.onClick) ~= "function") then
		local Mk = M.Marcadores
		if Mk and Mk.MenuPin then Mk.MenuPin(self, p) end
		return
	end
	if type(p.onClick) == "function" then
		local ok, err = pcall(p.onClick, boton, self)
		if not ok then N.Error(err) end
	end
end

local function nuevoPin()
	local f = CreateFrame("Button", nil, encima)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- 1.4.9: las texturas y textos de un pin, los mismos que en el mapa del juego (Pines.lua).
	N.Pines.Construir(f)
	f:SetScript("OnEnter", alEntrar)
	f:SetScript("OnLeave", alSalir)
	f:SetScript("OnClick", alClic)
	f:SetScript("OnMouseDown", presionarAlMapa)
	f:SetScript("OnMouseUp", soltarAlMapa)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", ruedaAlMapa)
	return f
end

-- 1.5.6 (R5): pines nuevos por cuadro, a lo más; los demás, en el cuadro que sigue
-- (la primera vez que se acerca el mapa con la recolección, ~300 de golpe eran un tirón).
local CREAR_POR_CUADRO = 60
local creados, faltaron, tope = 0, false, nil

local function tomar(capa, i)
	local deCapa = usados[capa]
	if not deCapa then
		deCapa = {}
		usados[capa] = deCapa
	end
	local f = deCapa[i]
	if f then
		f.amVisto = true
		return f, false
	end
	f = table.remove(libres)
	if not f then
		if tope and creados >= tope then
			faltaron = true
			return nil
		end
		creados = creados + 1
		f = nuevoPin()
	end
	f.amVisto = true
	deCapa[i] = f
	enUso = enUso + 1
	return f, true
end

local function soltarSinVer()
	for _, deCapa in pairs(usados) do
		for i, f in pairs(deCapa) do
			if not f.amVisto then
				deCapa[i] = nil
				enUso = enUso - 1
				f.amPin = nil
				f:Hide()
				if GameTooltip and GameTooltip:GetOwner() == f then GameTooltip:Hide() end
				libres[#libres + 1] = f
			end
			f.amVisto = false
		end
	end
end

-- El aspecto de un pin (1.4.9: Pines.lua, el mismo en el mapa del juego y el minimapa),
-- con sus orillas en píxeles enteros de este mapa.
local function vestir(f, p, tam)
	return N.Pines.Vestir(f, p, tam, lado, encima:GetFrameLevel())
end

local function poner(f, x, y)
	fijar(f, x, y)
	f.amX, f.amY = x, y
	f:Show()
end

---------------------------------------------------------------------------
-- Las capas: sus pines pasados a unidades de mundo, una vez por versión de
-- la capa (N.Pines.Lista devuelve una tabla nueva en cada Capa)
---------------------------------------------------------------------------

local cache = {} -- capa -> { pines, u = {}, v = {} }
local dibujadas = {} -- capa -> la tabla de pines (o false) que se dibujó por última vez
local zAhora = 1

-- Una capa de N.Pines, si existe y se ve. -> pines | nil
local function capaDe(nombre)
	local Pn = N.Pines
	if not (Pn and Pn.Lista(nombre)) then return nil end
	return Pn.EsVisible(nombre) and Pn.Lista(nombre) or nil
end
Mc.CapaDe = capaDe

local function puntos(nombre)
	local pines = capaDe(nombre)
	if type(pines) ~= "table" then return nil end
	local c = cache[nombre]
	if c and c.pines == pines then return c end
	c = { pines = pines, u = {}, v = {} }
	for i = 1, #pines do
		local p = pines[i]
		if type(p) == "table" and not p.areaOnly then
			local u, v = Geo.DePin(p)
			c.u[i], c.v[i] = u or false, v or false
		else
			c.u[i], c.v[i] = false, false
		end
	end
	cache[nombre] = c
	return c
end

-- 1.5.0 (mapa): pines que se enciman. Las capas se dibujan de la más importante a
-- la menos (dibujarMotor); un pin menor que caería casi encima de otro ya puesto
-- (a menos de JUNTOS x su tamaño) no sale: de lejos se veía una pila de puntos y
-- números ilegibles. Al acercar se separan y vuelven. El destino, la ruta, la muerte,
-- tus marcadores y lo de prioridad alta salen siempre.
local JUNTOS = 0.8
local SIEMPRE = { ["nav.target"] = true, ["comodidades.fantasma"] = true, ["nav.route"] = true, ["nav.upcoming"] = true,
	["nav.goals"] = true, ["rutas.rutaGrupo"] = true, ["recoleccion.vuelta"] = true, ["quests.una"] = true }
local ocupado, celda = {}, 16

local function despejar(tam)
	for k in pairs(ocupado) do ocupado[k] = nil end
	celda = max(4, tam * JUNTOS)
end

local function anotar(x, y)
	local cx, cy = floor(x / celda), floor(y / celda)
	local k = cx * 65536 + cy
	local l = ocupado[k]
	if not l then l = {} ocupado[k] = l end
	l[#l + 1] = x
	l[#l + 1] = y
end

local function encimado(x, y)
	local cx, cy = floor(x / celda), floor(y / celda)
	local d2 = celda * celda
	for i = -1, 1 do
		for j = -1, 1 do
			local l = ocupado[(cx + i) * 65536 + (cy + j)]
			if l then
				for m = 1, #l, 2 do
					local dx, dy = l[m] - x, l[m + 1] - y
					if dx * dx + dy * dy < d2 then return true end
				end
			end
		end
	end
	return false
end
Mc.Encimado = function(x, y) return encimado(x, y) end

-- 1.5.4: las líneas de las capas con enlaces (N.Pines: op.enlaces), bajo los pines,
-- recortadas a la vista (más un margen). Se rehacen con los pines (Mc.Colocar).
local trazo, nEnlaces = nil, 0
local MARGEN_ENLACE = 40

-- Liang-Barsky contra la vista. -> x1, y1, x2, y2 | nil
local function recortarVista(x1, y1, x2, y2)
	local o = vistaAhora
	local m = MARGEN_ENLACE
	local t0, t1 = 0, 1
	local dx, dy = x2 - x1, y2 - y1
	local p = { -dx, dx, -dy, dy }
	local q = { x1 + m, o.vw + m - x1, y1 + m, o.vh + m - y1 }
	for k = 1, 4 do
		if p[k] == 0 then
			if q[k] < 0 then return nil end
		else
			local t = q[k] / p[k]
			if p[k] < 0 then
				if t > t1 then return nil elseif t > t0 then t0 = t end
			else
				if t < t0 then return nil elseif t < t1 then t1 = t end
			end
		end
	end
	return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1
end

local function enlazar(nombre, c)
	local modo = N.Pines and N.Pines.Enlaces and N.Pines.Enlaces(nombre)
	local pines = c and c.pines
	local m = pines and #pines or 0
	if not modo or m < 2 then return end
	if not trazo then
		trazo = CreateFrame("Frame", nil, encima)
		trazo:SetAllPoints(encima)
		trazo:EnableMouse(false)
		trazo.lineas, trazo.bordes = {}, {}
	end
	-- (bajo los pines: Pines.Vestir los pone sobre el nivel de `encima`)
	trazo:SetFrameLevel(encima:GetFrameLevel())
	local ultimo = modo == "vuelta" and m > 2 and m or m - 1
	for i = 1, ultimo do
		local j = i % m + 1
		local ui, uj = c.u[i], c.u[j]
		if ui and uj then
			local ax, ay = aVista(ui, c.v[i])
			local bx, by = aVista(uj, c.v[j])
			local x1, y1, x2, y2 = recortarVista(ax, ay, bx, by)
			if x1 then
				nEnlaces = nEnlaces + 1
				local l, b = trazo.lineas[nEnlaces], trazo.bordes[nEnlaces]
				if not l then
					b = trazo:CreateLine(nil, "ARTWORK", nil, -1)
					l = trazo:CreateLine(nil, "ARTWORK", nil, 1)
					b:SetColorTexture(1, 1, 1, 1)
					l:SetColorTexture(1, 1, 1, 1)
					trazo.lineas[nEnlaces], trazo.bordes[nEnlaces] = l, b
				end
				local p = pines[j]
				local col = type(p) == "table" and type(p.color) == "table" and p.color or nil
				local r, g, bb
				if col then r, g, bb = col[1] or 1, col[2] or 1, col[3] or 1 else r, g, bb = color("arrow") end
				b:SetThickness(5)
				b:SetStartPoint("TOPLEFT", trazo, x1, -y1)
				b:SetEndPoint("TOPLEFT", trazo, x2, -y2)
				b:SetVertexColor(color("scrim", 0.55))
				b:Show()
				l:SetThickness(2.5)
				l:SetStartPoint("TOPLEFT", trazo, x1, -y1)
				l:SetEndPoint("TOPLEFT", trazo, x2, -y2)
				l:SetVertexColor(r, g, bb, type(p) == "table" and p.enlaceFuerte and 1 or 0.6)
				l:Show()
			end
		end
	end
end

local function terminarEnlaces()
	if not trazo then return end
	for k = nEnlaces + 1, #trazo.lineas do
		trazo.lineas[k]:Hide()
		trazo.bordes[k]:Hide()
	end
	trazo:SetShown(nEnlaces > 0)
end
function Mc.Enlaces() return nEnlaces end -- (para el banco)

-- 1.5.6 (B3): de la vista ahora, la cuenta de mundo (0..1) a la vista: x = u * sx + ox
-- (lo mismo que aVista, sin una llamada por pin: con miles de nodos se nota).
local sx, sy, ox, oy, vwAhora, vhAhora = 1, 1, 0, 0, 1, 1
local function medirVista()
	local o = vistaAhora
	local a = Lz.Ahora and Lz.Ahora()
	sx, sy = W * o.k, H * o.k
	if a and a.ox and a.k == o.k then
		ox, oy = a.ox, a.oy
	else
		ox, oy = o.vw / 2 - o.cu * sx, o.vh / 2 - o.cv * sy
	end
	vwAhora, vhAhora = o.vw, o.vh
end

-- Un pin a la vista: lo viste (una vez por pin y tamaño) y lo pone. n: los puestos.
local function ponerPin(nombre, pines, i, x, y, tam)
	anotar(x, y)
	local p = pines[i]
	local f, nuevo = tomar(nombre, i)
	if not f then return end -- (en el cuadro que sigue: CREAR_POR_CUADRO)
	if nuevo or f.amPin ~= p or f.amZ ~= tam then
		-- Un pin que falla al vestirse se esconde y se avisa una vez:
		-- nunca deja el mapa a medias al moverlo.
		local ok, err = pcall(vestir, f, p, (tonumber(p.size) or 16) / 16 * tam)
		if ok then
			f.amPin, f.amZ = p, tam
		else
			f.amPin, f.amZ = nil, nil
			f:Hide()
			if not avisoPin and geterrorhandler then
				avisoPin = true
				geterrorhandler()(err)
			end
		end
	end
	if f.amPin then
		-- (1.5.6: el nombre existe solo en los pines que tienen uno: Pn.Parte)
		local conNombre = p.etiqueta ~= nil and zAhora >= NOMBRES_PIN
		local fs = f.nombre
		if fs and fs:IsShown() ~= conNombre then fs:SetShown(conNombre) end
		poner(f, x, y)
	end
end

local function esFijo(nombre, p)
	return SIEMPRE[nombre] or (type(p) == "table" and (p.amMarcador or (tonumber(p.priority) or 0) >= 3)) or false
end

-- Una capa entera en la vista (lo esencial, lo que sale siempre). -> n
local function dibujarCapa(nombre, desde, z, tam, n)
	local c = puntos(nombre)
	dibujadas[nombre] = c and c.pines or false
	if z < desde or n > MAX_PINES then return n end
	if not c then return n end
	enlazar(nombre, c)
	local pines, cu, cv = c.pines, c.u, c.v
	local x1, y1 = vwAhora + 12, vhAhora + 12
	for i = 1, #pines do
		local u = cu[i]
		if u then
			local x, y = u * sx + ox, cv[i] * sy + oy
			if x >= -12 and y >= -12 and x <= x1 and y <= y1 and (esFijo(nombre, pines[i]) or not encimado(x, y)) then
				n = n + 1
				if n > MAX_PINES then return n end
				ponerPin(nombre, pines, i, x, y, tam)
			end
		end
	end
	return n
end

---------------------------------------------------------------------------
-- 1.5.6 (B3): el tope de pines se reparte entre las capas
---------------------------------------------------------------------------
-- Antes, de cerca, el tope (MAX_PINES) se llenaba en el orden de la lista: con
-- hierbas y minería, las hierbas se comían todo y salían 0 minerales. Ahora, tras lo
-- que sale siempre (el destino, tus marcadores, lo de prioridad alta), cada capa a
-- la vista tiene su parte: las chicas (vuelos, salidas, posadas) salen enteras y lo
-- que sobra se reparte igual entre las grandes, y en cada una primero lo que queda
-- más cerca del centro de la vista (anillos de igual área: sin ordenar, sin basura).
local ANILLOS = 16
local porCapa = {}            -- nombre -> { nombre, i = {}, x = {}, y = {}, a = {}, sig = {}, k, c, orden }
local reparto, nReparto = {}, 0
local cabeza, cola = {}, {}

local function juntar(nombre, desde, z, tam, n, orden)
	local c = puntos(nombre)
	dibujadas[nombre] = c and c.pines or false
	if z < desde or not c then return n end
	enlazar(nombre, c)
	local pc = porCapa[nombre]
	if not pc then
		pc = { nombre = nombre, i = {}, x = {}, y = {}, a = {}, sig = {} }
		porCapa[nombre] = pc
	end
	local pines, cu, cv = c.pines, c.u, c.v
	local x1, y1 = vwAhora + 12, vhAhora + 12
	local mx, my = vwAhora / 2, vhAhora / 2
	local tope = (mx + 12) * (mx + 12) + (my + 12) * (my + 12)
	local k = 0
	for i = 1, #pines do
		local u = cu[i]
		if u then
			local x, y = u * sx + ox, cv[i] * sy + oy
			if x >= -12 and y >= -12 and x <= x1 and y <= y1 then
				if esFijo(nombre, pines[i]) then
					-- lo fijo, ya mismo (como antes: sin cuota y aunque quede encima de otro)
					if n < MAX_PINES then
						n = n + 1
						ponerPin(nombre, pines, i, x, y, tam)
					end
				else
					k = k + 1
					local dx, dy = x - mx, y - my
					local a = floor((dx * dx + dy * dy) / tope * ANILLOS)
					pc.i[k], pc.x[k], pc.y[k], pc.a[k] = i, x, y, a < ANILLOS and a or ANILLOS - 1
				end
			end
		end
	end
	if k > 0 then
		pc.k, pc.c, pc.orden = k, c, orden
		nReparto = nReparto + 1
		reparto[nReparto] = pc
	end
	return n
end

local function antesReparto(a, b)
	if a.k ~= b.k then return a.k < b.k end
	return a.orden < b.orden
end

-- Los `cuota` pines más cerca del centro de una capa (los encimados no cuentan). -> cuántos
local function dibujarCercanos(nombre, pc, cuota, tam)
	local pines = pc.c.pines
	local k, puestos = pc.k, 0
	if k <= cuota then
		for j = 1, k do
			local x, y = pc.x[j], pc.y[j]
			if not encimado(x, y) then
				puestos = puestos + 1
				ponerPin(nombre, pines, pc.i[j], x, y, tam)
			end
		end
		return puestos
	end
	for r = 0, ANILLOS - 1 do cabeza[r], cola[r] = nil, nil end
	local sig, an = pc.sig, pc.a
	for j = 1, k do
		local r = an[j]
		sig[j] = nil
		if cola[r] then sig[cola[r]] = j else cabeza[r] = j end
		cola[r] = j
	end
	for r = 0, ANILLOS - 1 do
		local j = cabeza[r]
		while j do
			local x, y = pc.x[j], pc.y[j]
			if not encimado(x, y) then
				puestos = puestos + 1
				ponerPin(nombre, pines, pc.i[j], x, y, tam)
				if puestos >= cuota then return puestos end
			end
			j = sig[j]
		end
	end
	return puestos
end

local function repartir(n, tam)
	if nReparto > 1 then table.sort(reparto, antesReparto) end
	local resto, quedan = MAX_PINES - n, nReparto
	for m = 1, nReparto do
		local pc = reparto[m]
		reparto[m] = nil
		if resto > 0 then
			local cuota = floor(resto / quedan)
			if cuota < 1 then cuota = 1 end
			local puestos = dibujarCercanos(pc.nombre, pc, cuota, tam)
			resto = resto - puestos
			n = n + puestos
		end
		quedan = quedan - 1
	end
	nReparto = 0
	return n
end
Mc.ANILLOS = ANILLOS

local function dibujarMotor(z, tam)
	local n = 0
	nEnlaces = 0
	despejar(tam)
	medirVista()
	-- Lo que sale siempre, de arriba abajo: tus marcadores (y lo esencial de otros
	-- módulos) y lo de aquí que nunca se corta (el destino, tu cuerpo, la ruta, los pasos
	-- que siguen). Lo que queda encima lo decide p.priority (vestir), no el orden.
	-- Las capas de otros módulos que publican sus pines en N.Pines con el mismo id (o el
	-- de `pines`) también salen aquí, desde su `zoom`.
	local Capas = M.Capas
	local modulos = Capas.Modulos()
	for i = #modulos, 1, -1 do
		local e = modulos[i]
		local nombre = e.pines or e.id
		-- (una capa de un módulo con el nombre de una de aquí se dibuja una sola vez, abajo)
		if e.esencial and Capas.Activa(e) and not EN_MOTOR[nombre] then n = dibujarCapa(nombre, e.zoom or 2, z, tam, n) end
	end
	for i = #CAPAS_MOTOR, 1, -1 do
		local def = CAPAS_MOTOR[i]
		if SIEMPRE[def[1]] then n = dibujarCapa(def[1], def[2], z, tam, n) end
	end
	-- 1.5.6 (B3): las demás (las de aquí y las de otros módulos) se reparten el tope.
	local orden = 0
	for i = #CAPAS_MOTOR, 1, -1 do
		local def = CAPAS_MOTOR[i]
		if not SIEMPRE[def[1]] then
			orden = orden + 1
			n = juntar(def[1], def[2], z, tam, n, orden)
		end
	end
	for i = #modulos, 1, -1 do
		local e = modulos[i]
		local nombre = e.pines or e.id
		if not e.esencial and Capas.Activa(e) and not EN_MOTOR[nombre] then
			orden = orden + 1
			n = juntar(nombre, e.zoom or 2, z, tam, n, orden)
		end
	end
	repartir(n, tam)
	terminarEnlaces()
end

---------------------------------------------------------------------------
-- Nombres y niveles de zona
---------------------------------------------------------------------------

local etiquetas = {}

-- 1.4.8: los nombres y niveles de zona con el Kit (la letra del juego del
-- aspecto «label»/«number», como antes); el color se repinta al cambiar el estilo.
local function colorEtiqueta(e)
	e.Nombre:SetTextColor(N.Kit.Color("text"))
	e.Niveles:SetTextColor(N.Kit.Color(e.colNiveles or "quest"))
end

local function textoEtiqueta(e, rol)
	local K = N.Kit
	local fs = e:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	K.Letra(fs, rol)
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	K.Contorno(fs, true)
	return fs
end

local function nuevaEtiqueta()
	local e = CreateFrame("Frame", nil, encima)
	e:SetSize(160, 32)
	e:SetFrameLevel(encima:GetFrameLevel() + 1)
	e.Nombre = textoEtiqueta(e, "label")
	e.Nombre:SetPoint("BOTTOM", e, "CENTER", 0, 1)
	e.Niveles = textoEtiqueta(e, "number")
	e.Niveles:SetPoint("TOP", e, "CENTER", 0, -1)
	colorEtiqueta(e)
	return e
end

local function etiqueta(i)
	local e = etiquetas[i]
	if e then return e end
	e = nuevaEtiqueta()
	etiquetas[i] = e
	return e
end

-- Escribe en la etiqueta e el nombre y el rango de la zona id.
local function escribir(e, id, nombre, nombres, niveles)
	e.amId, e.amNombres, e.amNiveles = id, nombres, niveles
	e.Nombre:SetText(nombres and nombre or "")
	local lo, hi = Geo.Niveles(id)
	local texto, col = Geo.TextoNiveles(lo, hi)
	if niveles and texto then
		e.Niveles:SetText(texto)
		e.colNiveles = col or "quest"
		e.Niveles:SetTextColor(N.Kit.Color(e.colNiveles))
	else
		e.Niveles:SetText("")
	end
end

local medidor -- una etiqueta escondida que solo mide (1.5.1)
local medidas = {} -- id -> { clave, mitad, arriba, abajo }: lo que mide la etiqueta de cada zona

N.Kit.AlCambiarEstilo(function()
	for _, e in pairs(etiquetas) do colorEtiqueta(e) end
	for k in pairs(medidas) do medidas[k] = nil end
end)

-- (1.5.0) dónde quedó cada nombre de zona en la vista: los nombres de las salidas y
-- los portales no se les enciman (acomodarNombres). Plano: x0, y0, x1, y1, ...
local cajasZona, nCajasZona = {}, 0

local HOLGURA = 2 -- unidades de la vista entre dos nombres

-- salvo: la caja (1..n) que no cuenta (el ícono del propio pin)
local function choca(x0, y0, x1, y1, lista, n, salvo)
	for i = 0, n - 1 do
		local j = i * 4
		if i + 1 ~= salvo and x0 < lista[j + 3] + HOLGURA and lista[j + 1] - HOLGURA < x1 and y0 < lista[j + 4] + HOLGURA and lista[j + 2] - HOLGURA < y1 then return true end
	end
	return false
end

-- 1.5.1 (rendimiento): el nombre de cada zona se pide al juego una vez por sesión (antes,
-- ~90 Geo.Nombre por cuadro al mover el mapa, antes de mirar si la zona se veía). false:
-- la zona no tiene un nombre que mostrar (se vuelve a preguntar al cambiar de zona).
local nombresZona = {}
local function nombreZona(id)
	local n = nombresZona[id]
	if n == nil then
		n = Geo.Nombre(id) or false
		nombresZona[id] = n
	end
	return n or nil
end
N.Evento("ZONE_CHANGED_NEW_AREA", function()
	for id, n in pairs(nombresZona) do if n == false then nombresZona[id] = nil end end
end)

-- Lo que mide la etiqueta de una zona con este texto (una vez por texto).
local function medida(c, nombres, niveles, clave)
	local m = medidas[c.id]
	if m and m.clave == clave then return m end
	medidor = medidor or nuevaEtiqueta()
	medidor:Hide()
	escribir(medidor, c.id, c.nombre, nombres, niveles)
	local wN, wL = medidor.Nombre:GetStringWidth() or 0, medidor.Niveles:GetStringWidth() or 0
	m = { clave = clave, mitad = max(wN, wL) / 2,
		arriba = (wN > 0) and ((medidor.Nombre:GetStringHeight() or 12) + 1) or 0,
		abajo = (wL > 0) and ((medidor.Niveles:GetStringHeight() or 12) + 1) or 0 }
	medidas[c.id] = m
	return m
end

-- 1.5.1 (visual): los nombres de zona ya no se enciman (de lejos se leía «Tierras de la
-- Peste del Oeste» sobre «...del Este»). Primero tu zona y la del destino de la flecha, luego
-- las más grandes; un nombre que tocaría a otro ya puesto no sale (al acercar hay lugar y vuelve).
local candidatos, ordenCand = {}, {}
local function antesZona(a, b)
	if a.prio ~= b.prio then return a.prio > b.prio end
	if a.area ~= b.area then return a.area > b.area end
	return a.id < b.id
end

-- Tu zona y la del destino de la flecha.
local function zonasClave()
	local C = N.Cliente
	local mia = C and type(C.ZonaUnidad) == "function" and C.ZonaUnidad("player") or nil
	if type(mia) ~= "number" then
		local _, _, m = Geo.Jugador()
		mia = m
	end
	local destino
	local Vj = N.Viaje
	local t = Vj and type(Vj.DestinoActual) == "function" and Vj.DestinoActual() or nil
	if type(t) == "table" and tonumber(t.map) then
		local u, v = Geo.DeMapa(t.map, t.x, t.y)
		local _, zz
		if u then _, zz = Geo.Cadena(u, v) end
		destino = zz or tonumber(t.map)
	end
	return mia, destino
end

local function dibujarEtiquetas(z)
	local nombres = N.Ajuste("mundo.nombres") ~= false
	local niveles = N.Ajuste("maps.zoneLevels") and true or false
	local n = 0
	nCajasZona = 0
	local a = rampa(z, ETIQUETAS[1], ETIQUETAS[2]) * (1 - rampa(z, ETIQUETAS[3], ETIQUETAS[4]))
	if (nombres or niveles) and a > 0.01 then
		local o = vistaAhora
		-- (1.5.0) dónde estás: un nombre de zona no queda debajo de tu marca
		local ju, jv = Geo.Jugador()
		local jx, jy
		if ju then jx, jy = aVista(ju, jv) end
		local mia, destino = zonasClave()
		-- Las zonas a la vista que llevan nombre (lo barato primero: el tamaño y si se ve).
		local nCand = 0
		for _, zona in ipairs(Lz.Zonas()) do
			if zona.w * o.k >= 70 then
				local x, y = aVista((zona.l + zona.w / 2) / W, (zona.t + zona.h / 2) / H)
				-- (1.5.0) una zona sin nombre que mostrar (el juego no lo da, o es solo un
				-- número) no lleva etiqueta: nunca «Zona 2548».
				local nombre = dentro(x, y, -10) and nombreZona(zona.id)
				if nombre then
					nCand = nCand + 1
					local c = candidatos[nCand]
					if not c then c = {} candidatos[nCand] = c end
					c.id, c.nombre, c.x, c.y = zona.id, nombre, x, y
					c.prio = (zona.id == mia and 2) or (zona.id == destino and 1) or 0
					c.area = zona.w * zona.h
					ordenCand[nCand] = c
				end
			end
		end
		for i = nCand + 1, #ordenCand do ordenCand[i] = nil end
		if nCand > 1 then table.sort(ordenCand, antesZona) end
		local clave = (nombres and "n" or "") .. (niveles and "l" or "")
		for i = 1, nCand do
			local c = ordenCand[i]
			local m = medida(c, nombres, niveles, clave)
			local x, y, mitad = c.x, c.y, m.mitad
			-- Tu marca sobre el nombre («Durotar» se leía «D…r»): el nombre baja a
			-- quedar justo debajo de ella.
			if jx and math.abs(x - jx) < mitad + 18 and y - jy > -JUNTO_YO and y - jy < JUNTO_YO then
				y = jy + JUNTO_YO
			end
			local x0, y0, x1, y1 = x - mitad, y - m.arriba, x + mitad, y + m.abajo
			if mitad <= 0 or not choca(x0, y0, x1, y1, cajasZona, nCajasZona) then
				n = n + 1
				local e = etiqueta(n)
				if e.amId ~= c.id or e.amNombres ~= nombres or e.amNiveles ~= niveles then
					escribir(e, c.id, c.nombre, nombres, niveles)
				end
				e.amMitad, e.amArriba, e.amAbajo = mitad, m.arriba, m.abajo
				e:SetAlpha(a)
				fijar(e, x, y)
				e:Show()
				if mitad > 0 then
					local k = nCajasZona * 4
					cajasZona[k + 1], cajasZona[k + 2], cajasZona[k + 3], cajasZona[k + 4] = x0, y0, x1, y1
					nCajasZona = nCajasZona + 1
				end
			end
		end
	end
	for i = n + 1, #etiquetas do etiquetas[i]:Hide() end
end

---------------------------------------------------------------------------
-- 1.5.0 (mapa): los nombres de las salidas y los portales nunca se enciman
---------------------------------------------------------------------------
-- «Hacia Ventormenta» y «Hacia Bosque de Elwynn (niv. 1–11)» salían uno sobre otro, y
-- uno debajo de la tarjeta «Así se usa». Ahora, de lo más importante a lo menos
-- (prioridad del pin y, si empatan, el más cerca del centro), cada nombre prueba
-- abajo de su pin (lo de siempre), arriba, a la derecha y a la izquierda: se queda en
-- el primer lugar que cabe en la vista sin tocar otro nombre (de zona o de pin) ni
-- un marco de encima (Mc.NoTapar: la tarjeta de atajos, la ficha del viaje, el zoom).
-- Si no cabe en ninguno, ese nombre no sale (el pin sí; su cuadro lo dice).
local tapan = {}
function Mc.NoTapar(f)
	if not f then return end
	for _, o in ipairs(tapan) do if o == f then return end end
	tapan[#tapan + 1] = f
end

local puestos, nPuestos = {}, 0 -- nombres ya puestos (plano x0, y0, x1, y1)
local nombrados = {}           -- pines con nombre a la vista (reusada)
local LADOS = { "abajo", "arriba", "derecha", "izquierda", "abajoDer", "arribaDer", "abajoIzq", "arribaIzq" }

-- El ícono de cada pin con nombre y su flechita (`rumbo`, la de una salida de zona), dos cajas
-- por pin (plano x0, y0, x1, y1): mejor no taparlos.
local iconos = {}

-- El rectángulo de un marco en la vista (x0, y0, x1, y1; y hacia abajo) | nil
local function enVista(f)
	if not (f and f.IsVisible and f:IsVisible() and vista) then return nil end
	local l, b, w, h = f:GetRect()
	local vl, vt = vista:GetLeft(), vista:GetTop()
	if not (l and w and vl and vt) then return nil end
	local r = (f:GetEffectiveScale() or 1) / (vista:GetEffectiveScale() or 1)
	return l * r - vl, vt - (b + h) * r, (l + w) * r - vl, vt - b * r
end

local obstaculos, nObstaculos = {}, 0
local function juntarObstaculos()
	nObstaculos = 0
	for _, f in ipairs(tapan) do
		local x0, y0, x1, y1 = enVista(f)
		if x0 then
			local i = nObstaculos * 4
			obstaculos[i + 1], obstaculos[i + 2], obstaculos[i + 3], obstaculos[i + 4] = x0, y0, x1, y1
			nObstaculos = nObstaculos + 1
		end
	end
end

-- La caja del nombre de un pin en (x, y) del lado `lado`. -> x0, y0, x1, y1
local function cajaNombre(lado, x, y, mw, mh, w, h)
	if lado == "abajo" then return x - w / 2, y + mh + 1, x + w / 2, y + mh + 1 + h end
	if lado == "arriba" then return x - w / 2, y - mh - 1 - h, x + w / 2, y - mh - 1 end
	if lado == "derecha" then return x + mw + 2, y - h / 2, x + mw + 2 + w, y + h / 2 end
	if lado == "izquierda" then return x - mw - 2 - w, y - h / 2, x - mw - 2, y + h / 2 end
	-- las esquinas: el nombre arranca en la esquina del ícono
	local dx, dy = mw * 0.7, mh * 0.7
	if lado == "abajoDer" then return x + dx, y + dy, x + dx + w, y + dy + h end
	if lado == "arribaDer" then return x + dx, y - dy - h, x + dx + w, y - dy end
	if lado == "abajoIzq" then return x - dx - w, y + dy, x - dx, y + dy + h end
	return x - dx - w, y - dy - h, x - dx, y - dy
end

local function anclarNombre(f, lado)
	if f.amLado == lado then return end
	f.amLado = lado
	local fs = f.nombre
	fs:ClearAllPoints()
	local dx, dy = (f.amMW or 6) * 0.7, (f.amMH or 6) * 0.7
	if lado == "abajo" then fs:SetPoint("TOP", f, "BOTTOM", 0, -1)
	elseif lado == "arriba" then fs:SetPoint("BOTTOM", f, "TOP", 0, 1)
	elseif lado == "derecha" then fs:SetPoint("LEFT", f, "RIGHT", 2, 0)
	elseif lado == "izquierda" then fs:SetPoint("RIGHT", f, "LEFT", -2, 0)
	elseif lado == "abajoDer" then fs:SetPoint("TOPLEFT", f, "CENTER", dx, -dy)
	elseif lado == "arribaDer" then fs:SetPoint("BOTTOMLEFT", f, "CENTER", dx, dy)
	elseif lado == "abajoIzq" then fs:SetPoint("TOPRIGHT", f, "CENTER", -dx, -dy)
	else fs:SetPoint("BOTTOMRIGHT", f, "CENTER", -dx, dy) end
end

local function antes(a, b)
	if a.amPrio ~= b.amPrio then return a.amPrio > b.amPrio end
	if a.amCentro ~= b.amCentro then return a.amCentro < b.amCentro end
	return (a.amClave or "") < (b.amClave or "")
end

-- Lo que mide un pin con nombre y su nombre, una vez por cada vez que se viste (el pin
-- de otra capa o de otro tamaño se mide de nuevo).
local function medir(f)
	if f.amMedido == f.amPin and f.amMedidoZ == f.amZ then return end
	f.amMedido, f.amMedidoZ, f.amLado = f.amPin, f.amZ, nil
	f.amMW, f.amMH = (f:GetWidth() or 12) / 2, (f:GetHeight() or 12) / 2
	local fs = f.nombre
	local w, h = fs:GetStringWidth() or 0, fs:GetStringHeight() or 0
	if not (h > 0) then local _, t = fs:GetFont() h = (t or 10) + 2 end
	f.amNW, f.amNH = w, h
	-- sobre el terreno (un suelo con mucho detalle) el nombre lleva, además del
	-- contorno, una sombra: se lee sobre cualquier tono
	if fs.SetShadowOffset then
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 0.9)
	end
end

-- Cuánto tapa la caja los íconos de los otros pines con nombre y las flechitas de todos
-- (área, con la holgura). salvo: el pin del nombre (su ícono no cuenta; su flechita sí).
local function tapaIconos(x0, y0, x1, y1, n, salvo)
	local a = 0
	for i = 0, 2 * n - 1 do
		if i + 1 ~= 2 * salvo - 1 then
			local j = i * 4
			local w = min(x1, iconos[j + 3] + HOLGURA) - max(x0, iconos[j + 1] - HOLGURA)
			local h = min(y1, iconos[j + 4] + HOLGURA) - max(y0, iconos[j + 2] - HOLGURA)
			if w > 0 and h > 0 then a = a + w * h end
		end
	end
	return a
end

local function acomodarNombres()
	local o = vistaAhora
	if not o then return end
	local n = 0
	for _, deCapa in pairs(usados) do
		for _, f in pairs(deCapa) do
			if f.amPin and f.nombre and f.amX and f:IsShown() and f.nombre:IsShown() then
				n = n + 1
				nombrados[n] = f
				local p = f.amPin
				f.amPrio = tonumber(p.priority) or 0
				local dx, dy = f.amX - o.vw / 2, f.amY - o.vh / 2
				f.amCentro = dx * dx + dy * dy
				f.amClave = p.etiqueta
			end
		end
	end
	for i = n + 1, #nombrados do nombrados[i] = nil end
	nPuestos = 0
	if n == 0 then return end
	table.sort(nombrados, antes)
	juntarObstaculos()
	for i = 1, n do
		local f = nombrados[i]
		medir(f)
		local j = (i - 1) * 8
		iconos[j + 1], iconos[j + 2], iconos[j + 3], iconos[j + 4] = f.amX - f.amMW, f.amY - f.amMH, f.amX + f.amMW, f.amY + f.amMH
		local r = f.amPin.rumbo
		if type(r) == "number" and f.rumbo and f.rumbo:IsShown() then
			-- (como Pines.Vestir: a tam * 0,95 del centro, hacia arriba con 0; en la vista, y hacia abajo)
			local t = (f.amTam or 12) * 0.95
			local cx, cy = f.amX - math.sin(r) * t, f.amY - math.cos(r) * t
			iconos[j + 5], iconos[j + 6], iconos[j + 7], iconos[j + 8] = cx - t / 2, cy - t / 2, cx + t / 2, cy + t / 2
		else
			iconos[j + 5], iconos[j + 6], iconos[j + 7], iconos[j + 8] = -1e9, -1e9, -1e9, -1e9
		end
	end
	for i = 1, n do
		local f = nombrados[i]
		local w, h, mw, mh = f.amNW, f.amNH, f.amMW, f.amMH
		-- El primer lado (en orden) que cabe sin tocar otro nombre, un marco de encima ni
		-- el ícono de otro pin con nombre; si ninguno, el que menos tape esos íconos (un
		-- nombre nunca sobre otro nombre).
		local elegido, menos, ex0, ey0, ex1, ey1
		for _, lado in ipairs(LADOS) do
			local x0, y0, x1, y1 = cajaNombre(lado, f.amX, f.amY, mw, mh, w, h)
			if x0 >= 0 and y0 >= 0 and x1 <= o.vw and y1 <= o.vh
				and not choca(x0, y0, x1, y1, puestos, nPuestos)
				and not choca(x0, y0, x1, y1, cajasZona, nCajasZona)
				and not choca(x0, y0, x1, y1, obstaculos, nObstaculos) then
				local tapa = tapaIconos(x0, y0, x1, y1, n, i)
				if not menos or tapa < menos then
					elegido, menos, ex0, ey0, ex1, ey1 = lado, tapa, x0, y0, x1, y1
					if tapa == 0 then break end
				end
			end
		end
		if elegido then
			local k = nPuestos * 4
			puestos[k + 1], puestos[k + 2], puestos[k + 3], puestos[k + 4] = ex0, ey0, ex1, ey1
			nPuestos = nPuestos + 1
			anclarNombre(f, elegido)
		else
			f.nombre:Hide()
		end
	end
end

-- Para el banco: los nombres a la vista que se enciman entre sí, con un nombre de zona
-- o con un marco de encima. -> { "«a» y «b»", ... }
function Mc.NombresEncimados()
	local out = {}
	local cajas = {}
	for _, deCapa in pairs(usados) do
		for _, f in pairs(deCapa) do
			if f:IsShown() and f.nombre and f.nombre:IsShown() then
				local x0, y0, x1, y1 = enVista(f.nombre)
				if x0 then cajas[#cajas + 1] = { x0, y0, x1, y1, f.nombre:GetText() } end
			end
		end
	end
	for _, e in ipairs(etiquetas) do
		if e:IsShown() then
			for _, fs in ipairs({ e.Nombre, e.Niveles }) do
				local t = fs:GetText()
				local x0, y0, x1, y1 = enVista(fs)
				if t and t ~= "" and x0 and x1 - x0 > 1 then cajas[#cajas + 1] = { x0, y0, x1, y1, t, zona = e } end
			end
		end
	end
	for i = 1, #cajas do
		local a = cajas[i]
		for j = i + 1, #cajas do
			local b = cajas[j]
			-- (1.5.1: dos nombres de zona también cuentan; el nombre y el rango de la misma, no)
			if not (a.zona and a.zona == b.zona) and a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then
				out[#out + 1] = "«" .. tostring(a[5]) .. "» y «" .. tostring(b[5]) .. "»"
			end
		end
		if not a.zona then
			for _, f in ipairs(tapan) do
				local x0, y0, x1, y1 = enVista(f)
				if x0 and a[1] < x1 and x0 < a[3] and a[2] < y1 and y0 < a[4] then
					out[#out + 1] = "«" .. tostring(a[5]) .. "» bajo un marco del mapa"
				end
			end
		end
	end
	return out
end

-- Tu marca en el mapa (se arma más abajo, en «Tú y tu grupo»); declarada aquí para que
-- Mc.Encimados la vea (antes leía una global «yo» que nunca existía y no revisaba nada).
local yo

-- Los textos de los nombres de zona y de los pines a la vista (para el banco). -> { texto, ... }
function Mc.TextosVisibles()
	local out = {}
	for _, e in ipairs(etiquetas) do
		if e:IsShown() then
			for _, fs in ipairs({ e.Nombre, e.Niveles }) do
				local t = fs:GetText()
				if t and t ~= "" then out[#out + 1] = t end
			end
		end
	end
	for _, deCapa in pairs(usados) do
		for _, f in pairs(deCapa) do
			if f:IsShown() and f.nombre and f.nombre:IsShown() then
				local t = f.nombre:GetText()
				if t and t ~= "" then out[#out + 1] = t end
			end
		end
	end
	return out
end
-- El rectángulo de tu marca y de cada nombre de zona a la vista, en la vista (para el banco).
function Mc.Encimados()
	if not (yo and yo:IsShown()) then return {} end
	local out = {}
	local yl, yb, yw, yh = yo:GetRect()
	if not yl then return out end
	for _, e in ipairs(etiquetas) do
		if e:IsShown() then
			for _, fs in ipairs({ e.Nombre, e.Niveles }) do
				local t = fs:GetText()
				local l, b, w, h = fs:GetRect()
				if t and t ~= "" and l and l < yl + yw - 4 and yl + 4 < l + w and b < yb + yh - 4 and yb + 4 < b + h then out[#out + 1] = t end
			end
		end
	end
	return out
end

-- Al cambiar de nivel, de tema o de íconos: todo se vuelve a vestir.
function Mc.OlvidarEtiquetas()
	for _, e in ipairs(etiquetas) do e.amId = nil end
	for k in pairs(medidas) do medidas[k] = nil end
end

function Mc.Reestilar()
	Mc.OlvidarEtiquetas()
	for _, deCapa in pairs(usados) do
		for _, f in pairs(deCapa) do f.amPin = nil end
	end
	if M.Ventana and M.Ventana.Repintar then M.Ventana.Repintar() end
end

---------------------------------------------------------------------------
-- Tú y tu grupo
---------------------------------------------------------------------------

local grupo = {} -- (tu marca, «yo», se declara antes de Mc.Encimados)

local function clase(unidad)
	if not UnitClass then return nil end
	local ok, _, archivo = pcall(UnitClass, unidad)
	local C = N.Cliente
	if not ok or (C and C.Secreto and C.Secreto(archivo)) or type(archivo) ~= "string" then return nil end
	return archivo
end

local function punto(i)
	local f = grupo[i]
	if f then return f end
	f = CreateFrame("Button", nil, encima)
	f:SetSize(14, 14)
	f:SetFrameLevel(encima:GetFrameLevel() + 60)
	f.t = f:CreateTexture(nil, "ARTWORK")
	f.t:SetAllPoints()
	-- El punto de grupo del juego (atlas de Forever);
	-- si falta, el disco de los pines del motor.
	if not (f.t.SetAtlas and f.t:SetAtlas("WhiteCircle-RaidBlips")) then f.t:SetTexture(NAV .. "pin-fill") end
	f:SetScript("OnEnter", function(self)
		if not (GameTooltip and self.amNombre) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.amNombre, 1, 1, 1)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", alSalir)
	f:SetScript("OnMouseDown", presionarAlMapa)
	f:SetScript("OnMouseUp", soltarAlMapa)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", ruedaAlMapa)
	grupo[i] = f
	return f
end

-- 1.5.1 (rendimiento): las unidades del grupo y el color y nombre de cada una se arman al
-- cambiar el grupo (antes, una tabla nueva y 40 cadenas cada décima de segundo).
local RAID, PARTY = {}, {}
for i = 1, 40 do RAID[i] = "raid" .. i end
for i = 1, 4 do PARTY[i] = "party" .. i end
local VACIO = {}
local lista -- RAID | PARTY | VACIO (nil: por mirar)
local fichas = {} -- unidad -> { r, g, b, nombre } (se rehace al cambiar el grupo)
local function unidades()
	if not lista then
		if IsInRaid and IsInRaid() then lista = RAID
		elseif IsInGroup and IsInGroup() then lista = PARTY
		else lista = VACIO end
	end
	return lista
end
N.Evento("GROUP_ROSTER_UPDATE", function()
	lista = nil
	for k in pairs(fichas) do fichas[k] = nil end
end)
N.Evento("PLAYER_ENTERING_WORLD", function() lista = nil end)

-- 1.5.6 (L5): con «Tu grupo» de La Jauría a la vista (manada.grupo, Alfa_Manada/Mapa.lua:
-- el mismo compañero, con su nombre y su clic para seguirlo), el punto de aquí sobraba:
-- cada uno salía dos veces. Sin esa capa (apagada, el modo limpio, sin La Jauría), el punto.
local function grupoDeLaManada()
	local Capas = M.Capas
	local e = Capas and Capas.PorId and Capas.PorId("manada.grupo")
	if not (e and Capas.Activa(e)) then return false end
	local p = capaDe("manada.grupo")
	return type(p) == "table" and #p > 0
end
Mc.GrupoDeLaManada = grupoDeLaManada

local function dibujarGrupo()
	local n = 0
	local on = N.Ajuste("mundo.grupo") ~= false and not grupoDeLaManada()
	if on then
		-- Sin UnitIsUnit ni UnitExists: en una banda tu propio punto queda bajo
		-- tu flecha, y el juego no da posición de quien no está (ni valores
		-- secretos que probar).
		for _, unidad in ipairs(unidades()) do
			do
				local u, v = Geo.Unidad(unidad)
				if u then
					local x, y = aVista(u, v)
					if dentro(x, y, 8) then
						n = n + 1
						local f = punto(n)
						local fi = fichas[unidad]
						if not fi then
							local cl = clase(unidad)
							local T = N.Kit
							local r, g, b
							if cl and T and type(T.ColorClase) == "function" then r, g, b = T.ColorClase(cl) end
							local C = N.Cliente
							local nombre = C and type(C.NombreCompleto) == "function" and C.NombreCompleto(unidad)
							fi = { r or 0.55, g or 0.8, b or 1, type(nombre) == "string" and nombre or nil }
							-- (sin nombre aún: se vuelve a preguntar la próxima vez)
							if fi[4] then fichas[unidad] = fi end
						end
						f.t:SetVertexColor(fi[1], fi[2], fi[3], 1)
						f.amNombre = fi[4]
						fijar(f, x, y)
						f:Show()
					end
				end
			end
		end
	end
	for i = n + 1, #grupo do grupo[i]:Hide() end
end

-- Un aro que crece y se desvanece, una y otra vez (tu lugar y el destino
-- del camino, Trayecto.lua). de, a: su escala al empezar y al terminar.
local function latir(marco, de, a, segs, alfa)
	if not marco.CreateAnimationGroup then return end
	local ag = marco:CreateAnimationGroup()
	ag:SetLooping("REPEAT")
	local s = ag:CreateAnimation("Scale")
	if s.SetScaleFrom then
		s:SetScaleFrom(de, de)
		s:SetScaleTo(a, a)
	elseif s.SetScale then
		s:SetScale(a / de, a / de)
	end
	s:SetDuration(segs)
	if s.SetSmoothing then s:SetSmoothing("OUT") end
	local f = ag:CreateAnimation("Alpha")
	if f.SetFromAlpha then
		f:SetFromAlpha(alfa or 0.95)
		f:SetToAlpha(0)
	end
	f:SetDuration(segs)
	marco.latido = ag
end
Mc.Latir = latir

-- Que el latido corra, o se quede quieto con "menos movimiento" (1.5.1: con N.Kit.Latir,
-- el mismo freno de todo Alfa).
local function latido(marco)
	local ag = marco.latido
	if not ag then return end
	marco:SetShown(N.Kit.Latir(ag) and true or false)
end
Mc.Latiendo = latido

-- Tú, resaltado (1.2.1): una sombra que despega la flecha del suelo (en la
-- nieve o la arena se perdía), el halo y un aro fino del color de acento, y
-- un pulso que sale de ti cada par de segundos.
local function dibujarYo()
	if not yo then
		yo = CreateFrame("Frame", nil, encima)
		yo:SetSize(32, 32)
		yo:SetFrameLevel(encima:GetFrameLevel() + 70)
		yo.pulso = CreateFrame("Frame", nil, yo)
		yo.pulso:SetSize(30, 30)
		yo.pulso:SetPoint("CENTER")
		yo.pulso.t = yo.pulso:CreateTexture(nil, "BACKGROUND")
		yo.pulso.t:SetTexture(NAV .. "ring")
		yo.pulso.t:SetAllPoints()
		-- 1.4.0 (72): un respiro lento y tenue, no un parpadeo (Toxic: «el marcador parpadea»).
		latir(yo.pulso, 1, 1.8, 3.2, 0.4)
		yo.halo = yo:CreateTexture(nil, "BACKGROUND")
		yo.halo:SetTexture(MAPA .. "glow")
		yo.halo:SetSize(60, 60)
		yo.halo:SetPoint("CENTER")
		yo.sombra = yo:CreateTexture(nil, "BORDER")
		yo.sombra:SetTexture(MAPA .. "glow")
		yo.sombra:SetSize(42, 42)
		yo.sombra:SetPoint("CENTER")
		yo.aro = yo:CreateTexture(nil, "ARTWORK")
		yo.aro:SetTexture(NAV .. "ring")
		yo.aro:SetSize(30, 30)
		yo.aro:SetPoint("CENTER")
		yo.flecha = yo:CreateTexture(nil, "OVERLAY")
		yo.flecha:SetTexture(FLECHA)
		yo.flecha:SetSize(32, 32)
		yo.flecha:SetPoint("CENTER")
	end
	local u, v = Geo.Jugador()
	if not u then
		if yo.pulso.latido and yo.pulso.latido:IsPlaying() then yo.pulso.latido:Stop() end
		yo:Hide()
		return
	end
	local x, y = aVista(u, v)
	local r, g, b = color("accent")
	yo.halo:SetVertexColor(r, g, b, 0.55)
	yo.aro:SetVertexColor(r, g, b, 0.9)
	yo.pulso.t:SetVertexColor(r, g, b, 1)
	yo.sombra:SetVertexColor(color("scrim", 0.7))
	local f = Geo.Orientacion()
	if f and yo.flecha.SetRotation then yo.flecha:SetRotation(f) end
	yo.amX, yo.amY, yo.amGiro = x, y, f
	fijar(yo, x, y)
	yo:Show()
	-- 1.5.5: el pedazo de la ruta que sale de ti, con tu marca (Trayecto.lua)
	local Tr = M.Trayecto
	if Tr and Tr.MoverInicio then Tr.MoverInicio(x, y) end
	latido(yo.pulso)
end

-- 1.5.1 (visual): tu marca se mueve en cada cuadro con la ventana a la vista (antes solo en
-- el latido de 0,1 s: se veía a saltos). Solo se mueve y se gira; lo demás, en el latido.
function Mc.MoverYo()
	if not (yo and yo:IsShown() and vistaAhora) then return end
	local u, v = Geo.Jugador()
	if not u then return end
	local x, y = aVista(u, v)
	if x ~= yo.amX or y ~= yo.amY then
		yo.amX, yo.amY = x, y
		fijar(yo, x, y)
		-- 1.5.5: el pedazo de la ruta que sale de ti va con tu marca (Trayecto.lua)
		local Tr = M.Trayecto
		if Tr and Tr.MoverInicio then Tr.MoverInicio(x, y) end
	end
	local f = Geo.Orientacion()
	if f and f ~= yo.amGiro and yo.flecha.SetRotation then
		yo.amGiro = f
		yo.flecha:SetRotation(f)
	end
end

---------------------------------------------------------------------------
-- Entrada
---------------------------------------------------------------------------

function Mc.Crear(padre)
	if encima then return encima end
	vista = padre
	encima = CreateFrame("Frame", nil, padre)
	encima:SetAllPoints(padre)
	-- Encima de todas las capas del lienzo (Lz.NIVELES), con margen.
	encima:SetFrameLevel(padre:GetFrameLevel() + (Lz.NIVELES or 30) + 10)
	return encima
end

-- Cada paso por su cuenta: si uno falla, los demás igual se dibujan (los
-- pines, tu grupo y tu flecha no se quedan congelados). El error se avisa
-- una vez por sesión.
local avisoPaso = false
local function paso(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not avisoPaso and geterrorhandler then
		avisoPaso = true
		geterrorhandler()(err)
	end
	return ok
end

-- 1.5.0: el zoom de la vista ahora (AlfaMundo.ZoomVista; Recolección no arma sus
-- puntos de lejos, donde su capa no se dibuja).
function Mc.Zoom() return zAhora end

-- Tras cada cambio de la vista (mover, zoom, tamaño).
-- porCuadro (1.5.6): el mapa de Alfa abierto crea a lo más CREAR_POR_CUADRO pines nuevos
-- por cuadro (Ventana.lua lo pide); sin él, todos de una vez (el banco).
function Mc.Colocar(cu, cv, k, vw, vh, z, porCuadro)
	if not encima then return end
	W, H = Lz.Tamano()
	local o = vistaAhora or {}
	vistaAhora = o
	o.cu, o.cv, o.k, o.vw, o.vh, o.z = cu, cv, k, vw, vh, z
	zAhora = z
	local tam = TAM.lejos + (TAM.cerca - TAM.lejos) * rampa(z, 2, 16)
	tam = floor(tam * 2 + 0.5) / 2
	creados, faltaron, tope = 0, false, porCuadro and CREAR_POR_CUADRO or nil
	paso(dibujarEtiquetas, z)
	paso(dibujarMotor, z, tam)
	paso(soltarSinVer)
	paso(acomodarNombres)
	paso(dibujarGrupo)
	paso(dibujarYo)
end

-- 1.5.6 (R5): faltaron pines por crear (CREAR_POR_CUADRO): el cuadro que sigue los pone
-- (solo los pines, con la vista de ahora: Ventana.lua lo llama en su OnUpdate). -> true si hizo algo
function Mc.Completar()
	local o = vistaAhora
	if not (faltaron and o and encima) then return false end
	Mc.Colocar(o.cu, o.cv, o.k, o.vw, o.vh, o.z, true)
	return true
end
function Mc.Faltaron() return faltaron end -- (para el banco)
function Mc.CreadosUltimo() return creados end -- (para el banco: pines nuevos en el último Colocar)
-- (para el banco) los pines a la vista de una capa en el mapa de Alfa: cuántos, y sus
-- lugares en la vista ({ x, y, ... } plano); y lo que esa capa tenía para repartir.
function Mc.Dibujados(nombre)
	local n, lugares = 0, {}
	for _, f in pairs(usados[nombre] or {}) do
		if f:IsShown() and f.amPin then
			n = n + 1
			local k = #lugares
			lugares[k + 1] = f.amX
			lugares[k + 2] = f.amY
		end
	end
	return n, lugares
end
function Mc.Reparto(nombre) return porCapa[nombre] end

-- Alguna capa cambió (o se mostró u ocultó) desde que se dibujó.
-- 1.5.6 (R5): vacía antes y vacía ahora no es un cambio (una capa que se vuelve a
-- publicar sin nada ya no recoloca el mapa entero cada segundo).
local function vacia(p) return not p or (type(p) == "table" and #p == 0) end
local function cambio(nombre)
	local p = capaDe(nombre)
	if type(p) ~= "table" then p = false end
	local antes = dibujadas[nombre]
	if p == antes then return false end
	if vacia(p) and vacia(antes) then
		dibujadas[nombre] = p
		return false
	end
	return true
end
local function capasCambiaron()
	for _, def in ipairs(CAPAS_MOTOR) do
		if cambio(def[1]) then return true end
	end
	-- Solo las de módulos encendidas: las apagadas no se dibujan (no quedan en
	-- `dibujadas`) y parecerían cambiadas siempre, rehaciendo todo sin parar.
	local Capas = M.Capas
	for _, e in ipairs(Capas.Modulos()) do
		if Capas.Activa(e) and not EN_MOTOR[e.pines or e.id] and cambio(e.pines or e.id) then return true end
	end
	return false
end

-- Lo que se mueve solo, unas veces por segundo: tú y tu grupo siempre; los
-- pines solo si alguna capa cambió (la guía, un vuelo descubierto...). Con el
-- mapa quieto no se recorre ningún pin.
function Mc.Latido()
	if not (encima and vistaAhora) then return end
	local o = vistaAhora
	if capasCambiaron() then
		Mc.Colocar(o.cu, o.cv, o.k, o.vw, o.vh, o.z, true)
		return
	end
	paso(dibujarGrupo)
	paso(dibujarYo)
end

-- Al abrir el mapa: los datos de Alfa (AlfaDatos), una vez y fuera de
-- combate, para lo que los usa (peligros y raros, entrenadores y provisiones,
-- niveles de zona); las misiones por color piden los suyos. 1.5.0: nada del
-- Codex del motor.
function Mc.PrepararDatos()
	if M.MisionesColor then N.Intentar("mundo.marcas", M.MisionesColor.Preparar) end -- (1.7.9, 40: Preparar mira si su capa está prendida)
	local D = rawget(_G, "AlfaDatos")
	local quieren = N.Ajuste("mundo.peligros") ~= false or N.Ajuste("mundo.raros") ~= false or N.Ajuste("maps.zoneLevels")
		or N.Ajuste("mundo.entrenadores") ~= false or N.Ajuste("mundo.provisiones") ~= false or N.Ajuste("maps.servicePins")
	if not (type(D) == "table" and type(D.Cargar) == "function" and quieren) then return end
	local ok, si = pcall(D.Cargar)
	if not (ok and si) then return end
	local Pe = M.Peligros
	if Pe and (N.Ajuste("mundo.peligros") ~= false or N.Ajuste("mundo.raros") ~= false) and not Pe.Listo() then Pe.Pronto(0) end
	if M.Niveles then pcall(M.Niveles.Calcular) end
	local Sv = M.Servicios
	if Sv and (N.Ajuste("mundo.entrenadores") ~= false or N.Ajuste("mundo.provisiones") ~= false or N.Ajuste("maps.servicePins"))
		and not Sv.Listo() then
		Sv.Pronto(0)
	end
end

function Mc.CuantosPines() return enUso end
-- Tu marca en el mapa (para pruebas).
function Mc.Yo() return yo end

-- 1.5.7 (H5, memoria): con el mapa cerrado, lo guardado de una capa que cambió se suelta
-- (lo rehace el mapa al abrirse; `dibujadas` vacía hace que se coloque entero, como siempre al abrir).
if N.Pines and N.Pines.AlCambiar then
	N.Pines.AlCambiar(function(nombre)
		local V = M.Ventana
		if V and V.Visible and V.Visible() then return end
		cache[nombre], dibujadas[nombre], porCapa[nombre] = nil, nil, nil
	end)
end
